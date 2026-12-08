# Raydium CPMM — Findings Ledger

Target (deployed): `CPMMoo8L3F4NbTegBCKVNunggL7H1ZpdTHKxQB5qKP1C` (mainnet-beta, upgradeable).
Audited source: `raydium-io/raydium-cp-swap` master HEAD `3d69122790e97cd6aff24e8ba95940793773f58c`
(correspondence established at instruction/source-structure granularity — see `evidence/deployment_verification.txt`).

Status legend: Confirmed / Probable / Unconfirmed / Rejected / Fixed / Not-Deployed.

---

## F-01 — Oracle TWAP "donation backdating" (manipulable public price feed)

| Field | Value |
|---|---|
| **Severity** | **Medium** for the CPMM program. (High *only* for a downstream protocol that consumes this oracle as a manipulation-resistant price feed — see justification.) |
| **Status** | **Confirmed, Deployed** |
| **Affected version** | `3d69122` (deployed). `states/oracle.rs::ObservationState::update`, called from `swap_base_input.rs:204` and `swap_base_output.rs:146`. |
| **Root cause** | `update()` accumulates `current_spot_price × (now − last_update_timestamp)` using the **live, post-donation vault balances** read at the start of the swap. A one-transaction price perturbation is therefore applied **retroactively over the entire idle interval** since the last oracle write (unlike Uniswap-V2, which integrates the price that actually prevailed during the interval and only lets a new perturbation affect the *next* interval). |
| **Prerequisites** | Any unprivileged account. A quiet pool (no recent swaps → large `time_since_last_update`), capital to momentarily skew a vault by direct token transfer (recoverable via arbitrage), and one 1-unit swap to trigger the write. No special authority. |
| **Exploit path** | (1) Pick a pool idle for `gap` seconds. (2) Transfer tokens directly into one vault to move spot price to `p_fake`. (3) Call `swap_base_input` with a dust amount → `update()` records `cumulative += p_fake × gap`. (4) Arbitrage the pool back to recover most of the donation (cost ≈ swap fees). A consumer sampling `(cumulative, timestamp)` across the window now reads `p_fake` as the average. |
| **Impact** | The **CPMM program itself suffers no fund loss or state corruption**: the observation oracle is **write-only** — exhaustively verified that no swap/deposit/withdraw/fee path ever reads `cumulative_*` (swaps price off live reserves via `get_swap_params`). Impact accrues to any external/downstream protocol using the CPMM observation account as a price source: a single cheap tx can set the window-average to an arbitrary value. |
| **Reproducer** | `cargo test --lib audit_oracle_donation_is_backdated_over_idle_gap -- --nocapture` (test in `reproducers/oracle_backdating_oracle_rs_test.rs`, run against the real `oracle.rs`). Also standalone: `rustc -O reproducers/oracle_backdating.rs && ./oracle_backdating`. |
| **Evidence** | Test PASSES against the unmodified deployed `update()`: honest window TWAP = 1.0, attacked window TWAP = 4.0, injected cumulative delta = `p_fake × gap` exactly. Grep proof of no internal consumption in `evidence/` discussion. |
| **Mitigation** | Record the oracle update with the **pre-interaction** reserves (the price that held during the elapsed interval), matching Uniswap-V2 semantics, so a new perturbation only affects future accumulation. Alternatively snapshot price at the end of the previous swap and accumulate that over the gap. |
| **Regression test** | The provided `audit_oracle_donation_is_backdated_over_idle_gap` should be inverted to assert the honest value after the fix. |

**Severity justification / why NOT High for the deployed program:** The mission's High bar requires a *demonstrated* serious financial consequence. No CPMM user or LP loses funds (oracle unused internally), and no specific mainnet downstream consumer could be identified and shown to lose funds within scope. The defect is real, reachable, and deployed, and it is *materially worse than Uniswap-V2* (backdating amplification), so it is a solid **Medium**; it becomes **High** for any integrator that trusts this cumulative as a TWAP oracle. This **reclassifies the prior report's "High."**

---

## F-02 — Single global vault/LP-mint authority PDA (design note)

| Field | Value |
|---|---|
| **Severity** | Low / Informational |
| **Status** | Confirmed, Deployed |
| **Root cause** | One PDA `seeds=[AUTH_SEED]` (`"vault_and_lp_mint_auth_seed"`, `lib.rs:82`) is the mint/withdraw authority for **every** pool's vaults and LP mint. No pool-specific seed. |
| **Impact** | Not exploitable today: every value-moving instruction constrains the vault to `pool_state.token_{0,1}_vault`, so cross-pool access is blocked at the instruction layer. It is a latent footgun — any future instruction that signs with this authority against a caller-supplied, unconstrained token account would be cross-pool dangerous. `collect_excess_lamports` signs against caller-supplied accounts but is privileged and only moves rent-excess lamports. |
| **Mitigation** | None required for current code; keep the invariant "authority only ever signs against vaults bound to the passed pool_state" as a review gate for new instructions. |

