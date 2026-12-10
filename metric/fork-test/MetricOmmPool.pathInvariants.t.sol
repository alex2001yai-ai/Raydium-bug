// SPDX-License-Identifier: MIT
pragma solidity ^0.8.35;
// forge-lint: disable-start(unsafe-typecast)

import {MetricOmmPoolBaseTest, Q64} from "./MetricOmmPool.base.t.sol";
import {PoolStateLibrary} from "../contracts/libraries/PoolStateLibrary.sol";
import {PoolStateTestLib} from "./PoolStateTestLib.sol";
import {BinState} from "../contracts/types/PoolStorage.sol";
import {LiquidityDelta} from "../contracts/types/PoolOperation.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";

interface IPoolFactoryOps {
  function setBinAdditionalFees(int16 bin, uint16 addFeeBuyE6, uint16 addFeeSellE6) external;
}

/// @notice Path-independent invariants of the core pool with the oracle price held FIXED (no oracle shock,
///   which is a documented known issue). A random prefix of ops (swaps by 3 traders, add/remove by 2 LPs,
///   donations) builds an arbitrary pool state; the properties are then checked from that state:
///     S1/S2  solvency + books after EVERY op, and after everyone fully exits (F3: no frozen funds)
///     R1     round trip   : swap(x) then swap back all proceeds never returns more than x   (+dust)
///     R2     split        : swap(a) then swap(b) never yields more than swap(a+b)             (+dust)
///     R3     in/out       : exactOut(y) never costs less than the exactIn that produced y     (+dust)
///     R4     out/in       : exactIn(cost of exactOut(y)) never yields more than y             (+dust)
///   Value-at-reference per actor is deliberately NOT asserted: bins sitting at a positive offset from the
///   reference hold token1 valued above it, and inventory skew moves value between traders by design.
contract MetricOmmPoolPathInvariants is MetricOmmPoolBaseTest {
  int16 internal constant LO = -3;
  int16 internal constant HI = 3;
  uint80 internal constant SALTS = 2;

  uint256 internal refQ64;
  uint256 internal dustWei;

  function setUp() public override {
    super.setUp();
    (BinState[] memory nn, BinState[] memory neg) = _defaultBinStateArrays();
    pool = _deployPoolAndRegister(
      PoolDeployParams({
        priceProvider: address(oracle),
        extensions: _emptyExtensions(),
        extensionOrders: _emptyExtensionOrders(),
        immutablePriceProvider: true,
        protocolSpreadFeeE6: PROTOCOL_FEE,
        adminSpreadFeeE6: ADMIN_FEE,
        curBinDistFromProvidedPriceE6: 0,
        nonNegativeBinStates: nn,
        negativeBinStates: neg,
        protocolNotionalFeeE8: 0,
        adminNotionalFeeE8: 0,
        immutablePriceProviderForRegistry: address(oracle),
        lowestBin: LO,
        highestBin: HI
      })
    );
    _approveUsersForPool(address(pool));
  }

  // ---------------------------------------------------------------- helpers

  function _amt(uint256 r, uint256 maxExp) internal pure returns (uint256) {
    uint256 exp = r % (maxExp + 1);
    uint256 mant = ((r >> 8) % 9999) + 1;
    return mant * (10 ** exp);
  }

  function _binRange(uint256 r) internal pure returns (int16 lo, int16 hi) {
    lo = int16(int256(r % 7) - 3);
    uint256 span = (r >> 3) % 4;
    int256 h = int256(lo) + int256(span);
    if (h > 3) h = 3;
    hi = int16(h);
  }

  function _sumBins() internal view returns (uint256 s0, uint256 s1) {
    for (int16 b = LO; b <= HI; b++) {
      (uint104 b0, uint104 b1,,,) = PoolStateTestLib.binState(address(pool), b);
      s0 += b0;
      s1 += b1;
    }
  }

  function _checkSolvencyAndBooks(string memory where) internal view {
    (uint128 t0, uint128 t1) = PoolStateLibrary._slot1(address(pool));
    (uint256 s0, uint256 s1) = _sumBins();
    require(uint256(t0) == s0 && uint256(t1) == s1, string.concat("S2 books drift @", where));
    (uint128 n0, uint128 n1) = PoolStateLibrary._slot2(address(pool));
    (uint256 pa0, uint256 pa1, uint256 pp0, uint256 pp1) = PoolStateLibrary._pendingFeesScaled(address(pool));
    require(token0.balanceOf(address(pool)) >= uint256(t0) + n0 + pa0 + pp0, string.concat("S1 insolvent t0 @", where));
    require(token1.balanceOf(address(pool)) >= uint256(t1) + n1 + pa1 + pp1, string.concat("S1 insolvent t1 @", where));
  }

  function _swapRet(uint256 idx, bool zfo, int128 spec) internal returns (bool ok, int256 d0, int256 d1) {
    vm.prank(users[idx]);
    try callers[idx].swap(address(pool), users[idx], zfo, spec, zfo ? 0 : type(uint128).max) returns (
      int256 a0, int256 a1
    ) {
      return (true, a0, a1);
    } catch {
      return (false, 0, 0);
    }
  }

  /// @return inAmt tokens the trader paid (>0), outAmt tokens the trader received (>0)
  function _inOut(bool zfo, int256 d0, int256 d1) internal pure returns (uint256 inAmt, uint256 outAmt) {
    inAmt = uint256(zfo ? d0 : d1);
    outAmt = uint256(zfo ? -d1 : -d0);
  }

  function _doSwap(uint256 idx, uint256 r) internal {
    bool zfo = (r & 1) == 1;
    bool exactOut = (r & 2) == 2;
    uint256 a = _amt(r >> 2, 23);
    if (a > uint256(uint128(type(int128).max))) return;
    _swapRet(idx, zfo, exactOut ? -int128(int256(a)) : int128(int256(a)));
  }

  function _doAdd(uint256 idx, uint256 r) internal {
    (int16 lo, int16 hi) = _binRange(r >> 4);
    uint256 shares = _amt(r >> 12, 21);
    if (shares < MINIMAL_OPERATIONAL_LIQUIDITY) shares = MINIMAL_OPERATIONAL_LIQUIDITY;
    if (shares > 1e23) shares = 1e23;
    uint80 salt = uint80((r >> 3) % SALTS);
    LiquidityDelta memory d = _rangeDeltas(lo, hi, shares);
    vm.prank(users[idx]);
    try callers[idx].addLiquidity(address(pool), salt, d) {} catch {}
  }

  function _doRemove(uint256 idx, uint256 r, bool all) internal returns (bool ok) {
    (int16 lo, int16 hi) = _binRange(r >> 4);
    if (all) {
      lo = LO;
      hi = HI;
    }
    uint80 salt = uint80((r >> 3) % SALTS);
    uint256 n = uint256(int256(hi) - int256(lo) + 1);
    int256[] memory bins = new int256[](n);
    uint256[] memory shs = new uint256[](n);
    uint256 frac = (r >> 12) % 16 + 1;
    for (uint256 i = 0; i < n; i++) {
      int16 b = int16(int256(lo) + int256(i));
      bins[i] = b;
      uint256 have = PoolStateTestLib.positionBinShares(address(pool), address(callers[idx]), salt, b);
      uint256 take = all ? have : (have * frac) / 16;
      if (!all && take < MINIMAL_OPERATIONAL_LIQUIDITY) take = 0;
      if (!all && have - take != 0 && have - take < MINIMAL_OPERATIONAL_LIQUIDITY) take = have;
      shs[i] = take;
    }
    LiquidityDelta memory d = LiquidityDelta({binIdxs: bins, shares: shs});
    vm.prank(users[idx]);
    try callers[idx].removeLiquidity(address(pool), salt, d) {
      return true;
    } catch {
      return false;
    }
  }

  function _doDonate(uint256 idx, uint256 r) internal {
    uint256 a = _amt(r >> 2, 20);
    bool t0 = r & 1 == 1;
    uint256 bal = (t0 ? token0 : token1).balanceOf(address(callers[idx]));
    if (a > bal) a = bal;
    vm.prank(address(callers[idx]));
    if (t0) token0.transfer(address(pool), a);
    else token1.transfer(address(pool), a);
  }

  struct BinSnap {
    uint256 b0;
    uint256 b1;
    uint256 t;
  }

  function _snapBins() internal view returns (BinSnap[] memory sn) {
    sn = new BinSnap[](7);
    for (int16 b = LO; b <= HI; b++) {
      (uint104 b0, uint104 b1,,,) = PoolStateTestLib.binState(address(pool), b);
      sn[uint256(int256(b) - int256(LO))] = BinSnap(b0, b1, PoolStateTestLib.binTotalShares(address(pool), b));
    }
  }

  /// R5: add/remove must never lower the per-share token amounts of the remaining holders of a bin.
  function _checkPerShareMonotone(BinSnap[] memory pre, BinSnap[] memory post) internal pure {
    for (uint256 i = 0; i < 7; i++) {
      if (pre[i].t == 0 || post[i].t == 0) continue;
      require(post[i].b0 * pre[i].t >= pre[i].b0 * post[i].t, "R5 per-share token0 decreased");
      require(post[i].b1 * pre[i].t >= pre[i].b1 * post[i].t, "R5 per-share token1 decreased");
    }
  }

  function _step(uint256 seed) internal {
    uint256 kind = seed % 12;
    uint256 r = seed >> 8;
    BinSnap[] memory pre;
    bool lpOp = (kind == 5 || kind == 6 || kind == 8 || kind == 9);
    if (lpOp) pre = _snapBins();
    _stepInner(kind, r);
    if (lpOp) _checkPerShareMonotone(pre, _snapBins());
    _checkSolvencyAndBooks("step");
  }

  function _stepInner(uint256 kind, uint256 r) internal {
    if (kind <= 3) _doSwap(2, r);
    else if (kind == 4) _doSwap(3, r);
    else if (kind == 5) _doAdd(4, r);
    else if (kind == 6) _doRemove(4, r, false);
    else if (kind == 7) _doSwap(2, r);
    else if (kind == 8) _doAdd(1, r);
    else if (kind == 9) _doRemove(1, r, false);
    else if (kind == 10) _doDonate(3, r);
    else _doSwap(3, r);
  }

  function _setMarket(uint256 priceSel, uint256 spreadSel, uint256 feeSel, uint256 addFeeSel) internal {
    uint256 p = Q64 / 4 + ((priceSel % 1000) * (Q64 * 4 - Q64 / 4)) / 1000; // [0.25, 4]
    uint256 hs = (spreadSel % 501) * 1e14; // half spread 0..5%
    uint256 bid = (p * (1e18 - hs)) / 1e18;
    uint256 ask = (p * (1e18 + hs)) / 1e18;
    if (bid == 0) bid = 1;
    oracle.setBidAndAskPrice(uint128(bid), uint128(ask));
    refQ64 = Math.sqrt(bid * ask);
    dustWei = 64 * (4 + refQ64 / Q64 + Q64 / refQ64);

    pool.setPoolFees(uint24(feeSel % 300_001), uint24((feeSel >> 24) % 1_000_001));
    uint16 afBuy = uint16(addFeeSel % 20_001);
    uint16 afSell = uint16((addFeeSel >> 16) % 20_001);
    for (int16 b = LO; b <= HI; b++) {
      IPoolFactoryOps(address(pool)).setBinAdditionalFees(b, afBuy, afSell);
    }
  }

  /// builds an arbitrary (but price-consistent) pool state: seeded by one LP, then random ops
  function _buildState(uint256[] calldata seeds, uint256 victimDepositSel) internal {
    uint256 vs = _amt(victimDepositSel, 21);
    if (vs < MINIMAL_OPERATIONAL_LIQUIDITY) vs = MINIMAL_OPERATIONAL_LIQUIDITY * 10;
    if (vs > 1e23) vs = 1e23;
    LiquidityDelta memory d = _rangeDeltas(LO, HI, vs);
    vm.prank(users[1]);
    callers[1].addLiquidity(address(pool), 0, d);
    uint256 n = seeds.length > 30 ? 30 : seeds.length;
    for (uint256 i = 0; i < n; i++) {
      _step(seeds[i]);
    }
  }

  // ---------------------------------------------------------------- properties

  function testFuzz_solvencyBooksAndFullExit(
    uint256[] calldata seeds,
    uint256 priceSel,
    uint256 spreadSel,
    uint256 feeSel,
    uint256 addFeeSel,
    uint256 victimDepositSel
  ) public {
    _setMarket(priceSel, spreadSel, feeSel, addFeeSel);
    _buildState(seeds, victimDepositSel);
    for (uint256 k = 0; k < 2; k++) {
      uint256 idx = k == 0 ? 1 : 4;
      for (uint256 s = 0; s < SALTS; s++) {
        require(_doRemove(idx, s << 3, true), "F3 full withdrawal reverted");
      }
    }
    _checkSolvencyAndBooks("exit");
  }

  /// R1: a swap followed by swapping back all proceeds can never return more than was paid.
  function testFuzz_R1_roundTrip(
    uint256[] calldata seeds,
    uint256 priceSel,
    uint256 spreadSel,
    uint256 feeSel,
    uint256 addFeeSel,
    uint256 victimDepositSel,
    uint256 amtSel,
    bool zfo
  ) public {
    _setMarket(priceSel, spreadSel, feeSel, addFeeSel);
    _buildState(seeds, victimDepositSel);
    uint256 x = _amt(amtSel, 23);
    if (x > uint256(uint128(type(int128).max))) return;
    (bool ok, int256 d0, int256 d1) = _swapRet(0, zfo, int128(int256(x)));
    if (!ok) return;
    (uint256 paid, uint256 got) = _inOut(zfo, d0, d1);
    if (got == 0 || got > uint256(uint128(type(int128).max))) return;
    (bool ok2, int256 e0, int256 e1) = _swapRet(0, !zfo, int128(int256(got)));
    if (!ok2) return;
    (, uint256 back) = _inOut(!zfo, e0, e1);
    require(back <= paid + dustWei + paid / 1e15, "R1 round trip returned more than paid");
  }

  /// R6: adding liquidity and immediately removing the same shares never returns more than was paid in.
  function testFuzz_R6_addRemoveRoundTrip(
    uint256[] calldata seeds,
    uint256 priceSel,
    uint256 spreadSel,
    uint256 feeSel,
    uint256 addFeeSel,
    uint256 victimDepositSel,
    uint256 rSel
  ) public {
    _setMarket(priceSel, spreadSel, feeSel, addFeeSel);
    _buildState(seeds, victimDepositSel);
    (int16 lo, int16 hi) = _binRange(rSel);
    uint256 shares = _amt(rSel >> 12, 21);
    if (shares < MINIMAL_OPERATIONAL_LIQUIDITY) shares = MINIMAL_OPERATIONAL_LIQUIDITY;
    if (shares > 1e23) shares = 1e23;
    LiquidityDelta memory d = _rangeDeltas(lo, hi, shares);
    vm.prank(users[0]);
    try callers[0].addLiquidity(address(pool), 7, d) returns (uint256 p0, uint256 p1) {
      vm.prank(users[0]);
      (uint256 g0, uint256 g1) = callers[0].removeLiquidity(address(pool), 7, d);
      require(g0 <= p0 && g1 <= p1, "R6 add/remove round trip returned more than paid");
    } catch {}
  }

  /// R2: splitting an exact-in swap in two never yields more output than doing it at once.
  function testFuzz_R2_split(
    uint256[] calldata seeds,
    uint256 priceSel,
    uint256 spreadSel,
    uint256 feeSel,
    uint256 addFeeSel,
    uint256 victimDepositSel,
    uint256 aSel,
    uint256 bSel,
    bool zfo
  ) public {
    _setMarket(priceSel, spreadSel, feeSel, addFeeSel);
    _buildState(seeds, victimDepositSel);
    uint256 a = _amt(aSel, 22);
    uint256 b = _amt(bSel, 22);
    if (a + b > uint256(uint128(type(int128).max))) return;
    uint256 snap = vm.snapshot();
    (bool okS, int256 s0, int256 s1) = _swapRet(0, zfo, int128(int256(a + b)));
    if (!okS) return;
    (uint256 inS, uint256 outS) = _inOut(zfo, s0, s1);
    vm.revertTo(snap);
    (bool ok1, int256 p0, int256 p1) = _swapRet(0, zfo, int128(int256(a)));
    if (!ok1) return;
    (bool ok2, int256 q0, int256 q1) = _swapRet(0, zfo, int128(int256(b)));
    if (!ok2) return;
    (uint256 in1, uint256 out1) = _inOut(zfo, p0, p1);
    (uint256 in2, uint256 out2) = _inOut(zfo, q0, q1);
    // only compare when the same input was consumed
    if (in1 + in2 != inS) return;
    if (out1 + out2 > outS + dustWei + outS / 2e8) {
      emit log_named_uint("zfo", zfo ? 1 : 0);
      emit log_named_uint("a", a);
      emit log_named_uint("b", b);
      emit log_named_uint("single in", inS);
      emit log_named_uint("single out", outS);
      emit log_named_uint("split in1", in1);
      emit log_named_uint("split out1", out1);
      emit log_named_uint("split in2", in2);
      emit log_named_uint("split out2", out2);
      emit log_named_uint("excess", out1 + out2 - outS);
      emit log_named_uint("excess ppb of out (1e9 = 100%)", (out1 + out2 - outS) * 1e9 / outS);
      emit log_named_uint("dust", dustWei);
      emit log_named_uint("ref*1e6/Q64", refQ64 * 1e6 / Q64);
    }
    // documented residual: a single large swap is priced ~1.4e-9 (relative) in the LP's favour vs. the path integral;
    // it saturates with the number of pieces (see MetricOmmPoolSplitScaling), so 5e-9 is the tolerance here.
    require(out1 + out2 <= outS + dustWei + outS / 2e8, "R2 split yielded more than the single swap");
  }

  /// R3: obtaining y by exact-out never costs less than the exact-in that produced y.
  function testFuzz_R3_exactOutNotCheaperThanExactIn(
    uint256[] calldata seeds,
    uint256 priceSel,
    uint256 spreadSel,
    uint256 feeSel,
    uint256 addFeeSel,
    uint256 victimDepositSel,
    uint256 xSel,
    bool zfo
  ) public {
    _setMarket(priceSel, spreadSel, feeSel, addFeeSel);
    _buildState(seeds, victimDepositSel);
    uint256 x = _amt(xSel, 23);
    if (x > uint256(uint128(type(int128).max))) return;
    uint256 snap = vm.snapshot();
    (bool ok, int256 d0, int256 d1) = _swapRet(0, zfo, int128(int256(x)));
    if (!ok) return;
    (uint256 paid, uint256 y) = _inOut(zfo, d0, d1);
    if (y == 0 || y > uint256(uint128(type(int128).max))) return;
    vm.revertTo(snap);
    (bool ok2, int256 e0, int256 e1) = _swapRet(0, zfo, -int128(int256(y)));
    if (!ok2) return;
    (uint256 cost, uint256 got) = _inOut(zfo, e0, e1);
    if (got != y) return; // partial exact-out fill (liquidity), not comparable
    if (cost + dustWei < paid) {
      emit log_named_uint("zfo", zfo ? 1 : 0);
      emit log_named_uint("x (exactIn amount)", x);
      emit log_named_uint("exactIn paid", paid);
      emit log_named_uint("y (exactIn out)", y);
      emit log_named_uint("exactOut cost", cost);
      emit log_named_uint("shortfall", paid - cost);
      emit log_named_uint("dust", dustWei);
      emit log_named_uint("ref*1e6/Q64", refQ64 * 1e6 / Q64);
    }
    require(cost + dustWei + paid / 1e15 >= paid, "R3 exact-out got y cheaper than exact-in");
  }

  /// R4: paying what an exact-out cost for y never yields more than y via exact-in.
  function testFuzz_R4_exactInNotBetterThanExactOut(
    uint256[] calldata seeds,
    uint256 priceSel,
    uint256 spreadSel,
    uint256 feeSel,
    uint256 addFeeSel,
    uint256 victimDepositSel,
    uint256 ySel,
    bool zfo
  ) public {
    _setMarket(priceSel, spreadSel, feeSel, addFeeSel);
    _buildState(seeds, victimDepositSel);
    uint256 y = _amt(ySel, 23);
    if (y > uint256(uint128(type(int128).max))) return;
    uint256 snap = vm.snapshot();
    (bool ok, int256 d0, int256 d1) = _swapRet(0, zfo, -int128(int256(y)));
    if (!ok) return;
    (uint256 cost, uint256 got) = _inOut(zfo, d0, d1);
    if (got != y || cost == 0 || cost > uint256(uint128(type(int128).max))) return;
    vm.revertTo(snap);
    (bool ok2, int256 e0, int256 e1) = _swapRet(0, zfo, int128(int256(cost)));
    if (!ok2) return;
    (, uint256 y2) = _inOut(zfo, e0, e1);
    require(y2 <= y + dustWei + y / 1e15, "R4 exact-in with exact-out cost yielded more than y");
  }
}

