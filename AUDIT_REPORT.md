# Raydium CPMM — High-Severity Vulnerability Audit

**Target:** on-chain program `CPMMoo8L3F4NbTegBCKVNunggL7H1ZpdTHKxQB5qKP1C` (Solana mainnet-beta, upgradeable).
**Audited source:** `raydium-io/raydium-cp-swap` @ `3d69122790e97cd6aff24e8ba95940793773f58c` (master HEAD).
**Date:** 2026-12-08. **Scope:** read-only chain data + local source review + host unit-test reproducers.

---

## A. Executive summary

- **Confirmed High-severity findings affecting the deployed program: 0.**
- **Other findings:** 1 Medium (confirmed, deployed), 4 Low/Informational (confirmed, deployed).
- **Deployed-version correspondence:** established at instruction/source-structure granularity with **high confidence** — the deployed logic is master HEAD `3d69122`. **Byte-exact reproduction was NOT achieved** (OtterSec registry reports the program *unverified*; no matching build toolchain in this environment). The program is **upgradeable** (authority `FytDrVzDybM1TwFQPGb8qaxZR7dBCzNeqT3vtQsceZQK`); Raydium can change all logic at any time.
- **Headline:** The one substantive, reproducible issue is the **oracle TWAP "donation backdating"** (F-01). It is a real, cheap, unprivileged, deployed manipulation of the pool's **public price oracle**, but the CPMM **never consumes its own oracle**, so there is **no direct loss to CPMM users or LPs**. It is therefore **Medium for the program** (High only for a downstream protocol that trusts this feed). This **reclassifies the prior report's "High."**
- **Renewed ("elite") hunt:** a second pass added an independent 90k-case property fuzzer over the real curve/fee/LP math (both swap directions, both creator-fee modes, the full valid fee range) and a by-hand proof of the creator-fee-on-output vault-backing invariant. **No new High/Critical surfaced**; the only new detail is a sharper F-05 (swap_base_output panics when the fee-grossed output ≥ reserve). See §E.
- **Main coverage limitation:** no byte-reproducible build and no in-process execution of the *exact* deployed bytecode. The deployed `.so` was dumped and its SHA-256 matches OtterSec's recorded `on_chain_hash` (so the bytes are correct), but LiteSVM 0.6.1's bundled runtime rejects the late-2026 SBF build (`add_program` → `InvalidAccountData`, an SBF-version mismatch), and the Solana SBF build toolchain could not be installed in this sandbox. Dynamic evidence is therefore host-level: unit tests + 90k fuzz cases against the version-matched source (`3d69122`) plus a standalone model. Prior-conversation audit artifacts were not present locally (empty scratch repo); earlier findings were reconciled from the mission brief and re-verified against source.

Bottom line: within the tested scope, **no additional High was proven**. This is consistent with the program's heavy prior auditing (MadShield) and live status. This is **not** a claim that the program is secure.

---

## B. Confirmed High findings

**None.** No instruction, instruction composition, token/CPI behavior, authority, state transition, or
oracle interaction was shown to cause unauthorized fund loss, an accounting flaw letting a user receive
more than their claim, unauthorized control of pool assets, or a persistent DoS of material value, in the
**deployed** program by an **unprivileged** attacker.

See §D for why the previously-reported "High" (oracle) is reclassified to Medium, and why the other prior
candidates (zero-leg deposit, transfer-hook) are not deployed vulnerabilities.

---

## C. Other findings (Medium / Low / Informational)

### C-1 (Medium, Confirmed, Deployed) — Oracle TWAP donation-backdating  → `F-01`
**Root cause.** `states/oracle.rs::ObservationState::update` accumulates
`current_spot_price × (now − last_update_timestamp)` where the price is derived from the **live vault
balances** read at the start of the swap (`swap_base_input.rs:101-103` → `pool.token_price_x32`). Because
those balances already include any tokens an attacker transferred directly into the vault immediately
before the swap, a one-transaction price perturbation is applied **retroactively over the whole idle
interval** since the last oracle write. Uniswap-V2, by contrast, accumulates the price that *actually
prevailed* during the interval and only lets a new perturbation affect the *next* interval. Raydium's
variant is strictly more manipulable (backdating amplification proportional to the idle gap).

**Attacker prerequisites.** Unprivileged. A pool idle for an attacker-chosen `gap` (no recent swaps),
transient capital to skew a vault by direct transfer (largely recoverable by arbitraging the pool back),
and a single dust swap to trigger the write.

