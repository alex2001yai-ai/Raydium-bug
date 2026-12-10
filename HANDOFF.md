# Handoff index: what has been covered, killed and left open

Read this first. It exists so a second agent (or human) does not repeat work already done.
All proofs are local (`forge test`, `cargo test`, pinned-block forks). Nothing was ever broadcast. **No High/Critical finding exists in this repo.** Every unconfirmed item is labelled UNVERIFIED or "lead".

Last updated: 2026-12-10. Targets: RedStone Settle (HackenProof), Metric (Immunefi), Raydium (Immunefi), Lido Lend (Immunefi).

## Status matrix

| Target | Status | Write-up | Reproduce |
|---|---|---|---|
| RedStone Settle | Reviewed, 19 fork tests pass, **no finding** | `redstone-settle/findings-redstone-settle.md` | `redstone-settle/fork-test/` (needs a read-only RPC) |
| Metric OMM | Three passes, **no finding** | `metric/findings-metric.md` | `metric/fork-test/`, 6 forge fuzz properties x 6,000 runs |
| Raydium CPMM | Reviewed earlier, 1 Medium, **0 High** | `AUDIT_REPORT.md`, `FINDINGS_LEDGER.md`, `evidence/`, `reproducers/` | see those files |
| Raydium CLMM (limit orders, dynamic fee) | Reviewed + fuzzed, **no finding** | `raydium-clmm/findings-raydium-clmm.md` | `raydium-clmm/fuzz-tests/` + `register-modules.patch`, commands in the write-up |
| Lido Lend | ~40 hypotheses killed, 20M+ fuzz calls, **no finding** | `lido-lend/HUNT_LOG.md` (hypothesis log), `lido-lend/p1-no-free-lunch/` | forge suites in that folder |

## Do not redo (already killed, with evidence in the write-ups)

- **RedStone:** see the findings file; includes the fork tests.
- **Metric:**
  - Oracle signature/pusher auth, AnchoredPriceProvider band and staleness, factory fee caps and timelock.
  - Core pool path-independence and no-free-lunch fuzz (6 properties).
  - Periphery: router callback binding, `PeripheryPayments`, `ExternalSwap`/`Executor`, `Sequence`, stop-loss, velocity guard, swap allowlist, `MultiplierOracle`.
  - Known fix-pending (duplicates, do not report): LiquidityAdder, core SwapMath, ScheduledMultiplier, BNB multiplier pricing, frontend.
- **Raydium CLMM** (source `raydium-io/raydium-clmm@6d7a0f8`; deployed program upgraded 2026-10-22):
  - Limit-order state-machine fuzz (about 1,500-2,000 seeds x 300 steps).
  - Whole-pool solvency fuzz through the real `swap_internal` and `modify_position`: 12,000 seeds x 300 steps, 1.17M swaps, 0 violations.
  - Swap revert histogram: only `LiquidityInsufficient` and missing bitmap extension.
  - Manual review: order auth, tick-array binding, deinit/bitmap, Token-2022 fee accounting in `swap_v2`/router, dynamic-fee bounds, perf rewrite `bf7c241`.
- **Lido Lend:**
  - Live code is byte-identical to the final audited revision.
  - No-free-lunch (frozen and timed, real rates), real-oracle solvency, liveness (everyone can exit, lenders exit without borrowers), coverage-gap review, post-deploy diff.
  - Settlement rounding closed analytically (row Z3 in the log).

## Open leads and unfinished work (claim one before starting)

1. **Raydium CLMM reward accounting fuzz (in progress when this was written, nothing committed).**
   - Idea: extend `raydium-clmm/fuzz-tests/audit_swap_fuzz.rs` with 1-2 active rewards. Invariant per reward: the sum of LP reward owed plus claimed is at most `reward_total_emitted`.
   - Why: "theft of unclaimed yield" is an in-scope High. The limit-order change means a tick can hold orders and stay uncrossed, and `TickState::update` gates `flipped` on "no unfilled orders" but initialises `*_outside` growth on `liquidity_gross_before == 0`. That interplay with `reward_growths_outside_x64` is the specific thing to check.
   - Plan: `Pos` gets `rlast: [u128;3]`. Set `rlast` from `LiquidityChangeResult.reward_growths_inside` after `modify_position`. Read inside growth with `tick_array::get_reward_growths_inside(tl, tu, tick_current, &pool.reward_infos)`. Initialise `pool.reward_infos[i]` after the setup positions, as `initialize_reward` does (`last_update_time = open_time`). Advance the clock on LP ops too.
2. **Raydium dust-order tick spam (UNVERIFIED lead, Medium at most).** One order of at least 1 raw unit output per tick costs one loop step per tick in a crossing swap. No compute-unit measurement was done. Not a High/Critical path.
3. **Lido Exit Book stateless magnitude fuzz.** Unwritten; low prior.
4. **Lido archive-RPC fork checks.** Blocked: needs a user-supplied archive RPC URL (live allowlist, market enablement, utilization). Also needed for any final Immunefi PoC.
5. **Metric UNVERIFIED items.** Deployed bytecode vs repo was not rebuilt. `PythLazer.verifyUpdate` semantics were taken from the SDK, not the deployed contract. Core SwapMath/FeeMath were fuzzed but not read line by line.
6. **Raydium CLMM, not covered:** Token-2022 extensions inside limit orders (read, not fuzzed), the `increase/decrease_liquidity(_v2)` wrappers (only `modify_position` was exercised), observation oracle, mainnet-state forks (no Solana fork harness here).

## Rules in force for this work

- Smart contracts only. No scanning, probing or load-testing of any website, API or server. Contact nobody.
- Read-only RPC for reads. Never send a transaction to a live network. No real keys or funds.
- Evidence standard: a passing local test with exact steps and a USD impact; otherwise it is a "lead". Mark anything unconfirmed UNVERIFIED.
- Report only through the program's own channel. Nothing here is submitted. Stop and hand a write-up to the human if a High/Critical survives every kill check.

## Tooling notes

- Foundry 1.5.1 (`forge ... --use 0.8.36` where needed). Rust/cargo 1.97; the CLMM crate builds online with `cargo test --lib -p raydium-clmm` (about 4 s incremental; `--offline` fails on git deps).
- Metric sources were cloned from the program's public repos (`pool-contracts`, `periphery-contracts`, `oracle-contracts`, `Known_issues`). Lido sources from the public `lend`, `lend-irm`, `lend-markets`, `audits` repos. They are not vendored here.
- Firecrawl credits ran out earlier; the Parallel `web_fetch`/`web_search` tools worked for the Immunefi pages.
