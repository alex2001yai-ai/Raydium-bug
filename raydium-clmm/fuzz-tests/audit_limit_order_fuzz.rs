//! Model-based fuzz of the per-tick limit-order state machine (TickState + LimitOrderState).
//! Local only: pure state-machine, no RPC, no transactions.
//!
//! Ledger identities / properties checked after EVERY operation:
//!   D  input conservation: deposited - returned - consumed_gross == orders_amount + part_filled_orders_remaining
//!   C1 claimable input:    sum(unfilled_i as the owners could withdraw) <= orders_amount + part_filled_remaining
//!   C3 output conservation: payouts_paid + sum(pending payout_i) <= sum(taker_in)   (owners cannot be paid more
//!                           than takers paid for the fills)
//!   S  no panic in any of open/increase/match/settle/decrease
use super::limit_order::LimitOrderState;
use super::tick_array::TickState;
use crate::libraries::tick_math;
use anchor_lang::prelude::Pubkey;
use rand::{rngs::StdRng, Rng, SeedableRng};

#[derive(Default, Debug, Clone, Copy)]
struct Stats { matches: u64, match_err: u64, partial_cohort_settles: u64, full_settles: u64, decreases: u64, opens: u64, max_c3_slack: i128, max_c1_slack: i128, increases: u64, settles: u64, settle_paid_nonzero: u64, min_dev: f64, max_dev: f64 }

struct Ledger {
    st: Stats,
    ratio_f: f64,
    ref0: Vec<f64>,
    tick: TickState,
    orders: Vec<LimitOrderState>,
    zfo: bool, // direction of the ORDERS (taker swaps the opposite way)
    deposited: u128,
    returned: u128,
    consumed_gross: u128,
    taker_in: u128,
    payouts: u128,
    matches: u64,
}

impl Ledger {
    fn new(tick_index: i32, zfo: bool) -> Self {
        let mut tick = TickState::default();
        tick.tick = tick_index;
        Ledger {
            st: Stats::default(),
            ratio_f: 1.0,
            ref0: vec![],
            tick,
            orders: vec![],
            zfo,
            deposited: 0,
            returned: 0,
            consumed_gross: 0,
            taker_in: 0,
            payouts: 0,
            matches: 0,
        }
    }

    fn open(&mut self, amount: u64) {
        let mut o = LimitOrderState::default();
        o.initialize(
            Pubkey::default(),
            Pubkey::new_unique(),
            self.tick.tick,
            self.zfo,
            amount,
            self.tick.order_phase,
            0,
        );
        self.tick.orders_amount += amount;
        self.deposited += amount as u128;
        self.orders.push(o);
        self.ref0.push(1.0);
    }

    fn check(&mut self, tag: &str) {
        let on_tick = self.tick.limit_order_unfilled_amount().unwrap() as u128;
        // D
        assert_eq!(
            self.deposited - self.returned - self.consumed_gross,
            on_tick,
            "D input conservation broke after {tag}"
        );
        // C1 / C3 : evaluate every order as if it were settled right now (on clones)
        let mut sum_unfilled: u128 = 0;
        let mut pending_pay: u128 = 0;
        let tphase = self.tick.order_phase;
        let mut worst_neg = 0f64;
        let mut worst_pos = 0f64;
        for (idx, o) in self.orders.iter().enumerate() {
            let mut c = o.clone();
            let pay = c.settle_filled_order(&self.tick).expect("settle must not fail");
            let unfilled = c.get_unfilled_amount().unwrap();
            sum_unfilled += unfilled as u128;
            pending_pay += pay as u128;
            // exact-ish per-order reference (f64): true remaining share of this order
            let true_rem = if o.order_phase == tphase {
                o.settle_base as f64
            } else if o.order_phase + 1 == tphase {
                o.settle_base as f64 * self.ratio_f / self.ref0[idx]
            } else {
                0.0
            };
            let dev = unfilled as f64 - true_rem; // <0: order credited MORE fill than its true share
            let tol = 3.0 + (o.settle_base as f64) * 1e-12;
            if dev / tol.max(1.0) < worst_neg { worst_neg = dev / tol.max(1.0); }
            if dev < self.st.min_dev { self.st.min_dev = dev; }
            if dev > self.st.max_dev { self.st.max_dev = dev; }
            if dev > worst_pos { worst_pos = dev; }
            let allowed = if small_mode() { tol } else { tol * (1.0 + self.matches as f64) };
            assert!(
                dev.abs() <= allowed,
                "PER-ORDER fairness: order {idx} unfilled {unfilled} vs true share {true_rem:.3} (dev {dev:.3}, tol {tol:.3}) base {} phase {}/{} after {tag}",
                o.settle_base, o.order_phase, tphase
            );
        }
        let _ = (worst_neg, worst_pos);
        let c1 = sum_unfilled as i128 - on_tick as i128; // >0 means owners can withdraw more than the tick holds
        let c3 = (self.payouts + pending_pay) as i128 - self.taker_in as i128; // >0 means owners claim more than takers paid
        if c1 > self.st.max_c1_slack { self.st.max_c1_slack = c1; }
        if c3 > self.st.max_c3_slack { self.st.max_c3_slack = c3; }
        // hard bound: a few units per match/order (dust); anything beyond is a real accounting break
        let bound = (self.matches as i128 + self.orders.len() as i128 + 2) * 4;
        assert!(c1 <= bound, "C1 owners could withdraw {sum_unfilled} > tick holds {on_tick} (slack {c1}) after {tag}");
        let price_scale = {
            // value of one input-token unit in output-token units, rounded up, to scale the unit slack
            let p = TickState::get_limit_order_output(1_000_000_000_000u64, self.tick.tick, self.zfo).unwrap_or(1) as i128;
            (p / 1_000_000_000_000i128).max(1)
        };
        assert!(
            c3 <= bound * price_scale,
            "C3 owners claim {} > takers paid {} (slack {c3}, bound {}) after {tag}",
            self.payouts + pending_pay,
            self.taker_in,
            bound * price_scale
        );
    }
}

