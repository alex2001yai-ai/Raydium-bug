// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity 0.8.36;

import {console2} from "forge-std/Test.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC4626} from "@openzeppelin/contracts/interfaces/IERC4626.sol";
import {IMorpho, Position, Market as MorphoMarket} from "@lido-lend/src/interfaces/IMorpho.sol";
import {MorphoBalancesLib} from "@lido-lend/src/libraries/periphery/MorphoBalancesLib.sol";
import {AdaptiveCurveParams} from "@lido-lend-irm/src/adaptive-curve-irm/interfaces/IAdaptiveCurveTypes.sol";

import {LidoLendSetup} from "../../setup/LidoLendSetup.sol";
import {Market} from "../../setup/Types.sol";
import {MockERC20} from "../../setup/Mocks.sol";
import {WstEthRateOracle} from "../../../src/oracle/WstEthRateOracle.sol";
import {Erc4626ExitBook} from "../../../src/periphery/Erc4626ExitBook.sol";
import {CollateralActivationConfig} from "../../../src/types/CollateralActivationTypes.sol";
import {SettlementConfig, SettlementSlice} from "../../../src/types/SettlementTypes.sol";

import {LidoWstEthModel} from "./LidoWstEthModel.sol";
import {NoFreeLunchHandler} from "./NoFreeLunchHandler.sol";

