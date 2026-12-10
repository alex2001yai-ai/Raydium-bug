//! Whole-pool solvency fuzz: LP positions + limit orders + swap_internal, with a vault ledger.
//! Local, pure state-machine test (no RPC, no transactions).
//!
//! After EVERY operation (swap / open order / decrease order / settle order) check, per token i:
//!     vault_i  >=  sum(LP principal_i, round-down) + sum(LP fees owed_i) + protocol/fund fees_i
//!                  + sum(order unfilled input_i) + sum(order pending payout_i)
//! plus:  pool.liquidity == sum(L of positions containing tick_current).
//! A negative surplus means the pool owes more than it holds => insolvency / value leak.
use crate::instructions::{check_limit_order_amount, check_tick_index, modify_position, swap_internal};
use crate::libraries::{
    big_num::U128, fixed_point_64, full_math::MulDiv, liquidity_math, tick_math,
};
use crate::states::pool_test::build_pool;
use crate::states::tick_array_test::build_tick_array_with_tick_states;
use crate::states::*;
use anchor_lang::prelude::*;
use rand::{rngs::StdRng, Rng, SeedableRng};
use std::cell::RefCell;
use std::collections::{BTreeMap, VecDeque};

static ERR_HIST: std::sync::Mutex<BTreeMap<String, u64>> = std::sync::Mutex::new(BTreeMap::new());

struct Pos {
    lo: i32,
    hi: i32,
    liq: u128,
    last0: u128,
    last1: u128,
    rlast: [u128; 3],
}

#[derive(Default, Debug, Clone, Copy)]
struct Stats {
    swaps_ok: u64,
    swaps_err: u64,
    swaps_cross_order: u64,
    opens: u64,
    decreases: u64,
    settles: u64,
    min_surplus_0: i128,
    min_surplus_1: i128,
    liq_mismatch: u64,
    lp_adds: u64,
    lp_removes: u64,
    price_tick_mismatch: u64,
    orders_with_fill: u64,
    orders_total: u64,
    reward_checks: u64,
    reward_min_slack: Option<i128>,
    reward_pools: u64,
    reward_active: u64,
    reward_max_emitted: u64,
    reward_min_slack_active: Option<i128>,
}

struct H {
    rng: StdRng,
    s: i32,
    amm: AmmConfig,
    pool: RefCell<PoolState>,
    obs: RefCell<ObservationState>,
    arrays: BTreeMap<i32, RefCell<TickArrayState>>,
    pos: Vec<Pos>,
    orders: Vec<LimitOrderState>,
    vault: [i128; 2],
    st: Stats,
    seed: u64,
    log: Vec<String>,
    clock: u32,
    dynamic: bool,
    rclaimed: [u128; 3],
    rg_in: [u128; 3],
    rewards_on: bool,
}

fn log_uniform(rng: &mut StdRng, lo_exp: u32, hi_exp: u32) -> u64 {
    let e = rng.gen_range(lo_exp..=hi_exp);
    let base = 10u128.pow(e);
    let m = rng.gen_range(1..=9u128);
    ((base * m).min(u64::MAX as u128 / 4)) as u64
}

