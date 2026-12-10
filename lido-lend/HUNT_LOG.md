# Lido Lend hunt log (loop state)

The loop reads this file at the start of every iteration and updates it at the end.
Status: 🔴 open · 🟡 in progress · ❌ killed · ✅ validated (PoC passing and all kill checks survived).

## Program facts (Immunefi `lido-lend`, read 2026-12-09)
- **Critical:** direct theft of user funds (not unclaimed yield); permanent freezing of funds; protocol insolvency;
  theft or permanent freeze of protocol fees. Pays 10% of funds directly affected, min $20k, max $2M. Capped at 10% of
  the affected markets' supply caps (WETH/wstETH cap is 5,000 WETH).
- **High:** only theft of unclaimed yield, or its permanent freezing ($5k–$100k). Medium means at least $50k at risk.
- **Attack window:** a market or Exit Book pause that can stop it limits the window to 1 h; otherwise it is the upgrade time.
- **PoC:** must run on a **mainnet fork against the deployed contracts**, changing state only through
  attacker/user transactions (no `deal` or storage writes on in-scope contracts). It may execute an already-published
  governance action such as market activation. ⇒ The final PoC needs an archive RPC URL, which the user would provide.
  Local `forge test` is the triage stage.
- **Out of scope:** role actions within their authority; parameter choices; normal front-running competition;
  documented rounding (other rounding counts only if it is used to take or freeze funds); bad debt from a price move and
  its write-off; third-party oracle data (manipulation and flash-loan attacks stay in scope).
- **Known issues:** the Lido Lend audits (`audits/lend`), the Morpho Blue/IRM/Bundler3 audits, the Morpho
  whitepaper, behaviour the docs call intended or accepted, **anything a repo test shows as expected**, and the GitHub
  issues. A bypass of a fix is new and eligible.

## Pinned code
lend `422d589`, lend-markets `f756655` (the market components were verified at `93d4cd0`, whose `src/` diff against it
is zero), lend-irm `566d31f`. The workspace is `/home/user/lido-lend-audit/repos`. Foundry 1.5.1 is at
`/home/user/tools/foundry`.
Live market: WETH/wstETH, `WstEthRateOracle`, LLTV 0.98 (LIF 1.006), cap 5,000, activation 2h–8h, inflow 1,000,
slice floor 100 bps / 10 assets, AdaptiveCurve with maxBorrowRate 2×APR.

## Dedupe list: Cyfrin Lido Lend (2026-10-26), with status
Acknowledged (known, so only a materially different impact could be new):
- 8.1.2 banned trusted routers bypass activation
- 8.1.4 stale suspect count
- 8.2.3 fee recipient accrual
- 8.2.8 `positionOf` lag
- **8.2.9 flash-borrow liquidity to make `settle` callable on any position** ("settlement is always ≤ a direct swap")
- 8.2.10 vault does not verify the controller
- 8.2.11 reverting IRM route
- 8.2.14 quorum frontier cannot be lowered
- 8.2.22 splitting deposits under-throttles
- 8.2.24 IRM config validation dropped
- 8.2.25 factory does not bind market id to controller
- **8.2.26 vault `_deposit`/`_withdraw` can reduce incumbent backing**
- informationals 8.3.x

Fixed (a bypass would be new):
- 8.1.1 dust root blocks `fallbackExit`
- 8.1.3 settle with idle funds
- 8.1.5 wrapper as fee recipient
- 8.1.7 factory `AddMarket` access control
- 8.2.1 prune lifts a ban
- 8.2.2 debit inflow
- 8.2.12 settle rounds canceled shares up
- 8.2.13/8.2.15/8.2.21 guardian signals
- 8.2.16 instant flag vs dust
- **8.2.17 Exit Book fill at a degraded price**
- **8.2.18 Exit Book over-deposit**
- 8.2.19 seize demotion
- 8.2.23 supply cap init
- 8.2.27 delegate quorum

Status not parsed (read before touching):
- **8.1.6 rounding makes the bad-debt gate block settlement** (L1 territory)
- **8.1.8 instant-activation supply plus withdrawal launders a borrower's lots**
- 8.2.7 withdrawCollateral panic
- 8.2.20 activation-delay increase revert

