// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity 0.8.36;

import {CommonBase} from "forge-std/Base.sol";
import {StdCheats} from "forge-std/StdCheats.sol";
import {StdUtils} from "forge-std/StdUtils.sol";

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";
import {ILidoLend} from "@lido-lend/src/interfaces/ILidoLend.sol";
import {Id, MarketParams, Position, Market as MorphoMarket} from "@lido-lend/src/interfaces/IMorpho.sol";
import {IOracle} from "@lido-lend/src/interfaces/IOracle.sol";

import {ILidoLendERC4626} from "../../../src/interfaces/ILidoLendERC4626.sol";
import {LidoWstEthModel} from "./LidoWstEthModel.sol";

/// @notice Copy of `MarketHandler` for the real-oracle run. What changed and why:
///   1. The price is the real `WstEthRateOracle`, reading `LidoWstEthModel`. The mock's `crashPrice` (a 30-75%
///      step via `setPrice`) is gone. In its place are the only rate moves mainnet allows: `lidoReport` (one
///      AccountingOracle report per 24 h frame, gain capped at 10% APR pro rata as the sanity checker does, loss
///      up to 5% per report) and `stake` (a Lido submit, which raises the rate by rounding dust).
///   2. LLTV comes from the market (0.98 on mainnet, not the 0.8 the stock handler hard-codes).
///   3. Health math copies the core exactly (`toAssetsUp` with virtual shares, `mulDivDown`/`wMulDown`). At
///      LLTV 0.98 and a slow-moving rate, positions sit right on the edge, where the stock handler's floor
///      approximation and the core disagree. A revert there would be a handler artifact.
///   4. `liquidate` skips a call whose core-computed `repaidShares` exceeds the victim's shares (a dust case the
///      core rejects by underflow: the incentive at LLTV 0.98 is 1.006, so there is almost no rounding slack).
///      Skips are counted, never silent.
///   5. `supply` respects the vault's `maxDeposit` (mainnet supply cap is 5,000 WETH).
contract RealOracleMarketHandler is CommonBase, StdCheats, StdUtils {
    ILidoLend internal immutable CORE;
    ILidoLendERC4626 internal immutable VAULT;
    IERC20 internal immutable LOAN;
    LidoWstEthModel internal immutable WSTETH;
    MarketParams internal params;
    Id internal immutable ID;
    address internal immutable ORACLE;
    uint256 internal immutable LLTV;
    uint256 internal constant FLOOR = 10 ether; // minActivationAmount (mainnet market value)
    uint256 internal constant VIRTUAL_SHARES = 1e6;
    uint256 internal constant VIRTUAL_ASSETS = 1;
    uint256 internal constant WAD = 1e18;
    uint256 internal constant LIQUIDATION_CURSOR = 0.3e18;
    uint256 internal constant MAX_LIF = 1.15e18;

    address[] internal actors;
    uint256 public lastReport;

    // Coverage counters (read by `afterInvariant`).
    uint256 public supplies;
    uint256 public borrows;
    uint256 public repays;
    uint256 public gainReports;
    uint256 public lossReports;
    uint256 public stakes;
    uint256 public liquidations;
    uint256 public badDebtLiquidations;
    uint256 public liquidationsSkippedDust;
    uint256 public minPriceSeen = type(uint256).max;
    uint256 public maxPriceSeen;
    mapping(address => bool) public liquidated;

    constructor(
        ILidoLend core,
        ILidoLendERC4626 vault,
        IERC20 loan,
        LidoWstEthModel wsteth,
        MarketParams memory p,
        Id id,
        address oracle,
        address[] memory actors_
    ) {
        CORE = core;
        VAULT = vault;
        LOAN = loan;
        WSTETH = wsteth;
        params = p;
        ID = id;
        ORACLE = oracle;
        LLTV = p.lltv;
        actors = actors_;
        lastReport = block.timestamp;
        _notePrice();
    }

    // ---- helpers ----

    function _actor(uint256 seed) internal view returns (address) {
        return actors[seed % actors.length];
    }

    function _price() internal view returns (uint256) {
        return IOracle(ORACLE).price();
    }

    function _notePrice() internal {
        uint256 p = _price();
        if (p < minPriceSeen) minPriceSeen = p;
        if (p > maxPriceSeen) maxPriceSeen = p;
    }

    function _mintTo(IERC20 token, address to, uint256 add) internal {
        deal(address(token), to, token.balanceOf(to) + add);
    }

    /// @dev Core: `borrowShares.toAssetsUp(totalBorrowAssets, totalBorrowShares)`.
    function _debtUp(uint256 shares, MorphoMarket memory mk) internal pure returns (uint256) {
        return Math.mulDiv(
            shares, uint256(mk.totalBorrowAssets) + VIRTUAL_ASSETS, uint256(mk.totalBorrowShares) + VIRTUAL_SHARES,
            Math.Rounding.Ceil
        );
    }

    /// @dev Core: `collateral.mulDivDown(price, 1e36).wMulDown(lltv)`.
    function _maxBorrow(uint256 collateral, uint256 price) internal view returns (uint256) {
        return Math.mulDiv(collateral, price, 1e36) * LLTV / WAD;
    }

    function _lif() internal view returns (uint256) {
        uint256 lif = WAD * WAD / (WAD - LIQUIDATION_CURSOR * (WAD - LLTV) / WAD);
        return lif < MAX_LIF ? lif : MAX_LIF;
    }

    // ---- lender actions ----

    function supply(uint256 actorSeed, uint256 amount) external {
        address a = _actor(actorSeed);
        uint256 cap = VAULT.maxDeposit(a);
        if (cap < 1e18) return;
        amount = bound(amount, 1e18, cap < 1_000_000e18 ? cap : 1_000_000e18);
        _mintTo(LOAN, a, amount);
        vm.startPrank(a);
        LOAN.approve(address(VAULT), amount);
        VAULT.deposit(amount, a);
        vm.stopPrank();
        supplies++;
    }

    function withdraw(uint256 actorSeed, uint256 amount) external {
        address a = _actor(actorSeed);
        uint256 max = VAULT.maxWithdraw(a);
        if (max == 0) return;
        amount = bound(amount, 1, max);
        vm.prank(a);
        VAULT.withdraw(amount, a, a);
    }

    // ---- borrower actions ----

    function supplyCollateral(uint256 actorSeed, uint256 amount) external {
        address a = _actor(actorSeed);
        // Sized to the market: the 5,000 WETH supply cap bounds total debt, so collateral far above ~5,000 wstETH
        // only produces positions no rate move can reach. (The stock 1M bound left this run with no liquidations.)
        amount = bound(amount, 50e18, 6_000e18);
        _mintTo(IERC20(address(WSTETH)), a, amount);
        vm.startPrank(a);
        IERC20(address(WSTETH)).approve(address(CORE), amount);
        CORE.supplyCollateral(params, amount, a, "");
        vm.stopPrank();
    }

    function borrow(uint256 actorSeed, uint256 amount) external {
        address a = _actor(actorSeed);
        Position memory pos = CORE.position(ID, a);
        if (pos.collateral < FLOOR) return;
        MorphoMarket memory mk = CORE.market(ID);

        uint256 maxBorrow = _maxBorrow(pos.collateral, _price());
        uint256 debt = _debtUp(pos.borrowShares, mk);
        if (maxBorrow <= debt) return;
        uint256 healthRoom = (maxBorrow - debt) * 99 / 100;
        uint256 liquidity = mk.totalSupplyAssets - mk.totalBorrowAssets;
        uint256 room = healthRoom < liquidity ? healthRoom : liquidity;
        if (room < 1e18) return;

        // Half the time borrow the full room (99% of the LLTV gap), so positions sit where a single Lido report or
        // some accrued interest can tip them; the other half stays uniform.
        amount = amount % 2 == 0 ? room : bound(amount, 1e18, room);
        uint256 mintShares = Math.mulDiv(
            amount, uint256(mk.totalBorrowShares) + VIRTUAL_SHARES, uint256(mk.totalBorrowAssets) + VIRTUAL_ASSETS,
            Math.Rounding.Ceil
        );
        if (mintShares > type(uint128).max) return;
        vm.prank(a);
        CORE.borrow(params, amount, 0, a, a);
        borrows++;
    }

    function repay(uint256 actorSeed, uint256 amount) external {
        address a = _actor(actorSeed);
        Position memory pos = CORE.position(ID, a);
        if (pos.borrowShares == 0) return;
        MorphoMarket memory mk = CORE.market(ID);
        uint256 shares = bound(amount, 1, pos.borrowShares);
        uint256 owed = _debtUp(shares, mk);
        _mintTo(LOAN, a, owed);
        vm.startPrank(a);
        LOAN.approve(address(CORE), owed);
        CORE.repay(params, 0, shares, a, "");
        vm.stopPrank();
        repays++;
    }

    function withdrawCollateral(uint256 actorSeed, uint256 amount) external {
        address a = _actor(actorSeed);
        Position memory pos = CORE.position(ID, a);
        if (pos.collateral == 0) return;
        MorphoMarket memory mk = CORE.market(ID);
        uint256 debt = _debtUp(pos.borrowShares, mk);
        uint256 requiredColl = debt == 0 ? 0 : Math.mulDiv(Math.mulDiv(debt, WAD, LLTV), 1e36, _price()) + 1;
        uint256 floorKeep = pos.borrowShares == 0 ? 0 : FLOOR;
        uint256 minKeep = requiredColl > floorKeep ? requiredColl : floorKeep;
        if (pos.collateral <= minKeep) return;
        uint256 free = (uint256(pos.collateral) - minKeep) * 9 / 10;
        if (free == 0) return;
        amount = bound(amount, 1, free);
        vm.prank(a);
        CORE.withdrawCollateral(params, amount, a, a);
    }

    // ---- time and the real rate source ----

    function warp(uint256 dt) external {
        dt = bound(dt, 1 hours, 30 days);
        vm.warp(block.timestamp + dt);
        CORE.accrueInterest(params);
    }

    /// @notice One AccountingOracle report. At most one per 24 h frame. A gain is capped at 10% APR pro rata on the
    ///         time since the last report (the sanity checker's annual balance-increase limit). A loss is
    ///         1..500 bps of pooled ether, which is already a mass-slashing event.
    function lidoReport(uint256 magnitude, uint256 kind) external {
        if (block.timestamp < lastReport + 1 days) return;
        uint256 pooled = WSTETH.totalPooledEther();
        if (kind % 4 == 0) {
            uint256 bps = bound(magnitude, 1, 500);
            WSTETH.applyReport(-int256(pooled * bps / 10_000));
            lossReports++;
        } else {
            uint256 elapsed = block.timestamp - lastReport;
            uint256 maxGain = pooled * 1000 * elapsed / (10_000 * 365 days);
            WSTETH.applyReport(int256(bound(magnitude, 0, maxGain)));
            gainReports++;
        }
        lastReport = block.timestamp;
        _notePrice();
    }

    /// @notice A Lido stake. Floor-rounded share mint raises the rate by dust.
    function stake(uint256 eth) external {
        WSTETH.submit(bound(eth, 1, 100_000e18));
        stakes++;
        _notePrice();
    }

    // ---- liquidation ----

    /// @dev Core-exact `repaidShares` for a seize-by-assets liquidation.
    function _coreRepaidShares(uint256 seize, uint256 price, MorphoMarket memory mk) internal view returns (uint256) {
        uint256 quoted = Math.mulDiv(seize, price, 1e36, Math.Rounding.Ceil);
        uint256 lif = _lif();
        uint256 repaid = Math.mulDiv(quoted, WAD, lif, Math.Rounding.Ceil);
        return Math.mulDiv(
            repaid, uint256(mk.totalBorrowShares) + VIRTUAL_SHARES, uint256(mk.totalBorrowAssets) + VIRTUAL_ASSETS,
            Math.Rounding.Ceil
        );
    }

    /// @dev Scans the actors from `actorSeed` and liquidates the first unhealthy one (the stock handler tried a
    ///      single random actor, which wastes two thirds of the calls).
    function liquidate(uint256 actorSeed, uint256 seize) external {
        MorphoMarket memory mk = CORE.market(ID);
        uint256 price = _price();
        uint256 n = actors.length;
        uint256 start = actorSeed % n;
        for (uint256 k; k < n; ++k) {
            uint256 idx = (start + k) % n;
            Position memory pos = CORE.position(ID, actors[idx]);
            if (pos.borrowShares == 0 || pos.collateral == 0) continue;
            if (_debtUp(pos.borrowShares, mk) <= _maxBorrow(pos.collateral, price)) continue;
            _liquidate(idx, pos, mk, price, seize);
            return;
        }
    }

    function _liquidate(uint256 idx, Position memory pos, MorphoMarket memory mk, uint256 price, uint256 seize)
        internal
    {
        address victim = actors[idx];
        uint256 debt = _debtUp(pos.borrowShares, mk);
        uint256 collValue = Math.mulDiv(pos.collateral, price, 1e36);

        uint256 amount;
        bool underwater = debt > collValue;
        if (underwater) {
            amount = pos.collateral;
        } else {
            uint256 maxSeize = Math.mulDiv(debt, 1e36, price);
            if (maxSeize == 0) return;
            if (maxSeize > pos.collateral) maxSeize = pos.collateral;
            amount = bound(seize, 1, maxSeize);
        }
        if (_coreRepaidShares(amount, price, mk) > pos.borrowShares) {
            liquidationsSkippedDust++;
            return;
        }
        address keeper = actors[(idx + 1) % actors.length];
        _mintTo(LOAN, keeper, type(uint128).max);
        vm.startPrank(keeper);
        LOAN.approve(address(CORE), type(uint256).max);
        CORE.liquidate(params, victim, amount, 0, "");
        vm.stopPrank();
        liquidations++;
        if (underwater) badDebtLiquidations++;
        liquidated[victim] = true;
    }
}
