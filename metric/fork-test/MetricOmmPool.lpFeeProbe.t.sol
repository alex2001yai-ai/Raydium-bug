// SPDX-License-Identifier: MIT
pragma solidity ^0.8.35;

import {MetricOmmPoolBaseTest, Q64} from "./MetricOmmPool.base.t.sol";
import {PoolStateTestLib} from "./PoolStateTestLib.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";

/// Directed probe: does the platform fee reduce the LPs' value at the reference price?
contract MetricOmmPoolLpFeeProbe is MetricOmmPoolBaseTest {
  uint128 internal constant BID = uint128(uint256(Q64) * 9999 / 10000);
  uint128 internal constant ASK = uint128(uint256(Q64) * 10001 / 10000);

  function _binsValueAtRef() internal view returns (uint256 v, uint256 s0, uint256 s1) {
    for (int16 b = -1; b <= 0; b++) {
      (uint104 b0, uint104 b1,,,) = PoolStateTestLib.binState(address(pool), b);
      s0 += b0;
      s1 += b1;
    }
    uint256 ref = Math.sqrt(uint256(BID) * uint256(ASK));
    v = Math.mulDiv(s0, ref, Q64) + s1;
  }

  function _run(uint24 spreadFee, uint24 notional, bool zeroForOne, uint128 amountIn) internal returns (int256 dv, int256 d0, int256 d1) {
    oracle.setBidAndAskPrice(BID, ASK);
    pool.setPoolFees(spreadFee, notional);
    _addLiquidity(1, -1, 0, 10_000_000_000, 0);
    (uint256 v0,,) = _binsValueAtRef();
    (int256 a0, int256 a1) = _swap(0, users[0], zeroForOne, int128(uint128(amountIn)), zeroForOne ? 0 : type(uint128).max);
    (uint256 v1,,) = _binsValueAtRef();
    dv = int256(v1) - int256(v0);
    d0 = a0;
    d1 = a1;
  }

  function test_probe_sellToken0_LPValueVsFees() public {
    uint256 snap = vm.snapshot();
    (int256 dvA, int256 a0A, int256 a1A) = _run(0, 0, true, 3_000_000_000);
    vm.revertTo(snap);
    (int256 dvB, int256 a0B, int256 a1B) = _run(300_000, 0, true, 3_000_000_000);
    vm.revertTo(snap);
    (int256 dvC, int256 a0C, int256 a1C) = _run(0, 1_000_000, true, 3_000_000_000);
    emit log_named_int("A no platform fee: LP dValue@ref", dvA);
    emit log_named_int("A trader d0", a0A);
    emit log_named_int("A trader d1", a1A);
    emit log_named_int("B spreadFee 30%: LP dValue@ref", dvB);
    emit log_named_int("B trader d0", a0B);
    emit log_named_int("B trader d1", a1B);
    emit log_named_int("C notional 1%: LP dValue@ref", dvC);
    emit log_named_int("C trader d0", a0C);
    emit log_named_int("C trader d1", a1C);
  }

  function test_probe_buyToken0_LPValueVsFees() public {
    uint256 snap = vm.snapshot();
    (int256 dvA, int256 a0A, int256 a1A) = _run(0, 0, false, 3_000_000_000);
    vm.revertTo(snap);
    (int256 dvB, int256 a0B, int256 a1B) = _run(300_000, 0, false, 3_000_000_000);
    vm.revertTo(snap);
    (int256 dvC, int256 a0C, int256 a1C) = _run(0, 1_000_000, false, 3_000_000_000);
    emit log_named_int("A no platform fee: LP dValue@ref", dvA);
    emit log_named_int("A trader d0", a0A);
    emit log_named_int("A trader d1", a1A);
    emit log_named_int("B spreadFee 30%: LP dValue@ref", dvB);
    emit log_named_int("B trader d0", a0B);
    emit log_named_int("B trader d1", a1B);
    emit log_named_int("C notional 1%: LP dValue@ref", dvC);
    emit log_named_int("C trader d0", a0C);
    emit log_named_int("C trader d1", a1C);
  }
}
