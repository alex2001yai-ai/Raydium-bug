# Metric (metricxyz, Immunefi): review findings

**Reviewed:** 2026-12-10. Authorized code review; smart contracts only; nothing sent to any network.
**Repos (cloned read-only):**
- pool-contracts `ddf8ae0`;
- periphery-contracts `5ceaec3`;
- oracle-contracts `411b010` (its `b1ea859` "Deployed sources" commit is dated 2026-12-09, after every audit);
- Known_issues `e7b432d`.

## Verdict

**No finding.** No Critical or High candidate reached the proof-of-concept stage.

The review went first to the code most likely to hide a bug:
- the newest deployed oracle code;
- **PythCompressedOracle and PackedEvmLib, which are in no `audit-*` tag**, so they are deployed but unaudited;
- APP 1.1.1;
- the factory's fee caps and timelock;
- the router's callback authentication.

Each hypothesis was killed by reading the code against the program's impact list. No fork test was written, because no candidate survived the code reading. Nothing is submitted.

## Program facts used

- **Critical:**
  - an oracle accepts an update without a valid Pyth/Chainlink signature, or a compressed push from an unauthorized pusher;
  - direct theft of funds;
  - permanent freezing;
  - insolvency.
- **High:**
  - a bypass of the admin fee caps or the price-provider timelock;
  - an anchored-provider swap outside the band or past its staleness limit;
  - unauthorized use of a protocol role;
  - theft or freezing of yield or royalties;
  - temporary freezing.
- **Out of scope:**
  - trusted roles;
  - pool-admin actions within bounds;
  - malicious or unreasonable pool parameters;
  - oracle data correctness;
  - stalled feeds;
  - third-party price providers, sources and extensions;
  - external routers;
  - MEV;
  - LP market risk;
  - dust below 0.01% and $10.
- **Known fix-pending components** (dupes, including shared root causes): LiquidityAdder, SwapMath, ScheduledMultiplier, multiplier pricing on BNB, the frontend bundle.

## Hypotheses (ranked by impact × plausibility)

