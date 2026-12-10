# RedStone Settle (HackenProof): SNAP review findings

**Reviewed:** 2026-12-10. Authorized, read-only review of smart contracts only.
**Method:** I read the source and ran local Foundry fork tests at mainnet block **26597998**. I sent no transactions and contacted no one.

## Verdict

**No finding.** No Critical, High or Medium survived testing.

- SnapMidas: 20 hypotheses tested and all killed. Nineteen fork tests pass (two of them fuzz tests, 256 runs each).
- SnapOpenEden: holds $0 and is paused. Its live logic is identical to the pinned commit. No fund-loss impact is possible today.
- One **informational scope note**: the live SnapMidas runs code that is **not** at the in-scope pinned commit (details below). It is not a vulnerability. Nothing is submitted; this file goes to the human.

## Targets and funds (read via eth_call at block 26597998)

| | SnapMidas `0xdEEF55CD…292Fe` | SnapOpenEden `0x4e8e4360…4a734` |
|---|---|---|
| Live impl | `0x0c433265…4a157`, upgraded at block 26586968 (2026-12-08 17:29 UTC) | `0x357dd084…cf9aa`, upgraded at block 26486443 (2026-11-24) |
| Logic vs pinned `f06cfcc` | **Differs** (newer, unpublished) | Identical (0 logic lines changed) |
| Owner / pendingOwner | `0xF439…a2Ba` / 0 | `0xbA32…6d30` / 0 |
| Paused | no | **yes** |
| Vault V2 shares (gtUSDCp) | 17,477.84 shares ≈ **18,272.32 USDC** | 0 |
| RWA held | 1,231.71 mTBILL ≈ $1,331 (feed 1.0811) | 0 |
| **Funds total** | **≈ $19.6k** | **$0** |
| Listed asset | mTBILL: feed `0x0563…2E5b` (8 dec), discount 1 bps, maxAge 864000 s, maxExposure 18,500e18, exposure 1,231.71e18, maxPrice 1.11, minPrice 1.07 | — |
| Roles | pausers = [`0x9E7a…F5e8`], redeemers = [`0xa316…b6Ae`] | pauser `0x2cfD…45fb`, redeemer `0x5454…4595` |

**Severity thresholds on these funds:**
- **Critical:** more than 50% of funds and at least $10k stolen in one transaction (more than $9.8k here), or an ownership/upgrade takeover at any fund level.
- **High:** more than 25% and at least $5k (here at least $5k).
- **Medium:** more than 10% and at least $2k (here at least $2k); also an unpause by a non-owner, a sale past a safeguard, or freezing.

## Findings

None at Critical, High or Medium.

### Informational scope note: the live SnapMidas is not the pinned code

- **Facts:**
  - The SnapMidas proxy was upgraded to `0x0c43…a157` on 2026-12-08, after the program's last update (Dec 7).
  - The verified source (Sourcify, solc 0.8.24, viaIR) differs from `f06cfcc`. Changed lines after normalization: SettleNativeAtomicProvider 120, RedeemingSnap 49, SnapMidas 26, Storage 5.
  - The previous impls (`0x9472…`, `0x6292…`) were logically identical to the pin.
- **What changed:**
  - `Asset.minPrice` was added (a price floor).
  - Pausing moved from a single pauser to an `EnumerableSet pausers`; the old slot was kept as `legacyPauser`.
  - The redeemer immutable became an `EnumerableSet redeemers` at a fresh ERC-7201-style slot.
  - `whenNotPaused` now guards every owner/redeemer function.
  - Ceil rounding was added in `_perRwaUnits` (this fixes known issue REDS-7).
  - `depositHeld` now goes through `_fundVault`.
- **Why it is not a vulnerability:**
  - The storage layout is append-only. Live values are consistent:
    - exposure = accounted = balance = 1,231.71e18;
    - minPrice ≤ maxPrice;
    - both role sets have one entry;
    - legacyPauser equals the current pauser and is no longer consulted.
  - Every safeguard was re-tested on the live code (H1, H5–H10).
- **Why it still matters:** the in-scope commit no longer describes what holds the funds. A triager would need to confirm whether the new code is in scope. This belongs in a scope question to the program, not in a bug report.

## Hypotheses (ranked by value at risk × prior plausibility)