## Hypothesis log
| ID | Claim | Status | Evidence | Time |
|---|---|---|---|---|
| H0 | Real `WstEthRateOracle` breaks the MarketSolvency invariants | ❌ | 9/9 pass at 64×128 and 1000×400, 404 liquidations; the real oracle's price space is a subset of the mock's (`oracle-realism/REPORT.md`) | 1.5 h |
| H0b | Rate can move mid-settle | ❌ | Only a permissioned report or dust-sized `submit` moves it; `settle` has no callback | — |
| H0c | `TrailingAnchorOracleBase` | ❌ out of scope | not in the deployed commit or the market's price feed | — |
| L1 | Root-only bad-debt gate leaks a settle leg | ❌ (dup) | Price-independent key; the rounding case is Cyfrin 8.1.6; the repo invariant `badDebtGateNeverLeaksASettleLeg` | — |
| L2 | Settle rounding favours the settler | ❌ (dup) | Cyfrin 8.2.12 (fixed); repo invariants `settlePayoutWithinCut`/`settleBurnCoversDebt` | — |
| H1 | Settle invariants break at mainnet params (LLTV 0.98, slice floor 10) | ❌ | `VaultConformance` copy with mainnet `DeployConfig` + handler LLTV 0.98: 29/29 pass at 64×128 and 256×250 (64k calls each, 0 reverts); settles, partial and targeted fills, crashes exercised. Files: `h1-mainnet-params/` | 0.5 h |
| H2 | Lido Bundler3 adapters let a bundle spend or settle another user's position | ❌ | `LidoLendVaultAdapter.fallbackExit` hard-binds owner = `initiator()`; `EthereumGeneralAdapter1` is upstream minus the MORPHO token and exposes no settle; core `settle` requires `_isSenderAuthorized(onBehalf)`; vault `settle`/`fallbackExit` call `_spendAllowance(owner, caller, burned)` whenever caller ≠ owner, and burned is >0 whenever anything settles (`LidoLendERC4626.sol:258,345`) | 0.3 h |
| H3 | Exit Book × vault seam: a fill or settle takes another lender's assets | ❌ | No escrow: fills `withdraw` from `request.owner`, which is always `msg.sender` at placement (`Erc4626ExitBook`, `MorphoExitBook`); fill is capped at `assetsRemaining`; cancel is owner-only; the books never call settle/borrow/fallbackExit despite holding core authorization; a settle during a pending exit only makes later fills revert on balance | 0.3 h |
| H4 | Audit leftovers 8.1.8 / 8.2.26 have a worse variant | ❌ (dup) | 8.1.8 is **unresolved** and the code still keys instant activation on the caller with no separate instant counter (`LidoLendMarketController.sol:421`), so it is the same root cause, not a fix bypass; 8.2.26 is acknowledged dust | 0.2 h |
| H5 | Proxies or initializers can be taken over | ❌ | Core impl constructor sets `isInitialized = true`; the proxy is initialized atomically (`LidoLendPrimitives._deployCore`); controller, vault, GuardianSignals and UsdyStableOracle call `_disableInitializers()` | 0.1 h |
| D1 | Core diff vs Morpho `1478e9c`: hook-mirror desync (e.g. queue keeps a zero-collateral borrower, so `_riskKey` divides by zero and freezes the market) | ❌ | Every borrower-position change is hooked; each handler rebuilds the core post-state exactly (liquidate/settle subtract repaid shares and seized collateral; `sync` removes at collateral 0, where the core realizes bad debt); `_hookInProgress` blocks core re-entry from the controller; every hook runs `_checkResumed` (role-only pause) | 0.4 h |
| H11 | `LidoLendMarketFactory` lets a caller bind a rogue component to a live market | ❌ | Anyone can deploy, but the output is inert: `_deployProxy` salts CREATE2 with `keccak(msg.sender, callerSalt)` and fixes admin = `ADMIN`, so a caller cannot squat or front-run another deployer's address; a fresh controller, vault or Exit Book is trusted by nothing live until a role wires it (8.1.7 fix holds) | 0.3 h |
| H13 | A role can act beyond its limit (steward dashboard, owner facade, Exit Book recoverer) | ❌ | `RiskStewardDashboard` only tightens; the missing min ≤ max check is Cyfrin 8.3.17; `LidoLendOwner` maps roles 1:1 to the functions they gate; `RECOVERER_ROLE` sweeps only stray balances because the Exit Books hold no escrow (H3) | 0.3 h |
| H6 | Smell sweep: `unchecked`, assembly, `balanceOf(this)`, thresholds, and the transient per-tx inflow across a multicall | ❌ | Every `unchecked` block is preceded by a bound; the transient inflow decrement is capped by the borrower's own contribution in the same tx (`CollateralActivationLib`), so a bundle cannot free throttle room it did not use | 0.4 h |
| H7 | Seized collateral re-enters as active and skips the throttle | ❌ | Seized collateral goes to `receiver` as a plain token transfer; re-entry only goes through `supplyCollateral` → credit → throttle | 0.2 h |
| F1 | Cyfrin 8.1.6 (rounding bad-debt gate) still present | ❌ (known) | `_isBadDebt` is unchanged (ceil debt vs floor value); the audit marks it **unresolved, risk accepted, cleanup documented**, so it is a known issue | 0.1 h |
| F2 | Bypass of the 8.1.1 fix (`bb712a27`, empty slice no longer reverts `fallbackExit`) | ❌ | `_settle` returns 0 for a zero slice; the loop `break`s on `cutShares == 0`; burns are pro-rata with ceil rounding; `NothingSettled` fires only when both legs burn nothing; a cut larger than the budget reverts on checked subtraction (DoS of that call only, and the controller sizes cuts from accrued totals) (`LidoLendERC4626.sol:284-357`) | 0.3 h |
| F3 | Bypass of the 8.1.3 fix (`fe636f7`, settlement opt-in unless the borrower is root) | ❌ | `setSettlementLtv` is keyed on `msg.sender` (`LidoLendMarketController.sol:277`) and no adapter forwards it, so a third party cannot opt a victim in; a dust-root spam only costs the attacker gas, and the caller picks `maxIterations` | 0.3 h |
| F4a | Bypass of the 8.2.12 fix (`7b0a432`, settle rounding) | ❌ | The supply-anchored path is gone. Core `settle` is anchored on borrow shares: canceled assets ceil, supply burn `toSharesUp` of those assets (so remaining lenders' share price never drops), seized collateral from floor assets, and `seizedAssets != 0` blocks the 1-share dust slice (`LidoLend.sol:466-479`) | 0.2 h |
| F4b | Bypass of the 8.2.17/8.2.18 fixes (`bb3a698`, Exit Book fill price and deposit) | ❌ | Fills are now asset-denominated. The book debits `fillAssets` from `request.owner` and checks the exact balance delta; an owner-set `maxShareBurn` bounds the shares burned (ceil per fill); the filler deposits nothing inside the book; the priority fee is capped by `MAX_PRIORITY_FEE` and the owner's own ramp (`ExitBookBase.sol:258-306`) | 0.3 h |
| T1 | wstETH path: activation buckets drift from core collateral after a seize on a bucket boundary | ❌ | Shown by algebra: `seize` drains exactly `amount - active` from dust then activating, so `dust'+activating' = total - amount = collateral'`; `debit` either draws only from active (locked) or clears both buckets (unlocked); `credit` adds to both sides. The realism campaign asserts `active+activating+dust == core collateral` (H0) | 0.3 h |
| T2 | WETH path: vault `_managedSupplyShares` drifts from its core position | ❌ | `totalAssets` counts only shares the vault minted; donations and core `supply` onBehalf the vault are uncounted by design; every core burn the vault triggers (`withdraw`, `settle`, `fallbackExit`) subtracts the exact returned shares; the vault grants no core authorization; the last-redeemer rounding cannot underflow (`toSharesUp(floor(m·A/S)) ≤ m` on the same totals) | 0.4 h |
| I1 | IRM / router: a caller writes `rateAtTarget` or freezes accrual | ❌ | `IrmRouter.borrowRate` is core-only and `AdaptiveCurveIrm.borrowRate` is router-only; the math is upstream Morpho AdaptiveCurve plus role-set bounds and a reported-rate cap; utilization stays ≤ 1 (+1 wei) | 0.3 h |
| R1 | Push the borrow-share rate over `MAX_BORROW_SHARE_RATE` (1e7) to block borrows/repays | ❌ low | Liquidation is not gated by the rate transition, but each op adds ≤ 1 wei, so crossing needs a near-empty borrow side: griefing of an idle market, no funds at risk (the Morpho share-inflation pattern) | 0.3 h |
| H9 | GuardianSignals permissionless paths lift a ban | ❌ | `heartbeat`/`flag`/`suspect` require the guardian or its delegate; `prune` only drops flags of removed guardians and never clears a latched ban; the heartbeat is bound to a real block hash and is non-decreasing | 0.2 h |
| V1 | Deployment verification (Cyfrin 2026-11-16) leaves a live mis-wiring | ❌ | Byte-identical code; role topology matches the factory; quorum 1, suspect window 24 h; no findings. At block 26428631 the market was not yet enabled | 0.1 h |
| M1 | Core Certora rules hide a bug behind a summary (hook, IRM, token, `require`) | ❌ | The README states each modelling limit openly (hook summarized as not writing core storage; exact-balance tokens; settlement modelled separately), and the Foundry controller-hook tests cover the nested cases, including `flashLoan` inside a hook. WETH and wstETH are exact-balance tokens; the controller makes no untrusted external calls in hooks; core callbacks run after state writes, outside the hook lock | 0.3 h |
| M2 | Core `flashLoan` skews a balance-based read in the controller, vault or Exit Book | ❌ | `balanceOf(this)` appears only as the Exit Book's own before/after delta around a core withdraw with no attacker callback in between (and a mismatch reverts), plus the upstream adapter sweep pattern; every accounting read uses core totals | 0.1 h |
| M3 | Liquidate then settle in one tx reads a stale heap root | ❌ | The key `borrowShares·KEY_SCALE/collateral` changes only through hooked writes, and the liquidation hook re-keys via `_reducePosition → sync`, so `peekRoot` is current; key order equals LTV order because all borrowers share assets/share and the price | 0.2 h |
| M4 | Fill the settlement heap with dust positions to block borrows or hide a risky root | ❌ | No capacity limit; `upsert`/`remove` are O(log n); each spam position needs active collateral and a borrow, so n large enough to matter is gas-infeasible, and ordering stays exact | 0.1 h |
| P1 | Frozen-time economic leak: any action sequence raises an actor's mark-to-market value | ❌ | New per-actor no-free-lunch invariant (`p1-no-free-lunch/`), real oracle, mainnet params, 4 funded-once actors, 27 weighted actions incl. direct core lending, vault ERC-4626, `settle`/`fallbackExit`, quote-driven core settles (with quote+1 edge probes), Exit Book place/fill/cancel. 256×256 = 65,536 calls, 0 failures; successes: vault settles 1,178, core settles 714, `fallbackExit` 2,147, book fills 527, borrows 1,381. **Max actor gain 30 wei** (rounding) | 0.8 h |
| P2 | Same as P1 with Lido rate reports | ❌ out of scope | A gain from a report step is legitimate for wstETH holders; the only extraction is front-running a loss report to exit before bad debt, which is "bad debt from a price move" plus front-running, both excluded | — |
| C1 | Coverage gap: a value-moving `src/` branch that no repo test executes | ❌ | `forge coverage` (unit+scenario+simulation, 1,182 tests): every `src/` line covered except 2 controller lines (initializer zero-address revert; unknown-hook revert). The 20 uncovered branch sites are input-validation reverts, `price == 0` guards (unreachable with the wstETH rate oracle) and upstream Morpho adapter max-amount/self-receiver branches. None moves value | 0.5 h |
| P3 | Timed no-free-lunch: live activation (no instant actors), warps ≤ 2 days, 1e-18/s rate; per-actor gain ≤ interest bound + liquidation incentive | ❌ | 256×256 = 65,536 calls, 2,435 warps, 26 real liquidations, about 1,300 settlements, 305 Exit Book fills; **0 liquidator gain above `seizedValue·(1−1/LIF)`**; max actor gain 1.1e9 wei, within the interest bound. Two first-run failures were harness artifacts, fixed: (1) the legitimate liquidation incentive at LLTV 0.98 (5.43 ETH on about 900 ETH) was not credited; (2) the pre-liquidation snapshot used stored totals, so the call's own interest accrual looked like a gain | 1.0 h |
| D2 | A `src/` fix landed after the deployed commits, so the live code still has the bug | ❌ | `git fetch` of latest `main`: lend 422d589→e378ad7 and lend-irm 566d31f→cacf3a0 have **zero `src/` changes**; lend-markets f756655→cfc464c only **adds** four oracle files (`TrailingAnchorOracleBase`, `ChainlinkOracle`, `CentrifugeNavOracle`, `UsdyNavOracle`), none deployed or used by WETH/wstETH, and changes no deployed file. Post-deploy commits are docs, CI, deploy records and test strengthening (lend `1059f99` sums custody claims across markets; no code change) | 0.2 h |
| A1 | Unaudited delta: deployed `src/` differs from Cyfrin's final audited revision | ❌ | Cyfrin §6 pins the public audited commits (lend `4d55f1d`, lend-irm `97af4c3`, lend-markets `23416c4`); `git diff --quiet` against the deployed commits (`422d589` / `566d31f` / `f756655`) is **empty for `src/` in all three**; `GuardianSignals.sol` at `f756655` hashes to Cyfrin's digest `0x394c7c74…a7f28` exactly | 0.2 h |
| A2 | A deployed source file outside the 53-file audit scope | ❌ | Every non-interface/type `.sol` under lend-markets `src/` at `f756655` appears in the audit's in-scope checksum list | 0.1 h |
| D3 | Public issues/PRs of the three repos | — skipped | This session's GitHub access is scoped to the user's repo, so API reads on other orgs' repos are out of bounds; the merged-PR history is in git and was covered by D2/A1 | — |
| Z1 | Deep no-free-lunch and real-oracle solvency campaigns find a leak or a solvency break that shallow runs missed | ❌ | `deep/` 3 suites × 3,000 runs × 500 depth = 4.5M calls, 0 failures. Frozen P1: max gain 87 wei. Timed P3: 359 liquidations, 0 liquidator excess, max gain 2.6e9 wei (inside the interest bound). Real-oracle MarketSolvency: 9 invariants, 8,560 liquidations incl. 2,610 bad-debt liquidations | 0.1 h (+1 h CPU) |
| Z2 | No-free-lunch at **real interest rates** from varied starting states (empty market, 100% utilization, 5 borrowers at LTV 0.979 with settlement opt-ins, and the same book at 50–200% APR), 8 actors, warps to 90 days | ❌ | Handler accrues before every action and credits each actor an upper bound on its interest share; per-actor `gain ≤ dust + interest share + liquidation incentive` and group `Σ gain ≤ dust`. Shallow 4×2×64×128 clean. **Deep 4 scenarios × 2 invariants × 2,000×300 = 4.8M calls: 0 failures**, max per-actor margin −7,600 wei, max group gain 0, **6,876 bad-debt write-offs** (4,363+2,208 in the high-rate book), 13k liquidations. One harness artifact fixed (vault marks at accrued totals; everything is now valued at `expectedMarketBalances`) | 0.8 h (+1.3 h CPU) |
| L1 | **Liveness / permanent freeze:** from a reachable state, some actor cannot fully exit (repay → withdraw all collateral → withdraw all core supply → redeem all vault shares) once activation windows pass | ❌ | New `invariant_everyoneCanExit` (snapshot, warp 7 days, mint repay funds, exit everyone, revert snapshot) on all four Z2 scenarios. Detector validated: the seeded state exits, a planted indefinite pause is reported (`accrueInterest` is hooked, so a pause blocks it). Shallow 4×64×128 and **deep 4×1,000×300 (1.2M calls, a full exit check after every call, 1,114 bad-debt write-offs): 0 blocked exits**. Found and fixed a harness overflow in `vaultSettleRoot` (`s + i`), which had been silently wasting calls in every campaign (reverts per campaign 5–10 → 0) | 0.6 h |
| L2 | **Borrower-independent lender exit:** with borrowers passive and time frozen, some lender cannot fully exit using only its own paths (vault `fallbackExit`; core `withdraw` of free liquidity, then core `settle` on the `nextSettlementBorrower` quote) plus a permissionless keeper liquidating the queue root | ❌ (shallow + deep) | `invariant_lendersExitWithoutBorrowers` sampled every 8 ops on all four Z2 scenarios. Detector validated: from the 100%-utilized seed every lender exits by settlement alone (6M gas); a planted pause is reported. Shallow 4×64×128: 0 stuck lenders over 4,090 sampled checks that drove 14,367 vault `fallbackExit`s, 56,859 core settles and 2,027 keeper liquidations. **Deep 4×500×300 (600k calls): PASS**, with 0 stuck lenders over 75,873 checks, 364,804 fallbackExits, 943,860 core settles and 30,340 keeper liquidations. The docs already disclose both settlement edge cases (rounded root check = 8.1.6; the 1/LIF < LTV ≤ 100% loss boundary) | 0.7 h |
| Z3 | Extreme-magnitude settlement rounding (queue item 2): a `settle` / `fallbackExit` slice at a share price far from 1, or a 1-wei slice, lets the settler or a borrower gain more than dust | ❌ (analytic, not fuzzed) | `settle` rounds every leg in the pool's favour: `borrowAssetsCanceled` up, `supplySharesBurned` up, `seizedAssets` from `toAssetsDown` then `mulDivDown`. The settler never receives more oracle value than the supply it burns. A slice must satisfy `seizedAssets != 0` (≥ 2 asset units at wstETH/WETH prices), so the up/down gap is ≤ 1 wei per settle, and gas cost exceeds it. Bad debt cannot be settled past the borrower's collateral (`SETTLEMENT_EXCEEDS_COLLATERAL`). The 1/LIF < LTV ≤ 100% boundary is the already-disclosed known issue. Consistent with Z1/Z2 deep campaigns (max actor gain 87 wei, 6,876 write-offs). No new harness written | 0.3 h |

## Next queue (ranked by value at risk × novelty)
**Decision (iteration 8):** the live code is byte-identical to the final audited revision, fully inside the audit scope, and the core is partly formally verified. About 40 hypotheses across ten methods are killed. Hand-crafted hypotheses are now low-yield, so the loop changes mode to **long background fuzz campaigns** (deep copies of P1, P3 and the real-oracle MarketSolvency suite: 3,000 runs × 500 depth each, about 4.5M calls), checked on each wake. A manual hypothesis is added only when a campaign result or new information points somewhere.
**Paused 2026-12-10 by the user's re-prioritisation: RedStone Settle (HackenProof) first, then back here or on to Metric.** On resume:
1. ~~L2-deep~~ done 2026-12-10: PASS (600k calls, 0 stuck lenders).
2. ~~Extreme-magnitude settlement rounding~~ closed analytically 2026-12-10 (row Z3). A stateless fuzz of `ExitBookBase.fillExitRequest` at extreme magnitudes is still unwritten; prior is low (`ExitBookSolvency` invariant and `RoundingDust` scenarios already exist).
3. Needs the user: a mainnet **archive RPC URL** would allow read-only fork checks of live config that source review cannot see (instant-activation allowlist contents relevant to 8.1.8, market enablement, live utilization), and is required for any final Immunefi PoC.

## Session log
- 2026-12-09 #1: setup and baseline; oracle-realism pass (H0 killed). Intake: program page, Cyfrin dedupe list. H1 and H2 killed. Next: H3 (Exit Book × vault seam). Fuzzing the project's own suites at mainnet settings has found nothing twice, so the method is changing to manual seam review, starting with the Exit Book and following one token through it.
- 2026-12-09 #2: H3, H4, H5 killed; differential review of the core against Morpho `1478e9c` found no hook-mirror desync (D1). The diff-based method has covered the core and controller. Next: periphery that moves or binds value (factory, owner facade, steward dashboard).
- 2026-12-09 #3: H11, H13, H6, H7 killed. Changed method to fix verification: 8.1.6 is a known issue (unresolved, accepted); the 8.1.1 and 8.1.3 fixes hold (F2, F3). Next: verify the 8.2.12/17/18 fixes, then follow wstETH and WETH through the whole system.
- 2026-12-09 #4: the 8.2.12 and 8.2.17/18 fixes hold (F4a/b). Following wstETH and WETH found no drift (T1, T2). IRM, share-rate cap, GuardianSignals and the deployment verification were killed (I1, R1, H9, V1). Next method: attack the Certora assumptions, then flash-loan and same-tx ordering seams.
- 2026-12-09 #5: the Certora-assumption, flash-loan, same-tx ordering and heap-capacity passes all came back clean (M1–M4). Next method: a no-free-lunch fuzz campaign (frozen time, per-actor profit invariant).
- 2026-12-09 #6: built and ran the no-free-lunch profit campaign (P1): 65,536 calls with heavy settlement and Exit Book coverage, max actor gain 30 wei. P2 is out of scope. Next method: coverage-gap review (C1), then a timed variant with live activation (P3).
- 2026-12-09 #7: coverage-gap review found nothing that moves value (C1). The timed no-free-lunch campaign with live activation, liquidations and settlement is clean after two harness fixes (P3). Next method: diff the deployed commits against the latest `main` for post-deployment fixes (D2).
- 2026-12-09 #7b: D2 killed: no post-deployment fix to any deployed source file. Next: D3 (public issues and PRs).
- 2026-12-09 #8: A1/A2: deployed code equals the audited code byte for byte and is fully in scope. Hand-review returns are exhausted, so the loop switches to long background fuzz campaigns (Z1 running: 3 suites × 3,000×500).
- 2026-12-09 #9: Z1 clean (4.5M calls). Built Z2: interest-aware no-free-lunch at real AdaptiveCurve rates plus a group conservation invariant, 4 starting states incl. a 50–200% APR book that realizes bad debt in shallow runs. Clean after one harness fix. Deep Z2 running. Next method: loss-distribution fairness around bad-debt write-offs.
- 2026-12-09 #10: Deep Z2 clean (4.8M calls, 6,876 bad-debt write-offs). Every value invariant has now held under every method tried, so the invariant class changed to **liveness**: a validated exit-everyone check (L1), clean in shallow runs; the deep run is in progress. Fixed a harness overflow that had wasted some calls in every earlier campaign.
- 2026-12-10 #11: L1 deep clean (1.2M calls). Built L2 (borrower-independent lender exit through settlement + keeper liquidations), validated and clean in shallow runs; deep run launched. The user re-prioritised: RedStone Settle (HackenProof) first. Lido Lend is paused with the queue above. Commits stay local (the user's decision).
- 2026-12-10 #12: L2 deep clean (600k calls). RedStone Settle reviewed: no finding (see `../redstone-settle/findings-redstone-settle.md`). Next: Metric (metricxyz, Immunefi), then the Raydium programs other than CPMM.
- 2026-12-10 #13: Raydium CLMM (limit orders, dynamic fee, swap path) reviewed locally with a limit-order state-machine fuzz and a 1.17M-swap whole-pool solvency fuzz: no finding (see `../raydium-clmm/findings-raydium-clmm.md`). Resuming queue item 2 (extreme-magnitude settlement / fallbackExit / Exit Book rounding).
- 2026-12-10 #14: Metric periphery/extension gap closure (router, callback, ExternalSwap, Sequence, stop-loss, velocity guard, allowlist, MultiplierOracle): no finding. Raydium CLMM swap-revert histogram: only `LiquidityInsufficient` / missing bitmap extension, no unexpected revert. Lido queue item 2 closed analytically (Z3). User asked to push everything so other agents do not repeat work: see `../HANDOFF.md`.
- 2026-12-10 #15: Raydium CLMM reward-accounting conservation fuzz added to the whole-pool harness: 12,000 × 300, 5.2M active reward checks, 0 over-payments; detector validated by removing the reward flip in `TickState::cross()`. No finding.