| # | Hypothesis | Result | Why |
|---|---|---|---|
| M1 | **PythCompressedOracle (unaudited)** stores bytes that PythLazer did not verify: the payload is parsed before verification, there are several envelopes per call, and the length field may be inconsistent | Killed | The envelope is sliced to exactly `71 + uint16(bytes 69..70)`, the same field PythLazer reads. `keccak(verified) == keccak(payload)` is required. Every write reads from that payload. `PackedEvmLib` checks the length exactly (`6 + 48·ceil(N/4)`), and every block read is bounds-checked against `payload.length`, so nothing is read past the slice into the next envelope |
| M2 | PythCompressedOracle feed-id aliasing (one stored word answers to many ids, each with its own unset price guard) | Killed | `_decodeFeedId` checks the version byte, the reserved bits [111:8], count ≤ 4 and position < count. Non-canonical tuples are never written (`_isCanonical` runs in `_scan`), so they read as `FeedNotFound` |
| M3 | PythCompressedOracle: future, zero or stale timestamps, or a staleness marker, yield a usable price | Killed | Future timestamps past `MAX_TIME_DRIFT` are skipped; writes are monotonic per tuple; marker 3 gives refTime 0, so every staleness check fails; confidence 0xFFFF gives `STALL_SPREAD` |
| M4 | CompressedOracleV1: a push into someone else's namespace (fallback remap, `allowPushers` replay, `updateBySignature` replay across chains, contracts or hash types) | Killed | The namespace is `namespaceRemapping[msg.sender]` or `msg.sender`; a remap needs the pusher's EIP-191 consent with a strictly increasing deadline (single use); signatures bind chainid and the contract; the two hashed structures differ in length (5 vs 4 words); OZ `ECDSA.recover` rejects malleable or zero signers. Sharing a contract pusher is documented in the contract header |
| M5 | CompressedOracleV1 raw-slot writes (`creator<<96 \| slotId`) collide with AccessControl or mapping storage | Killed | Low slots need creator = 0 (impossible as `msg.sender`); hitting a mapping slot needs 88 zero bits in a keccak output |
| M6 | APP 1.1.1 changed the source read to a plain `call` with 2M gas: an attacker who supplies limited gas or makes the source fail gets a tighter fallback quote | Killed | Any source failure returns the `(0, max, 0)` sentinel and `getQuote` reverts `FeedStalled` (fail closed; no fallback to the reference band). The source is curator-chosen (third-party source, out of scope) |
| M7 | APP 1.1.1 dropped the E8-quantum "+1" cover (the header comment says so), so asks fall below the upstream band | Killed | The code still applies `_bandEdge(midNum + 1, …)` for single-feed asks and `midNum + 1` / `midDen + 1` in synthetic mode; only the comments are stale |
| M8 | APP staleness bypass per leg (refTime 0, future, or a knob above the cap) | Killed | `_isStale` rejects 0 and future values; `_applyStaleness` caps at `MAX_REF_STALENESS` (≤ 7 days, immutable) |
| M9 | Factory admin-fee cap bypass (createPool default override, uint24 overflow of the summed fee, cap lowering) | Killed | Each leg is checked against its current cap; sums are ≤ 1e6 and 2e6 and fit uint24; `_updatePoolProtocolFee` clamps admin fees to a lowered cap; hard maxima are constants |
| M10 | Price-provider timelock bypass | Killed | `setPriceProvider` is `onlyFactory`; `execute` requires `block.timestamp ≥ executeAfter`; `type(uint256).max` marks an immutable provider, and huge values overflow and revert on propose (no bypass) |
| M11 | Router callback lets anyone pull a user's approved tokens | Killed | `_requireExpectedCallbackCaller`: transient expected pool plus `FACTORY.isPool`; the payer and token come from transient context set by the user's own call; `nonReentrant` / `whenNotEntered` |
| M12 | Pool `simulateSwapAndRevert` (external, arbitrary prices, caller-supplied `sender`) leaves state behind or opens an oracle read | Killed | It always reverts (all nested state rolls back); `inSwap()` returns 0 for that action, so the gated oracle reads fail; `nonReentrant` |
| M13 | Pool `swap` underpays: balance checked around the callback with the output sent first | Killed | `balanceBefore` is taken after the output transfer and the input delta is required on that token; tokens are distinct |
| M14 | `removeLiquidity` for someone else's position | Killed | `msg.sender == owner` is required; `addLiquidity` for another owner is funded by the caller (a gift, not theft) |
| M15 | LiquidityLadder #69 (post-audit) breaks fund flows | N/A | Depth/quote lens only, built on `simulateSwapAndRevert`; no transfers |
| M16 | Core SwapMath / LiquidityLib rounding extraction | Killed (second pass, fuzz) | See "Second pass" below: six path-independent invariants hold over ~36k stateful fuzz runs; the only residual is a saturating ~1.4e-9 relative difference between one large swap and its split form (LP-favourable, not extractable). SwapMath is also "fix pending", so any shared root cause is a dupe |

## Second pass (local `forge test`, no network)

Pool under test: `pool-contracts@ddf8ae0`, built with `forge build --use 0.8.36` (the pinned 0.8.35 is not installed). Test file: `fork-test/MetricOmmPool.pathInvariants.t.sol`, copied unchanged from `pool-contracts/test/`.

**Method.** An arbitrary pool state is built from a random prefix of up to 30 ops. The ops are swaps by two traders, add/remove by two LPs, and donations. The market is random: price 0.25–4, half-spread 0–5%, spread fee up to 30%, notional fee up to 1%, per-bin extra fees up to 2%. Bins run -3..3. The oracle price is held **fixed**, because a price shock is the documented "known economic behaviour" in `contest-known-issues.pdf`. Each property is then checked from that state.

| Property | Statement | Result |
|---|---|---|
| S1 | pool token balance ≥ binTotals + notional fee + pending admin/protocol fees, after every op | holds |
| S2 | binTotals == sum of per-bin balances, after every op | holds |
| F3 | every LP can fully withdraw after any prefix; S1/S2 still hold after the full exit | holds |
| R1 | a swap, then a swap back of all proceeds, never returns more than was paid (+ dust + 1e-15 relative) | holds |
| R2 | splitting an exact-in swap in two never yields more than the single swap | holds within 5e-9 relative (see below) |
| R3 | exact-out for y never costs less than the exact-in that produced y | holds |
| R4 | exact-in at the cost of an exact-out for y never yields more than y | holds |
| R5 | add/remove never lowers the per-share token amounts of remaining holders of a bin (exact integer check) | holds |
| R6 | add, then immediate remove of the same shares, never returns more than was paid, token by token | holds |

6,000–8,000 runs per property, each over a fresh random state.