| # | Hypothesis | Result | Evidence |
|---|---|---|---|
| H1 | The 2026-12-08 upgrade (unaudited code) corrupts accounting or roles: struct append, `pauser`→`legacyPauser`, new sets | **Killed** | `test_postUpgradeStateIsSane`; the layout diff is append-only |
| H2 | `sell()` pays more than feed × (1 − discount): decimals or rounding in `_quote`/`_value` | **Killed** | `testFuzz_sellPaysAtMostFeedMinusDiscount` (256 runs) matches the exact formula; never above fair value; SNAP's vault value falls by at least the payout |
| H3 | Splitting a sale into many small sales extracts rounding | **Killed** | `testFuzz_splitSalesNoGain` (256 runs, 2–20 parts) |
| H4 | The public can sell RWA that sits on SNAP unsold (a donation, or mTokens Midas returned) | **Killed** | `test_surplusNotSellableByPublic`: `sell` pulls `amountIn` and checks the balance delta; `sellReceived` is filler-only (and REDS-3 / out of scope) |
| H5 | maxPrice is bypassed by rounding (REDS-7) | **Killed** (fixed live) | `test_guard_maxPriceBoundary`: one feed unit above the cap reverts |
| H6 | The new minPrice floor is bypassed by rounding | **Killed** | `test_guard_minPriceBoundary` (floor rounding, against buying) |
| H7 | A stale, future-dated, zero or negative feed answer is accepted | **Killed** | `test_guard_staleFeed`, `_futureTimestampFeed`, `_negativeAndZeroPrice` |
| H8 | The depeg check is bypassed (stable off peg, stale stable feed) | **Killed** | `test_guard_depeg`: ±30 bps and a stale feed both revert `DEPEG` (fails closed) |
| H9 | maxExposure is bypassed | **Killed** | `test_guard_maxExposure` (exactly at the cap passes; one more reverts) |
| H10 | An unauthorized pause or unpause: is the legacy pauser still honoured, can a pauser unpause? | **Killed** | `test_access_nonOwner` |
| H11 | An ownership takeover or unapproved upgrade: re-initialise the proxy or impl, UUPS on the impl, a stale pendingOwner | **Killed** | Proxies `_initialized=1`; impls `_initialized=type(uint64).max`, owner 0; pendingOwner 0 on both; `test_access_implementationLocked`; `_authorizeUpgrade` is onlyOwner |
| H12 | A redeemer extracts funds (`redeemAtMidas` beyond `accounted`, `withdrawERC20`, `fundVault`) | **Killed** | `test_redeemerCannotExtract`; `midasVault` is owner-set; a malicious redeemer is out of scope |
| H13 | Reentrancy through the RWA's or the vault's callbacks during `sell` | **Killed** | `nonReentrant` (transient) on every mutating path; mTBILL has no hooks; payout comes last |
| H14 | Morpho Vault V2 share-price or `forceDeallocate` griefing makes SNAP overpay shares | **Killed** | `withdraw` burns ceil shares (checked in H2); `forceDeallocate` needs the owner's allowance; Morpho is out of scope |
| H15 | `maxAmountIn`/`vaultLiquidity` misestimate and lose funds | **Killed** | View-only; `test_sellMaxAmountIn` sells the full capacity at the correct price |
| H16 | A sanctioned seller sells through a contract | Known | REDS-1 (only the caller and tx.origin are checked); `test_guard_sanctions` confirms the direct check |
| H17 | Approval theft: SNAP pulls tokens from someone other than `msg.sender` | **Killed** | Only `safeTransferFrom(msg.sender, …)` exists; no other pull |
| H18 | SnapOpenEden: theft or freezing | **N/A** | $0 held and paused; logic equals the pin; the ownership/upgrade paths are as in H11 |
| H19 | `depositHeld` → `_fundVault` (no try/catch) blocks redemption | Killed / out of scope | Redeemer-only; a delay without loss is out of scope |
| H20 | Lowering maxPrice below minPrice, or other admin misconfiguration | Out of scope | Owner-only; correction functions never count |

**Known issues checked:**
- REDS-1…7 (SNAP_KNOWN_ISSUES.md). REDS-7 is now fixed in the live code.
- NM-1163 §6.1–6.10. §6.2 (the Midas fee left in `filed`) is acknowledged. §6.9 (maxPrice zero after an upgrade) is not triggered: maxPrice is set.
- NM-1102 (STAR/SnapSolver, out of scope).

## How to reproduce

```bash
cd redstone-settle/fork-test     # foundry.toml + SnapMidasFork.t.sol (forge-std in lib/)
FORK_URL=<archive RPC> forge test --match-contract SnapMidasForkTest -vv --fuzz-runs 256
# 19 passed; 0 failed (RESULT.txt)
```

## Coverage

- **Read in full (deployed and pinned):**
  - SettleNativeAtomicProvider;
  - SettleNativeAtomicProviderStorageV1;
  - RedeemingSnap;
  - SnapMidas;
  - SnapOpenEden (pinned = deployed).
- **Diffed:** the live impl against the two previous impls and against the pin.
- **Read:** SNAP_KNOWN_ISSUES and both NM audit PDFs.
- **Live state read:**
  - owners, pending owners, init slots, pausers and redeemers;
  - asset config, accounted, balances;
  - the feed, the stable feed, vault liquidity.
- **Every permissionless entry point was exercised:**
  - `sell`;
  - `pause` (the access check);
  - `sellReceived` (the access check);
  - `quote`, `maxAmountIn`, `vaultLiquidity`;
  - `initialize` and `upgradeToAndCall` on the proxy and the impl;
  - `acceptOwnership`.

## UNVERIFIED

- **The `fillers` mapping was not enumerated** (free RPC log ranges are capped). The program states there is no filler on mainnet, and `isFiller(attacker)` is false on the fork.
- **Bytecode-to-source match:** relied on Sourcify verification of `0x0c43…` and `0x357d…`; no local recompilation.
- **Midas redemption-vault behaviour** (fees, rejection, returns) was only reviewed against the NM-1163 description. It was not exercised on the fork; it is redeemer-only and out of scope.
- **The mTBILL/USD feed's correctness** is out of scope. maxAge is 10 days, which only lets a stale (normally lower) NAV be used, so it does not create an overpayment.
