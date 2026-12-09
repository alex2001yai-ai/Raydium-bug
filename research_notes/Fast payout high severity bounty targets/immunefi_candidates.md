# Immunefi Smart-Contract Bounty Candidates — 48-Hour Target Shortlist
Research date: 2026-12-09. Dataset: 153 cached Immunefi programs fetched 2026-12-08 (`/tmp/claude-0/s/564085083255/scratchpad/imm/bounties.json`), cross-checked against live `immunefi.com/bug-bounty/<slug>/information/` and `/scope/` pages.

## Method
1. Loaded all 153 entries, kept the 144 not paused, then the 126 tagged `programType: "Smart Contract"`.
2. Note: the `tags.featured: "Launched Recently"` tag is **not a useful signal** — every single one of the 126 active smart-contract programs carries it (confirmed by cross-tab), including Sky (live since 2022-02-10). It appears to track "recently updated/refreshed on the site," not true launch recency. Real freshness was instead computed from each program's own `launchDate` field.
3. Built two candidate lists from the raw data: (a) programs with `launchDate` within ~200 days of 2026-12-09, and (b) programs ranked by `performanceMetrics.totalPaidAmount` ÷ days-since-launch ("payout density"), as a proxy for an active, bug-rich surface vs. a long-picked-over one.
4. Live-verified the top ~15 candidates on their Immunefi `/information/` (reward table + audits) and `/scope/` (assets + impacts) pages via Firecrawl scrape, reading actual dollar Critical/High minimums (not just `maxBounty`), audit dates, and asset counts.

