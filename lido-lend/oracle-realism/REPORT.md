# Lido Lend: oracle-realism pass (MarketSolvency with the real WstEthRateOracle)

**Result: no finding.** All 9 `MarketSolvency` invariants hold with the deployed `WstEthRateOracle` and the mainnet
WETH/wstETH parameters. That holds at small settings (64 × 128) and at the stock suite's own depth (1000 × 400,
400k calls per invariant), with 0 reverts. The campaign is non-vacuous: 404 liquidations, 94 of them bad debt.

This pivot was the wrong lever, and not only because it came back clean. Two parts of it were wrong:

1. **`TrailingAnchorOracleBase` is not deployed code. It is out of scope.** It is not in `lend-markets@f756655`. It
   was added later on other branches (`a59dfbb`, 2026-11-24, not an ancestor of the deployed commit). The live market's
   price feed (`deployed/mainnet/diffyscan/markets/weth-wsteth/price-feed.yaml` on `main`) lists only `WstEthRateOracle`
   (`0xEA67…59a0` behind proxy `0x20a0…b151`). It was verified from commit `93d4cd0`, which has a `src/` diff of zero
   against `f756655`. So I did not wire it.
2. **The real oracle can only shrink the state space the stock suite fuzzes.** `price() = getStETHByWstETH(1e36)` is
   `1e36 × totalPooledEther / totalShares`. On mainnet that ratio moves only in three ways:
   - an AccountingOracle report (permissioned, about one per 24 h, bounded by the sanity checker);
   - a Lido submit, which only raises the rate, by about 1/totalShares;
   - V3 external-share mint/burn, which leaves the rate fixed up to rounding.

   Nobody can move it inside a transaction. Core `settle` also takes no callback, so the rate cannot be changed
   mid-settle. The mock's arbitrary `setPrice` (a 30–75% crash) already covers more than this. The idea in HUNTING.md
   of "a wstETH rate that moves between `_marketView` reads within one settle" cannot happen against the deployed oracle.

## What actually differs from the stock harness, and was tested

| | Stock `MarketSolvency` | This copy (mainnet reality) |
|---|---|---|
| Oracle | `MockPriceOracle`, random seed price, `setPrice` crash 25–70% | real `WstEthRateOracle` behind `OssifiableProxy` (same steps as `LidoLendDeployer`), reading a Lido share-accounting model |
| Price moves | arbitrary jumps | `lidoReport`: one per 24 h, gain ≤ 10% APR pro rata (sanity-checker limit), loss 1–500 bps; `stake`: rounding creep |
| LLTV / LIF | 0.80 / 1.064 | **0.98 / 1.006** (almost no rounding slack in liquidation) |
| Supply cap | none | 5,000 WETH |
| Activation / settlement config | test defaults | mainnet (2h–8h, 1,000 inflow, slices 100 bps / 10 assets) |
| IRM | default curve | mainnet AdaptiveCurve (stETH APR 2.235%, maxBorrowRate 2×APR) |
| Health math in handler | floor approximation | core-exact (`toAssetsUp` + virtual shares, `mulDivDown`/`wMulDown`) |

Kept on purpose: instant activation for actors, so only one thing changes at a time; the same 8 invariants; and
fail-on-revert. I added `invariant_oracleIsAccountingRate` as a wiring check.

## Results

| Run | Invariants | Calls each | Reverts | Borrows | Loss reports | Liquidations (bad debt) | Lowest price seen |
|---|---|---|---|---|---|---|---|
| small 64 × 128 | 9/9 pass | 8,192 | 0 | 276 | 138 | 14 (4) | 1.009e36 |
| deep 1000 × 400 | 9/9 pass | 400,000 | 0 | 14,834 | 6,080 | 404 (94) | 0.830e36 |

Starting price 1.2444e36. The coverage totals are campaign-wide. They are kept across runs through `vm.setEnv`,
because handler state resets every run and the stock suite only logs the last run.

**A harness gap I hit and fixed.** The first small run also passed 9/9, but with **0 liquidations**. Collateral was
bounded at 1M wstETH while the 5,000 WETH cap bounds debt, so every position sat at a tiny LTV and no loss report could
reach it. I resized collateral to 50–6,000, made half of borrows take the full LLTV room, and made `liquidate` scan
every actor. I also added `test_handlerReachesBadDebtLiquidation`, which proves the path borrow → 3% loss report →
bad-debt liquidation is reachable. Any future "PASS" from a copied suite needs the same coverage check.

## Killed or bounded by this step

- **Intra-transaction rate manipulation against the oracle.** Killed for the reasons in point 2 above.
- **L1 (equal-key heap tie) via the oracle.** The key is `borrowShares × KEY_SCALE / collateral`, with no price in it.
  All positions share one price and one borrow index, so heap order equals LTV order at any price. The oracle cannot
  create or break a tie, so L1 stays a price-independent rounding question.
- **Report lag or depeg.** The rate trails beacon-chain losses until the next report, and it ignores the stETH
  secondary-market price. Exploiting either means bad debt from a price move, or a known risk the docs state outright
  (`docs/specs/markets/eth-steth.md`: "A depeg that does not reduce the accounting rate can therefore make the protocol
  overvalue wstETH… settlement may transfer collateral whose realizable value is below the debt canceled"). Both are
  out of scope.

## Recommended next step (highest leverage)

The real gap between the project's fuzzing and mainnet is the **parameters, not the oracle**. The stock
`VaultConformance` suite, home of the settle invariants (L1/L2), deploys with unmodified `_defaultConfig`: LLTV 0.8
and `sliceFloorAssets: 0`. It does fuzz the supply cap. Mainnet runs LLTV 0.98 and `sliceFloorAssets: 10 ether`.
`VaultHandler` also hard-codes `LLTV = 0.8e18`. Re-run `VaultConformance` at the mainnet `DeployConfig`, with the same
coverage counters, and triage every revert. The slice-floor and 1.006 incentive edges have never been fuzzed together.

## Reproduce (local only, no RPC, no transactions)

```bash
# lend-markets pinned at f756655 with submodules (see setup-local.sh)
mkdir -p repos/lend-markets/test/invariant/realism
cp harness/*.sol repos/lend-markets/test/invariant/realism/
cd repos/lend-markets
forge test --match-path 'test/invariant/realism/*' --offline            # 64x128, ~5 s
forge test --match-path 'test/invariant/realism/*' \
  --match-test invariant_supplyCoversBorrow --offline -vv | grep TOTAL   # coverage totals
# deep: edit the forge-config header to runs=1000 / depth=400 (~5 min for the suite)
```

Toolchain: Foundry 1.5.1, solc 0.8.36. Baseline: the stock `MarketSolvency` passes 9/9 at its own 1000 × 400 settings
in this same workspace.
