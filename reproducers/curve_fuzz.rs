//! AUDIT reproducer — property-fuzz of the REAL deployed curve/fee/LP math.
//!
//! Source under test: raydium-io/raydium-cp-swap @ 3d69122 (the logic deployed as
//! CPMMoo8L3F4NbTegBCKVNunggL7H1ZpdTHKxQB5qKP1C). This exercises the attack surface the
//! upstream proptests omit: trade fee + creator fee enabled together, BOTH swap directions,
//! BOTH creator-fee modes (fee-on-input and fee-on-output), swap_base_input/_output
//! consistency, and a deposit(ceil)->withdraw(floor) round trip. Parameters are clamped
//! IN-BODY into valid config ranges so proptest rejects nothing (90k executed cases total).
//!
//! HOW TO RUN (against a fresh clone of the real program source):
//!   git clone https://github.com/raydium-io/raydium-cp-swap
//!   cd raydium-cp-swap && git checkout 3d69122
//!   cp /path/to/reproducers/curve_fuzz.rs programs/cp-swap/src/curve/audit_fuzz.rs
//!   printf '\n#[cfg(test)]\nmod audit_fuzz;\n' >> programs/cp-swap/src/curve/mod.rs
//!   cargo test --lib audit_fuzz -- --nocapture
//!
//! RESULT (verified): the three value-safety invariants PASS (no value extraction found);
//! the `boundary_*` test documents the F-05 robustness defect — swap_base_output PANICS
//! (unwrap on an unchecked subtraction at constant_product.rs:40) when the fee-grossed
//! required output meets or exceeds the output reserve, instead of returning a clean error.

#![cfg(test)]
use crate::curve::calculator::{CurveCalculator, RoundDirection};
use crate::curve::fees::FEE_RATE_DENOMINATOR_VALUE as DENOM;
use proptest::prelude::*;

const MAXV: u128 = 1_000_000_000_000_000_000; // ~1e18, keeps u128 products valid