fn small_mode() -> bool {
    std::env::var("AUDIT_SMALL").is_ok()
}

fn rand_amount(rng: &mut StdRng) -> u64 {
    if small_mode() {
        let exp = rng.gen_range(2..=8);
        return rng.gen_range(1..=999u64) * 10u64.pow(exp as u32) / 10 + 1;
    }
    // 25%: huge amounts (stress ratio floors when base ~ 2^60..2^63)
    if rng.gen_bool(0.25) {
        return rng.gen_range(1u64 << 50..u64::MAX / 8);
    }
    // log-uniform over 1e2 .. 1e15 so that both tiny and huge orders mix
    let exp = rng.gen_range(2..=15);
    let mant = rng.gen_range(1..=999u64);
    mant * 10u64.pow(exp as u32) / 10
}

fn run_one(seed: u64, steps: usize) -> Stats {
    let mut rng = StdRng::seed_from_u64(seed);
    let tick_choices = [-60000, -1000, 0, 1000, 20000, 60000];
    let tick_index = tick_choices[rng.gen_range(0..tick_choices.len())];
    let zfo = rng.gen_bool(0.5);
    let mut l = Ledger::new(tick_index, zfo);
    let sqrt_price = tick_math::get_sqrt_price_at_tick(tick_index).unwrap();
    let fee_rates = [0u32, 100, 500, 2500, 10_000, 100_000, 250_000];

    for step in 0..steps {
        let r = rng.gen_range(0..100);
        let tag = format!("seed {seed} step {step} op {r} tick {tick_index} zfo {zfo}");
        if r < 28 || l.orders.is_empty() {
            let amt = rand_amount(&mut rng);
            if crate::instructions::check_limit_order_amount(amt, tick_index, zfo).is_err() {
                continue;
            }
            // realism: a token's raw supply fits u64, so the tick can never hold > u64::MAX raw units
            if l.tick.limit_order_unfilled_amount().ok().and_then(|x| x.checked_add(amt)).is_none() {
                continue;
            }
            l.open(amt);
            l.st.opens += 1;
        } else if r < 36 {
            let i = rng.gen_range(0..l.orders.len());
            let amt = rand_amount(&mut rng);
            if l.tick.limit_order_unfilled_amount().ok().and_then(|x| x.checked_add(amt)).is_none() {
                continue;
            }
            if l.orders[i].order_phase == l.tick.order_phase {
                let mut o = l.orders[i].clone();
                let mut t = l.tick;
                if o.increase_amount(&mut t, amt).is_ok()
                    && crate::instructions::check_limit_order_amount(o.total_amount, tick_index, zfo).is_ok()
                {
                    l.tick = t;
                    l.deposited += amt as u128;
                    l.orders[i] = o;
                    l.st.increases += 1;
                }
            }
        } else if r < 62 {
            let on_tick = l.tick.limit_order_unfilled_amount().unwrap();
            if on_tick == 0 {
                continue;
            }
            let is_base_input = rng.gen_bool(0.5);
            let fee_rate = fee_rates[rng.gen_range(0..fee_rates.len())];
            let fee_on_input = rng.gen_bool(0.5);
            let frac = rng.gen_range(1..=2000u128);
            let tiny = rng.gen_bool(0.35);
            let swap_amount = if tiny {
                rng.gen_range(1..=1000u64) // many tiny consume steps -> maximal ratio-floor drift
            } else if is_base_input {
                let v = TickState::get_limit_order_output(on_tick.min(u64::MAX / 4), tick_index, zfo)
                    .unwrap_or(1)
                    .max(1) as u128;
                ((v * frac / 1000).max(1)).min(u64::MAX as u128 / 4) as u64
            } else {
                ((on_tick as u128 * frac / 1000).max(1)).min(u64::MAX as u128 / 4) as u64
            };
            let before = l.tick.limit_order_unfilled_amount().unwrap() as u128;
            let (ph_b, r_b, o_b) = (l.tick.order_phase, l.tick.part_filled_orders_remaining, l.tick.orders_amount);
            let mut t = l.tick;
            let res = t.match_limit_order_with_sqrt_price(
                swap_amount,
                !zfo,
                is_base_input,
                fee_rate,
                fee_on_input,
                sqrt_price,
            );
            let res = match res {
                Ok(x) => x,
                Err(_) => {
                    l.st.match_err += 1; // reverted tx: ledger unchanged
                    continue;
                }
            };
            l.tick = t;
            {
                let (ph_a, r_a) = (l.tick.order_phase, l.tick.part_filled_orders_remaining);
                if ph_a == ph_b {
                    if r_b > 0 { l.ratio_f *= r_a as f64 / r_b as f64; }
                } else {
                    l.ratio_f = r_a as f64 / o_b as f64;
                }
            }
            let after = l.tick.limit_order_unfilled_amount().unwrap() as u128;
            let gross = before - after;
            l.consumed_gross += gross;
            l.taker_in += res.amount_in as u128;
            l.matches += 1;
            l.st.matches += 1;
            if !fee_on_input {
                assert_eq!(
                    res.amount_out as u128 + res.amm_fee_amount as u128,
                    gross,
                    "gross != net + fee ({tag})"
                );
            } else {
                assert_eq!(res.amount_out as u128, gross, "gross != net with fee on input ({tag})");
            }
        } else if r < 80 {
            let i = rng.gen_range(0..l.orders.len());
            let mut o = l.orders[i].clone();
            let pay = o.settle_filled_order(&l.tick).expect("settle");
            l.payouts += pay as u128;
            l.st.settles += 1;
            if pay > 0 { l.st.settle_paid_nonzero += 1; }
            l.orders[i] = o;
        } else {
            let i = rng.gen_range(0..l.orders.len());
            let want = if rng.gen_bool(0.4) { u64::MAX } else { rand_amount(&mut rng) };
            let mut o = l.orders[i].clone();
            let mut t = l.tick;
            match o.decrease_amount(&mut t, want) {
                Ok(res) => {
                    if res.real_decrease_amount > 0 && l.orders[i].order_phase + 1 == l.tick.order_phase {
                        l.ref0[i] = l.ratio_f;
                    }
                    l.tick = t;
                    l.returned += res.real_decrease_amount as u128;
                    l.payouts += res.settled_output_amount as u128;
                    l.orders[i] = o;
                    l.st.decreases += 1;
                }
                Err(_) => {}
            }
        }
        l.check(&tag);
    }
    l.st
}

#[test]
fn audit_limit_order_state_machine_fuzz() {
    let seeds: u64 = std::env::var("AUDIT_SEEDS").ok().and_then(|s| s.parse().ok()).unwrap_or(3000);
    let steps: usize = std::env::var("AUDIT_STEPS").ok().and_then(|s| s.parse().ok()).unwrap_or(200);
    let mut tot = Stats::default();
    for seed in 0..seeds {
        let s = run_one(seed, steps);
        tot.matches += s.matches; tot.match_err += s.match_err; tot.decreases += s.decreases;
        tot.opens += s.opens; tot.increases += s.increases; tot.settles += s.settles;
        tot.settle_paid_nonzero += s.settle_paid_nonzero;
        tot.max_c1_slack = tot.max_c1_slack.max(s.max_c1_slack);
        tot.min_dev = tot.min_dev.min(s.min_dev); tot.max_dev = tot.max_dev.max(s.max_dev);
        tot.max_c3_slack = tot.max_c3_slack.max(s.max_c3_slack);
    }
    println!("AUDIT STATS {:?}", tot);
}
