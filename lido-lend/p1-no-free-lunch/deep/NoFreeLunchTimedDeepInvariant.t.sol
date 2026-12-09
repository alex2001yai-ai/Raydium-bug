// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity 0.8.36;

import {console2} from "forge-std/Test.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC4626} from "@openzeppelin/contracts/interfaces/IERC4626.sol";
import {Position, Market as MorphoMarket} from "@lido-lend/src/interfaces/IMorpho.sol";
import {AdaptiveCurveParams} from "@lido-lend-irm/src/adaptive-curve-irm/interfaces/IAdaptiveCurveTypes.sol";

import {LidoLendSetup} from "../../../setup/LidoLendSetup.sol";
import {Market} from "../../../setup/Types.sol";
import {MockERC20} from "../../../setup/Mocks.sol";
import {WstEthRateOracle} from "../../../../src/oracle/WstEthRateOracle.sol";
import {Erc4626ExitBook} from "../../../../src/periphery/Erc4626ExitBook.sol";
import {CollateralActivationConfig} from "../../../../src/types/CollateralActivationTypes.sol";
import {SettlementConfig} from "../../../../src/types/SettlementTypes.sol";

import {LidoWstEthModel} from "../LidoWstEthModel.sol";
import {NoFreeLunchHandler} from "../NoFreeLunchHandler.sol";