**Exploit sequence.** donate-to-skew → dust `swap_base_input` (records `cumulative += p_fake × gap`) →
arbitrage back (net cost ≈ swap fees). Any consumer sampling `(cumulative, block_timestamp)` across the
window reads `p_fake` as the time-weighted average.

**Reproducible evidence.**
```
$ cargo test --lib audit_oracle_donation_is_backdated_over_idle_gap -- --nocapture
test states::oracle::observation_test::audit_oracle_donation_is_backdated_over_idle_gap ... ok
```
Against the **unmodified deployed `update()`**: honest window TWAP = 1.0×, attacked window TWAP = 4.0×,
and the injected cumulative delta equals `p_fake × gap` exactly (full backdating). Standalone model in
`reproducers/oracle_backdating.rs` reproduces the same numbers.

**Impact & severity justification.** The observation oracle is **write-only for the program**: a full read
of every instruction plus a grep for `cumulative_token` confirms swaps/deposits/withdrawals/fees price
exclusively off **live reserves** (`get_swap_params`), never the cumulative. So **no CPMM user/LP loses
funds** — the mission's High bar (demonstrated serious financial consequence) is not met *for the program*.
The defect is real, reachable, deployed, and worse than UniV2, hence **Medium**. For any external protocol
using this account as a manipulation-resistant TWAP, a single cheap tx can set the window average
arbitrarily → **High for that integrator**. No specific mainnet consumer could be identified within scope.

**Recommended fix.** Accumulate using the **pre-interaction** reserves (price that held during the elapsed
interval), so a fresh perturbation only affects future accumulation — i.e. snapshot the price at the end of
the previous update and integrate *that* over the gap, UniV2-style.

### C-2 (Low/Informational) — single global vault/LP authority PDA → `F-02`
One `[AUTH_SEED]` PDA is authority for all pools. Safe today (vaults bound to `pool_state` per
instruction); latent risk for future instructions. No action required now.

### C-3 (Informational) — admin/upgrade centralization → `F-03`
Upgradeable program; admin can freeze pools (`update_pool_status`), set fees, and whitelist arbitrary
Token-2022 mints. Standard Raydium trust model; not an unprivileged path.

### C-4 (Informational) — unused `Permission.authority` → `F-04`
`initialize_with_permission` gates on PDA existence only; the stored `authority` is never read.
Not exploitable (admin-only creation). This is the prior "permission-record validation concern," confirmed
low/informational.

### C-5 (Low/Informational) — panics on extreme/malformed inputs → `F-05`
`unwrap()` in `constant_product.rs:40`, `calculator.rs`, `token.rs`, `update_config.rs` that are
unreachable under config invariants or confined to self-grief / admin-only. The sharpest is
`swap_base_output`: it does not range-check the (creator-fee-grossed) requested output against the output
reserve before an unchecked subtraction, so requesting output ≥ reserve **panics/aborts** that transaction
instead of returning `ErrorCode`. This is a localized revert — the caller receives nothing and the pool is
untouched — **not** fund loss or value extraction. Pinned by the `#[should_panic]` reproducer
`boundary_swap_base_output_panics_when_output_exceeds_reserve` in `reproducers/curve_fuzz.rs`. Convert to
checked errors for robustness.

---

## D. Rejected / fixed / not-applicable candidates

| Prior candidate | Verdict for deployed `3d69122` | Basis |
|---|---|---|
| **Zero-leg deposit** (`cfdb70a8…`) | **Rejected (not exploitable)** | `deposit.rs:111` / `withdraw.rs:124` reject when either leg rounds to 0; Ceiling returns 0 for sub-unit legs. Must provide ≥1 unit of **both** tokens. |
| **Token-2022 transfer-hook vuln** (`feat/transfer-hook`) | **Not deployed** | Branch never merged; all hook markers **absent** from on-chain ELF; deployed `is_supported_mint` rejects hook/permanent-delegate mints; only privileged keys can whitelist. |
| **Oracle manipulation = High** (prior report) | **Reclassified → Medium** | CPMM does not consume its own TWAP (verified). No direct CPMM fund impact. |
| **Constant-product / fee-rounding extraction** | **Rejected** | Rounding directions all favor the pool; `require_gte!(constant_after, constant_before)`; 21/21 unit tests incl. value-non-decrease proptests pass; fee-vs-vault invariant holds; **+ a custom 90k-case fuzzer** (`reproducers/curve_fuzz.rs`, both swap types × both creator-fee modes × full fee range) found no value extraction; creator-fee-on-output backing proven by hand. |
| **Creator-fee-share account substitution** | **Rejected** | `creator_fee_share` bound by Anchor seeds `[seed, creator, amm_config]` pinned to the pool; PDA address uniquely determined. |