impl H {
    fn new(seed: u64) -> H {
        let mut rng = StdRng::seed_from_u64(seed);
        let spacings = [1i32, 10, 60];
        let s = spacings[rng.gen_range(0..spacings.len())];
        let fee_rates = [0u32, 100, 500, 2500, 10000, 30000];
        let protocol = [0u32, 120000, 500000];
        let fund = [0u32, 40000, 100000];
        let amm = AmmConfig {
            trade_fee_rate: fee_rates[rng.gen_range(0..fee_rates.len())],
            protocol_fee_rate: protocol[rng.gen_range(0..protocol.len())],
            fund_fee_rate: fund[rng.gen_range(0..fund.len())],
            tick_spacing: s as u16,
            ..Default::default()
        };
        let t0 = rng.gen_range(-100i32..100) * s;
        let sqrt0 = tick_math::get_sqrt_price_at_tick(t0).unwrap();
        let sqrt1 = tick_math::get_sqrt_price_at_tick(t0 + 1).unwrap();
        let sqrt_price = sqrt0 + (sqrt1 - sqrt0) / 1000 * rng.gen_range(0..900u128);
        let pool = build_pool(t0, s as u16, sqrt_price, 0);
        {
            let mut p = pool.borrow_mut();
            p.fee_growth_global_0_x64 = 0;
            p.fee_growth_global_1_x64 = 0;
            p.set_fee_on(rng.gen_range(0..=2)).unwrap();
        }
        let obs = RefCell::new(ObservationState::default());
        obs.borrow_mut().pool_id = pool.borrow().key();
        let mut h = H {
            rng,
            s,
            amm,
            pool,
            obs,
            arrays: BTreeMap::new(),
            pos: vec![],
            orders: vec![],
            vault: [0, 0],
            st: Stats::default(),
            seed,
            log: vec![],
            clock: 1_000_000,
            dynamic: false,
            rclaimed: [0; 3],
            rg_in: [0; 3],
            rewards_on: false,
        };
        if h.rng.gen_bool(0.5) {
            let filter = h.rng.gen_range(1u16..30);
            let decay = filter + h.rng.gen_range(1u16..600);
            let red = h.rng.gen_range(1000u16..9500);
            let ctl = h.rng.gen_range(100u32..60_000);
            let maxv = h.rng.gen_range(10_000u32..400_000);
            let ok = h.pool.borrow_mut().initialize_dynamic_fee_info(t0, filter, decay, red, ctl, maxv).is_ok();
            h.dynamic = ok;
        }
        // LP positions
        let n = h.rng.gen_range(1..=6);
        for _ in 0..n {
            let a = h.rng.gen_range(-110i32..110) * s;
            let b = h.rng.gen_range(-110i32..110) * s;
            if a == b {
                continue;
            }
            let (lo, hi) = if a < b { (a, b) } else { (b, a) };
            let liq: u128 = {
                let e = h.rng.gen_range(6u32..=18);
                (10u128.pow(e)) * h.rng.gen_range(1..=9u128)
            };
            h.add_position(lo, hi, liq);
        }
        if h.rng.gen_bool(0.75) {
            let nrew = h.rng.gen_range(1..=3usize);
            for i in 0..nrew {
                let open = h.clock as u64 + h.rng.gen_range(0..300u64);
                let end = open + h.rng.gen_range(300..40_000u64);
                let num = h.rng.gen_range(1u128..=1_000_000);
                let den = h.rng.gen_range(1u128..=1_000);
                let eps = (num << 64) / den;
                let mut ri = RewardInfo::default();
                ri.reward_state = RewardState::Initialized as u8;
                ri.open_time = open;
                ri.end_time = end;
                ri.last_update_time = open;
                ri.emissions_per_second_x64 = eps;
                ri.token_mint = Pubkey::new_unique();
                ri.token_vault = Pubkey::new_unique();
                ri.authority = Pubkey::new_unique();
                h.pool.borrow_mut().reward_infos[i] = ri;
            }
            h.rewards_on = true;
        }
        h
    }

    fn pool_id(&self) -> Pubkey {
        self.pool.borrow().key()
    }

    fn ensure_array(&mut self, start: i32) {
        if !self.arrays.contains_key(&start) {
            let a = build_tick_array_with_tick_states(self.pool_id(), start, self.s as u16, vec![]);
            self.arrays.insert(start, a);
        }
    }

    fn start_of(&self, tick: i32) -> i32 {
        TickArrayState::get_array_start_index(tick, self.s as u16)
    }

    fn modify_tick<R>(&mut self, tick: i32, f: impl FnOnce(&mut TickState) -> R) -> R {
        let start = self.start_of(tick);
        self.ensure_array(start);
        let mut arr = self.arrays.get(&start).unwrap().borrow_mut();
        let t = arr.get_tick_state_mut(tick, self.s as u16).unwrap();
        t.tick = tick;
        f(t)
    }