/// @notice Z2: no-free-lunch at REAL interest rates (mainnet AdaptiveCurve), live activation, 8 actors, warps up to
///         90 days, and three starting states. The handler accrues before every action and credits each actor an
///         upper bound on its share of supplier interest, so the per-actor bound no longer needs a flat rate:
///           gain_i <= dust + interestCredit_i + liquidationIncentive_i
///         plus a global conservation check: interest, liquidation and bad-debt write-offs are zero-sum among
///         actors, so the sum of all actors' gains never exceeds rounding dust.
abstract contract NoFreeLunchZ2Base is LidoLendSetup {
    NoFreeLunchHandler internal handler;
    LidoWstEthModel internal wsteth;
    MockERC20 internal weth;
    Erc4626ExitBook internal book;

    address[] internal actors;
    mapping(address => int256) internal v0;

    int256 internal constant STETH_APR = 0.0223519561285827 ether;
    uint256 internal constant DUST_PER_OP = 100;
    uint256 internal constant DUST_BASE = 1000;

    function _tag() internal pure virtual returns (string memory);
    function _seed(Market storage m) internal virtual;

    function _deployOracle(address oracleSource, address admin) internal override returns (address) {
        return _behindProxy(address(new WstEthRateOracle(oracleSource)), admin, "");
    }

    function _curveConfig() internal pure virtual override returns (AdaptiveCurveParams memory) {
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
        for (uint256 i; i < 8; i++) {
            address a = address(uint160(0xA001 + i));
            actors.push(a);
            weth.mint(a, 2_000 ether);
            wsteth.mint(a, 2_000 ether);
            vm.startPrank(a);
            weth.approve(address(m.core), type(uint256).max);
            weth.approve(address(m.vault), type(uint256).max);
            wsteth.approve(address(m.core), type(uint256).max);
            vm.stopPrank();
        }

        book = new Erc4626ExitBook(address(this), 30 days);
        book.grantRole(book.ALLOWLIST_MANAGER_ROLE(), address(this));
        book.setVaultAllowed(IERC4626(address(m.vault)), true);

        handler = new NoFreeLunchHandler(
            m.core, m.vault, m.loanToken, IERC20(address(wsteth)), m.controller, book, m.params, m.id, actors
        );

        _seed(m);
        handler.enableInterestTracking();

        for (uint256 i; i < actors.length; i++) {
            v0[actors[i]] = _value(actors[i]);
        }

        bytes4[] memory selectors = new bytes4[](30);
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
        selectors[21] = NoFreeLunchHandler.coreSettleQuoted.selector;
        selectors[22] = NoFreeLunchHandler.coreSettleNext.selector;
        selectors[23] = NoFreeLunchHandler.vaultSettleRoot.selector;
        selectors[24] = NoFreeLunchHandler.coreSettleQuoted.selector;
        selectors[25] = NoFreeLunchHandler.coreSettleNext.selector;
        selectors[26] = NoFreeLunchHandler.vaultSettleRoot.selector;
        selectors[27] = NoFreeLunchHandler.warp.selector;
        selectors[28] = NoFreeLunchHandler.warpLong.selector;
        selectors[29] = NoFreeLunchHandler.liquidate.selector;
        targetSelector(FuzzSelector({addr: address(handler), selectors: selectors}));
        targetContract(address(handler));
    }

    // ---- seeding helpers ----

    function _vaultDeposit(Market storage m, address a, uint256 amt) internal {
        vm.prank(a);
        IERC4626(address(m.vault)).deposit(amt, a);
    }

    function _coreSupply(Market storage m, address a, uint256 amt) internal {
        vm.prank(a);
        m.core.supply(m.params, amt, 0, a, "");
    }

    function _collateral(Market storage m, address a, uint256 amt) internal {
        vm.prank(a);
        m.core.supplyCollateral(m.params, amt, a, "");
    }

    /// @dev Borrows `ltvWad` of the collateral value, capped by liquidity. Returns the amount borrowed.
    function _borrowAtLtv(Market storage m, address a, uint256 ltvWad) internal returns (uint256 amt) {
        Position memory p = m.core.position(m.id, a);
        MorphoMarket memory mk = m.core.market(m.id);
        amt = Math.mulDiv(p.collateral, m.oracle.price(), 1e36) * ltvWad / 1e18;
        uint256 liquid = uint256(mk.totalSupplyAssets) - uint256(mk.totalBorrowAssets);
        if (amt > liquid) amt = liquid;
        if (amt == 0) return 0;
        vm.prank(a);
        m.core.borrow(m.params, amt, 0, a, a);
    }

    // ---- accounting ----

    /// @dev Mark-to-market at the oracle with interest accrued to now (the same expected totals the vault's
    ///      `totalAssets` uses), so vault shares, direct supply and debt are all valued at one instant.
    function _value(address a) internal view returns (int256) {
        Market storage m = protocol.markets[0];
        uint256 price = m.oracle.price();
        (uint256 tsa, uint256 tss, uint256 tba, uint256 tbs) =
            MorphoBalancesLib.expectedMarketBalances(IMorpho(address(m.core)), m.params);
        Position memory p = m.core.position(m.id, a);
        uint256 pos = weth.balanceOf(a) + Math.mulDiv(wsteth.balanceOf(a), price, 1e36)
            + IERC4626(address(m.vault)).previewRedeem(IERC20(address(m.vault)).balanceOf(a))
            + Math.mulDiv(p.supplyShares, tsa + 1, tss + 1e6) + Math.mulDiv(p.collateral, price, 1e36);
        uint256 neg = Math.mulDiv(p.borrowShares, tba + 1, tbs + 1e6, Math.Rounding.Ceil);
        return int256(pos) - int256(neg);
    }

    /// @dev Credited interest plus the same upper-bound share of interest that is pending (accrues at the next
    ///      action): direct core shares plus the pro-rata share of the vault's core shares, over stored totalSupplyShares.
    function _credit(address a) internal view returns (uint256 c) {
        c = handler.interestCredit(a);
        Market storage m = protocol.markets[0];
        MorphoMarket memory mk = m.core.market(m.id);
        (uint256 tsa,,,) = MorphoBalancesLib.expectedMarketBalances(IMorpho(address(m.core)), m.params);
        uint256 d = tsa - uint256(mk.totalSupplyAssets);
        if (d == 0 || mk.totalSupplyShares == 0) return c;
        uint256 sh = m.core.position(m.id, a).supplyShares;
        uint256 vts = IERC20(address(m.vault)).totalSupply();
        if (vts > 0) {
            sh += Math.mulDiv(
                m.core.position(m.id, address(m.vault)).supplyShares,
                IERC20(address(m.vault)).balanceOf(a),
                vts,
                Math.Rounding.Ceil
            );
        }
        if (sh > 0) c += Math.mulDiv(d, sh, mk.totalSupplyShares, Math.Rounding.Ceil) + 1;
    }

    function _dust() internal view returns (int256) {
        return int256(DUST_BASE + handler.ops() * DUST_PER_OP);
    }

    function _excess(address a) internal view returns (int256) {
        return _value(a) - v0[a] - int256(handler.liqBonus(a)) - int256(_credit(a)) - _dust();
    }

    function invariant_noActorGainsBeyondInterestAndIncentive() public view {
        for (uint256 i; i < actors.length; i++) {
            int256 ex = _excess(actors[i]);
            if (ex > 0) {
                console2.log("actor", actors[i]);
                console2.log("excess (wei)", ex);
                console2.log("interest credit", _credit(actors[i]));
                console2.log("liquidation bonus", handler.liqBonus(actors[i]));
            }
            assertLe(ex, 0, "an actor gained more than its interest share and liquidation incentive");
        }
        assertEq(handler.liqExcessMax(), 0, "a liquidator gained more than the liquidation incentive");
    }

    function invariant_noValueCreated() public view {
        int256 sum;
        for (uint256 i; i < actors.length; i++) {
            sum += _value(actors[i]) - v0[actors[i]];
        }
        if (sum > _dust()) console2.log("sum of gains (wei)", sum);
        assertLe(sum, _dust(), "actors as a group gained value");
    }

    function afterInvariant() public {
        uint256 n = handler.nameCount();
        string memory line;
        string memory pre = string.concat("Z2", _tag(), "_");
        for (uint256 i; i < n; i++) {
            bytes32 name = handler.nameAt(i);
            string memory key = string.concat(pre, _trim(name));
            uint256 total = vm.envOr(key, uint256(0)) + handler.ok(name);
            vm.setEnv(key, vm.toString(total));
            line = string.concat(line, _trim(name), "=", vm.toString(total), " ");
        }
        int256 maxEx = type(int256).min;
        int256 sum;
        for (uint256 i; i < actors.length; i++) {
            int256 e = _excess(actors[i]);
            if (e > maxEx) maxEx = e;
            sum += _value(actors[i]) - v0[actors[i]];
        }
        string memory kMax = string.concat(pre, "MAXEX");
        int256 prevMax = vm.envOr(kMax, type(int256).min);
        if (maxEx > prevMax) vm.setEnv(kMax, vm.toString(maxEx));
        string memory kSum = string.concat(pre, "MAXSUM");
        int256 prevSum = vm.envOr(kSum, type(int256).min);
        if (sum > prevSum) vm.setEnv(kSum, vm.toString(sum));
        Market storage m = protocol.markets[0];
        MorphoMarket memory mk = m.core.market(m.id);
        console2.log(string.concat("[", _tag(), "] ", line));
        console2.log("  interest credited total (wei):", handler.interestTotal());
        console2.log("  L2 checks / fallbackExits / core settles / keeper liqs:", vm.envOr("L2_CHECKS", uint256(0)), vm.envOr("L2_FALLBACKEXIT", uint256(0)), vm.envOr("L2_CORESETTLE", uint256(0)));
        console2.log("  L2 keeper liquidations:", vm.envOr("L2_KEEPERLIQ", uint256(0)));
        string memory kBd = string.concat(pre, "BADDEBT");
        uint256 bd = vm.envOr(kBd, uint256(0)) + handler.badDebtEvents();
        vm.setEnv(kBd, vm.toString(bd));
        console2.log("  bad-debt write-offs this run / cumulative:", handler.badDebtEvents(), bd);
        console2.log("  utilization (bps):", mk.totalSupplyAssets == 0 ? 0 : uint256(mk.totalBorrowAssets) * 1e4 / mk.totalSupplyAssets);
        console2.log("  max per-actor margin this run (wei, <=0 ok):", maxEx);
        console2.log("  cumulative max margin (wei):", maxEx > prevMax ? maxEx : prevMax);
        console2.log("  cumulative max group gain (wei):", sum > prevSum ? sum : prevSum);
    }

    // ---- liveness (used by ExitLivenessZ2.invariant.t.sol) ----

    /// @dev Inside a reverted snapshot: let every activation lot mature, give each borrower the loan tokens to
    ///      repay, then repay all borrow shares, withdraw all collateral, withdraw all direct core supply shares and
    ///      redeem all vault shares. A step that reverts is a candidate permanent freeze.
    function _checkExit() internal {
        uint256 ts = block.timestamp;
        uint256 snap = vm.snapshotState();
        (bool ok, string memory step, address who, bytes memory reason) = _exitAll();
        vm.revertToState(snap);
        vm.warp(ts);
        if (!ok) {
            console2.log("EXIT BLOCKED at step", step);
            console2.log("actor", who);
            console2.logBytes(reason);
        }
        assertTrue(ok, string.concat("exit blocked: ", step));
    }

    function _exitAll() internal returns (bool, string memory, address, bytes memory) {
        Market storage m = protocol.markets[0];
        vm.warp(block.timestamp + 7 days);
        try m.core.accrueInterest(m.params) {}
        catch (bytes memory r) {
            return (false, "accrueInterest", address(0), r);
        }
        for (uint256 i; i < actors.length; i++) {
            address a = actors[i];
            uint256 bs = m.core.position(m.id, a).borrowShares;
            if (bs == 0) continue;
            weth.mint(a, 10_000 ether);
            vm.prank(a);
            try m.core.repay(m.params, 0, bs, a, "") {}
            catch (bytes memory r) {
                return (false, "repay", a, r);
            }
        }
        for (uint256 i; i < actors.length; i++) {
            address a = actors[i];
            uint256 c = m.core.position(m.id, a).collateral;
            if (c == 0) continue;
            vm.prank(a);
            try m.core.withdrawCollateral(m.params, c, a, a) {}
            catch (bytes memory r) {
                return (false, "withdrawCollateral", a, r);
            }
        }
        for (uint256 i; i < actors.length; i++) {
            address a = actors[i];
            uint256 sh = m.core.position(m.id, a).supplyShares;
            if (sh == 0) continue;
            vm.prank(a);
            try m.core.withdraw(m.params, 0, sh, a, a) {}
            catch (bytes memory r) {
                return (false, "coreWithdraw", a, r);
            }
        }
        IERC4626 v = IERC4626(address(m.vault));
        for (uint256 i; i < actors.length; i++) {
            address a = actors[i];
            uint256 b = IERC20(address(v)).balanceOf(a);
            if (b == 0) continue;
            vm.prank(a);
            try v.redeem(b, a, a) {}
            catch (bytes memory r) {
                return (false, "vaultRedeem", a, r);
            }
        }
        return (true, "", address(0), "");
    }

    // ---- L2: borrower-independent lender exit (used by LenderExitZ2.invariant.t.sol) ----

    uint256 internal constant EXIT_DUST = 1e9; // 1 gwei of claim value counts as fully exited
    address internal constant KEEPER = address(0xBEEF);

    /// @dev Inside a reverted snapshot, with borrowers passive and time frozen: every lender exits using only its
    ///      own exit paths (vault `fallbackExit`; direct core `withdraw` of free liquidity, then core `settle` against
    ///      the controller's `nextSettlementBorrower` quote), helped only by a permissionless keeper that liquidates
    ///      the queue root when no exit path makes progress. A lender left with value it cannot move is reported.
    ///      Sampled every 8 handler ops to bound cost.
    struct ExitOutcome {
        bool ok;
        address who;
        string why;
        uint256 left;
        bytes reason;
    }

    function _checkLenderExit() internal {
        if (handler.ops() % 8 != 0) return;
        uint256 snap = vm.snapshotState();
        ExitOutcome memory o = _lenderExitAll();
        vm.revertToState(snap);
        if (!o.ok) {
            console2.log("LENDER STUCK:", o.why);
            console2.log("lender", o.who);
            console2.log("value left (wei)", o.left);
            console2.logBytes(o.reason);
        }
        assertTrue(o.ok, string.concat("lender cannot exit: ", o.why));
    }

    function _bump(string memory key) internal {
        vm.setEnv(key, vm.toString(vm.envOr(key, uint256(0)) + 1));
    }

    function _lenderExitAll() internal returns (ExitOutcome memory o) {
        _bump("L2_CHECKS");
        Market storage m = protocol.markets[0];
        weth.mint(KEEPER, 100_000 ether);
        vm.prank(KEEPER);
        weth.approve(address(m.core), type(uint256).max);
        for (uint256 i; i < actors.length; i++) {
            o = _vaultLeg(m, actors[i]);
            if (!o.ok) return o;
            o = _coreLeg(m, actors[i]);
            if (!o.ok) return o;
        }
        o.ok = true;
    }

    function _vaultLeg(Market storage m, address a) internal returns (ExitOutcome memory o) {
        IERC4626 v = IERC4626(address(m.vault));
        o.who = a;
        for (uint256 k; k < 400; k++) {
            uint256 bal = IERC20(address(v)).balanceOf(a);
            if (bal == 0 || v.previewRedeem(bal) <= EXIT_DUST) {
                o.ok = true;
                return o;
            }
            vm.prank(a);
            try m.vault.fallbackExit(bal, a, a, 16) {
                _bump("L2_FALLBACKEXIT");
                if (IERC20(address(v)).balanceOf(a) < bal) continue;
                o.reason = "no progress";
            } catch (bytes memory r) {
                o.reason = r;
            }
            if (!_keeperLiquidateRoot(m)) {
                o.why = "vault fallbackExit";
                o.left = v.previewRedeem(bal);
                return o;
            }
        }
        uint256 b2 = IERC20(address(v)).balanceOf(a);
        o.left = b2 == 0 ? 0 : v.previewRedeem(b2);
        o.ok = o.left <= EXIT_DUST;
        o.why = "vault leg did not finish";
    }

    function _supplyValue(Market storage m, address a) internal view returns (uint256 sh, uint256 val, uint256 liquid) {
        sh = m.core.position(m.id, a).supplyShares;
        MorphoMarket memory mk = m.core.market(m.id);
        val = sh * (uint256(mk.totalSupplyAssets) + 1) / (uint256(mk.totalSupplyShares) + 1e6);
        liquid = mk.totalSupplyAssets > mk.totalBorrowAssets ? uint256(mk.totalSupplyAssets) - mk.totalBorrowAssets : 0;
    }

    function _coreLeg(Market storage m, address a) internal returns (ExitOutcome memory o) {
        o.who = a;
        for (uint256 k; k < 400; k++) {
            (uint256 sh, uint256 val, uint256 liquid) = _supplyValue(m, a);
            if (sh == 0 || val <= EXIT_DUST) {
                o.ok = true;
                return o;
            }
            if (liquid > 0) {
                vm.prank(a);
                try m.core.withdraw(m.params, liquid >= val ? 0 : liquid, liquid >= val ? sh : 0, a, a) {
                    continue;
                } catch (bytes memory r) {
                    o.reason = r;
                }
            }
            (address borrower, SettlementSlice memory slice) = m.controller.nextSettlementBorrower(sh);
            if (borrower != address(0) && slice.borrowShares != 0) {
                vm.prank(a);
                try m.core.settle(m.params, slice.borrowShares, a, borrower, a) {
                    _bump("L2_CORESETTLE");
                    continue;
                } catch (bytes memory r) {
                    o.reason = r;
                }
            } else {
                o.reason = "empty quote";
            }
            if (!_keeperLiquidateRoot(m)) {
                o.why = "core exit";
                o.left = val;
                return o;
            }
        }
        (, uint256 val2,) = _supplyValue(m, a);
        o.left = val2;
        o.ok = val2 <= EXIT_DUST;
        o.why = "core leg did not finish";
    }

    /// @dev Permissionless keeper: liquidate the current queue root in full if the core allows it.
    function _keeperLiquidateRoot(Market storage m) internal returns (bool) {
        (address root,) = m.controller.nextSettlementBorrower(0);
        if (root == address(0)) return false;
        uint256 coll = m.core.position(m.id, root).collateral;
        if (coll == 0) return false;
        vm.prank(KEEPER);
        try m.core.liquidate(m.params, root, coll, 0, "") {
            _bump("L2_KEEPERLIQ");
            return true;
        } catch {
            return false;
        }
    }

    function _trim(bytes32 b) internal pure returns (string memory) {
        uint256 len;
        while (len < 32 && b[len] != 0) len++;
        bytes memory out = new bytes(len);
        for (uint256 i; i < len; i++) out[i] = b[i];
        return string(out);
    }
}