Full detail and the structured ledger: `FINDINGS_LEDGER.md`.

---

## E. Coverage and limitations

**Deployment verification (done):** program/loader/programdata identified; upgrade authority and last-deploy
slot read; on-chain ELF dumped and SHA-256'd; OtterSec registry queried (unverified; stale commit pointer);
source correspondence to `3d69122` established via ELF-embedded instruction set + source paths + account
layouts; `feat/transfer-hook` ruled out by marker-absence. Script: `reproducers/verify_deployment_elf.py`,
`reproducers/recheck_deploy_slot.py`; captured output in `evidence/deployment_verification.txt`.

**Instructions reviewed (all 22):** create/update_amm_config, update_pool_status, collect_protocol_fee,
collect_fund_fee, collect_creator_fee, collect_creator_fee_permissionless, create/close_permission_pda,
create/close_creator_fee_share, initialize, initialize_v2, initialize_with_permission, deposit, withdraw,
swap_base_input, swap_base_output, create/close_support_mint_associated, collect_excess_lamports.

**State / libs reviewed:** pool, config, oracle, permission, creator_fee_share, support_mint_associated,
events; curve (calculator, constant_product, fees); utils (token, math, account_load). CPI/token-2022 path,
fee-on-transfer accounting, mint-extension gating, PDA/seed/authority model, and the global
`vault ≥ booked-fees` and `constant_after ≥ constant_before` invariants were checked.

**Executable evidence:** 21/21 crate unit tests pass (incl. value-non-decrease proptests); a new unit test
proves F-01 against the real `update()`; a standalone reproducer confirms the backdating numerics; a new
90k-case property fuzzer (`reproducers/curve_fuzz.rs`) over the real curve/fee/LP math — both swap
directions, both creator-fee modes, full valid fee range — holds all three value-safety invariants
(constant-product non-decrease, output ≤ reserve, no deposit/withdraw round-trip extraction) and pins the
F-05 boundary panic with a `#[should_panic]` case.

**Limitations / blind spots:**
1. **No byte-reproducible build** → correspondence is logical (instruction/source-structure), not SHA
   identity. OSEC shows `is_verified=false`; the registry's commit pointer (`cfdb70a`) is stale. (Note:
   the dumped ELF's SHA-256 *does* match OSEC's recorded `on_chain_hash`, confirming the dump is
   byte-correct; what is missing is an independent *rebuild* from source to the same bytes.)
2. **No in-process execution of the exact deployed bytecode / no live-validator fuzzing.** LiteSVM 0.6.1's
   bundled runtime rejects the 2026 SBF build (`InvalidAccountData` on load — version mismatch) and the
   SBF build toolchain could not be installed here, so instruction-sequence fuzzing (deposit/withdraw/swap
   compositions, Token-2022 transfer-fee pools, multi-swap oracle sequences) and byte-level
   account-substitution tests were reasoned about and unit-/property-tested against the version-matched
   source, not executed end-to-end on a validator or against the on-chain `.so`.
3. **Prior-conversation artifacts unavailable** (the working repo was an empty scratch repo); earlier
   findings were reconciled from the mission brief and independently re-derived from source.
4. A ~1.3-day inversion between the deploy blockTime (2026-10-31) and the `3d69122` committer date
   (2026-11-01) is noted and attributed to a squash-merge committer-date artifact or `getBlockTime`
   imprecision; the instruction-set fingerprint is unambiguous.

---

## F. Remaining work (ranked by expected High-risk reduction)

1. **Reproducible build** (`solana-verify` / docker with Raydium's pinned toolchain) to obtain byte identity
   and definitively pin the commit — closes the biggest correspondence gap.
2. **Local-validator instruction-sequence + Token-2022 fuzzing** — deposit/withdraw/swap compositions,
   transfer-fee pools, repeated/zero-boundary swaps, account aliasing; closes the integration-test gap and
   is where an undiscovered High, if any, would most likely surface.
3. **Downstream-consumer survey** — identify mainnet protocols reading the CPMM observation oracle to
   quantify whether F-01 is High in practice for a real integrator.
4. **Harden robustness** — convert the F-05 `unwrap()`/`assert!` sites to checked errors.