    fn read_tick(&self, tick: i32) -> Option<TickState> {
        let start = self.start_of(tick);
        let arr = self.arrays.get(&start)?.borrow();
        Some(*arr.get_tick_state(tick, self.s as u16).unwrap())
    }

    fn tick_init_hook(&mut self, tick: i32, add: bool) {
        let start = self.start_of(tick);
        self.ensure_array(start);
        let mut arr = self.arrays.get(&start).unwrap().borrow_mut();
        let before = arr.initialized_tick_count;
        arr.update_initialized_tick_count(add).unwrap();
        let after = arr.initialized_tick_count;
        drop(arr);
        if (add && before == 0) || (!add && after == 0) {
            self.pool.borrow_mut().flip_tick_array_bit(None, start).unwrap();
        }
    }

    fn add_position(&mut self, lo: i32, hi: i32, liq: u128) {
        let (tick_current, sqrt) = {
            let p = self.pool.borrow();
            (p.tick_current, p.sqrt_price_x64)
        };
        let (a0, a1) =
            liquidity_math::get_delta_amounts_signed(tick_current, sqrt, lo, hi, liq as i128)
                .unwrap();
        self.vault[0] += a0 as i128;
        self.vault[1] += a1 as i128;
        for (tick, upper) in [(lo, false), (hi, true)] {
            let flipped = self.modify_tick(tick, |t| {
                t.update(tick_current, liq as i128, 0, 0, upper, &[RewardInfo::default(); 3])
                    .unwrap()
            });
            if flipped {
                self.tick_init_hook(tick, true);
            }
        }
        if tick_current >= lo && tick_current < hi {
            let mut p = self.pool.borrow_mut();
            p.liquidity = p.liquidity.checked_add(liq).unwrap();
        }
        self.pos.push(Pos { lo, hi, liq, last0: 0, last1: 0, rlast: [0; 3] });
    }

    // ---------------- limit orders ----------------
    fn open_order(&mut self) {
        let (tick_current, tick_spacing) = {
            let p = self.pool.borrow();
            (p.tick_current, p.tick_spacing)
        };
        let zfo = self.rng.gen_bool(0.5);
        let s = self.s;
        let tick = self.rng.gen_range(-115i32..115) * s;
        if check_tick_index(tick, zfo, tick_current, tick_spacing).is_err() {
            return;
        }
        let amt = if self.rng.gen_bool(0.2) {
            log_uniform(&mut self.rng, 12, 17)
        } else {
            log_uniform(&mut self.rng, 3, 12)
        };
        if check_limit_order_amount(amt, tick, zfo).is_err() {
            return;
        }
        let existing = self.read_tick(tick);
        if let Some(t) = existing {
            if t.limit_order_unfilled_amount().unwrap() > 0 {
                // orientation of an occupied tick is fixed by geometry; skip if the existing book has other side
                let same = self
                    .orders
                    .iter()
                    .any(|o| o.tick_index == tick && o.zero_for_one != zfo && o.get_unfilled_amount().unwrap_or(0) > 0);
                if same {
                    return;
                }
            }
            if t.limit_order_unfilled_amount().unwrap().checked_add(amt).is_none() {
                return;
            }
            if t.order_phase == u64::MAX {
                return;
            }
        }
        let was_init = existing.map(|t| t.is_initialized()).unwrap_or(false);
        let pool_id = self.pool_id();
        let mut o = LimitOrderState::default();
        self.modify_tick(tick, |t| {
            o.initialize(pool_id, Pubkey::new_unique(), tick, zfo, amt, t.order_phase, 0);
            t.orders_amount = t.orders_amount.checked_add(amt).unwrap();
        });
        if !was_init {
            self.tick_init_hook(tick, true);
        }
        let idx = if zfo { 0 } else { 1 };
        self.vault[idx] += amt as i128;
        self.orders.push(o);
        self.st.opens += 1;
        self.log.push(format!("open tick {tick} zfo {zfo} amt {amt}"));
    }