/// @notice Z2a: empty market. First deposits, first borrows and share-price bootstrapping at real rates.
/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract NoFreeLunchZ2EmptyInvariant is NoFreeLunchZ2Base {
    function _tag() internal pure override returns (string memory) {
        return "EMPTY";
    }

    function _seed(Market storage) internal override {}
}

/// @notice Z2b: 100% utilization. Lenders cannot withdraw, so exits go through settlement, fallbackExit and
///         the Exit Book; the rate sits at the curve maximum.
/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract NoFreeLunchZ2FullUtilInvariant is NoFreeLunchZ2Base {
    function _tag() internal pure override returns (string memory) {
        return "FULL";
    }

    function _seed(Market storage m) internal override {
        _vaultDeposit(m, actors[0], 1_000 ether);
        _coreSupply(m, actors[1], 200 ether);
        uint256[6] memory c = [uint256(300 ether), 250 ether, 200 ether, 150 ether, 100 ether, 60 ether];
        for (uint256 i; i < 6; i++) {
            _collateral(m, actors[2 + i], c[i]);
        }
        vm.warp(block.timestamp + 3 days);
        for (uint256 i; i < 6; i++) {
            _borrowAtLtv(m, actors[2 + i], 0.975e18);
        }
        MorphoMarket memory mk = m.core.market(m.id);
        require(mk.totalBorrowAssets == mk.totalSupplyAssets, "seed: not fully utilized");
    }
}

