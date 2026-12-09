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

## Next queue (ranked by value at risk × novelty)
1. **H3 Exit Book × vault seam.** Settle or `fallbackExit` while an exit request escrows vault shares; fill pricing
   after the 8.2.17/8.2.18 fixes (bypass of a fix is eligible). `ExitBookSolvency` and `VaultConformance` never run together.
2. **H4 Audit leftovers.** Read the status and the current code for 8.1.8 (laundering lots via instant activation) and
   8.2.26 (incumbent backing reduced). Look for a variant with materially different impact (theft or freeze).
3. **H5 Initializers and proxies.** Do the implementations behind `OssifiableProxy` disable their initializers? Can the
   factory or controller be re-initialized? Do role grants at deploy match the docs?
4. **H6 Smell sweep of `src/`.** `unchecked`, assembly, `balanceOf(address(this))`, `>=` vs `>` on thresholds,
   TODO/FIXME, and transient storage (`TransientProbe` exists, so the controller uses tstore; check per-tx inflow reset
   across multicall/bundles).
5. **H7 Activation throttle × settle/liquidation receiver.** Can seized or settled collateral land in a position as
   *active* without going through the throttle?

## Session log
- 2026-12-09 #1: setup and baseline; oracle-realism pass (H0 killed). Intake: program page, Cyfrin dedupe list. H1 and H2 killed. Next: H3 (Exit Book × vault seam). Fuzzing the project's own suites at mainnet settings has found nothing twice, so the method is changing to manual seam review, starting with the Exit Book and following one token through it.