    fn decrease_order(&mut self) {
        if self.orders.is_empty() {
            return;
        }
        let i = self.rng.gen_range(0..self.orders.len());
        let want = if self.rng.gen_bool(0.4) { u64::MAX } else { log_uniform(&mut self.rng, 2, 14) };
        let mut o = self.orders[i].clone();
        let tick = o.tick_index;
        let mut t = self.read_tick(tick).unwrap();
        let was_init = t.is_initialized();
        let res = match o.decrease_amount(&mut t, want) {
            Ok(r) => r,
            Err(_) => return, // reverted
        };
        // commit tick state
        self.modify_tick(tick, |ts| *ts = t);
        if was_init && !t.is_initialized() {
            self.tick_init_hook(tick, false);
        }
        let (in_idx, out_idx) = if o.zero_for_one { (0, 1) } else { (1, 0) };
        self.vault[in_idx] -= res.real_decrease_amount as i128;
        self.vault[out_idx] -= res.settled_output_amount as i128;
        self.orders[i] = o;
        self.st.decreases += 1;
        self.log.push(format!(
            "decrease order#{i} tick {tick} want {want} real {} out {}",
            res.real_decrease_amount, res.settled_output_amount
        ));
    }

    fn settle_order(&mut self) {
        if self.orders.is_empty() {
            return;
        }
        let i = self.rng.gen_range(0..self.orders.len());
        let mut o = self.orders[i].clone();
        let t = self.read_tick(o.tick_index).unwrap();
        let pay = o.settle_filled_order(&t).unwrap();
        let out_idx = if o.zero_for_one { 1 } else { 0 };
        self.vault[out_idx] -= pay as i128;
        self.orders[i] = o;
        self.st.settles += 1;
        self.log.push(format!("settle order#{i} pay {pay}"));
    }


    // ---------------- LP add / remove through the real modify_position ----------------
    fn lp_modify(&mut self, lo: i32, hi: i32, delta: i128) -> Option<(u64, u64, bool, bool, u128, u128)> {
        let mut tl = self.read_tick(lo).unwrap_or_default();
        let mut tu = self.read_tick(hi).unwrap_or_default();
        tl.tick = lo;
        tu.tick = hi;
        let pool_snap = *self.pool.borrow();
        let res = {
            let mut pool = self.pool.borrow_mut();
            modify_position(delta, &mut pool, &mut tl, &mut tu, self.clock as u64)
        };
        let r = match res {
            Ok(r) => r,
            Err(_) => {
                *self.pool.borrow_mut() = pool_snap;
                return None;
            }
        };
        self.rg_in = r.reward_growths_inside;
        self.modify_tick(lo, |t| *t = tl);
        self.modify_tick(hi, |t| *t = tu);
        if r.tick_lower_flipped {
            self.tick_init_hook(lo, delta > 0);
        }
        if r.tick_upper_flipped {
            self.tick_init_hook(hi, delta > 0);
        }
        Some((r.amount_0, r.amount_1, r.tick_lower_flipped, r.tick_upper_flipped, r.fee_growth_inside_0_x64, r.fee_growth_inside_1_x64))
    }

    fn lp_add(&mut self) {
        if self.rng.gen_bool(0.5) {
            self.clock = self.clock.saturating_add(self.rng.gen_range(0..400));
        }
        if self.pos.len() >= 12 {
            return;
        }
        let a = self.rng.gen_range(-110i32..110) * self.s;
        let b = self.rng.gen_range(-110i32..110) * self.s;
        if a == b {
            return;
        }
        let (lo, hi) = if a < b { (a, b) } else { (b, a) };
        let liq: u128 = 10u128.pow(self.rng.gen_range(6u32..=17)) * self.rng.gen_range(1..=9u128);
        if let Some((a0, a1, _, _, in0, in1)) = self.lp_modify(lo, hi, liq as i128) {
            self.vault[0] += a0 as i128;
            self.vault[1] += a1 as i128;
            self.pos.push(Pos { lo, hi, liq, last0: in0, last1: in1, rlast: self.rg_in });
            self.st.lp_adds += 1;
            self.log.push(format!("lp_add [{lo},{hi}) L {liq} -> {a0},{a1}"));
        }
    }