---

## F-03 — Admin / upgrade centralization (trust assumption)

| Field | Value |
|---|---|
| **Severity** | Informational |
| **Status** | Confirmed, Deployed |
| **Root cause** | Program is upgradeable (authority `FytDrVzDybM1TwFQPGb8qaxZR7dBCzNeqT3vtQsceZQK`). `update_pool_status` (admin-only) can disable deposit/withdraw/**swap** per pool (can freeze withdrawals); `update_amm_config` sets fee rates/owners; `create_support_mint_associated` can whitelist arbitrary Token-2022 mints (bypassing the extension allowlist). |
| **Impact** | Standard Raydium trust model. A compromised/malicious admin could freeze pools or whitelist a hostile mint. Not an unprivileged-attacker path. |
| **Mitigation** | Out of scope (governance); documented for completeness. |

---

## F-04 — `Permission.authority` field stored but never validated

| Field | Value |
|---|---|
| **Severity** | Informational (the "permission-record validation concern") |
| **Status** | Confirmed, Deployed |
| **Root cause** | `initialize_with_permission` gates only on the **existence** of the PDA `[PERMISSION_SEED, payer]` (typed `Account<Permission>` → discriminator+owner checked). The stored `permission.authority` (set by `create_permission_pda`) is never read. |
| **Impact** | None exploitable: only `admin::ID` / `create_permission_pda_owner::ID` can create a `Permission` PDA, so existence == admin-granted. The unused field is a code smell, matching the prior "low/informational" assessment. |
| **Mitigation** | Remove the field, or validate it, to avoid future confusion. |

---

## F-05 — Panics on extreme / malformed inputs (robustness)

| Field | Value |
|---|---|
| **Severity** | Low / Informational |
| **Status** | Confirmed, Deployed |
| **Root cause / locations** | `constant_product.rs:40` `output_vault_amount.checked_sub(output_amount).unwrap()` — **no range check that the (fee-grossed) requested output is < the output reserve** before the subtraction; `calculator.rs:178,185` `calculate_pre_fee_amount(...).unwrap()`; `token.rs:273,276,299` `.unwrap()` on Token-2022 fee-config math; `update_config.rs:25,29` `remaining_accounts...next().unwrap()`. |
| **Impact** | Each is either unreachable under enforced config invariants (`trade_fee+creator < DENOM`), confined to a pool whose creator chose a pathological mint (self-grief), or admin-only. The `constant_product.rs:40` case is the sharpest: `swap_base_output` **panics/aborts** (rather than returning `ErrorCode`) when `amount_out` — grossed up for creator fee when fee-on-output — meets or exceeds the output reserve. Worst case is a localized revert/abort of that one transaction, **not** fund loss or a value-extraction path (the caller gets nothing; the pool is untouched). |
| **Reproducer** | `boundary_swap_base_output_panics_when_output_exceeds_reserve` in `reproducers/curve_fuzz.rs` (a `#[should_panic]` test; passes → the panic is confirmed). |
| **Mitigation** | Range-check `amount_out` against the output reserve and convert all four `unwrap()` sites to checked `ErrorCode` returns for defense in depth. |

---

## Rejected / Fixed / Not-Deployed candidates

### R-01 — Zero-leg deposit (from `cfdb70a8...`) — **REJECTED (not exploitable in deployed)**
`deposit.rs:111` and `withdraw.rs:124` explicitly reject when either computed leg is 0
(`ZeroTradingTokens`). `lp_tokens_to_trading_tokens` (Ceiling) deliberately returns 0 for a
sub-unit leg (`constant_product.rs:74,80` — the `+1` is applied only when the floor is already
>0), so any deposit that would round a leg to 0 is rejected. A depositor must provide ≥1 base
unit of **both** tokens. Confirmed present in the deployed build (`3d69122`).

### R-02 — Token-2022 transfer-hook vulnerability (unmerged `feat/transfer-hook`) — **NOT DEPLOYED**
The transfer-hook work lives only on `origin/feat/transfer-hook` (commits `7af43a3`,`9d242a6`,`fdca1d5`),
never merged to master. Verified **absent** from the on-chain ELF (zero occurrences of
`transfer_checked_with_hook`, `utils/hook.rs`, `NoExtraAccountsForTransferHook`, `ExtraAccountMetaList`,
`get_extra_account_metas`, `transfer_hook_interface`). The deployed `is_supported_mint`
(`utils/token.rs:335`) rejects any Token-2022 mint whose extensions aren't a subset of
{TransferFeeConfig, MetadataPointer, TokenMetadata, InterestBearingConfig, ScaledUiAmount};
TransferHook/PermanentDelegate mints are rejected unless an admin/privileged key whitelists them via
`create_support_mint_associated`. No unprivileged transfer-hook reentrancy path exists on-chain.

### R-03 — Prior "High" oracle classification — **RECLASSIFIED to Medium** (see F-01)
Independently verified that CPMM never consumes its own TWAP (full read of all instructions + grep for
`cumulative_token`). No direct CPMM fund impact → not High *for the program*.

### R-04 — Constant-product / fee-rounding value extraction — **REJECTED**
Fees ceil against the user (`fees.rs` `trading_fee`/`creator_fee` use `ceil_div`); swap outputs floor
toward the pool (`swap_base_input_without_fees` floor, `swap_base_output_without_fees` ceil on required
input); deposits ceil, withdrawals floor. The crate's own proptests
(`curve_value_does_not_decrease_from_{swap,deposit,withdraw}`) PASS on the deployed math (21/21 unit
tests pass). Swaps additionally enforce `require_gte!(constant_after, constant_before)`. The
fee-accounting invariant `vault_balance ≥ protocol+fund+creator fees` holds across all paths
(withdraw caps at tradeable reserves = vault − booked fees; collects decrement counter and vault
together). No value-extraction path found.

**Renewed-hunt evidence (independent fuzzer, `reproducers/curve_fuzz.rs`, 90k executed cases):** a
custom property fuzzer was written to cover the surface the upstream proptests omit — trade fee AND
creator fee enabled together, both swap directions, both creator-fee modes (fee-on-input and
fee-on-output), and swap_base_input/_output consistency, plus a deposit(ceil)→withdraw(floor) round
trip. Three invariants held across 30k cases each (90k total): (1) swap_base_input never lowers the
constant product, never pays out more than the output reserve, and `protocol_fee+fund_fee ≤ trade_fee`;
(2) swap_base_output never lowers the constant product and always removes ≥ the requested output; (3) a
deposit-then-withdraw of the same LP returns no more of either token than was deposited. The
creator-fee-on-output accounting invariant (`vault1 ≥ booked1` after a swap that books a creator fee on
the output token) was additionally proven by hand: the creator-fee tokens are physically retained in the
output vault, so a later `collect_creator_fee` is always backed. **No value extraction found.** The only
anomaly surfaced was the F-05 boundary panic (degenerate output ≥ reserve), which is a revert, not a
value bug.

**Second renewed-hunt pass (historical-pattern method; +100k cases, same file):** the first pass only
ever tested a *single* swap's constant-product invariant, which is `>=`, not `>` — it does not by
itself rule out a **round-trip** (swap A→B, then immediately swap the received B back to A) walking away
with *more* token A than it started with, which is the textbook shape for a fee-rounding arbitrage drain
(real historical AMM bug class: trade size small enough that `ceil_div(amount×rate, DENOM)` rounds the
fee to exactly zero). `fuzz_round_trip_swap_never_profitable` (50k cases, full amount/fee/vault domain)
and `fuzz_round_trip_swap_never_profitable_dust_amounts` (50k cases, `amount_in` fixed to 1..50 raw units
and fee rates fixed to 0..0.3%, specifically targeting where the fee is realistically zero) both hold:
no round trip ever returns more than was put in, even at dust size. Separately, every one of the 12
admin-gated instructions (`instructions/admin/*.rs`) was re-read fresh and confirmed to carry a real
signer constraint (`address = crate::admin::ID` or an explicit owner/creator `constraint`) — no
"refactored instruction forgot to copy the admin check" gap, which is a real historical pattern in other
protocols. The two newest instructions in the deployed build, `initialize_v2` (added in the same commit
as HEAD) and `collect_creator_fee_permissionless`, were read fully fresh: both correctly bind the
fee-recipient identity (`pool_creator`, `creator_fee_share`) through Anchor PDA/address constraints with
no unprivileged substitution path. **Still no value extraction, no missing check, no new Critical/High.**

### R-05 — Creator-fee-share account substitution — **REJECTED**
`resolve_creator_fee_share_rate` reads `share_rate` without re-checking `creator`/`amm_config`, but the
`creator_fee_share` account is bound by Anchor `seeds=[CREATOR_FEE_SHARE_SEED, creator, amm_config]`
(collect_creator_fee.rs:90, permissionless:97) with `creator`/`amm_config` pinned to the pool. The PDA
address is therefore uniquely determined by the pool; an arbitrary share account cannot be substituted.