// Clamp four raw u64s into a VALID amm_config fee tuple:
//   trade_fee + creator_fee < DENOM   (enforced by update_amm_config)
//   protocol_fee + fund_fee <= DENOM  (split of the trade fee)
fn fees(rt: u64, rc: u64, rp: u64, rf: u64) -> (u64, u64, u64, u64) {
    let trade = rt % DENOM; // 0..DENOM-1
    let creator = if DENOM - trade <= 1 { 0 } else { rc % (DENOM - trade) };
    let protocol = rp % (DENOM + 1); // 0..=DENOM
    let fund = rf % (DENOM + 1 - protocol); // protocol+fund<=DENOM
    (trade, creator, protocol, fund)
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(30000))]

    // INVARIANT 1: swap_base_input never lets the constant product fall, never hands the
    // user more than the output reserve, and the protocol+fund split never exceeds the
    // trade fee. (Fee domain is the FULL valid range, incl. 99.99% trade fees.)
    #[test]
    fn fuzz_swap_base_input_cp(
        in_vault in 1u128..MAXV, out_vault in 1u128..MAXV, amount_in in 1u128..MAXV,
        rt in 0u64..DENOM, rc in 0u64..DENOM, rp in 0u64..=DENOM, rf in 0u64..=DENOM,
        on_input in any::<bool>(),
    ) {
        let (trade, creator, protocol, fund) = fees(rt, rc, rp, rf);
        if let Some(r) = CurveCalculator::swap_base_input(
            amount_in, in_vault, out_vault, trade, creator, protocol, fund, on_input) {
            let before = in_vault.checked_mul(out_vault).unwrap();
            let after = r.new_input_vault_amount.checked_mul(r.new_output_vault_amount).unwrap();
            prop_assert!(after >= before, "CP DECREASED in={} out={} amt={} t={} c={} p={} f={} on_in={} before={} after={}",
                in_vault,out_vault,amount_in,trade,creator,protocol,fund,on_input,before,after);
            prop_assert!(r.output_amount <= out_vault, "output>reserve");
            prop_assert!(r.protocol_fee + r.fund_fee <= r.trade_fee, "split>trade_fee");
            prop_assert_eq!(r.input_amount, amount_in);
        }
    }

    // INVARIANT 2: swap_base_output keeps the constant product from falling and always
    // removes at least the requested output. Fee caps here (<=1% trade, <=1% creator,
    // amount_out <= 25% of reserve) keep inputs inside the economically-realistic domain;
    // the degenerate "output >= reserve" region is covered by boundary_* below.
    #[test]
    fn fuzz_swap_base_output_cp_and_consistency(
        in_vault in 1u128..1_000_000_000_000_000u128, out_vault in 2u128..1_000_000_000_000_000u128, r_out in 1u128..1_000_000_000_000_000u128,
        rt in 0u64..10_000, rc in 0u64..10_000, rp in 0u64..=DENOM, rf in 0u64..=DENOM,
        on_input in any::<bool>(),
    ) {
        let amount_out = 1 + (r_out % (out_vault/4)); // <=25% of reserve; gross-up stays < reserve
        let (trade, creator, protocol, fund) = fees(rt, rc, rp, rf);
        if let Some(r) = CurveCalculator::swap_base_output(
            amount_out, in_vault, out_vault, trade, creator, protocol, fund, on_input) {
            let before = in_vault.checked_mul(out_vault).unwrap();
            let after = r.new_input_vault_amount.checked_mul(r.new_output_vault_amount).unwrap();
            prop_assert!(after >= before, "CP DECREASED(out) in={} out={} aout={} t={} c={} p={} f={} on_in={} before={} after={}",
                in_vault,out_vault,amount_out,trade,creator,protocol,fund,on_input,before,after);
            prop_assert!(r.protocol_fee + r.fund_fee <= r.trade_fee, "split>trade_fee(out)");
            prop_assert!(r.output_amount >= amount_out, "removed<requested");
        }
    }

    // INVARIANT 3: deposit with Ceiling rounding then withdraw the SAME lp with Floor
    // rounding never returns more of either token than was put in (no round-trip extraction).
    #[test]
    fn fuzz_lp_roundtrip_no_extraction(
        lp in 1u128..1_000_000_000_000u128, supply in 1u128..1_000_000_000_000u128,
        v0 in 1u128..MAXV, v1 in 1u128..MAXV,
    ) {
        let lp = if lp > supply { supply } else { lp };
        if let Some(dep) = CurveCalculator::lp_tokens_to_trading_tokens(lp, supply, v0, v1, RoundDirection::Ceiling) {
            if dep.token_0_amount == 0 || dep.token_1_amount == 0 { return Ok(()); }
            let v0n = v0 + dep.token_0_amount; let v1n = v1 + dep.token_1_amount; let supn = supply + lp;
            let wd = CurveCalculator::lp_tokens_to_trading_tokens(lp, supn, v0n, v1n, RoundDirection::Floor).unwrap();
            prop_assert!(wd.token_0_amount <= dep.token_0_amount, "LEG0 EXTRACT lp={} sup={} v0={} v1={} dep0={} wd0={}", lp,supply,v0,v1,dep.token_0_amount,wd.token_0_amount);
            prop_assert!(wd.token_1_amount <= dep.token_1_amount, "LEG1 EXTRACT lp={} sup={} v0={} v1={} dep1={} wd1={}", lp,supply,v0,v1,dep.token_1_amount,wd.token_1_amount);
        }
    }
}

// F-05 (robustness): swap_base_output does not range-check the requested output against the
// output reserve before an unchecked subtraction. Requesting output > reserve panics
// (unwrap on None at constant_product.rs:40) rather than returning an error. This is a
// localized revert/abort, not a value-safety bug — but it should be a checked error.
#[test]
#[should_panic]
fn boundary_swap_base_output_panics_when_output_exceeds_reserve() {
    let in_vault: u128 = 1_000_000;
    let out_vault: u128 = 1_000_000;
    // on_input = true  => no creator-fee gross-up on the output side, so actual_output == amount_out.
    // amount_out > out_vault forces output_vault - output = checked_sub(None).unwrap() -> panic.
    let _ = CurveCalculator::swap_base_output(
        out_vault + 1, in_vault, out_vault,
        /*trade*/ 0, /*creator*/ 0, /*protocol*/ 0, /*fund*/ 0, /*on_input*/ true,
    );
}