    fn lp_remove(&mut self) {
        if self.rng.gen_bool(0.5) {
            self.clock = self.clock.saturating_add(self.rng.gen_range(0..400));
        }
        if self.pos.is_empty() {
            return;
        }
        let i = self.rng.gen_range(0..self.pos.len());
        let (lo, hi, liq, last0, last1, rlast) = {
            let p = &self.pos[i];
            (p.lo, p.hi, p.liq, p.last0, p.last1, p.rlast)
        };
        let dl = if self.rng.gen_bool(0.6) { liq } else { (liq / 2).max(1) };
        if let Some((a0, a1, _, _, in0, in1)) = self.lp_modify(lo, hi, -(dl as i128)) {
            // fees accrued up to now on the full pre-decrease liquidity are paid out (collect)
            let f0 = U128::from(in0.wrapping_sub(last0))
                .mul_div_floor(U128::from(liq), U128::from(fixed_point_64::Q64))
                .unwrap()
                .as_u128() as i128;
            let f1 = U128::from(in1.wrapping_sub(last1))
                .mul_div_floor(U128::from(liq), U128::from(fixed_point_64::Q64))
                .unwrap()
                .as_u128() as i128;
            self.vault[0] -= a0 as i128 + f0;
            self.vault[1] -= a1 as i128 + f1;
            for k in 0..3 {
                let d = self.rg_in[k].wrapping_sub(rlast[k]);
                let owed = U128::from(d)
                    .mul_div_floor(U128::from(liq), U128::from(fixed_point_64::Q64))
                    .unwrap()
                    .as_u128();
                self.rclaimed[k] += owed;
            }
            if dl == liq {
                self.pos.remove(i);
            } else {
                self.pos[i].liq = liq - dl;
                self.pos[i].last0 = in0;
                self.pos[i].last1 = in1;
                self.pos[i].rlast = self.rg_in;
            }
            self.st.lp_removes += 1;
            self.log.push(format!("lp_remove [{lo},{hi}) dL {dl}/{liq} -> {a0},{a1} fees {f0},{f1}"));
        }
    }

