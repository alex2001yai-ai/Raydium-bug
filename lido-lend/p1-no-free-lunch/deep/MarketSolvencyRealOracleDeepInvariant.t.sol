// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity 0.8.36;

import {Vm} from "forge-std/Vm.sol";
import {console2} from "forge-std/Test.sol";

import {Market as MorphoMarket} from "@lido-lend/src/interfaces/IMorpho.sol";
import {AdaptiveCurveParams} from "@lido-lend-irm/src/adaptive-curve-irm/interfaces/IAdaptiveCurveTypes.sol";

import {LidoLendSetup} from "../../../setup/LidoLendSetup.sol";
import {Market} from "../../../setup/Types.sol";
import {MockERC20} from "../../../setup/Mocks.sol";
import {ILidoLendMarketController} from "../../../../src/interfaces/ILidoLendMarketController.sol";
import {WstEthRateOracle} from "../../../../src/oracle/WstEthRateOracle.sol";
import {CollateralActivationConfig} from "../../../../src/types/CollateralActivationTypes.sol";
import {SettlementConfig} from "../../../../src/types/SettlementTypes.sol";

import {LidoWstEthModel} from "../LidoWstEthModel.sol";
import {RealOracleMarketHandler} from "../RealOracleMarketHandler.sol";

/// @notice Copy of `MarketSolvencyInvariant` with the oracle made real.
///         - Oracle: the deployed `WstEthRateOracle` source, behind an `OssifiableProxy` with empty init data,
///           the same steps as `LidoLendDeployer._deployOracle` and `DeployWethWsteth`.
///         - Rate source: `LidoWstEthModel`, which is also the collateral token (as wstETH is on mainnet).
///         - Market parameters: the mainnet WETH/wstETH values from `script/deployment/mainnet/DeployWethWsteth.s.sol`
///           on `main`: LLTV 0.98, supply cap 5,000, activation 2h..8h / 1,000 inflow / 10 floor, settlement
///           slices 100 bps / 10 assets, and the AdaptiveCurve config with APR 2.235%.
///         - Kept from the stock suite: instant activation for the actors (one variable changed at a time), the
///           same eight invariants, and fail-on-revert.
/// forge-config: default.invariant.fail-on-revert = true
/// forge-config: default.invariant.runs = 3000
/// forge-config: default.invariant.depth = 500
contract MarketSolvencyRealOracleDeepInvariant is LidoLendSetup {
    RealOracleMarketHandler internal handler;
    LidoWstEthModel internal wsteth;

    address internal constant A1 = address(0x9001);
    address internal constant A2 = address(0x9002);
    address internal constant A3 = address(0x9003);
    address internal constant A4 = address(0x9004);

    address[] internal actors;

    uint256 internal constant FLOOR = 10 ether;
    // stETH APR 90-day moving average used by the mainnet deploy script (2026-10-29).
    int256 internal constant STETH_APR = 0.0223519561285827 ether;

    // ---- production wiring overrides ----

    /// @dev Production oracle: `new WstEthRateOracle(wstETH)` behind a proxy, no initializer.
    function _deployOracle(address oracleSource, address admin) internal override returns (address) {
        address impl = address(new WstEthRateOracle(oracleSource));
        return _behindProxy(impl, admin, "");
    }

    /// @dev Mainnet WETH/wstETH curve.
    function _curveConfig() internal pure override returns (AdaptiveCurveParams memory) {
        return AdaptiveCurveParams({
            curveSteepness: 4e18,
            adjustmentSpeed: 50 ether / int256(365 days),
            targetUtilization: 0.9e18,
            initialRateAtTarget: STETH_APR * 9 / 10 / int256(365 days),
            minRateAtTarget: 0.001 ether / int256(365 days),
            maxRateAtTarget: 2 * STETH_APR / int256(365 days),
            maxBorrowRate: 2 * uint256(STETH_APR) / 365 days
        });
    }

    function setUp() public {
        MockERC20 weth = new MockERC20("Wrapped Ether", "WETH", 18);
        // ~1.2445 stETH per wstETH: non-round, near the late-2026 mainnet rate.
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
        for (uint256 i; i < actors.length; i++) {
            m.controller.setInstantActivation(actors[i], true);
        }

        handler = new RealOracleMarketHandler(
            m.core, m.vault, m.loanToken, wsteth, m.params, m.id, address(m.oracle), actors
        );
        bytes4[] memory selectors = new bytes4[](10);
        selectors[0] = RealOracleMarketHandler.supply.selector;
        selectors[1] = RealOracleMarketHandler.withdraw.selector;
        selectors[2] = RealOracleMarketHandler.supplyCollateral.selector;
        selectors[3] = RealOracleMarketHandler.borrow.selector;
        selectors[4] = RealOracleMarketHandler.repay.selector;
        selectors[5] = RealOracleMarketHandler.withdrawCollateral.selector;
        selectors[6] = RealOracleMarketHandler.warp.selector;
        selectors[7] = RealOracleMarketHandler.lidoReport.selector;
        selectors[8] = RealOracleMarketHandler.stake.selector;
        selectors[9] = RealOracleMarketHandler.liquidate.selector;
        targetSelector(FuzzSelector({addr: address(handler), selectors: selectors}));
        targetContract(address(handler));
    }

    function _market() internal view returns (MorphoMarket memory) {
        return protocol.markets[0].core.market(protocol.markets[0].id);
    }

    // ---- the eight stock invariants, unchanged ----

    function invariant_supplyCoversBorrow() public view {
        MorphoMarket memory mk = _market();
        assertGe(mk.totalSupplyAssets, mk.totalBorrowAssets, "supply must always cover borrow");
    }

    function invariant_idleBackedByTokens() public view {
        Market storage m = protocol.markets[0];
        MorphoMarket memory mk = _market();
        uint256 idle = mk.totalSupplyAssets - mk.totalBorrowAssets;
        assertGe(m.loanToken.balanceOf(address(m.core)), idle, "core loan balance covers idle supply");
    }

    function invariant_vaultHoldsNoLoanTokens() public view {
        Market storage m = protocol.markets[0];
        assertEq(m.loanToken.balanceOf(address(m.vault)), 0, "vault forwards deposits; holds no idle loan tokens");
    }

    function invariant_vaultIsSoleSupplier() public view {
        Market storage m = protocol.markets[0];
        assertEq(
            m.core.position(m.id, address(m.vault)).supplyShares,
            _market().totalSupplyShares,
            "vault holds 100% of supply shares"
        );
    }

    function invariant_vaultNeverOverReports() public view {
        Market storage m = protocol.markets[0];
        assertLe(m.vault.totalAssets(), _market().totalSupplyAssets, "vault totalAssets <= market supply");
    }

    function invariant_collateralConservation() public view {
        Market storage m = protocol.markets[0];
        uint256 sum;
        for (uint256 i; i < actors.length; i++) {
            sum += m.core.position(m.id, actors[i]).collateral;
        }
        assertEq(sum, m.collateralToken.balanceOf(address(m.core)), "sum of position collateral == core balance");
    }

    function invariant_noDebtWithSubFloorCollateral() public view {
        Market storage m = protocol.markets[0];
        for (uint256 i; i < actors.length; i++) {
            if (!handler.liquidated(actors[i]) && m.core.position(m.id, actors[i]).borrowShares > 0) {
                assertGe(
                    m.core.position(m.id, actors[i]).collateral,
                    FLOOR,
                    "debt-bearing position keeps collateral >= minActivationAmount"
                );
            }
        }
    }

    function invariant_activationBucketsPartitionCollateral() public view {
        Market storage m = protocol.markets[0];
        for (uint256 i; i < actors.length; i++) {
            ILidoLendMarketController.BorrowerPosition memory d = m.controller.positionOf(actors[i]);
            assertEq(
                d.active + d.activating + d.dust,
                m.core.position(m.id, actors[i]).collateral,
                "active + activating + dust == core collateral"
            );
        }
    }

    // ---- added: the wiring itself ----

    /// @dev The market prices collateral at exactly Lido's accounting rate, scaled 1e36, at every step.
    function invariant_oracleIsAccountingRate() public view {
        assertEq(protocol.markets[0].oracle.price(), wsteth.getStETHByWstETH(1e36), "oracle == accounting rate");
    }

    /// @dev Per-run counters (last run) plus campaign totals. Handler state resets every run, so totals are kept in
    ///      process environment variables (`vm.setEnv` is not rolled back). Run ONE invariant function at a time
    ///      when reading totals: parallel campaigns in the same process share the variables.
    function afterInvariant() public {
        _acc("RO_RUNS", 1);
        _acc("RO_BORROWS", handler.borrows());
        _acc("RO_LOSS_REPORTS", handler.lossReports());
        _acc("RO_GAIN_REPORTS", handler.gainReports());
        _acc("RO_LIQUIDATIONS", handler.liquidations());
        _acc("RO_BAD_DEBT_LIQUIDATIONS", handler.badDebtLiquidations());
        _acc("RO_LIQ_SKIPPED_DUST", handler.liquidationsSkippedDust());
        if (handler.liquidations() > 0) _acc("RO_RUNS_WITH_LIQUIDATION", 1);
        uint256 minP = vm.envOr("RO_MIN_PRICE", type(uint256).max);
        if (handler.minPriceSeen() < minP) vm.setEnv("RO_MIN_PRICE", vm.toString(handler.minPriceSeen()));
        emit log_named_uint("TOTAL runs", vm.envOr("RO_RUNS", uint256(0)));
        emit log_named_uint("TOTAL borrows", vm.envOr("RO_BORROWS", uint256(0)));
        emit log_named_uint("TOTAL lossReports", vm.envOr("RO_LOSS_REPORTS", uint256(0)));
        emit log_named_uint("TOTAL gainReports", vm.envOr("RO_GAIN_REPORTS", uint256(0)));
        emit log_named_uint("TOTAL liquidations", vm.envOr("RO_LIQUIDATIONS", uint256(0)));
        emit log_named_uint("TOTAL badDebtLiquidations", vm.envOr("RO_BAD_DEBT_LIQUIDATIONS", uint256(0)));
        emit log_named_uint("TOTAL liquidationsSkippedDust", vm.envOr("RO_LIQ_SKIPPED_DUST", uint256(0)));
        emit log_named_uint("TOTAL runsWithLiquidation", vm.envOr("RO_RUNS_WITH_LIQUIDATION", uint256(0)));
        emit log_named_uint("TOTAL minPriceSeen", vm.envOr("RO_MIN_PRICE", uint256(0)));
    }

    function _acc(string memory key, uint256 add) internal {
        vm.setEnv(key, vm.toString(vm.envOr(key, uint256(0)) + add));
    }

    /// @dev Reachability: the handler can drive borrow -> Lido loss report -> liquidation with bad debt. Without this
    ///      a green campaign could just mean the risky path is never taken.
    function test_handlerReachesBadDebtLiquidation() public {
        handler.supply(0, 5_000e18); // A1 lends up to the cap
        handler.supplyCollateral(1, 4_000e18); // A2 posts 4,000 wstETH
        handler.borrow(1, 0); // even seed -> full room (99% of the LLTV gap), capped by liquidity
        assertEq(handler.borrows(), 1, "borrow happened");
        vm.warp(block.timestamp + 1 days);
        handler.lidoReport(300, 0); // kind % 4 == 0 -> loss of 300 bps
        assertEq(handler.lossReports(), 1, "loss report applied");
        handler.liquidate(0, type(uint256).max); // scans from A1, finds A2
        assertEq(handler.liquidations(), 1, "liquidation reached");
        assertEq(handler.badDebtLiquidations(), 1, "a 3% loss at LTV ~0.97 is underwater -> bad debt");
        MorphoMarket memory mk = _market();
        assertGe(mk.totalSupplyAssets, mk.totalBorrowAssets);
    }

    // ---- deterministic checks ----

    /// @dev The test deploys what mainnet deploys: the oracle reads the collateral token's accounting rate.
    function test_wiring_matchesProduction() public view {
        Market storage m = protocol.markets[0];
        assertEq(address(WstEthRateOracle(address(m.oracle)).WSTETH()), address(wsteth), "oracle reads the collateral");
        assertEq(address(m.collateralToken), address(wsteth), "collateral is the wstETH model");
        assertEq(m.params.lltv, 0.98e18, "mainnet LLTV");
        uint256 p = m.oracle.price();
        console2.log("price(1e36)       :", p);
        assertEq(p, wsteth.getStETHByWstETH(1e36));
        assertGt(p, 1.2e36);
        assertLt(p, 1.3e36);
    }

    /// @dev Stock bad-debt test with the crash replaced by a 5% Lido loss report (the largest the handler allows),
    ///      at LLTV 0.98.
    function test_badDebtSocialization_preservesSolvency_lossReport() public {
        Market storage m = protocol.markets[0];
        m.controller.setInstantActivation(A4, true);
        uint256 price = m.oracle.price();

        _fund(m.loanToken, A1, 2000 ether);
        vm.startPrank(A1);
        m.loanToken.approve(address(m.vault), 2000 ether);
        m.vault.deposit(2000 ether, A1);
        vm.stopPrank();

        uint256 maxBorrow = 100 ether * price / 1e36 * 98 / 100;
        _fund(m.collateralToken, A2, 100 ether);
        vm.startPrank(A2);
        m.collateralToken.approve(address(m.core), 100 ether);
        m.core.supplyCollateral(m.params, 100 ether, A2, "");
        m.core.borrow(m.params, maxBorrow * 99 / 100, 0, A2, A2);
        vm.stopPrank();

        uint256 a4Borrow = maxBorrow * 40 / 100;
        _fund(m.collateralToken, A4, 100 ether);
        vm.startPrank(A4);
        m.collateralToken.approve(address(m.core), 100 ether);
        m.core.supplyCollateral(m.params, 100 ether, A4, "");
        m.core.borrow(m.params, a4Borrow, 0, A4, A4);
        vm.stopPrank();

        wsteth.applyReport(-int256(wsteth.totalPooledEther() * 500 / 10_000));
        m.core.accrueInterest(m.params);

        uint256 supplyBefore = m.core.market(m.id).totalSupplyAssets;
        uint256 a4SharesBefore = m.core.position(m.id, A4).borrowShares;

        _fund(m.loanToken, A3, type(uint128).max);
        vm.startPrank(A3);
        m.loanToken.approve(address(m.core), type(uint256).max);
        vm.recordLogs();
        m.core.liquidate(m.params, A2, 100 ether, 0, "");
        vm.stopPrank();
        uint256 badDebtAssets = _badDebtFromLiquidateLog(address(m.core));

        MorphoMarket memory mk = m.core.market(m.id);
        assertEq(mk.totalSupplyAssets, supplyBefore - badDebtAssets, "supply dropped by exactly badDebtAssets");
        assertGt(badDebtAssets, 0, "the liquidation actually realized bad debt");
        assertEq(m.core.position(m.id, A2).collateral, 0);
        assertEq(m.core.position(m.id, A2).borrowShares, 0);
        assertEq(m.core.position(m.id, A4).borrowShares, a4SharesBefore);
        assertGt(mk.totalBorrowAssets, 0);
        assertGe(mk.totalSupplyAssets, mk.totalBorrowAssets, "solvency survives socialization");
    }

    function _badDebtFromLiquidateLog(address core) internal returns (uint256) {
        bytes32 sig = keccak256("Liquidate(bytes32,address,address,uint256,uint256,uint256,uint256,uint256)");
        Vm.Log[] memory logs = vm.getRecordedLogs();
        for (uint256 i; i < logs.length; ++i) {
            if (logs[i].emitter == core && logs[i].topics[0] == sig) {
                (,,, uint256 badDebtAssets,) = abi.decode(logs[i].data, (uint256, uint256, uint256, uint256, uint256));
                return badDebtAssets;
            }
        }
        revert("no Liquidate event");
    }
}