/// @notice P3: the P1 campaign with time moving. Live activation (no instant-activation actors), warps up to 2 days,
///         and a constant 1e-18/s borrow rate, so legitimate interest is bounded by 5,000 wei per second elapsed.
/// @notice (P1 text follows)
/// P1 no-free-lunch campaign at mainnet WETH/wstETH parameters with the real `WstEthRateOracle`.
///         Frozen time and price, funded-once actors, zero-fee Exit Book requests. Invariant: no actor's
///         mark-to-market value rises above its starting value by more than rounding dust.
/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 3000
/// forge-config: default.invariant.depth = 500
contract NoFreeLunchTimedDeepInvariant is LidoLendSetup {
    NoFreeLunchHandler internal handler;
    LidoWstEthModel internal wsteth;
    MockERC20 internal weth;
    Erc4626ExitBook internal book;

    address internal constant A1 = address(0xA001);
    address internal constant A2 = address(0xA002);
    address internal constant A3 = address(0xA003);
    address internal constant A4 = address(0xA004);
    address[] internal actors;
    mapping(address => int256) internal v0;
    uint256 internal t0;
    // 1e-18/s on at most the 5,000 WETH cap: total interest <= 5,000 wei per second.
    uint256 internal constant INTEREST_PER_SEC_BOUND = 5_000;

    int256 internal constant STETH_APR = 0.0223519561285827 ether;
    uint256 internal constant DUST_PER_OP = 100;
    uint256 internal constant DUST_BASE = 1000;

    function _deployOracle(address oracleSource, address admin) internal override returns (address) {
        return _behindProxy(address(new WstEthRateOracle(oracleSource)), admin, "");
    }

    function _curveConfig() internal pure override returns (AdaptiveCurveParams memory) {
        return AdaptiveCurveParams({
            curveSteepness: 1e18,
            adjustmentSpeed: 0,
            targetUtilization: 0.9e18,
            initialRateAtTarget: 1,
            minRateAtTarget: 1,
            maxRateAtTarget: 1,
            maxBorrowRate: 0
        });
    }

    function setUp() public {
        weth = new MockERC20("Wrapped Ether", "WETH", 18);
        wsteth = new LidoWstEthModel(9_845_123_456789012345678901, 7_911_234_567890123456789012);

        DeployConfig memory cfg = _defaultConfig(address(weth), address(wsteth), address(wsteth));
        cfg.lltv = 0.98e18;
        cfg.supplyCap = 5_000 ether;
        cfg.activation = CollateralActivationConfig({
            minActivationDelay: 2 hours,
            maxActivationDelay: 8 hours,
            maxDelayInflow: 1_000 ether,
            minDepositAmount: 1 ether,
            activatingLockDuration: 0,
            minActivationAmount: 10 ether,
            maxGuardiansQuorumDelay: 48 hours,
            delayPerStrike: 12 hours,
            delayPerSuspect: 12 hours
        });
        cfg.settlementConfig =
            SettlementConfig({sliceFloorBps: 100, sliceFloorAssets: 10 ether, fullCutBelowCollateral: 10 ether, ltvStepBps: 100});
        cfg.suspectWindow = 1 days;
        _deployProtocol(cfg);

        Market storage m = protocol.markets[0];
        actors.push(A1);
        actors.push(A2);
        actors.push(A3);
        actors.push(A4);
        for (uint256 i; i < actors.length; i++) {
            weth.mint(actors[i], 2_000 ether);
            wsteth.mint(actors[i], 2_000 ether);
        }

        book = new Erc4626ExitBook(address(this), 30 days);
        book.grantRole(book.ALLOWLIST_MANAGER_ROLE(), address(this));
        book.setVaultAllowed(IERC4626(address(m.vault)), true);

        handler = new NoFreeLunchHandler(
            m.core, m.vault, m.loanToken, IERC20(address(wsteth)), m.controller, book, m.params, m.id, actors
        );

        // A realistic, highly utilized starting market: vault and direct lenders, one large borrower near the edge.
        vm.prank(A4);
        IERC4626(address(m.vault)).deposit(1_500 ether, A4);
        vm.prank(A2);
        IERC4626(address(m.vault)).deposit(200 ether, A2);
        vm.prank(A1);
        m.core.supply(m.params, 500 ether, 0, A1, "");
        vm.prank(A3);
        m.core.supplyCollateral(m.params, 1_500 ether, A3, "");
        // live activation: wait past the 48 h guardian-quorum fallback so the lot matures, then borrow
        vm.warp(block.timestamp + 3 days);
        vm.prank(A3);
        m.core.borrow(m.params, 1_800 ether, 0, A3, A3);
        t0 = block.timestamp;

        for (uint256 i; i < actors.length; i++) {
            v0[actors[i]] = _value(actors[i]);
        }

        bytes4[] memory selectors = new bytes4[](28);
        selectors[0] = NoFreeLunchHandler.vaultDeposit.selector;
        selectors[1] = NoFreeLunchHandler.vaultMint.selector;
        selectors[2] = NoFreeLunchHandler.vaultWithdraw.selector;
        selectors[3] = NoFreeLunchHandler.vaultRedeem.selector;
        selectors[4] = NoFreeLunchHandler.coreSupply.selector;
        selectors[5] = NoFreeLunchHandler.coreWithdraw.selector;
        selectors[6] = NoFreeLunchHandler.coreWithdrawShares.selector;
        selectors[7] = NoFreeLunchHandler.supplyCollateral.selector;
        selectors[8] = NoFreeLunchHandler.withdrawCollateral.selector;
        selectors[9] = NoFreeLunchHandler.borrow.selector;
        selectors[10] = NoFreeLunchHandler.borrowShares.selector;
        selectors[11] = NoFreeLunchHandler.repay.selector;
        selectors[12] = NoFreeLunchHandler.repayShares.selector;
        selectors[13] = NoFreeLunchHandler.setSettlementLtv.selector;
        selectors[14] = NoFreeLunchHandler.vaultSettle.selector;
        selectors[15] = NoFreeLunchHandler.fallbackExit.selector;
        selectors[16] = NoFreeLunchHandler.coreSettle.selector;
        selectors[17] = NoFreeLunchHandler.liquidate.selector;
        selectors[18] = NoFreeLunchHandler.bookPlace.selector;
        selectors[19] = NoFreeLunchHandler.bookFill.selector;
        selectors[20] = NoFreeLunchHandler.bookCancel.selector;
        // settlement weighted x2: it is the Lido-specific code path
        selectors[21] = NoFreeLunchHandler.coreSettleQuoted.selector;
        selectors[22] = NoFreeLunchHandler.coreSettleNext.selector;
        selectors[23] = NoFreeLunchHandler.vaultSettleRoot.selector;
        selectors[24] = NoFreeLunchHandler.coreSettleQuoted.selector;
        selectors[25] = NoFreeLunchHandler.coreSettleNext.selector;
        selectors[26] = NoFreeLunchHandler.vaultSettleRoot.selector;
        selectors[27] = NoFreeLunchHandler.warp.selector;
        targetSelector(FuzzSelector({addr: address(handler), selectors: selectors}));
        targetContract(address(handler));
    }

    /// @dev Mark-to-market at the oracle: tokens + vault shares at `previewRedeem` + core supply (floor) +
    ///      collateral (floor) - debt (ceil, the core's own health rounding).
    function _value(address a) internal view returns (int256) {
        Market storage m = protocol.markets[0];
        uint256 price = m.oracle.price();
        MorphoMarket memory mk = m.core.market(m.id);
        Position memory p = m.core.position(m.id, a);
        uint256 pos = weth.balanceOf(a) + Math.mulDiv(wsteth.balanceOf(a), price, 1e36)
            + IERC4626(address(m.vault)).previewRedeem(IERC20(address(m.vault)).balanceOf(a))
            + Math.mulDiv(p.supplyShares, uint256(mk.totalSupplyAssets) + 1, uint256(mk.totalSupplyShares) + 1e6)
            + Math.mulDiv(p.collateral, price, 1e36);
        uint256 neg = Math.mulDiv(
            p.borrowShares, uint256(mk.totalBorrowAssets) + 1, uint256(mk.totalBorrowShares) + 1e6, Math.Rounding.Ceil
        );
        return int256(pos) - int256(neg);
    }

    function _tolerance() internal view returns (int256) {
        return int256(DUST_BASE + handler.ops() * DUST_PER_OP + (block.timestamp - t0) * INTEREST_PER_SEC_BOUND);
    }

    function invariant_noActorGainsInFrozenTime() public view {
        int256 tol = _tolerance();
        for (uint256 i; i < actors.length; i++) {
            int256 gain = _value(actors[i]) - v0[actors[i]] - int256(handler.liqBonus(actors[i]));
            if (gain > tol) {
                console2.log("actor", actors[i]);
                console2.log("gain (wei)", gain);
                console2.log("tolerance", tol);
            }
            assertLe(gain, tol, "an actor gained value with time and price frozen");
        }
        assertEq(handler.liqExcessMax(), 0, "a liquidator gained more than the liquidation incentive");
    }

    function afterInvariant() public {
        uint256 n = handler.nameCount();
        string memory line;
        for (uint256 i; i < n; i++) {
            bytes32 name = handler.nameAt(i);
            string memory key = string.concat("NFLT_", _trim(name));
            uint256 prev = vm.envOr(key, uint256(0));
            uint256 total = prev + handler.ok(name);
            vm.setEnv(key, vm.toString(total));
            line = string.concat(line, _trim(name), "=", vm.toString(total), " ");
        }
        int256 maxGain = type(int256).min;
        for (uint256 i; i < actors.length; i++) {
            int256 g = _value(actors[i]) - v0[actors[i]] - int256(handler.liqBonus(actors[i]));
            if (g > maxGain) maxGain = g;
        }
        int256 prevMax = int256(vm.envOr("NFLT_MAXGAIN", int256(type(int256).min)));
        if (maxGain > prevMax) vm.setEnv("NFLT_MAXGAIN", vm.toString(maxGain));
        console2.log(line);
        console2.log("liquidator excess over incentive (wei):", handler.liqExcessMax());
        console2.log("max actor gain this run (wei):", maxGain);
        console2.log("cumulative max gain (wei):", maxGain > prevMax ? maxGain : prevMax);
    }

    function _trim(bytes32 b) internal pure returns (string memory) {
        uint256 len;
        while (len < 32 && b[len] != 0) len++;
        bytes memory out = new bytes(len);
        for (uint256 i; i < len; i++) out[i] = b[i];
        return string(out);
    }
}