    // ---------------- swaps ----------------
    fn do_swap(&mut self) {
        self.clock = self.clock.saturating_add(self.rng.gen_range(0..90));
        let zfo = self.rng.gen_bool(0.5);
        let base_in = self.rng.gen_bool(0.5);
        let amount = if self.rng.gen_bool(0.15) {
            log_uniform(&mut self.rng, 12, 17)
        } else {
            log_uniform(&mut self.rng, 0, 12)
        };
        let (tick_current, sqrt_before) = {
            let p = self.pool.borrow();
            (p.tick_current, p.sqrt_price_x64)
        };
        let no_limit = self.rng.gen_bool(0.4); // mimic user passing sqrt_price_limit == 0 (all-or-nothing)
        let limit = if no_limit || self.rng.gen_bool(0.5) {
            if zfo { tick_math::MIN_SQRT_PRICE_X64 + 1 } else { tick_math::MAX_SQRT_PRICE_X64 - 1 }
        } else {
            let d = self.rng.gen_range(1..=150) * self.s;
            let t = if zfo { tick_current - d } else { tick_current + d };
            tick_math::get_sqrt_price_at_tick(t).unwrap()
        };
        if zfo && !(limit < sqrt_before) || (!zfo && !(limit > sqrt_before)) {
            return;
        }

        // snapshot for revert
        let pool_snap = *self.pool.borrow();
        let obs_snap = *self.obs.borrow();
        let arrays_snap: BTreeMap<i32, TickArrayState> =
            self.arrays.iter().map(|(k, v)| (*k, *v.borrow())).collect();

        // arrays in swap order: only initialized ones, in direction, starting from the current array
        let cur_start = self.start_of(tick_current);
        let mut starts: Vec<i32> = self
            .arrays
            .iter()
            .filter(|(k, a)| {
                a.borrow().initialized_tick_count > 0
                    && if zfo { **k <= cur_start } else { **k >= cur_start }
            })
            .map(|(k, _)| *k)
            .collect();
        if zfo {
            starts.sort_by(|a, b| b.cmp(a));
        } else {
            starts.sort();
        }
        // pre-swap order matching probe (informational)
        let had_orders_ahead = self.arrays.values().any(|a| {
            a.borrow().ticks.iter().any(|t| t.has_limit_orders())
        });

        let res = {
            let mut deque: VecDeque<std::cell::RefMut<TickArrayState>> = VecDeque::new();
            for st in &starts {
                deque.push_back(self.arrays.get(st).unwrap().borrow_mut());
            }
            if deque.is_empty() {
                return;
            }
            let mut pool = self.pool.borrow_mut();
            let mut obs = self.obs.borrow_mut();
            swap_internal(
                &self.amm,
                &mut pool,
                &mut deque,
                &mut obs,
                None,
                amount,
                limit,
                zfo,
                base_in,
                self.clock,
            )
        };

        let mut revert = false;
        let mut result = None;
        match res {
            Err(e) => {
                let key = format!("{:?} orders_present={}", e, had_orders_ahead);
                *ERR_HIST.lock().unwrap().entry(key).or_insert(0) += 1;
                revert = true
            }
            Ok(r) => {
                // exact_internal gating
                if r.amount_0 == 0 || r.amount_1 == 0 {
                    revert = true;
                } else if no_limit {
                    let spec_matches = if base_in {
                        if zfo { amount == r.amount_0 } else { amount == r.amount_1 }
                    } else if zfo {
                        amount == r.amount_1
                    } else {
                        amount == r.amount_0
                    };
                    if !spec_matches {
                        revert = true;
                    }
                }
                let sqrt_after = r.sqrt_price_x64;
                if zfo && sqrt_after > sqrt_before || !zfo && sqrt_after < sqrt_before {
                    revert = true;
                }
                result = Some(r);
            }
        }
        if revert {
            *self.pool.borrow_mut() = pool_snap;
            *self.obs.borrow_mut() = obs_snap;
            for (k, v) in arrays_snap {
                *self.arrays.get(&k).unwrap().borrow_mut() = v;
            }
            self.st.swaps_err += 1;
            return;
        }
        let r = result.unwrap();
        if zfo {
            self.vault[0] += r.amount_0 as i128;
            self.vault[1] -= r.amount_1 as i128;
        } else {
            self.vault[1] += r.amount_1 as i128;
            self.vault[0] -= r.amount_0 as i128;
        }
        self.st.swaps_ok += 1;
        if had_orders_ahead {
            self.st.swaps_cross_order += 1;
        }
        self.log.push(format!(
            "swap zfo {zfo} base_in {base_in} amount {amount} no_limit {no_limit} -> a0 {} a1 {} tick {} sqrt {}",
            r.amount_0, r.amount_1, r.tick, r.sqrt_price_x64
        ));
    }

