# Raydium CLMM (raydium-amm-v3) — limit orders, dynamic fee, swap path

**Date:** 2026-12-10. **Mode:** local code review + local `cargo test` only. No transaction was sent; the only network use was read-only RPC (`getAccountInfo`, `getBlockTime`) to confirm what is deployed.
**Result: no High/Critical found. Nothing to report. (Not a claim the program is secure.)**

## Target
| Item | Value |
|---|---|
| Program | `CAMMCzo5YL8w4VFF8KVHrK22GGUsp5VTaW7grrKgrWqK` |
| Programdata | `HzD2cCXXT3UQNjMMY6kDv9w6gZ9qquSdfoGXrLL3LXx`, last upgrade slot 459932378 (2026-10-22 06:24:28 UTC) |
| Deployed ELF | 1,498,401 bytes, sha256 `4b96e92b8705b24efe621d75ba4aebb208d708e91ab2aaa66e21d3d7965cb16b` |
| Source reviewed | `raydium-io/raydium-clmm` @ `6d7a0f8` (2026-10-27) |
| Program impact table | Critical: direct theft / permanent freezing. **High: temporary freezing of funds for any amount of time**, theft of unclaimed yield. Medium: griefing, unbounded gas consumption. |

**UNVERIFIED:** that `6d7a0f8` is byte-identical to the deployed ELF. I only confirmed the ELF contains the new instruction names (`OpenLimitOrder`, `IncreaseLimitOrder`, `DecreaseLimitOrder`, `SettleLimitOrder`, `CloseLimitOrder`, `CreateDynamicFeeConfig`, `UpdateDynamicFeeConfig`, `CreateCustomizablePoolV2`, `CollectExcessLamports`). No reproducible build was done.