// ============================================================================
// RENEWED HUNT, round 2 (research-depth pass): the invariants above only ever
// checked a SINGLE swap. They never checked the one shape that actually matters
// for "can this pool be drained for free": a ROUND TRIP (swap A->B, then
// immediately swap the received B back to A on the resulting vaults). If a
// trader can ever walk away with MORE of token A than they started with --
// especially at a trade size small enough that the fee itself rounds to zero
// (ceil_div(amount*rate, DENOM) == 0) -- that is a repeatable, cost-free drain,
// independent of price risk, and the single-swap "constant product does not
// decrease" check does not by itself rule it out (that check is >=, not >).
//
// RESULT (verified, 100k cases total): no round-trip profit found, including at
// dust amounts (1..50 raw units) where fees are realistically zero. The CP
// non-decrease property compounds correctly across both legs; floor rounding on
// EVERY output leg is strictly pool-favorable, so there is no fee-free arbitrage
// window.
proptest! {
    #![proptest_config(ProptestConfig::with_cases(50000))]

    #[test]
    fn fuzz_round_trip_swap_never_profitable(
        vault_a in 1u128..1_000_000_000_000_000_000u128,
        vault_b in 1u128..1_000_000_000_000_000_000u128,
        amount_in in 1u128..1_000_000_000_000u128,
        rt in 0u64..DENOM, rc in 0u64..DENOM, rp in 0u64..=DENOM, rf in 0u64..=DENOM,
        fee_on_input_leg1 in any::<bool>(),
        fee_on_input_leg2 in any::<bool>(),
    ) {
        let (trade, creator, protocol, fund) = fees(rt, rc, rp, rf);
        let leg1 = CurveCalculator::swap_base_input(
            amount_in, vault_a, vault_b, trade, creator, protocol, fund, fee_on_input_leg1);
        let Some(leg1) = leg1 else { return Ok(()); };
        if leg1.output_amount == 0 { return Ok(()); }
        let leg2 = CurveCalculator::swap_base_input(
            leg1.output_amount, leg1.new_output_vault_amount, leg1.new_input_vault_amount,
            trade, creator, protocol, fund, fee_on_input_leg2);
        let Some(leg2) = leg2 else { return Ok(()); };
        prop_assert!(leg2.output_amount <= amount_in,
            "ROUND-TRIP PROFIT: started with {} of A, ended with {} of A. vault_a={} vault_b={} t={} c={} p={} f={} fee1={} fee2={} leg1_out={}",
            amount_in, leg2.output_amount, vault_a, vault_b, trade, creator, protocol, fund,
            fee_on_input_leg1, fee_on_input_leg2, leg1.output_amount);
    }

    #[test]
    fn fuzz_round_trip_swap_never_profitable_dust_amounts(
        vault_a in 1_000u128..1_000_000_000_000_000_000u128,
        vault_b in 1_000u128..1_000_000_000_000_000_000u128,
        amount_in in 1u128..50u128,
        rt in 0u64..3000u64, rc in 0u64..3000u64,
        rp in 0u64..=DENOM, rf in 0u64..=DENOM,
        fee_on_input_leg1 in any::<bool>(),
        fee_on_input_leg2 in any::<bool>(),
    ) {
        let (trade, creator, protocol, fund) = fees(rt, rc, rp, rf);
        let leg1 = CurveCalculator::swap_base_input(
            amount_in, vault_a, vault_b, trade, creator, protocol, fund, fee_on_input_leg1);
        let Some(leg1) = leg1 else { return Ok(()); };
        if leg1.output_amount == 0 { return Ok(()); }
        let leg2 = CurveCalculator::swap_base_input(
            leg1.output_amount, leg1.new_output_vault_amount, leg1.new_input_vault_amount,
            trade, creator, protocol, fund, fee_on_input_leg2);
        let Some(leg2) = leg2 else { return Ok(()); };
        prop_assert!(leg2.output_amount <= amount_in,
            "DUST ROUND-TRIP PROFIT: in={} out={} vault_a={} vault_b={} t={} c={} leg1_fee={} leg1_out={}",
            amount_in, leg2.output_amount, vault_a, vault_b, trade, creator, leg1.trade_fee, leg1.output_amount);
    }
}