    // ---------------- invariants ----------------
    fn check(&mut self, tag: &str) {
        let (tick_current, sqrt, g0, g1, liq, pf0, pf1, ff0, ff1) = {
            let p = self.pool.borrow();
            (
                p.tick_current,
                p.sqrt_price_x64,
                p.fee_growth_global_0_x64,
                p.fee_growth_global_1_x64,
                p.liquidity,
                p.protocol_fees_token_0,
                p.protocol_fees_token_1,
                p.fund_fees_token_0,
                p.fund_fees_token_1,
            )
        };
        let mut claims = [0i128; 2];
        claims[0] += pf0 as i128 + ff0 as i128;
        claims[1] += pf1 as i128 + ff1 as i128;
        let mut exp_liq: u128 = 0;
        for p in &self.pos {
            let (a0, a1) = liquidity_math::get_delta_amounts_signed(
                tick_current,
                sqrt,
                p.lo,
                p.hi,
                -(p.liq as i128),
            )
            .unwrap();
            claims[0] += a0 as i128;
            claims[1] += a1 as i128;
            if tick_current >= p.lo && tick_current < p.hi {
                exp_liq += p.liq;
            }
            // fees owed (position opened at t=0 with fee_growth_inside_last = 0)
            let tl = self.read_tick(p.lo).unwrap();
            let tu = self.read_tick(p.hi).unwrap();
            let (in0, in1) = get_fee_growth_inside(&tl, &tu, tick_current, g0, g1);
            let f0 = U128::from(in0.wrapping_sub(p.last0))
                .mul_div_floor(U128::from(p.liq), U128::from(fixed_point_64::Q64))
                .unwrap();
            let f1 = U128::from(in1.wrapping_sub(p.last1))
                .mul_div_floor(U128::from(p.liq), U128::from(fixed_point_64::Q64))
                .unwrap();
            claims[0] += f0.as_u128() as i128;
            claims[1] += f1.as_u128() as i128;
        }
        for o in &self.orders {
            let t = self.read_tick(o.tick_index).unwrap();
            let mut c = o.clone();
            let pay = c.settle_filled_order(&t).unwrap();
            let unfilled = c.get_unfilled_amount().unwrap();
            if o.zero_for_one {
                claims[0] += unfilled as i128;
                claims[1] += pay as i128;
            } else {
                claims[1] += unfilled as i128;
                claims[0] += pay as i128;
            }
        }
        if self.rewards_on {
            let infos = self.pool.borrow().reward_infos;
            let mut owed = [0u128; 3];
            for p in &self.pos {
                let tl = self.read_tick(p.lo).unwrap();
                let tu = self.read_tick(p.hi).unwrap();
                let inside = crate::states::tick_array::get_reward_growths_inside(&tl, &tu, tick_current, &infos);
                for k in 0..3 {
                    if !infos[k].initialized() {
                        continue;
                    }
                    let d = inside[k].wrapping_sub(p.rlast[k]);
                    owed[k] += U128::from(d)
                        .mul_div_floor(U128::from(p.liq), U128::from(fixed_point_64::Q64))
                        .unwrap()
                        .as_u128();
                }
            }
            for k in 0..3 {
                if !infos[k].initialized() {
                    continue;
                }
                let emitted = infos[k].reward_total_emitted as i128;
                let slack = emitted - (owed[k] + self.rclaimed[k]) as i128;
                self.st.reward_checks += 1;
                if emitted > 0 {
                    self.st.reward_active += 1;
                    self.st.reward_max_emitted = self.st.reward_max_emitted.max(infos[k].reward_total_emitted);
                    self.st.reward_min_slack_active = Some(self.st.reward_min_slack_active.map_or(slack, |m| m.min(slack)));
                }
                self.st.reward_min_slack = Some(self.st.reward_min_slack.map_or(slack, |m| m.min(slack)));
                if slack < 0 {
                    let tail: Vec<_> = self.log.iter().rev().take(12).rev().cloned().collect();
                    panic!(
                        "REWARD OVER-PAYMENT seed {} after {tag}: reward {k} emitted {emitted} owed {} claimed {} slack {slack} global_growth {} tick_current {} liquidity {}\nlast ops:\n{}",
                        self.seed, owed[k], self.rclaimed[k], { let g = infos[k].reward_growth_global_x64; g },
                        tick_current, liq, tail.join("\n")
                    );
                }
            }
        }
        let sur0 = self.vault[0] - claims[0];
        let sur1 = self.vault[1] - claims[1];
        if sur0 < self.st.min_surplus_0 {
            self.st.min_surplus_0 = sur0;
        }
        if sur1 < self.st.min_surplus_1 {
            self.st.min_surplus_1 = sur1;
        }
        if exp_liq != liq {
            self.st.liq_mismatch += 1;
        }
        let ok = sur0 >= 0 && sur1 >= 0 && exp_liq == liq;
        if !ok {
            let tail: Vec<_> = self.log.iter().rev().take(12).rev().cloned().collect();
            panic!(
                "INVARIANT BROKEN seed {} after {tag}: surplus0 {sur0} surplus1 {sur1} vault {:?} claims {:?} pool.liquidity {liq} expected {exp_liq} tick_current {tick_current} spacing {} amm(fee {} proto {} fund {}) fee_on {}\nlast ops:\n{}",
                self.seed, self.vault, claims, self.s, self.amm.trade_fee_rate,
                self.amm.protocol_fee_rate, self.amm.fund_fee_rate, self.pool.borrow().fee_on,
                tail.join("\n")
            );
        }
        // price / tick consistency (informational)
        let lo = tick_math::get_sqrt_price_at_tick(tick_current).unwrap();
        let hi = tick_math::get_sqrt_price_at_tick(tick_current + 1).unwrap();
        if sqrt < lo || sqrt > hi {
            self.st.price_tick_mismatch += 1;
        }
    }
}

