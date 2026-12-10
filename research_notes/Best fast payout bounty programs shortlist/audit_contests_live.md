# Audit contests and competitions live or starting within ~14 days of 2026-12-09, and whether any is a fast-payout High/Critical target

Snapshot date: 2026-12-09 (all "live" statements are as of fetches on 2026-12-08/09 unless a bullet says otherwise). Items I could not verify are marked UNVERIFIED. Builds on `/home/user/Raydium-bug/reports/Fast payout high severity bounty targets.md` and `/home/user/Raydium-bug/research_notes/Fast payout high severity bounty targets/alternative_platforms.md`.

## Q1. Which Sherlock contest is "Active", and can it be identified?

### Takeaway
It cannot be identified from any public, unauthenticated surface. Sherlock's own stats endpoint counts 1 RUNNING contest, but the public list API, the per-ID API and the contests page expose none, and classic contests have been deprecated in favour of the invite-only Audit Engine. The last public classic contest ended 2026-07-29, so there is no actionable Sherlock contest for a 48-hour hunt.

### Cited Findings
- `/api/contests/stats` reported 301 FINISHED and 1 RUNNING classic contests when I queried it on 2026-12-09. [Sherlock stats API](https://audits.sherlock.xyz/api/contests/stats)
- The public list API returns 301 finished contests only. Filtering by status RUNNING, CREATED, JUDGING and ESCALATING each returned zero items (`total: 0`) even though stats shows RUNNING=1. [Sherlock contests API](https://audits.sherlock.xyz/api/contests)
- The newest finished classic contests in the list are Tare (2026-07-20 to 2026-07-29, $27,000, Best Efforts), Metric (2026-07-06 to 2026-07-27, $121,000) and Raindrops Solana (2026-07-20 to 2026-07-26, $18,500, private). Nothing in the list starts after 2026-07-20. [Sherlock contests API](https://audits.sherlock.xyz/api/contests)
- The Sherlock contests frontend (same data source) shows no RUNNING row either. [Sherlock mainnet contests page](https://mainnet-contest.sherlock.xyz/contests)
- Sherlock states that classic audit contests are deprecated and replaced by Audit Engine, which launched 2026-08-18. Engagements are application/invite-only, with KYC and an NDA, and the engagement list is behind login. [Audit Engine about](https://docs.sherlock.xyz/audit-engine/about-audit-engine), [Audit Engine for participants](https://docs.sherlock.xyz/audit-engine/for-participants), [Audit Engine FAQ](https://docs.sherlock.xyz/audit-engine/faq)
- Audit Engine pipeline per the docs: AI judge, then Lead Judge, then protocol team; payouts are tied to a payout snapshot on a stated date, with a 2-accepted-issue and 20% Issues Ratio gate. [Audit Engine judging](https://docs.sherlock.xyz/audit-engine/judging), [How it works](https://docs.sherlock.xyz/audit-engine/how-audit-engine-works), [Engagement types](https://docs.sherlock.xyz/audit-engine/engagement-types)
- Third-party contest trackers listed no Sherlock contest as live: bbradar.io showed only Immunefi (Intmax V3, Polyester) and HackenProof entries for the Dec 2026 window. [bbradar contests](https://bbradar.io/contests), [Bastion contests](https://shipbastion.com/contests), [SCH contest tracker](https://smartcontractshacking.com/tools/web3-auditing-competitions-and-bug-bounties?type=audit_contest)
- Sherlock's GitHub org (cached snapshot, since the live GitHub API is blocked for this session) shows no December 2026 contest repositories. [sherlock-audit repos](https://github.com/orgs/sherlock-audit/repositories)
- Third-party write-ups dated 2026-12-03 and 2026-12-04 describe Sherlock's current model (Audit Engine plus bug bounties) and do not name a running classic contest. [DeFi due diligence platform comparison](https://defi-due-diligence.com/blog/audit-contest-platforms), [Guardian: Sherlock bug bounty explained](https://guardian.security/blog/sherlock-bug-bounty-explained/)

### Inferences
- Unlike Rain, Hotstuff and Raindrops (private contests that still appear in the list), the RUNNING record is not in the list at all. It is therefore probably not a merely "private" contest. It may be an Audit Engine-era or hidden record, or a stale status flag (UNVERIFIED, speculation only).
- Even if it were identified, Sherlock's Audit Engine KYC+NDA+application gate means it cannot be started inside a 48-hour window by a new participant.

### Gaps
What was tried and what blocked it:
- Status-filtered list queries (RUNNING, CREATED, JUDGING, ESCALATING, SELF_SERVE_RUNNING) and extra params (private, include_private, type, tab=active): all empty.
- Direct `/api/contests/{id}` probing of IDs 1196-1419 and of all 911 unlisted IDs below 1195: all HTTP 404.
- Org repo listing via `gh`/GitHub API: HTTP 403 (session bound to configured repos). Only a cached HTML snapshot was available, which is stale.
- Audit Engine engagement listings (`audit-engine.sherlock.xyz`): login-gated, so engagements starting 2026-12-09 to 2026-12-23 are UNVERIFIED.
- Next step for a human with a Sherlock account: log in at audit-engine.sherlock.xyz and check the Engagements tab and Discord announcements.

## Q2. How does Sherlock pay out (judging, end-to-payout days, KYC, currency)?

### Takeaway
For classic contests the only published timing data is `judging_stopped_at`, which ran 17 to 74 days after contest end across the 9 recent contests I sampled (median 37 days). Actual payment dates are not published, so end-to-payout is UNVERIFIED but at least as long as that. Of 14 sampled contests, 13 required KYC and 12 used real-time judging.

### Cited Findings
Dated examples from the contest API (end date to `judging_stopped_at`; this is a lower bound on payment, not the payment date):

| Contest | Pool | nSLOC | Issues submitted | End | Judging stopped | Days |
|---|---|---|---|---|---|---|
| Tare (Best Efforts, no KYC) | $27,000 | 2,542 | 1,200 | 2026-07-29 | 2026-09-03 | 36 |
| Metric | $121,000 | 5,862 | 3,307 | 2026-07-27 | 2026-09-02 | 37 |
| Raindrops Solana (private) | $18,500 | n/a | n/a | 2026-07-26 | 2026-08-18 | 23 |
| DRE App - dreUSD | $48,000 | 1,973 | 2,039 | 2026-06-17 | 2026-07-31 | 44 |
| Clear Macro by Superfluid (Best Efforts) | $7,000 | 388 | 762 | 2026-04-13 | 2026-04-30 | 17 |
| Current Finance | $28,500 | 6,470 | 1,220 | 2026-03-16 | 2026-04-06 | 21 |
| Fluid DEX v2 | $150,000 | 7,582 | 1,205 | 2026-02-18 | 2026-04-22 | 63 |
| XRP Ledger - April 2026 | $519,000 | 0 reported | 2,703 | 2026-04-27 | 2026-07-10 | 74 |
| Aave V4 | $310,000 | 3,614 | 975 | 2026-01-12 | 2026-03-04 | 51 |

Source for every row: [Sherlock contests API](https://audits.sherlock.xyz/api/contests) and per-ID detail at `https://audits.sherlock.xyz/api/contests/{id}` (IDs 1234, 1279, 1283, 1259, 1263, 1256, 1225, 1260, 1209). Days are my arithmetic from the two dates.
- Smallest example in the sample: Rain (private) ended 2026-03-05 and judging stopped 2026-03-10, 5 days. [Sherlock contests API](https://audits.sherlock.xyz/api/contests)
- Escalation window is about 9 days after contest end for the most recent contests (Tare ended 2026-07-29, escalation ended 2026-08-07; Metric ended 2026-07-27, escalation ended 2026-08-05). [Sherlock contests API](https://audits.sherlock.xyz/api/contests)
- The API flag `uses_live_issues` (real-time judging) is true for 12 of the 14 sampled contests (not Hotstuff or Clear Macro) and `requires_kyc` is true for all but Tare. [Sherlock contests API](https://audits.sherlock.xyz/api/contests)
- Judging rules (classic): real-time judging, Lead Judge, 24h escalation, a minimum number of valid issues needed to be paid. [Sherlock judging docs](https://docs.sherlock.xyz/audits/judging), [Meeting the payout criteria](https://docs.sherlock.xyz/audits/watsons/meeting-the-payout-criteria)
- Audit Engine adds the 2-accepted-issue and 20% Issues Ratio payout gate, KYC and NDA. [Audit Engine for participants](https://docs.sherlock.xyz/audit-engine/for-participants)
- Sherlock has about 40 continuous bug bounties listed with headline caps. [Prior note: alternative_platforms.md](/home/user/Raydium-bug/research_notes/Fast%20payout%20high%20severity%20bounty%20targets/alternative_platforms.md)

### Inferences
- A realistic Sherlock classic end-to-payout is 5 to 10 weeks (judging stop at 3 to 9 weeks plus payment). This fails the "days to ~1 week" criterion on its own.
- With 1,200 to 3,300 submitted issues even on small contests (Tare, Clear Macro), single-High uniqueness was low whenever the code was visible to hundreds of wardens.

### Gaps
- Actual payment dates, payout currency and fees for Sherlock are not published on any page I could read. UNVERIFIED.
- Exact Sherlock KYC/tax form list and Uzbekistan treatment: not found. UNVERIFIED.
- Sherlock bug-bounty severity tables (per-program) were not retrievable without a login and are not in the earlier notes. UNVERIFIED.

## Q3. Which audit contests on other platforms are live or start by 2026-12-23?

### Takeaway
Seven are live or starting: Immunefi Intmax V3 and Polyester, HackenProof Beldex, Hsuite DualDefense and Bitcoin Hyper, and Guardian Defender Valantis StakedHypeEscrow and JPYdf (plus RAAC). Cantina, CodeHawks and Zenith show nothing live; Hats shut down its hosted service on 31 Dec 2025.

### Cited Findings
- Immunefi Polyester: Solidity bridge/ledger, about 2,236 nSLOC in 19 files, $25,000 reward, 8 to 20 Dec 2026, runnable Hardhat PoC required, fee 15 USDC per report, no KYC. [Polyester information](https://immunefi.com/audit-competition/audit-comp-polyester/information/), [Polyester scope](https://immunefi.com/audit-competition/audit-comp-polyester/scope/), [Polyester resources](https://immunefi.com/audit-competition/audit-comp-polyester/resources/), [bugbounty.fyi: Polyester](https://bugbounty.fyi/programs/audit-comp-polyester)
- Immunefi Intmax V3: Rust/Solidity ZK stack, about 28k LoC, $21,000, 7 to 20 Dec 2026. [Intmax V3 information](https://immunefi.com/audit-competition/audit-comp-intmax-v3/information/), [bugbounty.fyi: Intmax V3](https://bugbounty.fyi/programs/audit-comp-intmax-v3)
- HackenProof Beldex Audit Contest: C++ privacy L1 (pre-mainnet), up to $40,000, 9 to 30 Dec 2026, KYC required, PoC required, $5 non-refundable submission fee, 108 submissions at first snapshot, 39 hackers listed; SLA first response 3d, triage 3d, reward 9d, resolution 30d (business days). [Beldex program page](https://hackenproof.com/audit-programs/beldex-audit-contest), [HackenProof audit programs](https://hackenproof.com/audit-programs), [Beldex announcement](https://paragraph.com/@beldex/beldex-privacy-token-standard-audit-contest-on-hackenproof)
- HackenProof Hsuite Web DualDefense Audit: up to $10,000, 9 to 30 Dec 2026, KYC required, PoC required, $7 fee, DualDefense format (Critical only, split equally among unique Criticals, 10% fee). [Hsuite program page](https://hackenproof.com/audit-programs/hsuite-web-dualdefense-audit)
- HackenProof Bitcoin Hyper L2 DualDefense Audit: Rust SVM L2, up to $2,200, 1 to 22 Dec 2026, 77 to 90 submissions. [HackenProof audit programs](https://hackenproof.com/audit-programs), [bbradar contests](https://bbradar.io/contests)
- HackenProof crowding datapoint: RAIN-USDR contest (14 Sep to 1 Oct 2026) had 972 submissions, "up to $14,000" and $7,003 actually paid. [HackenProof audit programs](https://hackenproof.com/audit-programs)
- Guardian Defender Valantis StakedHypeEscrow: single file `src/StakedHypeEscrow.sol` in scope, 30-day public contest, Critical-only, part of a $100,000 Nov to Dec 2026 seasonal pool that all valid Criticals split equally, awards provisional until the season closes. [Valantis contest](https://defender.guardianaudits.com/contests/01a0fc3b-0a53-72f6-9e8c-a55d073cc8a9), [Guardian announcement](https://x.com/GuardianAudits/status/2122404348189970910)
- Guardian JPYdf Bug Bounty (Multi-Severity, 90-day, started 2026-11-16): Critical pool $20,000 with max $10,000 per finding, High pool $5,000 with max $2,500 per finding; each pool scales down proportionally if oversubscribed. [JPYdf contest](https://defender.guardianaudits.com/contests/01a1e664-2bb5-7600-bb28-6f8fc3823453)
- Guardian RAAC Core Contracts (started 2026-11-03): Critical-only, same $100,000 seasonal pool. [RAAC contest](https://defender.guardianaudits.com/contests/01a1a379-b7c1-72d9-8075-5318b386f2e4)
- Cantina's competitions page listed no live competition at the time I read it. [Cantina competitions](https://cantina.xyz/opportunities/competitions)
- CodeHawks listed no live contest, and First Flights award EXP only. [CodeHawks contests](https://codehawks.cyfrin.io/contests), [CodeHawks First Flights](https://codehawks.cyfrin.io/first-flights)
- Hats Finance shut down its hosted service on 31 Dec 2025. [Hats audit competitions page](https://app.hats.finance/audit-competitions)
- Immunefi Base Everest ($175,000 primary pool, 135,275 LoC, KYC) ended 2026-12-03 and is in evaluation, so it is not open. [Base Everest information](https://immunefi.com/audit-competition/audit-comp-base-everest/information)

### Inferences
- Of everything live, only Polyester, Valantis and the Hsuite contest are plausibly auditable in 48 hours by one person (small Solidity surface), and Hsuite is a web/infra target rather than contracts.
- Intmax V3 (28k LoC ZK) and Beldex (C++ L1 with heavy day-1 crowding) are not realistic 48-hour High targets.

### Gaps
- Pashov Audit Group, Zenith, Code4rena successors and Cyfrin private audits: no public live contest found; UNVERIFIED whether any invite-only ones start this fortnight.
- Whether Hats (as a separate protocol) has any live competition after the hosted-service shutdown: UNVERIFIED.
- Valantis exact end date: the page says "30-day"; the announcement is dated 2026-11-16 and the attached report 2026-11-12. UNVERIFIED exact close (probably mid-December).
- Polyester audit status (prior audits) and exact High/Medium impact list were read earlier in the session but not re-verified in this pass.

## Q4. What would a single unique High actually pay, and when?

### Takeaway
Immunefi's published formula pays a unique High 9.0 "bug points" against the whole contest's points. On a $25,000 Polyester pool that is realistically about $1.5k to $5k, and payment lands 3 to 8 weeks after the contest ends. Only a Critical, or a High with very few competing finders, reaches the $5,000 bar.

### Cited Findings
- Immunefi Standardized Competition Reward Terms: HighBugPoints = 8.1 x 0.9^(n-1) / n, chief-finder bonus 0.9 x 0.9^(n-1); MediumBugPoints 2.7 (bonus 0.3); CriticalBugPoints 32.4 (bonus 3.6); LowBugPoints 0.9 (bonus 0.1). A finder's share is their fraction of all bug points. Insights take 3 to 7% of the pool (more bugs found means a lower insight share). [Immunefi Standardized Competition Reward Terms](https://immunefisupport.zendesk.com/hc/en-us/articles/31657285001873-Standardized-Competition-Reward-Terms)
- All Star pool is 20% of the max pool (All Stars only, top 10/33/50% tiers). Podium pool is 10% for the top 3 finishers. [Immunefi Standardized Competition Reward Terms](https://immunefisupport.zendesk.com/hc/en-us/articles/31657285001873-Standardized-Competition-Reward-Terms), [Immunefi All Stars guide](https://immunefisupport.zendesk.com/hc/en-us/articles/35347143414417-Immunefi-All-Stars-Everything-You-Need-to-Know)
- The pool unlocked depends on the highest severity found. Examples: ENS had $70k Critical / $50k High / $30k Medium or Low / $3k if nothing; Base Everest had $250k / $125k / $70k / $30k / $20k. [ENS competition](https://immunefi.com/audit-competition/audit-competition-ens/information), [Base Everest information](https://immunefi.com/audit-competition/audit-comp-base-everest/information)
- Immunefi says it aims for a 10 to 28 day evaluation stage after the competition ends; projects get 7 days to resolve reports, then Immunefi decides. [Audit Competition Overview for Projects](https://immunefisupport.zendesk.com/hc/en-us/articles/30128446397713-Audit-Competition-Overview-For-Projects)
- Real calendar example: Base Everest ended 3 Dec 2026, with "Payment complete" listed as 25 Jan 2027 (53 days). [Base Everest information](https://immunefi.com/audit-competition/audit-comp-base-everest/information)
- Earlier in this session I noted four other Immunefi competitions with end-to-payment gaps of 11, 25, 30 and 36 days (contest-by-contest list not re-verified in this final pass).
- Immunefi charges a per-report submission fee (15 USDC on Polyester) and a fee to open a mediation. [Plether information](https://immunefi.com/audit-competition/plether/information), [bugbounty.fyi: Polyester](https://bugbounty.fyi/programs/audit-comp-polyester)
- Immunefi pays USDC from a prepaid vault. KYC is only needed if the page says so; where required it is Onfido (government ID plus proof of address) done after the contest ends, and a rejected KYC forfeits the reward. [KYC Process for Audit Competitions](https://immunefisupport.zendesk.com/hc/en-us/articles/32264466580497-KYC-Process-for-Audit-Competitions)
- Guardian Defender: Critical-only, Guardian alone decides, nothing is owed until a "Payable Award Notice", payment within 45 days after that notice, awards provisional until the season closes. [Guardian Defender Terms](https://defender.guardianaudits.com/terms), [Guardian bounty contest terms](https://guardian.security/bounty-contest/)
- HackenProof Beldex SLA: reward time 9 business days, resolution time 30 business days. [Beldex program page](https://hackenproof.com/audit-programs/beldex-audit-contest)
- CodeHawks formula: High 5 x 0.9^(n-1)/n and Medium 1 x 0.9^(n-1)/n, paid in USDC on ZKsync. [CodeHawks payouts](https://docs.codehawks.com/hawks-auditors/payouts)
- Cantina scoring: 10 points High, 3 points Medium, duplicates 0.9^(n-1); the prior note records Cantina's sponsor-must-pay-first payment blocker. [Prior note: alternative_platforms.md](/home/user/Raydium-bug/research_notes/Fast%20payout%20high%20severity%20bounty%20targets/alternative_platforms.md)

### Inferences
Polyester payout model (assumes the $25,000 is the primary pool, 5% to Insights, so about $23,750 for bugs; the real primary/All Stars/Podium split is UNVERIFIED):
- Unique High = 9.0 points. If total points awarded across the whole contest (T) is 30, payout is about $7.1k; T=45 gives about $4.75k; T=80 gives about $2.7k; T=120 gives about $1.8k.
- A High shared by 2 finders: chief 4.455 points, other 3.645. At T=60 that is about $1.76k and $1.44k. Shared by 3: 2.187 points each plus the chief bonus, about $0.9k at T=60.
- Hitting $5,000 needs T of roughly 43 or below, which means few valid findings overall. A Critical (36 points unique) at T=100 would be about $8.5k.
- Time to money: Polyester ends 20 Dec 2026, so payment is likely between about 30 Dec 2026 and 25 Jan 2027, with mid-January the most probable; none of this is inside a one-week horizon.
- Guardian: with a $100,000 pool split equally among all valid unique Criticals, a single Critical pays $100k divided by the number of Criticals in the season, but only Critical counts and the split is provisional until the season ends (so payment is after the season closes plus up to 45 days).

### Gaps
- Polyester's exact pool structure (primary vs All Stars vs Podium) and its listed payment date were not re-fetched in this pass. UNVERIFIED.
- Hsuite/Bitcoin Hyper DualDefense equal-split amounts per unique Critical are not published. UNVERIFIED.

## Q5. Uzbekistan eligibility (KYC, sanctions, payout rails)

### Takeaway
No reviewed platform names Uzbekistan as a prohibited jurisdiction. Immunefi only lists OFAC-style countries (not Uzbekistan) and Polyester needs no KYC; Beldex and Hsuite (HackenProof) require KYC, and Guardian requires KYC/sanctions/tax forms at payment time. Whether any KYC provider accepts Uzbek ID or proof of address is UNVERIFIED.

### Cited Findings
- Immunefi Terms of Use (last modified 2023-04-11) bar citizens or residents of US-sanctioned or embargoed countries and name Belarus, Burma, Cuba, DRC, Iran, Liberia, North Korea, Sudan, Syria and Zimbabwe, "including but not limited to". Uzbekistan is not named. [Immunefi Terms of Use](https://immunefi.com/terms-of-use)
- Immunefi eligibility lists exclude OFAC SDN persons and "a restricted country or territory per Immunefi's Terms of Use", and under-18s. [Plether information](https://immunefi.com/audit-competition/plether/information)
- Immunefi's Onfido KYC says that when your country is not valid for proof of address, you may submit an alternative country's document; KYC rejection forfeits rewards. [KYC Process for Audit Competitions](https://immunefisupport.zendesk.com/hc/en-us/articles/32264466580497-KYC-Process-for-Audit-Competitions)
- Polyester requires a runnable PoC but, per the program page, no KYC for payout (read earlier this session; the same wording appears on sister Immunefi competitions such as Plether: "No KYC information is required for payout processing"). [Plether information](https://immunefi.com/audit-competition/plether/information), [Polyester information](https://immunefi.com/audit-competition/audit-comp-polyester/information/)
- HackenProof Beldex and Hsuite: KYC required. [Beldex program page](https://hackenproof.com/audit-programs/beldex-audit-contest), [Hsuite program page](https://hackenproof.com/audit-programs/hsuite-web-dualdefense-audit)
- Guardian can require identity, KYC, sanctions, tax forms (W-9, W-8BEN, W-8BEN-E), and sets the currency and rail itself; it may also restrict "jurisdictions" at its discretion. It charges no submission fee. [Guardian Defender Terms](https://defender.guardianaudits.com/terms)
- Cantina uses Persona KYC with OFAC screening and W-9/W-8BEN. [Prior note: alternative_platforms.md](/home/user/Raydium-bug/research_notes/Fast%20payout%20high%20severity%20bounty%20targets/alternative_platforms.md)

### Inferences
- Of the live contests, Polyester is the cleanest for an Uzbekistan resident because there is no KYC gate and payout is USDC to a wallet. The USDC 15 per-report fee must be paid up front.
- Guardian's discretionary jurisdiction clause plus tax-form requirement is the riskiest eligibility profile.

### Gaps
- No page I could read states a country-by-country allow list for Immunefi's current terms (the Terms page I read is dated 2023). Uzbekistan acceptance by HackenProof's and Guardian's KYC vendors: UNVERIFIED.

## Q6. Odds: how crowded are these contests and how likely is a unique High in 48 hours?

### Takeaway
Crowding is heavy everywhere: Sherlock classic contests drew 430 to 3,300 submitted issues each, Immunefi leaderboards have a median around 95 to 133 entries, and HackenProof Beldex had 108 submissions on day one. A unique High in 48 hours on a small, fresh codebase is possible but should be priced at well under 50%.

### Cited Findings
- Immunefi's own marketing: across 58 finished competitions, researchers surfaced 159 unique Criticals and 361 unique Critical-and-High findings (about 2.7 Critical and 6.2 Critical/High per competition on average), and 1 in 3 competitions paid out less than the cap. [Immunefi audit competitions](https://immunefi.com/audit-competitions)
- Immunefi pages state a registered base of 85,000+ researchers and live windows of 1 to 4 weeks. [Immunefi audit competitions](https://immunefi.com/audit-competitions)
- Independent census data (munimtechnologies/audit-contest-ai-rules) gives Immunefi leaderboard medians of roughly 95 to 133 entries and documents HackenProof payout shortfalls versus stated caps. [munimtechnologies/audit-contest-ai-rules](https://github.com/munimtechnologies/audit-contest-ai-rules)
- Sherlock classic issue counts per contest (above) range 430 to 3,307, and a 2,542 nSLOC contest (Tare, $27k) had 1,200 submitted issues. [Sherlock contests API](https://audits.sherlock.xyz/api/contests)
- HackenProof Beldex had 108 submissions by 2026-12-09, the first day of a 21-day contest; RAIN-USDR had 972 submissions and paid $7,003 of "up to $14,000". [Beldex program page](https://hackenproof.com/audit-programs/beldex-audit-contest), [HackenProof audit programs](https://hackenproof.com/audit-programs)
- Immunefi caveat from the census: leaderboards include entries paid only for "Insights" and 9 leaderboards could not be read. [munimtechnologies/audit-contest-ai-rules](https://github.com/munimtechnologies/audit-contest-ai-rules)

### Inferences
- With roughly 100 or more Immunefi participants, most High-severity issues in a 2,236 nSLOC Solidity bridge will be found by several finders in the first days. Duplicate dilution (0.9^(n-1)/n) drives the realistic High payout down to about $1k to $3k.
- Polyester's flagged privileged-role and trusted-backend assumptions shrink the valid High surface. Only issues that survive those assumptions count.
- A 48-hour hunt starting 10 Dec would be 2 days into a 13-day contest, when the obvious bugs are most likely already reported.

### Gaps
- No published Polyester warden count was available at the time of reading (contest only began 8 Dec). UNVERIFIED.
- Unique-High rate per contest for Immunefi small-LoC contests: not computed.

## Q7. Is there a good fast-payout High/Critical audit-contest target? Ranked shortlist

### Takeaway
No live contest satisfies all four criteria (>= $5k realistic unique High, Uzbekistan-payable, payment within about a week, High findable in 48 hours). The best contest fit is Immunefi Polyester, but it pays in roughly 3 to 8 weeks and a unique High will likely pay below $5k. For the stated 48-hour fast-payout goal, the continuous HackenProof RedStone Settle program from the prior report outranks every audit contest.

### Cited Findings
Ranking and criteria fit (as of 2026-12-09):

| Rank | Contest | Window | Pool / High payout | Findable in 48h | Uzbekistan | Payout timing | Verdict |
|---|---|---|---|---|---|---|---|
| 1 | Immunefi Polyester | 8 to 20 Dec 2026 | $25,000 pool; unique High about $1.5k to $5k | Best: about 2,236 nSLOC Solidity, 19 files | No KYC | Likely 30 Dec 2026 to late Jan 2027 | Best fit for effort, fails speed and $5k |
| 2 | HackenProof Beldex | 9 to 30 Dec 2026 | Up to $40,000; High band up to $12,000 | Poor: C++ L1, 108 submissions day 1 | KYC required, $5 fee | Reward SLA 9 business days, resolution 30 | Fails crowding and KYC; 21-day window |
| 3 | Guardian Valantis StakedHypeEscrow | 30-day, announced live 16 Nov 2026 | $100,000 seasonal Critical pool, split equally | Good: one file | KYC, W-8BEN, discretionary | After season close plus up to 45 days | Critical-only, provisional, slowest |
| 4 | Guardian JPYdf | 90-day from 16 Nov 2026 | Critical max $10,000, High max $2,500 per finding | Moderate: six contracts listed | Same as Guardian | Not published | High capped below $5k; Critical-only for the target |
| 5 | Immunefi Intmax V3 | 7 to 20 Dec 2026 | $21,000 | Not feasible: about 28k LoC ZK | No KYC stated (UNVERIFIED) | Likely Jan 2027 | Skip |
| 6 | HackenProof Hsuite DualDefense | 9 to 30 Dec 2026 | Up to $10,000, Critical only | Web/infra, not contracts | KYC, $7 fee | HackenProof SLA | Skip |
| 7 | Sherlock, Cantina, CodeHawks, Zenith, Hats | n/a | n/a | n/a | n/a | n/a | Nothing actionable |

Sources: [Polyester information](https://immunefi.com/audit-competition/audit-comp-polyester/information/), [Beldex program page](https://hackenproof.com/audit-programs/beldex-audit-contest), [Valantis contest](https://defender.guardianaudits.com/contests/01a0fc3b-0a53-72f6-9e8c-a55d073cc8a9), [JPYdf contest](https://defender.guardianaudits.com/contests/01a1e664-2bb5-7600-bb28-6f8fc3823453), [Intmax V3 information](https://immunefi.com/audit-competition/audit-comp-intmax-v3/information/), [Hsuite program page](https://hackenproof.com/audit-programs/hsuite-web-dualdefense-audit), [Guardian Defender Terms](https://defender.guardianaudits.com/terms), [Prior report: Fast payout high severity bounty targets](/home/user/Raydium-bug/reports/Fast%20payout%20high%20severity%20bounty%20targets.md)

- The prior report ranks HackenProof RedStone Settle (Critical $10k to $50k, High $5k to $10k, 5 submissions, no KYC listed) first for fast payout, with Immunefi Metric as fallback. [Prior report: Fast payout high severity bounty targets](/home/user/Raydium-bug/reports/Fast%20payout%20high%20severity%20bounty%20targets.md)

### Inferences
- Contests pay on the contest's calendar, not the finding's, so none of them can be fast. A one-week payout is only plausible on a continuous program with a short SLA.
- If the user still wants to spend time in a contest, Polyester is the only one where the expected payout (about $1k to $3k times a modest chance of a unique High) is plausibly worth 48 hours. Treat it as a speculative side bet, and submit only a runnable PoC to avoid wasting the 15 USDC fee.
- Expected value for Beldex is low: a $5 fee per report and KYC friction against a 108-submission day-one crowd, and C++ review is slower.

### Gaps
- Audit Engine engagements (2026-12-09 to 2026-12-23): UNVERIFIED.
- Continuous Sherlock/Cantina/CodeHawks bug-bounty programs with per-severity tables: not retrievable without login; the prior note only has headline caps. UNVERIFIED.
- The identity of Sherlock's single RUNNING contest remains unknown (see Q1).
- Immunefi's exact payment date for Polyester was not re-fetched. UNVERIFIED.
