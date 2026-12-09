# Lido Lend — Immunefi Bug Hunt: Security Review & Verdict

**Target:** Lido Lend (https://immunefi.com/bug-bounty/lido-lend) — a Morpho Blue fork with Lido-specific extensions (collateral-activation throttle + Guardian screening, a forced-debt-cancellation `settle` primitive + settlement queue, an ERC‑4626 vault wrapper, and exit books).
**Live market reviewed:** WETH (loan) / wstETH (collateral), LLTV 98%, supply cap 5,000 WETH (≈$7.9M), ~1,000+ WETH supplied at ~90%+ utilization, oracle = `WstEthRateOracle`.
**Review window commits:** `lend@4d55f1dd`, `lend-markets@23416c43` (deploy `9c0ba345`), `lend-irm@97af4c39`, `lend-guardian-daemon@b566e019`, core forked from `morpho-blue@1478e9cf`.
**Reference audits:** Cyfrin (2026‑10‑26, 62 findings, 31 acknowledged), MixBytes (guardian daemon), MixBytes (easy‑track).

---

## Verdict

**No Critical, High, or Medium severity issue was found that is (a) in scope, (b) reachable by an unprivileged attacker, and (c) a fund-loss or permanent-freeze at or above the Medium bar on the live WETH/wstETH market.**

Every candidate collapses, on the *live configuration*, into one of: sub-wei dust, a griefing/DoS whose resolution is a cheap permissionless transaction, a governance/role action within its granted authority, an attack that is unprofitable at the non-manipulable oracle, a path that requires undeployed code, or a known finding already acknowledged by Lido (excluded unless a genuine bypass of the specific fix — none found).

This is a negative result. Per the engagement framing, the ruled-out hypotheses and their reasoning are documented below as signal, with the deciding factor named for each.

**The single most important structural finding:** there is **no unaudited, in-scope, deployed code**. Cyfrin's report states the deployment was byte-verified against the audited artifacts (I confirmed the proxy topology, admin and implementation sizes on-chain, but did **not** independently recompile and diff the bytecode); the only post-audit additions to `lend-markets/src/` are four oracle files that are **not deployed** to the live market, and all guardian-daemon changes since the audited commit live **outside `src/`**, which the Immunefi scope places out of bounds. The attack surface is therefore the audited surface, and the audited surface's residual (acknowledged) findings do not rise to the bar on this market.

---

## Scope & Methodology

Reviewed every in-scope deployed Solidity contract line-by-line, diffed the core against its upstream Morpho Blue commit, verified live on-chain state and configuration, and re-derived each promising acknowledged finding against the actual live parameters rather than the audit's toy fixtures.

- **Core** (`lend/src/LidoLend.sol`, 775 lines): full read + diff vs `morpho-blue@1478e9cf`.
- **Controller** (`lend-markets/src/controllers/LidoLendMarketController.sol`, 703 lines): all eight hooks + helpers.
- **Libraries**: `SettlementQueueLib`, `CollateralActivationLib`.
- **Vault / periphery**: `LidoLendERC4626`, `ExitBookBase` / `MorphoExitBook` / `Erc4626ExitBook` + `ExitBookLib`.
- **Guardian**: `GuardianSignals`.
- **Oracle**: `WstEthRateOracle`.
- **Governance/role**: `RiskStewardDashboard`, `LidoLendOwner`, `LidoLendMarketFactory`, `OssifiableProxy`, `PausableUntil`.
- **IRM**: `lend-irm/src/adaptive-curve-irm/AdaptiveCurveIrm.sol`.
- **Adapters**: `LidoLendVaultAdapter`, `EthereumGeneralAdapter1`.
- **On-chain**: decoded core event logs into a supplier/borrower ledger; confirmed market params, supply cap, oracle wiring, and that no instant-activation router is granted and `activatingLockDuration = 0`.

---

## What makes this fork hard to break (the trust deltas vs vanilla Morpho)

Vanilla Morpho Blue is among the most-audited lending cores in existence; this fork leaves that core's share/asset math, health check, and liquidation untouched except to **insert controller hooks** and **add `settle`**. New trust is placed in exactly six places, and each is conservative by construction:

1. **Controller hooks can only *restrict*.** `LIDO_LEND` calls `marketController.on(id, event, data)` mid-action; the controller may revert or record state, but it cannot alter the amounts core applies. Worst case of any hook bug is a blocked action (DoS) or mis-tracked auxiliary state — never a changed balance.
2. **`settle` is provably value-conservative.** `seizedAssets = borrowSharesₓ.toAssetsDown · SCALE/price` while `borrowAssetsCanceled = borrowSharesₓ.toAssetsUp`. Therefore `seizedAssets·price/SCALE = debt_down ≤ debt_up = borrowAssetsCanceled`. The collateral value leaving the borrower is always ≤ the debt value relieved — settle can never over-seize (borrower is net neutral-to-positive), and the settler pays `borrowAssetsCanceled` of supply for ≤ that in collateral (settler is neutral-to-slightly-negative via rounding). No party extracts value.
3. **Settle touches only the caller's own supply.** Core gates with `require(_isSenderAuthorized(onBehalf))`; a settler can burn only their own (or explicitly authorized) supply shares. Collateral is transferred **last** (CEI-correct in core).
4. **Borrow capacity reads core live.** `active = LIDO_LEND.position(id, borrower).collateral − (dust + activating)`. Because the controller re-reads core's collateral every time (`_positionView`) and only ever *subtracts* non-negative activation buckets, `active ≤ coreCollateral` always holds — there is no stored mirror to desync, so no "phantom collateral" borrow.
5. **Activation buckets only reduce borrowability or mature on a bounded timer.** `seize`/`debit` only shrink the inactive buckets; `sync` matures `activating→active` only after both the unlock time and (quorum OR `maxGuardiansQuorumDelay`) — the intended throttle, bounded so collateral cannot be frozen as un-borrowable forever.
6. **The oracle is a non-manipulable internal rate.** `WstEthRateOracle.price() = WSTETH.getStETHByWstETH(1e36)`; staking cannot move the ratio intra-transaction, so flash-loan/price-manipulation liquidation and settle attacks are inert here.

---

## Ruled-out hypotheses

| # | Hypothesis | Deciding factor (why it fails the bar) | What would change the verdict |
|---|---|---|---|
| H1 | **M‑6**: attacker engineers a bad-debt queue root to block *all* settlement (permanent freeze of illiquid supply). | The bad-debt gate only blocks while the root is `LTV>100%`. To reach `>100%` without liquidation, a position must drift past the 98% LLTV on interest alone; between 98–100% it is liquidatable, and at LLTV 98% the liquidation bonus is positive (~0.6%), so any **large** position is liquidated before becoming bad debt. Only a **dust** position can slip through (gas > bonus) — and dust bad-debt is cleared by a **permissionless `repay` of a few dollars**. Resolution cost ≪ Medium ⇒ griefing/Low, and "bad debt from interest/price" is explicitly out of scope. | A large bad-debt root that is simultaneously unprofitable to liquidate **and** expensive to repay — economically impossible here because size and liquidation-profitability move together. |
| H2 | **L‑26 / I‑21**: ERC‑4626 round-trip or `fallbackExit` CEI violation drains incumbent backing / reenters. | Round-trip loss is **sub-wei** (`_loanDecimalsOffset = 18−18 = 0`; donation defense is `_managedSupplyShares`, not balance). The CEI violation (collateral sent to `receiver` before `_burn` / `_managedSupplyShares -=`) yields no profit: the burn is proportional to collateral seized (NAV-preserving), and the live collateral (wstETH) and loan (WETH) tokens have **no transfer hook**, so `receiver` gets no reentrant control. | A collateral/loan token with an ERC‑777-style transfer hook, or a non-proportional burn. Neither holds on the live market. |
| H3 | **L‑9**: settle via liquidity manipulation. | Toy-oracle dependent; the real oracle is non-manipulable, and post-fix the cut beyond the personal slice is bounded to `borrower == root` ∧ `≤ settleableSupply`. | A manipulable oracle on a future market. |
| H4 | **Phantom-collateral / mirror desync** (borrow against collateral already seized). | `active` is derived from core's **live** collateral (`_positionView` reads `LIDO_LEND.position`), minus only non-negative buckets. `seize` preserves `dust+activating+active = coreCollateral` (given the pre-seize total, which callers pass). `active ≤ coreCollateral` is invariant. | The controller caching its own collateral total instead of reading core — it does not. |
| H5 | **Settle supply theft** (burn a victim lender's supply, take the collateral). | `require(_isSenderAuthorized(onBehalf))` restricts the burn to the caller's own/authorized supply. | A missing or weakened auth check. |
| H6 | **Settle harms a healthy borrower** (forced close of a profitable leveraged position). | Non-opted-in borrowers (no `setSettlementLtv`) have a zero personal slice, so any cut reverts **unless they are the single queue root**; the root can only be settled by the illiquid lender tail, at fair oracle value (borrower net neutral-to-positive). An attacker cannot raise a victim's LTV to force them to the root. | Ability to force an arbitrary victim to max risk-key, or a non-fair-value seizure. |
| H7 | **Queue-ordering manipulation** (fake root to bypass the settle slice gate). | The bad-debt gate (`_isBadDebt`) and the settle amounts both **re-read core** (`_positionView`), not the heap's stored copy; a mis-ordered heap only mis-picks *who* may be force-settled, and settle is value-neutral regardless. | A settle path that trusts heap-stored collateral for value, not ordering. |
| H8 | **Proxy init front-run** (`_unsafeAllowUninitialized()` returns `true`). | The live core/controller/vault/guardian proxies are operating under governance (deposits, active roots) ⇒ `initialize` already ran; `isInitialized` blocks re-init. The window is closed on every deployed proxy. | A deployed-but-uninitialized proxy — none observed live. |
| H9 | **Activation-delay / inflow griefing** (L‑22 split deposits pin everyone's delay at max). | Only delays *fresh* collateral from backing a borrow (the intended behavior, merely at its cap); supply/withdraw/borrow-against-mature-collateral all still work. Keeping inflow high requires keeping capital locked; withdrawing reverses the same-tx inflow. No fund loss/freeze. | A path where pinned inflow freezes *existing* positions or supply. |
| H10 | **Guardian signal abuse** (ban/delay to grief). | All signalling is guardian-only (privileged); audit fixes present (latched ban on prune/unflag, heartbeat syncs frontier, unique delegates, blockhash-validated heartbeats). A guardian acting maliciously is a trusted-role compromise, not an unprivileged exploit. | A guardian privilege reachable by an unprivileged address. |
| H11 | **Exit books** (priority-fee auction withdraws from owner positions). | Not allow-listed on the live market ⇒ inert deployed code. | The books being authorized on a live market. |
| H12 | **IRM / `applyIrmConfig` (L‑24)** | `borrowRate` is router-gated; `applyIrmConfig` is `_checkAuthorized` (owner/manager) — out of scope. | — |
| H13 | **M‑2 banned trusted routers / instant activation** | No instant-activation caller is granted on the live market; `activatingLockDuration = 0`. Moot. | A granted instant-activation router. |
| H14 | **Role / steward boundary** (`RiskStewardDashboard`, `LidoLendOwner`, factory) | Steward levers are tighten-only and re-validated by the controller's `setConfig`; clean role separation; factory `L‑25` concerns off-chain deployment provenance, not an on-chain unprivileged exploit. | A steward lever that loosens risk, or a factory path that rebinds a live market's controller. |
| H15 | **Fork delta** (hooks, `settle`, owner-gated `createMarket`, per-call `DOMAIN_SEPARATOR`, `initialize`) | Diffed against `morpho-blue@1478e9cf`: the delta only adds restrictions and the conservative `settle`; `_hookInProgress` transient lock prevents hook reentrancy; core keeps CEI (interactions last). No new bug in the delta. | — |
| H16 | **No unaudited in-scope deployed code** | Cyfrin reports byte-verification of the deployment (not independently re-verified by this review: only proxy shape, admin and code size were checked on-chain); the four post-audit `lend-markets/src/` oracle files are undeployed; all guardian-daemon changes since the audited commit are outside `src/` (out of scope). | A deployed contract diverging from the audited bytecode. |

---

## Residual risk / honest limitations

- **Off-chain guardian daemon behavior** was reviewed only at the `src/`+`abi/` interface level (the rest is out of Immunefi scope). A logic flaw in the daemon's *off-chain* decision-making could mis-drive the on-chain `GuardianSignals`, but that is (a) out of scope and (b) a trusted-operator concern, not an unprivileged on-chain exploit.
- **Future markets / future deployments** (e.g., the four undeployed oracles, exit books if later authorized, a market with a manipulable oracle or an ERC‑777-style token) could reopen H2/H3/H11. The verdict is specific to the *current* live WETH/wstETH deployment.
- **Live config facts** (LLTV, cap, no instant-activation router, `activatingLockDuration=0`, oracle wiring) are from on-chain reads during this review; a governance change to any of them should prompt re-evaluation of H1/H9/H13.
- This review targeted fund-loss and permanent-freeze classes at the Medium+ bar. It did not attempt gas-grief micro-optimizations or informational issues, which are below the bounty threshold regardless.

---

## Bottom line

The high-value category the engagement flagged — *post-audit unaudited in-scope deployed code* — is **empty**. The remaining surface is the heavily-audited Morpho core plus a set of Lido extensions that are each conservative by construction on the live market. The acknowledged findings that touch this market do not reach Medium once re-derived against the real 98% LLTV and the non-manipulable wstETH rate oracle. No PoC is submitted because no qualifying vulnerability was found; fabricating a marginal finding would waste the reviewers' time and the hunter's credibility.

---

## Addendum: later checks (Easy Track PR#142 and live state)

- **Easy Track factories (PR#142).** All seven Lido Lend factories gate `createEVMScript` with `onlyTrustedCaller`. Market activation is one atomic EVMScript, so there is no attacker window between `createMarket` and the preseed, and `preseedMarket` re-validates at execution. Three Lido Lend factories are registered on mainnet Easy Track. The live `LidoLendPreseeder` (`0x3F10...2c41`) holds 0 WETH, 0 wstETH and 0 ETH. The only pending motion (id 1232) uses a non-Lido-Lend factory. The live core has exactly one `CreateMarket` event, so no other market exists to be activated.
- **Live state (block at time of review).** 8 open borrowers, 925.9 WETH debt, 90.72% utilisation, `hasBadDebt = false`. Four positions sit at 96.6-96.8% LTV against the 98% LLTV and carry about 76% of all debt (one address holds 556 WETH). This is exposure to interest drift and stETH depeg, which the programme excludes as price-driven bad debt. It is not a code defect.
- **Fuzz coverage, stated precisely.** A 20,000-run parametrised settle fuzz (mock tokens and oracle, 98% LLTV, not a mainnet fork) found no case where a settler profits or a borrower is over-seized. A separate 45,000-call stateful run never completed a successful `settle` and so provides no evidence about settle. Bundler3 multicall composition was reviewed statically only and has not been fuzzed.