fn get_fee_growth_inside(
    tl: &TickState,
    tu: &TickState,
    tick_current: i32,
    g0: u128,
    g1: u128,
) -> (u128, u128) {
    crate::states::tick_array::get_fee_growth_inside(tl, tu, tick_current, g0, g1)
}

fn run(seed: u64, steps: usize) -> Stats {
    let mut h = H::new(seed);
    h.check("setup");
    for step in 0..steps {
        let r = h.rng.gen_range(0..100);
        let tag = format!("step {step} op {r}");
        if r < 36 {
            h.do_swap();
        } else if r < 52 {
            h.open_order();
        } else if r < 66 {
            h.decrease_order();
        } else if r < 76 {
            h.settle_order();
        } else if r < 88 {
            h.lp_add();
        } else {
            h.lp_remove();
        }
        h.check(&tag);
    }
    for o in &h.orders {
        let t = h.read_tick(o.tick_index).unwrap();
        let mut c = o.clone();
        let _ = c.settle_filled_order(&t).unwrap();
        h.st.orders_total += 1;
        if c.get_unfilled_amount().unwrap() < c.total_amount { h.st.orders_with_fill += 1; }
    }
    h.st
}

#[test]
fn audit_swap_pool_solvency_fuzz() {
    let seeds: u64 = std::env::var("AUDIT_SEEDS").ok().and_then(|s| s.parse().ok()).unwrap_or(500);
    let steps: usize = std::env::var("AUDIT_STEPS").ok().and_then(|s| s.parse().ok()).unwrap_or(150);
    let start: u64 = std::env::var("AUDIT_START").ok().and_then(|s| s.parse().ok()).unwrap_or(0);
    let mut tot = Stats::default();
    for seed in start..start + seeds {
        let s = run(seed, steps);
        tot.swaps_ok += s.swaps_ok;
        tot.swaps_err += s.swaps_err;
        tot.swaps_cross_order += s.swaps_cross_order;
        tot.opens += s.opens;
        tot.decreases += s.decreases;
        tot.settles += s.settles;
        tot.min_surplus_0 = tot.min_surplus_0.min(s.min_surplus_0);
        tot.min_surplus_1 = tot.min_surplus_1.min(s.min_surplus_1);
        tot.liq_mismatch += s.liq_mismatch;
        tot.lp_adds += s.lp_adds;
        tot.lp_removes += s.lp_removes;
        tot.price_tick_mismatch += s.price_tick_mismatch;
        tot.orders_with_fill += s.orders_with_fill;
        tot.orders_total += s.orders_total;
        tot.reward_checks += s.reward_checks;
        tot.reward_active += s.reward_active;
        tot.reward_max_emitted = tot.reward_max_emitted.max(s.reward_max_emitted);
        tot.reward_min_slack_active = match (tot.reward_min_slack_active, s.reward_min_slack_active) { (Some(a), Some(b)) => Some(a.min(b)), (a, None) => a, (None, b) => b };
        tot.reward_min_slack = match (tot.reward_min_slack, s.reward_min_slack) { (Some(a), Some(b)) => Some(a.min(b)), (a, None) => a, (None, b) => b };
    }
    println!("AUDIT STATS {:?}", tot);
    for (k, v) in ERR_HIST.lock().unwrap().iter() { println!("ERRHIST {:>9}  {}", v, k); }
}