/// @notice Z2c: many borrowers just under LLTV with different sizes and settlement opt-ins, so interest drives a
///         stream of liquidations, settlements and bad-debt write-offs across a deep settlement heap.
/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract NoFreeLunchZ2NearLltvInvariant is NoFreeLunchZ2Base {
    function _tag() internal pure virtual override returns (string memory) {
        return "NEAR";
    }

    function _seed(Market storage m) internal override {
        _vaultDeposit(m, actors[0], 1_500 ether);
        _vaultDeposit(m, actors[1], 300 ether);
        _coreSupply(m, actors[7], 200 ether);
        uint256[5] memory c = [uint256(400 ether), 300 ether, 200 ether, 100 ether, 40 ether];
        for (uint256 i; i < 5; i++) {
            _collateral(m, actors[2 + i], c[i]);
        }
        vm.warp(block.timestamp + 3 days);
        for (uint256 i; i < 5; i++) {
            _borrowAtLtv(m, actors[2 + i], 0.979e18);
        }
        // two borrowers opt into settlement below their liquidation threshold
        vm.prank(actors[3]);
        m.controller.setSettlementLtv(0.9e18);
        vm.prank(actors[5]);
        m.controller.setSettlementLtv(0.95e18);
    }
}

/// @notice Z2d: the near-LLTV book under a punitive fixed curve (50% APR at target, up to 200%), so positions cross
///         LLTV within days and bad-debt write-offs, settlement at a loss and socialization happen in shallow runs.
/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract NoFreeLunchZ2HighRateInvariant is NoFreeLunchZ2NearLltvInvariant {
    function _tag() internal pure override returns (string memory) {
        return "HIGH";
    }

    function _curveConfig() internal pure override returns (AdaptiveCurveParams memory) {
        return AdaptiveCurveParams({
            curveSteepness: 4e18,
            adjustmentSpeed: 0,
            targetUtilization: 0.9e18,
            initialRateAtTarget: 0.5 ether / int256(365 days),
            minRateAtTarget: 0.5 ether / int256(365 days),
            maxRateAtTarget: 0.5 ether / int256(365 days),
            maxBorrowRate: 2 ether / uint256(365 days)
        });
    }
}