## Hard-filtered out (High severity minimum < $5,000) — do not pursue despite other attractive signals
These looked promising on freshness/scope grounds but fail the user's explicit $5,000 High-minimum requirement once the real reward table was checked (maxBounty in the cached JSON is misleading on its own):
- **Zama** (`immunefi.com/bug-bounty/zama/`) — launched literally today (2026-12-08, 0 days old), no KYC… wait, KYC *required*, scope only 9 assets. But High tier is **Max $25,000 / Min $2,000** — well under $5k. Also no dated "Audits" table at all on the Immunefi page (just references to a GitHub `security-audits` repo as a known-issues source), which is otherwise a great "unaudited surface" signal — if the reward floor were higher this would be the #1 candidate.
- **Intuition** — High tier **Max $5,000 / Min $2,500**.
- **DAWN USD.infra Vault** — High is a flat **$3,500**.
- **Gearbox** — High tier **Max $6,000 / Min $3,000**.
- **Horizen** (ZEN staking) — High is a flat **$3,000** (Critical min is $5,000, but that's Critical, not High).
- **Royco** — the smart-contract severity table on the live page shows **only a Critical row** ($50k–$250k); no explicit smart-contract High tier is defined at all, so it cannot be confirmed to meet the $5k High-minimum requirement.

## Ranked Shortlist (met all hard constraints: live/active, Smart Contract program, High min ≥ $5,000)

### 1. Metric — `immunefi.com/bug-bounty/metric/`
- **Max bounty:** $500,000. **Critical:** min $50,000 / max $500,000 (20% of funds at risk). **High:** min $10,000 / max $50,000.
- **KYC:** Not required. **Pay-to-submit:** yes (small fee, not a blocker).
- **Launch:** 10 November 2026 — **29 days old**. Last updated 20 Nov 2026.
- **Scope size:** Very small — only **4 assets in scope** (pool/factory, oracle, extension, router contracts on ETH + BSC).
- **Audit status:** Two completed audits on record — Zellic (28 June 2026) and a Sherlock audit contest (completed 9 October 2026). Critically, the program's own text states: *"We're launching this bug bounty alongside our mainnet deployment"* — i.e., this is the contracts' **first live mainnet deployment**, roughly a month after the Sherlock contest ended, so any code changes made between contest-end and mainnet-launch are unaudited by definition. Known-issues doc explicitly says Sherlock contest results "include a lot of issues that are known as well," implying the contest already surfaced plenty of findings on this exact codebase — a sign of a young, actively-trafficked, not-yet-fully-hardened AMM design ("active pools" with custom/adaptive pricing).
- **Rationale:** Best 48-hour target in the set — brand-new mainnet code, tiny 4-asset scope a single reviewer can fully internalize, no KYC friction, and a comfortable $10k–$500k reward range.

### 2. Lido Lend — `immunefi.com/bug-bounty/lido-lend/`
- **Max bounty:** $2,000,000. **Critical:** min $20,000 / max $2,000,000 (10% of funds at risk). **High:** min $5,000 / max $100,000.
- **KYC:** Not required.
- **Launch:** 27 November 2026 — **12 days old**, the freshest program in this list with a meaningful reward floor.
- **Scope size:** 6 assets — Core, Interest-Rate-Models, Markets, Guardian-Daemon repos, plus the deployed-contracts list. Built on a **fork of Morpho Blue**.
- **Audit status:** 4 audits, all completed in the 3 weeks before launch — Cyfrin (25 Oct 2026, core), MixBytes (8 Nov 2026, guardian-daemon SDK), Cyfrin (15 Nov 2026, deployment verification), MixBytes (15 Nov 2026, easy-track factories). Known-issues exclusions also point to the separate, well-trodden Morpho Blue/Morpho-IRM/Bundler3 audit repos. This is a thoroughly-audited base (Morpho Blue itself is one of the most reviewed lending primitives in DeFi) with a thin, very recently-audited layer of Lido-specific glue on top (guardian daemon, IRM, markets) — the glue code is exactly where fork-specific logic bugs tend to hide and is the newest, least battle-tested part of the stack.
- **Rationale:** Extremely fresh (12 days live, essentially zero public scrutiny time yet), huge reward ceiling, reputable team (Lido DAO) — best risk-adjusted pick after Metric, though the thoroughness of the pre-launch audits somewhat lowers the odds vs. a truly unaudited program.

### 3. Rysk Finance — `immunefi.com/bug-bounty/rysk-finance/`
- **Max bounty:** $150,000. **Critical:** min $50,000 / max $150,000. **High:** min $10,000 / max $50,000.
- **KYC:** Required (name/address/government ID before payout; auditors and Rysk-affiliated people excluded).
- **Launch:** 3 December 2026 — **6 days old**.
- **Scope size:** 27 assets — on-chain options protocol (covered calls/puts) on **HyperEVM and Ethereum**: the V12 "Gamma" cores + operator/MMarket contracts, plus "Rysk Premium" dual-asset physical-settlement vaults. Larger and more complex than the others on this list (RFQ auctions, physical option settlement, cross-chain duplication of the same contracts on two chains).
- **Audit status:** 7 audits, all by a single firm, **Trust Security**, spanning July 2025 – 1 September 2026 (most recent: "Physical Vaults," 1 Sep 2026) — roughly a 3-month gap before the 3 Dec 2026 launch. 5 **acknowledged-but-unfixed** medium-severity issues are explicitly documented on the page (first-depositor share inflation, withdrawal-queue starvation, oracle price-mode immutability, etc.), which is useful both as "known issues you can't resubmit" and as evidence the audit process keeps turning up real findings on this codebase. Single-auditor coverage (no second firm's eyes) is a mild red flag for audit quality/diversity.
- **Rationale:** The freshest "real" candidate after Zama (which fails the dollar floor); strong reward floor; options/derivatives settlement logic is inherently bug-prone. Scope is on the larger side for 48 hours — a reviewer should focus on the newest piece (Physical Vaults / Lean Gamma, the most recently audited and most recently added component) rather than trying to cover all 27 assets.

### 4. GMTrade — `immunefi.com/bug-bounty/gmtrade/`
- **Max bounty:** $100,000. **Critical:** min $15,000 / max $100,000. **High:** min $5,000 / max $15,000.
- **KYC:** Not required.
- **Launch:** 6 July 2026 (~156 days old), but **last updated 27 November 2026** (12 days ago), indicating active ongoing scope/code changes.
- **Scope size:** Small — 6 assets, Solana/Rust programs.
- **Audit status:** One audit, by **Zenith**, completed 17 March 2026, covering the `gmx-solana` program (a **Solana/Rust port of GMX V2**, whose original design and audits are all Solidity/EVM). Porting an EVM perps design to Solana's account model is exactly the kind of translation work that introduces logic bugs the original GMX audits never could have caught, and only one Solana-specific audit firm has reviewed the port.
- **Rationale:** No KYC, small/comprehensible scope, meets the reward floor, and the "EVM-design-ported-to-Solana" angle is a genuine source of likely-unique bugs not covered by GMX's own extensive audit history. Reward ceiling is the lowest of the top 4, which is the main knock against it.

### 5. Raydium — `immunefi.com/bug-bounty/raydium/`
- **Max bounty:** $505,000. **Critical:** min $50,000 / max $505,000 (10% of funds at risk). **High:** min $5,000 / max $40,000.
- **KYC:** Not required.
- **Launch:** 25 April 2023 (long-running, ~3.5 years) — **not** a freshly-launched program, included instead on the "frequent payout / bug-rich surface" track.
- **Scope size:** Large — **74 assets in scope** (Solana AMM: classic AMM v4, CLMM, Hybrid AMM/CPSwap, Launchpad, staking, etc.). Too broad to review exhaustively in 48 hours.
- **Payout history:** `performanceMetrics.totalPaidAmount` = **$3,488,000** total paid — the highest payout-density in the dataset among non-trivial-scope programs (~$2,636/day averaged over the program's lifetime), implying either very large individual payouts or a steady cadence of valid findings. Last updated 27 November 2026 (12 days ago), so scope/code is still actively changing.
- **Audit status:** No dated "Audits" table is shown on the Immunefi information page itself, but the rewards section explicitly excludes known findings from three named third-party reviews (Ottersec for CLMM; Kudelski, Ottersec, and MadShield for the Hybrid AMM), meaning those specific modules have been reviewed — but there is no visible audit disclosure for the original AMM v4 or for Launchpad/staking additions.
- **Rationale:** Exceptional historical track record of real, frequent payouts (the single best evidence in this dataset of an "active, bug-rich surface") and no KYC — but the 74-asset scope is the opposite of "small and comprehensible." **48-hour strategy if pursued:** narrow immediately to whichever module was most recently added/changed (check the `Added on` dates in the live Scope tab) rather than attempting the whole surface. Note: the working directory for this task is literally named "Raydium-bug," suggesting this program may already be a known focus — flagging it here for completeness and because it objectively has the strongest payout track record in the dataset.

### 6. Threshold Network (tBTC) — `immunefi.com/bug-bounty/thresholdnetwork/`
- **Max bounty:** $100,000. **Critical:** min $6,500 / max $100,000. **High:** flat $6,500.
- **KYC:** Not required.
- **Launch:** 28 April 2023 (long-running) — included on the payout-density track ($775,058 total paid, ~$587/day).
- **Scope size:** Large — **32 assets** spanning Ethereum, Arbitrum, Base, StarkNet, and Sui (tBTC bridge/mint infra across many chains).
- **Audit status:** 7 formal audits, all completed Sept–Nov 2025 (Certora, MixBytes, Thesis Defense ×4) — now over a year old relative to today. More interestingly, the Known-Issues log shows **Trail-of-Bits-flagged items being fixed as late as 11 August 2026** (e.g., "TOB-TBTCACEXT-30"), which is good evidence that professional review of this surface is ongoing and still finding real issues, i.e., the surface hasn't gone stale even though the last formal dated audit is >1 year old.
- **Rationale:** No KYC and a genuine history of recent, real findings (as late as a few months ago), but the 32-asset, 5-chain scope is too broad for a focused 48-hour pass unless narrowed to one chain/module (e.g., the Sui or StarkNet ports, which are the newest and least battle-tested relative to the original tBTC v2 Solidity contracts).

### 7. Paxos Labs — `immunefi.com/bug-bounty/paxos-labs/`
- **Max bounty:** $500,000. **Critical:** min $10,000 / max $500,000. **High:** min $5,000 / max $10,000 (narrow band).
- **KYC:** Required.
- **Launch:** 20 October 2026 (~50 days old).
- **Scope size:** 15 assets (two protocols: Transit, a cross-chain stablecoin-swap RFQ system, and PAXGy, a tokenized-gold yield vault).
- **Audit status:** Extremely heavy — **19 separate completed audit reports** from 2024 through 28 August 2026, across at least 6 different firms (0xMacro, Spearbit, Pashov, Zellic, yAudit, Guardian), with nearly every sub-module (boring-vault, withdraw-queue, fee-modules, CCIP teller, transit-station, etc.) independently reviewed one or more times. The newest audit (CCIP Teller, 28 Aug 2026) is ~2 months before launch.
- **Rationale:** Meets the dollar floor and has a manageable scope, but this is one of the most continuously and diversely audited codebases in the dataset — the probability of an undiscovered bug surviving 19 rounds of review from 6 different firms is comparatively low. Ranked near the bottom despite technically qualifying.

### 8. sBTC — `immunefi.com/bug-bounty/sbtc/`
- **Max bounty:** $250,000. **Critical:** min $25,000 / max $250,000. **High:** min $5,000 / max $25,000.
- **KYC:** Required.
- **Launch:** 2 July 2026 (~159 days old).
- **Scope size:** Small — 5 assets (Bitcoin-backed asset bridge; Rust, Clarity, and Bitcoin Script, powered by Stacks).
- **Audit status:** No dated audit table shown on the Immunefi page itself; known-issues instead point to `docs.stacks.co` audits and, notably, **two prior Immunefi "Attackathons"** (Stacks I and Stacks II) — dedicated, intensive multi-researcher review events whose findings are now baked in as known issues. This means the code has already had at least two rounds of concentrated adversarial review beyond a normal audit.
- **Rationale:** Meets the dollar floor with a small, focused scope, and the **Rust/Clarity/Bitcoin-Script stack is a niche skillset** that filters out most Solidity-only bounty hunters — a genuine edge for a reviewer with that background. However, two prior Attackathons plus ongoing formal audits make this one of the more heavily-scrutinized small programs in the set; ranked low for a generalist Solidity reviewer, higher for a Bitcoin/Clarity specialist.

### 9. 1inch – Smart Contracts — `immunefi.com/bug-bounty/1inch-SmartContracts/`
- **Max bounty:** $500,000. **Critical:** min $30,000 / max $500,000. **High:** min $10,000 / max $30,000.
- **KYC:** Required.
- **Launch:** 11 June 2026 on paper (~180 days), last updated 23 Nov 2026 (16 days ago).
- **Scope size:** Small — 7 assets ("applies only to the latest tag/releases").
- **Audit status:** A single consolidated link to `github.com/1inch/1inch-audits` ("All audits," completed 10 June 2026, the day before program launch) — 1inch is one of the longest-running, most heavily-reviewed DeFi aggregators on Immunefi, with **6 sibling programs** (Infrastructure, Aqua, Aqua Improvement, Web, Wallet, Business) and years of continuous audit/bounty exposure.
- **Rationale:** Technically satisfies every hard constraint (dollar floor, small scope, active) but 1inch's maturity and sheer accumulated scrutiny make it the least likely codebase in this list to yield a fresh Critical/High in a 48-hour window. Included for completeness, ranked last.

## Summary Table

| Rank | Program | Slug | Max Bounty | Critical Min/Max | High Min/Max | KYC | Scope (assets) | Launch Age | Audit Signal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Metric | `metric` | $500,000 | $50,000 / $500,000 | $10,000 / $50,000 | No | 4 | 29 days | New mainnet code, contest findings already surfaced |
| 2 | Lido Lend | `lido-lend` | $2,000,000 | $20,000 / $2,000,000 | $5,000 / $100,000 | No | 6 | 12 days | 4 audits just before launch; glue code around Morpho Blue |
| 3 | Rysk Finance | `rysk-finance` | $150,000 | $50,000 / $150,000 | $10,000 / $50,000 | Yes | 27 | 6 days | Single-firm audits; 5 acknowledged open issues |
| 4 | GMTrade | `gmtrade` | $100,000 | $15,000 / $100,000 | $5,000 / $15,000 | No | 6 | ~156 days (updated 12d ago) | 1 audit; EVM→Solana port risk |
| 5 | Raydium | `raydium` | $505,000 | $50,000 / $505,000 | $5,000 / $40,000 | No | 74 | ~3.5 yrs | $3.49M paid historically; best payout density; huge scope |
| 6 | Threshold Network | `thresholdnetwork` | $100,000 | $6,500 / $100,000 | flat $6,500 | No | 32 | ~3.5 yrs | $775k paid; ToB fixes as recent as Aug 2026; 5-chain scope |
| 7 | Paxos Labs | `paxos-labs` | $500,000 | $10,000 / $500,000 | $5,000 / $10,000 | Yes | 15 | ~50 days | 19 audits, 6 firms — heavily picked over |
| 8 | sBTC | `sbtc` | $250,000 | $25,000 / $250,000 | $5,000 / $25,000 | Yes | 5 | ~159 days | 2 prior Attackathons; niche Rust/Clarity skillset |
| 9 | 1inch Smart Contracts | `1inch-SmartContracts` | $500,000 | $30,000 / $500,000 | $10,000 / $30,000 | Yes | 7 | ~180 days | Mature, 7-program family, years of scrutiny |

## Excluded (High severity minimum below $5,000 — fails hard constraint)
| Program | Slug | High Severity | Why otherwise interesting |
|---|---|---|---|
| Zama | `zama` | Max $25,000 / **Min $2,000** | Launched literally today (2026-12-08); no dated audit table; would be #1 if the floor were higher |
| Intuition | `intuition` | Max $5,000 / **Min $2,500** | Launched 8 Jul 2026, small scope, no audit table found |
| DAWN USD.infra Vault | `dawn` | **Flat $3,500** | Unusually transparent known-issues disclosure; hybrid on/off-chain Solana+BNB design |
| Gearbox | `gearbox` | Max $6,000 / **Min $3,000** | Long-running, only 2 assets in scope, but reward floor too low |
| Horizen (ZEN staking) | `horizen` | **Flat $3,000** | Minimal new code atop an audited Tally/ScopeLift Staker base; Critical min is $5,000 but High is not |
| Royco | `royco` | **No High tier defined** for Smart Contract | Only a Critical row ($50k–$250k) is shown; cannot confirm a qualifying High reward |

## Key Findings vs. the Research Questions

**Unaudited or partially-unaudited scope:**
- **Metric** is the clearest case: the program explicitly launches "alongside our mainnet deployment," meaning this is the first live exposure of this exact code, about a month after its last formal review (a Sherlock contest).
- **Lido Lend** is the opposite pattern — very recently and thoroughly audited (4 reports in the 3 weeks before launch) — so "fresh" here means "fresh exposure to the public," not "unaudited."
- **Zama** has no visible dated audit table at all on Immunefi (excluded only on the reward floor, not on audit grounds) — worth a mention as the single clearest "zero visible audits" case in the whole shortlist, for completeness, even though it fails the $5k constraint.
- **GMTrade** is a Solana/Rust port of an EVM design (GMX V2) with only one audit of the port itself — the translation work, not the original design, is the likely bug source.

**Frequent-payout / bug-rich surfaces (vs. picked-over):**
- **Raydium** ($3.49M total paid) and **Threshold Network/tBTC** ($775k total paid) show the clearest evidence of sustained, repeated valid findings over multi-year lifetimes — but both carry large (32–74 asset), multi-chain scopes that undercut "comprehensible in 48 hours."
- **Paxos Labs** and **1inch** are the opposite case: long audit histories (19 and ~multi-year/7-program respectively) with much less evidence of an ongoing discovery pipeline — read as "heavily picked over," not "bug-rich."

**Combination of ≥$5k High, no/low KYC, small scope:**
- **Metric** (no KYC, 4 assets) and **GMTrade** (no KYC, 6 assets) best satisfy this triple intersection.
- **Lido Lend** (no KYC, 6 assets) is close behind, with a far larger reward ceiling but more pre-launch audit coverage.

**"Launched Recently" / launchDate in the last ~1–3 months:**
- Confirmed launch dates within ~90 days of 2026-12-09: **Zama** (0 days, excluded on reward floor), **Rysk Finance** (6 days), **Lido Lend** (12 days), **Metric** (29 days), **Paxos Labs** (50 days). The Immunefi `tags.featured: "Launched Recently"` badge itself is not a reliable recency signal (see Method, point 2) and should not be used on its own.

**Programs disclosing many prior valid reports as evidence of a yielding surface:**
- **Raydium**'s "Total paid $3.5M" badge and **Threshold Network**'s "Total paid $775k" badge are the two clearest on-page disclosures of this kind in the shortlist. **sBTC**'s two completed Immunefi "Attackathons" (contest-style multi-researcher events) are a related but distinct signal — they show the surface *has* yielded findings before, which cuts both ways: evidence of a historically bug-rich surface, but also evidence that much of the obvious surface is now already picked over.

## Gaps / Caveats
- I did not independently clone or line-count any GitHub repositories (out of scope per the task's reconnaissance-only constraint and tool budget); "scope size" above is Immunefi's own `Total Assets in Scope` asset/repo count, not a verified line-of-code figure. Treat asset counts as a rough complexity proxy only.
- I did not exhaustively verify every one of the 126 active smart-contract programs' live reward tables — only the ~15 highest-signal candidates from the launchDate/payout-density screen were checked live. Enzyme Finance, Olympus, Sushiswap, Compound, Gnosis Chain, Ankr, Gnosis, Yearn, and several other high-density or high-maxBounty programs from the initial screen were deprioritized and not individually re-verified; they are plausible but unconfirmed next candidates if the top 9 are exhausted.
- I could not determine, from the Immunefi pages alone, the precise commit/tag that was last audited vs. the current HEAD of each in-scope repo (i.e., true "lines of new code since last audit") without cloning each repo and diffing against the audit-report dates — this would be the natural next step before committing 48 hours to any one program.
- Immunefi's `tags.featured: "Launched Recently"` field is unreliable/non-discriminating in this dataset (see Method); any future automated screen should rely on `launchDate` and `updatedDate` directly, not this tag.
