// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity 0.8.36;

import {CommonBase} from "forge-std/Base.sol";
import {StdCheats} from "forge-std/StdCheats.sol";
import {StdUtils} from "forge-std/StdUtils.sol";

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC4626} from "@openzeppelin/contracts/interfaces/IERC4626.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";
import {ILidoLend} from "@lido-lend/src/interfaces/ILidoLend.sol";
import {Id, MarketParams, Position, Market as MorphoMarket} from "@lido-lend/src/interfaces/IMorpho.sol";
import {IOracle} from "@lido-lend/src/interfaces/IOracle.sol";

import {ILidoLendERC4626} from "../../../src/interfaces/ILidoLendERC4626.sol";
import {ILidoLendMarketController} from "../../../src/interfaces/ILidoLendMarketController.sol";
import {Erc4626ExitBook} from "../../../src/periphery/Erc4626ExitBook.sol";
import {PriorityRamp} from "../../../src/types/ExitBookTypes.sol";
import {SettlementQuote, SettlementSlice} from "../../../src/types/SettlementTypes.sol";

/// @notice No-free-lunch handler. Time is frozen (no warp), the oracle never moves, actors are funded once in
///         `setUp` (no minting here), there are no role actions, no share transfers between actors, and every Exit
///         Book request uses a zero priority-fee ramp. Under those rules no action can legitimately raise any
///         actor's mark-to-market value beyond rounding dust, so any larger gain is an economic leak.
///         Every action uses try/catch; successes are counted per action so coverage is visible.
contract NoFreeLunchHandler is CommonBase, StdCheats, StdUtils {
    ILidoLend internal immutable CORE;
    ILidoLendERC4626 internal immutable VAULT;
    IERC20 internal immutable WETH;
    IERC20 internal immutable WSTETH;
    ILidoLendMarketController internal immutable CONTROLLER;
    Erc4626ExitBook internal immutable BOOK;
    IOracle internal immutable ORACLE;
    MarketParams internal params;
    Id internal immutable ID;
    uint256 internal immutable LLTV;

    uint256 internal constant VIRTUAL_SHARES = 1e6;
    uint256 internal constant VIRTUAL_ASSETS = 1;
    uint256 internal constant WAD = 1e18;

    address[] internal actors;
    uint256[] internal requestIds;

    uint256 public ops;
    /// @dev Legitimate liquidation incentive credited per liquidator: seizedValue * (1 - 1/LIF), plus 10 wei.
    mapping(address => uint256) public liqBonus;
    /// @dev Largest liquidator gain seen above that bound (a leak if ever > 0).
    uint256 public liqExcessMax;
    mapping(bytes32 => uint256) public ok;
    bytes32[] internal names;

    /// @dev Z2 (real interest rates): when enabled, every action first accrues interest and credits each actor
    ///      an upper bound on its share of the supplier-side gain (direct core shares plus its pro-rata share of
    ///      the vault's core shares, over totalSupplyShares without virtual shares, rounded up, +1 wei).
    uint256 public badDebtEvents;
    uint256 public badDebtAssets;
    bool public trackInterest;
    mapping(address => uint256) public interestCredit;
    uint256 public interestTotal;

    function enableInterestTracking() external {
        trackInterest = true;
    }

    modifier tracked() {
        if (trackInterest) _accrueAndCredit();
        _;
    }

    function _accrueAndCredit() internal {
        MorphoMarket memory m0 = _mk();
        if (block.timestamp == m0.lastUpdate) return;
        uint256 tss = m0.totalSupplyShares;
        uint256 vaultCoreShares = _pos(address(VAULT)).supplyShares;
        uint256 vts = IERC20(address(VAULT)).totalSupply();
        uint256[] memory sh = new uint256[](actors.length);
        for (uint256 i; i < actors.length; i++) {
            sh[i] = _pos(actors[i]).supplyShares;
            if (vts > 0) {
                sh[i] += Math.mulDiv(vaultCoreShares, IERC20(address(VAULT)).balanceOf(actors[i]), vts, Math.Rounding.Ceil);
            }
        }
        CORE.accrueInterest(params);
        uint256 d = uint256(_mk().totalSupplyAssets) - uint256(m0.totalSupplyAssets);
        if (d == 0 || tss == 0) return;
        interestTotal += d;
        for (uint256 i; i < actors.length; i++) {
            if (sh[i] > 0) interestCredit[actors[i]] += Math.mulDiv(d, sh[i], tss, Math.Rounding.Ceil) + 1;
        }
    }

    constructor(
        ILidoLend core,
        ILidoLendERC4626 vault,
        IERC20 weth,
        IERC20 wsteth,
        ILidoLendMarketController controller,
        Erc4626ExitBook book,
        MarketParams memory p,
        Id id,
        address[] memory actors_
    ) {
        CORE = core;
        VAULT = vault;
        WETH = weth;
        WSTETH = wsteth;
        CONTROLLER = controller;
        BOOK = book;
        ORACLE = IOracle(p.oracle);
        params = p;
        ID = id;
        LLTV = p.lltv;
        actors = actors_;
        for (uint256 i; i < actors_.length; i++) {
            vm.startPrank(actors_[i]);
            weth.approve(address(core), type(uint256).max);
            weth.approve(address(vault), type(uint256).max);
            wsteth.approve(address(core), type(uint256).max);
            IERC20(address(vault)).approve(address(book), type(uint256).max);
            vm.stopPrank();
        }
        names = [
            bytes32("vaultDeposit"), "vaultMint", "vaultWithdraw", "vaultRedeem", "coreSupply", "coreWithdraw",
            "coreWithdrawShares", "supplyCollateral", "withdrawCollateral", "borrow", "borrowShares", "repay",
            "repayShares", "setSettlementLtv", "vaultSettle", "fallbackExit", "coreSettle", "liquidate", "bookPlace",
            "bookFill", "bookCancel", "coreSettleQuoted", "coreSettleNext", "vaultSettleRoot", "warp", "warpLong"
        ];
    }

    function actorCount() external view returns (uint256) {
        return actors.length;
    }

    function actorAt(uint256 i) external view returns (address) {
        return actors[i];
    }

    function nameCount() external view returns (uint256) {
        return names.length;
    }

    function nameAt(uint256 i) external view returns (bytes32) {
        return names[i];
    }

    function _actor(uint256 s) internal view returns (address) {
        return actors[s % actors.length];
    }

    function _hit(bytes32 n) internal {
        ok[n]++;
        ops++;
    }

    function _mk() internal view returns (MorphoMarket memory) {
        return CORE.market(ID);
    }

    function _pos(address a) internal view returns (Position memory) {
        return CORE.position(ID, a);
    }

    // ---- vault (ERC-4626) ----

    function vaultDeposit(uint256 s, uint256 amt) external tracked {
        address a = _actor(s);
        uint256 cap = Math.min(WETH.balanceOf(a), VAULT.maxDeposit(a));
        if (cap == 0) return;
        amt = bound(amt, 1, cap);
        vm.prank(a);
        try IERC4626(address(VAULT)).deposit(amt, a) {
            _hit("vaultDeposit");
        } catch {}
    }

    function vaultMint(uint256 s, uint256 shares) external tracked {
        address a = _actor(s);
        uint256 cap = Math.min(WETH.balanceOf(a), VAULT.maxDeposit(a));
        uint256 maxShares = IERC4626(address(VAULT)).previewDeposit(cap);
        if (maxShares == 0) return;
        shares = bound(shares, 1, maxShares);
        vm.prank(a);
        try IERC4626(address(VAULT)).mint(shares, a) {
            _hit("vaultMint");
        } catch {}
    }

    function vaultWithdraw(uint256 s, uint256 amt) external tracked {
        address a = _actor(s);
        uint256 cap = IERC4626(address(VAULT)).maxWithdraw(a);
        if (cap == 0) return;
        amt = bound(amt, 1, cap);
        vm.prank(a);
        try IERC4626(address(VAULT)).withdraw(amt, a, a) {
            _hit("vaultWithdraw");
        } catch {}
    }

    function vaultRedeem(uint256 s, uint256 shares) external tracked {
        address a = _actor(s);
        uint256 cap = IERC4626(address(VAULT)).maxRedeem(a);
        if (cap == 0) return;
        shares = bound(shares, 1, cap);
        vm.prank(a);
        try IERC4626(address(VAULT)).redeem(shares, a, a) {
            _hit("vaultRedeem");
        } catch {}
    }

    // ---- direct core lending ----

    function coreSupply(uint256 s, uint256 amt) external tracked {
        address a = _actor(s);
        uint256 cap = WETH.balanceOf(a);
        if (cap == 0) return;
        amt = bound(amt, 1, cap);
        vm.prank(a);
        try CORE.supply(params, amt, 0, a, "") {
            _hit("coreSupply");
        } catch {}
    }

    function coreWithdraw(uint256 s, uint256 amt) external tracked {
        address a = _actor(s);
        MorphoMarket memory mk = _mk();
        uint256 value = Math.mulDiv(
            _pos(a).supplyShares,
            uint256(mk.totalSupplyAssets) + VIRTUAL_ASSETS,
            uint256(mk.totalSupplyShares) + VIRTUAL_SHARES
        );
        uint256 liquid = uint256(mk.totalSupplyAssets) - uint256(mk.totalBorrowAssets);
        uint256 cap = Math.min(value, liquid);
        if (cap == 0) return;
        amt = bound(amt, 1, cap);
        vm.prank(a);
        try CORE.withdraw(params, amt, 0, a, a) {
            _hit("coreWithdraw");
        } catch {}
    }

    function coreWithdrawShares(uint256 s, uint256 shares) external tracked {
        address a = _actor(s);
        uint256 have = _pos(a).supplyShares;
        if (have == 0) return;
        shares = bound(shares, 1, have);
        vm.prank(a);
        try CORE.withdraw(params, 0, shares, a, a) {
            _hit("coreWithdrawShares");
        } catch {}
    }

    // ---- borrower ----

    function supplyCollateral(uint256 s, uint256 amt) external tracked {
        address a = _actor(s);
        uint256 cap = WSTETH.balanceOf(a);
        if (cap == 0) return;
        amt = bound(amt, 1, cap);
        vm.prank(a);
        try CORE.supplyCollateral(params, amt, a, "") {
            _hit("supplyCollateral");
        } catch {}
    }

    function withdrawCollateral(uint256 s, uint256 amt) external tracked {
        address a = _actor(s);
        uint256 have = _pos(a).collateral;
        if (have == 0) return;
        amt = bound(amt, 1, have);
        vm.prank(a);
        try CORE.withdrawCollateral(params, amt, a, a) {
            _hit("withdrawCollateral");
        } catch {}
    }

    function borrow(uint256 s, uint256 amt) external tracked {
        address a = _actor(s);
        MorphoMarket memory mk = _mk();
        Position memory p = _pos(a);
        uint256 maxB = Math.mulDiv(p.collateral, ORACLE.price(), 1e36) * LLTV / WAD;
        uint256 debt = Math.mulDiv(
            p.borrowShares,
            uint256(mk.totalBorrowAssets) + VIRTUAL_ASSETS,
            uint256(mk.totalBorrowShares) + VIRTUAL_SHARES,
            Math.Rounding.Ceil
        );
        uint256 room = maxB > debt ? maxB - debt : 0;
        uint256 liquid = uint256(mk.totalSupplyAssets) - uint256(mk.totalBorrowAssets);
        uint256 cap = Math.min(room, liquid);
        if (cap == 0) return;
        // Even amounts take the whole room: settlement needs positions near the edge.
        amt = amt % 2 == 0 ? cap : bound(amt, 1, cap);
        vm.prank(a);
        try CORE.borrow(params, amt, 0, a, a) {
            _hit("borrow");
        } catch {}
    }

    function borrowShares(uint256 s, uint256 shares) external tracked {
        address a = _actor(s);
        shares = bound(shares, 1, 1e30);
        vm.prank(a);
        try CORE.borrow(params, 0, shares, a, a) {
            _hit("borrowShares");
        } catch {}
    }

    function repay(uint256 s, uint256 amt) external tracked {
        address a = _actor(s);
        MorphoMarket memory mk = _mk();
        uint256 debt = Math.mulDiv(
            _pos(a).borrowShares,
            uint256(mk.totalBorrowAssets) + VIRTUAL_ASSETS,
            uint256(mk.totalBorrowShares) + VIRTUAL_SHARES
        );
        uint256 cap = Math.min(debt, WETH.balanceOf(a));
        if (cap == 0) return;
        amt = bound(amt, 1, cap);
        vm.prank(a);
        try CORE.repay(params, amt, 0, a, "") {
            _hit("repay");
        } catch {}
    }

    function repayShares(uint256 s, uint256 shares) external tracked {
        address a = _actor(s);
        uint256 have = _pos(a).borrowShares;
        if (have == 0) return;
        shares = shares % 3 == 0 ? have : bound(shares, 1, have);
        vm.prank(a);
        try CORE.repay(params, 0, shares, a, "") {
            _hit("repayShares");
        } catch {}
    }

    function setSettlementLtv(uint256 s, uint256 ltv) external tracked {
        address a = _actor(s);
        ltv = ltv % 4 == 0 ? 0 : bound(ltv, 1, WAD - 1);
        vm.prank(a);
        try CONTROLLER.setSettlementLtv(ltv) {
            _hit("setSettlementLtv");
        } catch {}
    }

    // ---- settlement ----

    function vaultSettle(uint256 s, uint256 b, uint256 shares) external tracked {
        address a = _actor(s);
        uint256 have = IERC20(address(VAULT)).balanceOf(a);
        if (have == 0) return;
        shares = bound(shares, 1, have);
        address[] memory borrowers = new address[](1);
        borrowers[0] = _actor(b);
        vm.prank(a);
        try VAULT.settle(shares, borrowers, a, a) {
            _hit("vaultSettle");
        } catch {}
    }

    function fallbackExit(uint256 s, uint256 shares, uint256 iters) external tracked {
        address a = _actor(s);
        uint256 have = IERC20(address(VAULT)).balanceOf(a);
        if (have == 0) return;
        shares = bound(shares, 1, have);
        iters = bound(iters, 0, 8);
        vm.prank(a);
        try VAULT.fallbackExit(shares, a, a, iters) {
            _hit("fallbackExit");
        } catch {}
    }

    function coreSettle(uint256 s, uint256 b, uint256 frac) external tracked {
        address a = _actor(s);
        address borrower = _actor(b);
        uint256 bs = _pos(borrower).borrowShares;
        if (bs == 0) return;
        uint256 cut = frac % 3 == 0 ? bs : bound(frac, 1, bs);
        vm.prank(a);
        try CORE.settle(params, cut, a, borrower, a) {
            _hit("coreSettle");
        } catch {}
    }

    function liquidate(uint256 s, uint256 b, uint256 seize) external tracked {
        address a = _actor(s);
        address borrower = _actor(b);
        uint256 coll = _pos(borrower).collateral;
        if (coll == 0 || a == borrower) return;
        // a third of the calls seize everything: that is where the core writes off bad debt
        seize = seize % 3 == 0 ? coll : bound(seize, 1, coll);
        // Accrue first so the pre/post difference is the liquidation alone, not pending interest on the
        // liquidator's own lending position.
        CORE.accrueInterest(params);
        int256 pre = valueOf(a);
        uint256 tsaPre = _mk().totalSupplyAssets;
        vm.prank(a);
        try CORE.liquidate(params, borrower, seize, 0, "") returns (uint256 seized, uint256) {
            // totalSupplyAssets only drops in a liquidation when the core socializes bad debt
            if (_mk().totalSupplyAssets < tsaPre) {
                badDebtEvents++;
                badDebtAssets += tsaPre - _mk().totalSupplyAssets;
            }
            int256 gain = valueOf(a) - pre;
            uint256 seizedValue = Math.mulDiv(seized, ORACLE.price(), 1e36);
            uint256 allowed = seizedValue - Math.mulDiv(seizedValue, WAD, _lif()) + 10;
            if (gain > 0) {
                if (uint256(gain) > allowed) {
                    uint256 excess = uint256(gain) - allowed;
                    if (excess > liqExcessMax) liqExcessMax = excess;
                }
                liqBonus[a] += Math.min(uint256(gain), allowed);
            }
            _hit("liquidate");
        } catch {}
    }

    function _lif() internal view returns (uint256) {
        uint256 lif = WAD * WAD / (WAD - 0.3e18 * (WAD - LLTV) / WAD);
        return lif < 1.15e18 ? lif : 1.15e18;
    }

    /// @dev Mark-to-market at the oracle: tokens + vault shares at `previewRedeem` + core supply (floor) +
    ///      collateral (floor) - debt (ceil, the core's own health rounding).
    function valueOf(address a) public view returns (int256) {
        uint256 price = ORACLE.price();
        MorphoMarket memory mk = _mk();
        Position memory p = _pos(a);
        uint256 posv = WETH.balanceOf(a) + Math.mulDiv(WSTETH.balanceOf(a), price, 1e36)
            + IERC4626(address(VAULT)).previewRedeem(IERC20(address(VAULT)).balanceOf(a))
            + Math.mulDiv(p.supplyShares, uint256(mk.totalSupplyAssets) + 1, uint256(mk.totalSupplyShares) + 1e6)
            + Math.mulDiv(p.collateral, price, 1e36);
        uint256 neg = Math.mulDiv(
            p.borrowShares, uint256(mk.totalBorrowAssets) + 1, uint256(mk.totalBorrowShares) + 1e6, Math.Rounding.Ceil
        );
        return int256(posv) - int256(neg);
    }

    // ---- Exit Book (zero priority fee) ----

    function bookPlace(uint256 s, uint256 assets, uint256 minFill, uint256 burnSeed) external tracked {
        address a = _actor(s);
        uint256 value = IERC4626(address(VAULT)).previewRedeem(IERC20(address(VAULT)).balanceOf(a));
        if (value == 0) return;
        assets = bound(assets, 1, value);
        minFill = bound(minFill, 0, assets);
        uint256 maxBurn = burnSeed % 2 == 0 ? 0 : IERC4626(address(VAULT)).previewWithdraw(assets);
        PriorityRamp memory ramp = PriorityRamp({startRate: 0, endRate: 0, rampStart: 0, rampEnd: 0});
        vm.prank(a);
        try BOOK.placeExitRequest(IERC4626(address(VAULT)), assets, a, minFill, maxBurn, ramp, block.timestamp + 1 days)
        returns (uint256 id) {
            requestIds.push(id);
            _hit("bookPlace");
        } catch {}
    }

    function bookFill(uint256 s, uint256 idSeed, uint256 fill) external tracked {
        if (requestIds.length == 0) return;
        address a = _actor(s);
        uint256 id = requestIds[idSeed % requestIds.length];
        uint256 remaining = BOOK.getExitRequest(id).assetsRemaining;
        if (remaining == 0) return;
        fill = fill % 2 == 0 ? remaining : bound(fill, 1, remaining);
        vm.prank(a);
        try BOOK.fillExitRequest(id, fill, a) {
            _hit("bookFill");
        } catch {}
    }

    function bookCancel(uint256 idSeed) external tracked {
        if (requestIds.length == 0) return;
        uint256 id = requestIds[idSeed % requestIds.length];
        address owner = BOOK.getExitRequest(id).owner;
        vm.prank(owner);
        try BOOK.cancelExitRequest(id) {
            _hit("bookCancel");
        } catch {}
    }
    // ---- settlement driven by the controller's own quotes (edge probes: quote, quote + 1) ----

    function coreSettleQuoted(uint256 s, uint256 b, uint256 mode) external tracked {
        address a = _actor(s);
        address borrower = _actor(b);
        uint256 budget = _pos(a).supplyShares;
        if (budget == 0 || _pos(borrower).borrowShares == 0) return;
        SettlementQuote memory q = CONTROLLER.settlementFor(borrower, budget);
        uint256 cut = mode % 2 == 0 ? q.personal.borrowShares : q.queueRoot.borrowShares;
        if (cut == 0) cut = mode % 2 == 0 ? q.queueRoot.borrowShares : q.personal.borrowShares;
        if (cut == 0) return;
        if (mode % 5 == 0) cut += 1;
        vm.prank(a);
        try CORE.settle(params, cut, a, borrower, a) {
            _hit("coreSettleQuoted");
        } catch {}
    }

    function coreSettleNext(uint256 s, uint256 mode) external tracked {
        address a = _actor(s);
        uint256 budget = _pos(a).supplyShares;
        if (budget == 0) return;
        if (mode % 2 == 1) budget = bound(mode, 1, budget);
        (address borrower, SettlementSlice memory slice) = CONTROLLER.nextSettlementBorrower(budget);
        if (borrower == address(0) || slice.borrowShares == 0) return;
        vm.prank(a);
        try CORE.settle(params, slice.borrowShares, a, borrower, a) {
            _hit("coreSettleNext");
        } catch {}
    }

    function vaultSettleRoot(uint256 s, uint256 shares) external tracked {
        address a = _actor(s);
        uint256 have = IERC20(address(VAULT)).balanceOf(a);
        if (have == 0) return;
        shares = bound(shares, 1, have);
        address[] memory borrowers = new address[](actors.length);
        for (uint256 i; i < actors.length; i++) {
            borrowers[i] = actors[(s % actors.length + i) % actors.length];
        }
        vm.prank(a);
        try VAULT.settle(shares, borrowers, a, a) {
            _hit("vaultSettleRoot");
        } catch {}
    }

    /// @dev Only the timed campaign (P3) targets this.
    function warp(uint256 dt) external tracked {
        dt = bound(dt, 1 minutes, 2 days);
        vm.warp(block.timestamp + dt);
        _hit("warp");
    }

    /// @dev Only Z2 targets this: long gaps so real-rate interest pushes positions past LLTV and into bad debt.
    function warpLong(uint256 dt) external tracked {
        dt = bound(dt, 1 days, 90 days);
        vm.warp(block.timestamp + dt);
        _hit("warpLong");
    }
}