/// Scaling probe for the R2 residual: does splitting accumulate a per-split gain?
contract MetricOmmPoolSplitScaling is MetricOmmPoolPathInvariants {
  function _runSplit(uint256 total, uint256 n, bool zfo) internal returns (uint256 out, uint256 inn) {
    uint256 piece = total / n;
    for (uint256 i = 0; i < n; i++) {
      (bool ok, int256 d0, int256 d1) = _swapRet(0, zfo, int128(int256(piece)));
      require(ok, "swap failed");
      (uint256 a, uint256 b) = _inOut(zfo, d0, d1);
      inn += a;
      out += b;
    }
  }

  function test_splitScaling() public {
    _setMarket(695, 1, 0, 0); // ref ~2.86, half-spread 1e-4, no platform/add fees
    LiquidityDelta memory d = _rangeDeltas(LO, HI, 1e23);
    vm.prank(users[1]);
    callers[1].addLiquidity(address(pool), 0, d);
    uint256 total = 5e20 * 64; // 3.2e22 token0, fits in the bids
    uint256[7] memory ns = [uint256(1), 2, 4, 8, 16, 32, 64];
    uint256 snap = vm.snapshot();
    (uint256 baseOut, uint256 baseIn) = _runSplit(total, 1, true);
    for (uint256 k = 0; k < ns.length; k++) {
      vm.revertTo(snap);
      (uint256 o, uint256 i) = _runSplit(total, ns[k], true);
      emit log_named_uint("n pieces", ns[k]);
      emit log_named_uint("  in  (==total?)", i);
      if (o >= baseOut) emit log_named_uint("  out - out(n=1)  [gain wei]", o - baseOut);
      else emit log_named_uint("  out(n=1) - out  [loss wei]", baseOut - o);
    }
    baseIn;
  }
}