**Residuals, quantified.**
- **R3** showed a 686 wei shortfall on 1.4e22 (4.8e-20 relative). This is Q64 price resolution, not exploitable.
- **R2** showed a one-swap versus split difference of 2.6e-12 relative in one case. `MetricOmmPoolSplitScaling` measures it on 3.2e22 token0, split into 1…64 pieces:
  - the gain saturates at about 1.27e14 wei, about 1.4e-9 of the volume;
  - it is **not cumulative** in the number of pieces;
  - the single swap is the one priced slightly in the LP's favour.

  Worth at most roughly a tenth of a cent per $1M traded, so below any fee or gas cost. Not a finding.

**Tooling caveat (my own test bugs, found and fixed).** An early draft asserted "value at the reference price per actor" and "LP bins value non-decreasing across a swap". Both are invalid for this design:
- bins at a positive offset from the reference hold token1 that is valued above the reference;
- inventory skew legitimately moves value between traders;
- this is the documented bin-design behaviour.

Those assertions were removed. An LP-fee probe (`fork-test/MetricOmmPool.lpFeeProbe.t.sol`) confirms that on a fresh pool the LPs' value at the reference rises with every swap in both directions, and that the platform spread fee is carved from the LPs' spread income (by design).

## Coverage

- **Read in full:**
  - PythCompressedOracle;
  - PackedEvmLib;
  - the providers OracleBase;
  - CompressedOracleV1 plus its OracleBase;
  - the AnchoredPriceProvider quote path;
  - MetricOmmPoolFactory (creation, fee, timelock, admin);
  - MetricOmmPool's external surface (liquidity, swap, simulate, collectFees, factory setters).
- **Read in part:** the router callback and transient context; PeripheryPayments.
- **Gap-closure pass 3 (read in full, no finding):**
  - `MetricOmmSimpleRouter`, `MetricOmmSwapRouterBase`, `TransientCallbackPool`, `PeripheryPayments`, `ExternalSwap` + `ExternalSwapExecutor`, `Sequence`/`BoundedReturnData`;
  - `OracleValueStopLossExtension`, `PriceVelocityGuardExtension`, `SwapAllowlistExtension`, `BaseMetricExtension`;
  - `MultiplierOracle` (feed model, adapter allow-list, `_issuerMultiplier` gas/return caps).
  - Why nothing is reportable:
    - **Router payer.** The payer is always `msg.sender` at entry, or the router itself mid-path. Nobody else's approvals can be spent. The callback is bound to the transient pool *and* `FACTORY.isPool`.
    - **Residual router balance.** Same model as Uniswap V3 `sweepToken` / `refundETH`. ETH is paid from `address(this).balance`, not `msg.value`, so there is no multicall `msg.value` reuse.
    - **Permissionless pools.** `createPool` is permissionless, so a factory-registered pool can carry an attacker oracle or extension. It can only hurt a user who routes *through it* (their own tokens, their own path). The multi-hop exact-output `data` blob is pool-echoed. This is "malicious pool parameters" (out of scope) and a frontend-routing issue.
    - **Stop-loss / velocity guard.** The first-touch and remint behaviours are documented as intentional. A drawdown breach only blocks one swap direction. `removeLiquidity` never calls it, so LP exits cannot be frozen.
    - **SwapAllowlist.** It keys on the pool's `msg.sender` (the router). The docs state that allowlisting the router admits every router user.
    - **MultiplierOracle.** The issuer multiplier and pause are trusted by design, and the oracle-data bucket is out of scope.
- **Diffed:** `b1ea859` (deployed sources) against the audited state; periphery `#68` and `#69`.
- **Checked against known issues:** the README table, and the audit list (Zellic ×2, Sherlock ×3).

## UNVERIFIED

- **Deployed bytecode against `contracts/`:** relied on the repo's statement in `b1ea859`; not rebuilt.
- **PythLazer:** the `verifyUpdate` semantics (payload slice, signer expiry) were taken from Pyth's SDK behaviour, not re-read from the deployed contract.
- **Fuzzed but not read line by line:** SwapMath, FeeMath (behaviour covered by S1–S2 and R1–R6 above). LiquidityLib add/remove was read in full.
- **Not reviewed line by line:** ChainlinkOracle, PythOracle/LazerConsumer (third-party oracle data is out of scope), the multiplier params adapters (B20/Robinhood/BStock), core SwapMath/FeeMath (fuzz-only), `MetricOmmSwapQuoter`, and the deployed-bytecode-vs-repo comparison.