## Why this surface
Newest code, least audit time: limit orders + dynamic fee (May 2026), the math perf rewrite `bf7c241` (June 2026), `695968c` bitmap-extension binding, position-NFT freeze (#197). Limit-order funds share the pool vaults with LP funds, so an accounting error is a solvency error for LPs.

## Method and evidence
### 1. Model-based fuzz of the limit-order state machine (`fuzz-tests/audit_limit_order_fuzz.rs`)
Drives the real `TickState::match_limit_order_with_sqrt_price` and `LimitOrderState::{initialize, increase_amount, decrease_amount, settle_filled_order}` with random opens, increases (with the same `check_limit_order_amount(total)` the instruction applies), matches (exact-in/out, fee on input/output, fee 0–25%, tiny and huge sizes, amounts up to 2^61), settles and decreases (incl. `u64::MAX`).
Checked after every op:
* **D** input conservation: deposited − returned − consumed == `orders_amount + part_filled_orders_remaining`.
* **C1** the sum of every order's withdrawable unfilled amount ≤ what the tick holds.
* **C3** payouts already paid + pending payouts ≤ what takers paid in.
* **Per-order fairness** against an f64 reference of the order's pro-rata share.

Runs (all pass):
* 1,500 seeds × 300 steps: 88,128 matches, 89,487 decreases, 31,758 non-zero settles. Max C1/C3 slack = 0.
* Small-amount mode (f64 precise), 2,000 seeds × 300 steps: 118,747 matches, 119,310 decreases. **No order was ever credited more than 1 unit above its true share** (min dev −1.0000019, max dev +9.5e-7).

### 2. Whole-pool solvency fuzz through the real `swap_internal` (`fuzz-tests/audit_swap_fuzz.rs`)
Random LP positions on 1/10/60 tick spacings, random limit orders, LP add/remove through the real `modify_position`, swaps through the real `swap_internal` (both directions, exact-in/out, partial fills with price limits, the "no limit" all-or-nothing mode, random `fee_on`, random protocol/fund fee, dynamic fee on in ~50% of pools with a moving clock). Failed swaps are rolled back like a reverted tx. A ledger tracks each vault.
After every op, per token: `vault ≥ Σ LP principal (round down) + Σ LP fees owed + protocol fees + fund fees + Σ order unfilled input + Σ order pending payout`, and `pool.liquidity == Σ L of positions containing tick_current`.
Run (release): **12,000 seeds × 300 steps = 1,166,151 successful swaps (1,072,810 with limit orders present), 287,675 orders opened (74,072 filled), 335,309 LP adds, 424,435 LP removes. Zero violations.** Minimum surplus never went negative. Price/tick consistency held in every state.

### 3. Manual review (no issue found)
* **Limit-order auth.** `decrease`/`increase` require `limit_order.owner == owner` (Signer). `settle`/`close` accept owner or `limit_order_admin`, and pay only to an account whose authority is the order owner. `close` needs unfilled == 0.
* **Tick-array binding.** `get_tick_state(_mut)` rejects a tick array whose start index doesn't match the order's tick. `tick_array.pool_id == pool_state` is checked in every order instruction. Swap checks `pool_id` for every array it advances through.
* **Deinit / bitmap.** `open`, `increase`, `decrease` and the swap loop update `initialized_tick_count` and flip the bitmap bit in step (the fuzz exercises this with the real bitmap). `TickState::clear()` does not reset `order_phase` or the ratio, and there is no tick-array close instruction, so settled-but-unclaimed orders keep valid phase state.
* **Extension account.** `flip_tick_array_bit` requires the extension key to equal the pool's PDA. Swaps validate `pool_id` on the extension (`695968c`).
* **`swap_v2` / `swap_router_base_in` Token-2022 fee accounting.** Exact-in uses `get_transfer_fee`, exact-out uses `get_transfer_inverse_fee`; the vault always receives the net amount the pool computed. The router builds `SwapSingleV2` by hand without the Anchor `mint`/`authority` constraints, but every transfer is `transfer_checked`, and the token program rejects a mint or authority mismatch, and vault keys are checked against the pool. No bypass found.
* **Dynamic fee.** `validate_params` bounds `max_volatility_accumulator × tick_spacing ≤ u32::MAX` (so `compute_dynamic_fee_rate` cannot overflow), total fee is capped at 10%, the swap step is bounded to the spacing boundary so the fee is constant within a step.
* **Perf rewrite `bf7c241`.** The developers already ship a 65,536-case proptest plus a ~710M-case sweep asserting `compute_swap` equals the pre-series reference byte for byte. I read the `full_math`, `sqrt_price_math`, `tick_math` diffs and found nothing. I did not duplicate the differential.
* **`collect_excess_lamports`.** Admin or `collect_lamports` only; withdraws only above rent-exempt minimum. Privileged, out of scope.

## Residual notes (none is a finding)
1. **Ratio-floor drift.** `unfilled_ratio_x64` is floored on every consume, so a cohort can be credited up to ≈ 1 unit of the order token per consume step beyond its true share (bounded by Σ base × 2^-64 per step). Measured max per-order over-credit was 1 unit (dust). Pool-favouring rounding elsewhere offsets it; aggregate slack was 0 in every run.
2. **`orders_amount + part_filled_orders_remaining` u64 overflow** would make `limit_order_unfilled_amount()` error for swaps and LP updates at that tick. **Unreachable:** that sum is bounded by the vault's balance of one mint, which is ≤ u64::MAX.
3. **Dust-order tick spam (lead, NOT tested).** `check_limit_order_amount` only requires an output of ≥ 1 raw unit, so an order at each of many ticks is cheap (rent is refundable). A swap crossing them pays a loop step per tick. Possible Medium ("unbounded gas consumption" / griefing) at most. Self-limiting, because the swap consumes the dust orders as it passes. No CU measurement was done; label **UNVERIFIED lead**.

4. **Swap revert histogram (added after the main runs).** The harness now tallies the real `swap_internal` error for every reverted swap (1,500 seeds × 300 steps; 144,635 ok, 15,727 reverted). Only two errors occurred, with and without limit orders present:
   - `LiquidityInsufficient`: no further initialized tick array in the swap direction (3,664 times);
   - `MissingTickArrayBitmapExtensionAccount`: the harness does not pass the bitmap extension beyond the default range (10,825 times; a caller-supplied account in production).
   No overflow, division-by-zero or `CalculateOverflow` error was reachable from a legitimate state, so no swap-freeze (DoS) path was seen around limit-order ticks.

5. **Reward accounting (added after the main runs).** The whole-pool harness now seeds 1-3 active rewards in about 75% of pools (emission 1e-3 to 1e6 tokens/s, windows 300-40,000 s, clock advanced by swaps and LP operations). `modify_position` supplies the real `reward_growths_inside`; the invariant checks, after every operation and for every reward, that `Σ LP reward owed (floor) + claimed ≤ reward_total_emitted`, using the real `update_reward_infos`, `TickState::update`/`cross` and `get_reward_growths_inside`, with limit orders present and ticks left uncrossed.
   - **Result, 12,000 seeds × 300 steps:** 1,166,535 swaps (1,074,077 with orders present), 335,884 LP adds, 425,281 LP removes; 5,385,492 reward checks, of which 5,237,001 had a non-zero emission; max emitted 1.1e10 raw units; **minimum slack 1 (never negative)**; 0 over-payments.
   - **Detector validated by mutation:** removing the reward flip in `TickState::cross()` makes the harness fail on seed 1 (owed 1,282,832 + claimed 1,777,403 = 3,060,235 against 1,777,414 emitted, an excess of 1,282,821). The mutation was reverted.
   - Scope note: this checks conservation (no over-payment, which is the theft path). It does not prove each LP gets exactly its share.

## What this does NOT cover
Per-LP exactness of reward shares (only conservation is checked), observation oracle, `increase/decrease_liquidity(_v2)` instruction wrappers (only `modify_position` was exercised), Token-2022 extensions in limit orders (transfer-fee paths were read, not fuzzed), and mainnet state (nothing was forked; there is no Solana fork harness here).

## Reproduce
```
git clone https://github.com/raydium-io/raydium-clmm && cd raydium-clmm && git checkout 6d7a0f8
cp <this-repo>/raydium-clmm/fuzz-tests/audit_limit_order_fuzz.rs programs/amm/src/states/
cp <this-repo>/raydium-clmm/fuzz-tests/audit_swap_fuzz.rs       programs/amm/src/instructions/
git apply <this-repo>/raydium-clmm/fuzz-tests/register-modules.patch
AUDIT_SEEDS=1500 AUDIT_STEPS=300 cargo test --lib -p raydium-clmm audit_limit_order -- --nocapture
AUDIT_SMALL=1 AUDIT_SEEDS=2000 AUDIT_STEPS=300 cargo test --lib -p raydium-clmm audit_limit_order -- --nocapture
AUDIT_SEEDS=12000 AUDIT_STEPS=300 cargo test --release --lib -p raydium-clmm audit_swap_fuzz -- --nocapture   # prints AUDIT STATS (incl. reward_*) and ERRHIST
```
(Needs network for git dependencies at build time; no RPC and no transactions at test time.)
