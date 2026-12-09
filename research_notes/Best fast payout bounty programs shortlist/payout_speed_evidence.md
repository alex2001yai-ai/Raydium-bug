# Real, dated submission-to-payment timelines for smart-contract bug bounties (as of 2026-12-09)

Reliability labels used below: FIRST-HAND (the researcher or protocol team wrote it, with dates), SECONDHAND (someone relaying), MARKETING (platform or vendor promotional post), SLA (policy text, not an observed outcome), UNVERIFIED (could not be confirmed). Evidence is 2025-2026 unless a date says otherwise. This builds on `Fast payout high severity bounty targets.md` and `research_notes/Fast payout high severity bounty targets/payout_speed.md` (Immunefi SLA, mediation timing, "Med. Resolution Time" analysis, vault analysis) and does not repeat them except where needed for context.

## (a) Which program was behind Immunefi's 2026-11-25 post about "mrcryptocurrency" paid $10,000 four days after submitting with 100 credits?

### Takeaway
The program is not findable from public sources: Immunefi's post does not name it and the researcher's profile hides it ("Programs secured: Private"). Treat the "4 days" as an unverifiable marketing claim, not as evidence for any specific program.

### Cited Findings
- The claim (MARKETING): Immunefi's X post of 2026-11-25 says "mrcryptocurrency, a junior whitehat, joined @immunefi in November. He spent 100 credits to submit a bug, and four days later he was paid his first bounty, $10,000, and earned 100 credits on top of it." It names no program and no severity ([Immunefi on X](https://x.com/immunefi/status/2125574231727730708)).
- The profile (FIRST-HAND platform data): 2 BBP reports (1 Low, 0 Medium, 1 High, 0 Critical), 0 audit-competition reports, total earnings $10,298, all-time rank 1166th, "Programs secured: Private" ([Immunefi profile](https://immunefi.com/profile/mrcryptocurrency/)). The same page showed a member-since date of Nov 13, 2026 (read via search excerpts; a direct fetch returned HTTP 403).
- Credits context: credits launched 2 Nov 2026 and each credit equals $1 of submission fee, earned back on valid, duplicate and private-known-issue reports ([Immunefi credits post](https://immunefi.com/blog/company-announcement/immunefi-credits/)).
- A candidate program only (UNVERIFIED): Metric launched on Immunefi on 10 Nov 2026 with a $10,000 High minimum, and Immunefi said its first bounty was paid about 10 days after launch for a Medium bug to FluffyWaggon, not to mrcryptocurrency ([Immunefi on X](https://x.com/immunefi/status/2124889208003465392), [Metric program page](https://immunefi.com/bug-bounty/metric/information/)).

### Inferences
- The $10,000 payment most likely corresponds to the one High report on the profile, since the Low would not pay $10,000 (the total of $10,298 implies a ~$298 second payout). This is arithmetic, not confirmation.
- Timing bounds: joined Nov 13 and was paid before the Nov 25 post, so submission fell roughly between Nov 13 and Nov 21 and payment between Nov 17 and Nov 25. Immunefi's own post is the only source for the 4-day figure.
- Because Immunefi chose to publicize this, it is probably a best case, not a typical case.

### Gaps
- What was tried: fetching the profile (403, used search excerpts instead), the profile achievements page, the X post, Immunefi ecosystem updates, Metric program and community pages, and searches for mrcryptocurrency across X, Reddit, Medium and Discord mirrors. None named the program or gave the submission date.
- Not possible to confirm the program, severity, submission date or payment date. Do not cite Metric as the answer.

## (b) What first-hand dated submission-to-payment reports exist across Immunefi, HackenProof, Cantina, Sherlock, Intigriti, HackerOne crypto and direct protocol programs?

### Takeaway
Dated, named, first-hand Critical/High cases are rare and cluster at about 8 to 25 days from submission on Immunefi (Lido 8 days is the best verified), while governance-gated, token-paid or negotiated cases run from about 5 weeks to 7 months. No dated first-hand timeline was found for HackenProof, Cantina, Sherlock bounties, Intigriti or HackerOne crypto.

### Cited Findings
Immunefi (submission to payment):

| Program / researcher | Severity, amount | Dates | Interval | Reliability |
|---|---|---|---|---|
| Unnamed (mrcryptocurrency) | probably High, $10,000 | submitted ~Nov 13-21 2026, paid before Nov 25 2026 | 4 days | MARKETING, program UNVERIFIED ([X](https://x.com/immunefi/status/2125574231727730708)) |
| Lido CSVerifier | High | reported 26 Jun 2025, confirmed 27 Jun, "Payment made to WH" 4 Jul 2025 | 8 days (7 days after confirmation) | FIRST-HAND protocol post-mortem ([Lido forum](https://research.lido.fi/t/security-disclosure-post-mortem-csverifier-weak-validation-of-the-historical-block-gindex-user-funds-remain-safe/10466)) |
| Avail SP1 Vector | severity not stated | submitted 7 Jan 2025, escalated 8 Jan, validity acknowledged 15 Jan, payout initiated 21 Jan, fully paid 24 Jan 2025 | ~17 days | FIRST-HAND protocol advisory ([Avail advisory](https://github.com/availproject/security-advisories/blob/main/2025-03-13-SP1-Vector.md)) |
| ENS (researcher write-up) | Medium, 252.60 USDC | submitted 14 Sep 2026, paid 9 Oct 2026 | 25 days | FIRST-HAND ([Medium](https://medium.com/@anandvashishtha/how-i-earned-252-60-usdc-from-an-ens-bug-a31c8a253f5f)) |
| Alchemix V3 | Critical, nearly $300k | reported June 2026, escalated in ~3 hours, confirmed ~2 weeks, paid July 2026 | ~3-5 weeks | MARKETING (vendor case study) ([Immunefi](https://immunefi.com/case-studies/alchemix/)) |
| Hydration | Critical, $500k | reported 18 Jun 2025, fix in ~7 hours, payout needed OpenGov ratification | at least ~8 days after decision; payment date UNVERIFIED | FIRST-HAND governance ([referendum 119](https://hydration.subsquare.io/referenda/119), [referendum 164](https://hydration.subsquare.io/referenda/164)) |
| Hydration community | various | Hydration's own forum says Immunefi payouts were "delayed for over a month in some cases" | >30 days | FIRST-HAND governance post ([SubSquare #238](https://hydration.subsquare.io/posts/238)) |
| Sky | Critical tier up to $100k | submitted 23 Jun 2026, fix 21 Jul, payout "authorized" in the 3 Sep 2026 post | authorization at most ~72 days after submission; payment date UNVERIFIED | FIRST-HAND forum ([Sky forum](https://forum.skyeco.com/t/post-mortem-for-immunefi-bug-report-82775/28214)) |
| Vesu | Critical | reported 23 May 2025, fixed 28 May 2025 | payment date not stated | FIRST-HAND ([Vesu docs](https://docs.vesu.xyz/security/disclosures-report/rounding-convention-bug-disclosure)) |
| Scroll | contract bug | reported 22 Apr 2025, emergency upgrade 25 Apr 2025 | payment date not stated | FIRST-HAND ([Scroll forum](https://forum.scroll.io/t/report-scroll-mainnet-emergency-upgrade-on-2025-04-25/666)) |
| Raydium cp-swap | Critical, $505,000 USDC | reported 10 Mar 2025 | payment date not stated | Immunefi blog ([Raydium review](https://immunefi.com/blog/all/raydium-liquidity-drain-bug-fix-review)) |
| Superfluid | Critical (program max $200k) | reported 3 Sep 2025 | negative: preliminary deal of $60-80k upfront, rest streamed over 12+ months | FIRST-HAND forum ([Superfluid forum](https://forum.superfluid.org/t/security-council-disclosure-of-immunefi-bug-bounty-report-of-september-3rd-2025/1208)) |
| Unnamed web/app program | Critical, $5,000 in native token | submitted Dec 2025, confirmed July 2026 | ~7 months; token lost ~50% USD value | FIRST-HAND Reddit, program unnamed ([r/bugbounty](https://www.reddit.com/r/bugbounty/comments/1v5t3i4/7month_triage_delay_on_immunefi_caused_a_50_loss)) |
| Unnamed project (Habr) | Critical | submitted 10 Mar 2026, no project response at 50+ days | slow, unpaid at time of writing | FIRST-HAND ([Habr](https://habr.com/ru/articles/1030812)) |
| Aave (Immunefi path) | two valid submissions | Aave Labs asked on 2026-06-05 for treasury payment "as part of the next monthly Treasury proposal"; prior payout executed March 2026 | submission dates not stated; payment is gated by a monthly DAO treasury cycle | FIRST-HAND governance ([Aave forum](https://governance.aave.com/t/aave-labs-request-for-bounty-payout-may-2026/25059)) |

Immunefi (contests, for scale only):
- Plether audit contest closed 16 Nov 2026 and 922 reports were paid 13 days later; the same ecosystem-update series gives 26-36 days after close for August/September 2026 contests and 60-63 days for May 2026 contests (MARKETING, Immunefi's own newsletter; the Plether line is on the [November 2026 update](https://docs.immunefi.foundation/november-2026-immunefi-ecosystem-update/), the earlier-month figures are from other months' pages in the [same series](https://docs.immunefi.foundation/ecosystem-update/) and were not re-verified in this pass).

HackenProof:
- No dated first-hand submission-to-payment timeline was found. SLA-only data (business days) per program: Starknet Web & SC "Reward Time 3d" ([program](https://hackenproof.com/programs/starknet-web-and-sc)), Current Smart Contracts 3d ([program](https://hackenproof.com/programs/current-smart-contracts)), Whitechain 14d ([program](https://hackenproof.com/programs/whitechain-bridge)), eStorm 16d ([audit program](https://hackenproof.com/audit-programs/estorm-sc-dualdefense-audit)), Layer3 30d ([program](https://hackenproof.com/programs/layer3-smart-contracts)); Kaia states "payment within 3 days after the fix is pushed to dev/staging" ([Kaia forum](https://devforum.kaia.io/t/hackenproof-bug-bounties-workflow-sla-update-kaia-protocol-kaia-web/9028)).

Cantina:
- One first-hand Reddit comment: "it takes ages to get paid (about 2-4 weeks from the time they confirm the payment amount)" ([r/bugbounty](https://www.reddit.com/r/bugbounty/comments/1uprztc/anyone_tried_cantina_as_a_platform)).
- Documented chain (SLA): sponsor sets the reward within 15 days of notice, Cantina invoices within 5 days, sponsor pays Cantina within 14 days, then payout in the weekly Tuesday-cutoff / Wednesday-multisig batch ([Cantina bounty terms](https://www.cantina.security/terms/bounties), [payout schedule](https://docs.cantina.xyz/researchers/joining/payout-schedule)). An older version of the terms (last updated 18 Jun 2025) said researchers receive the reward "within 30 days from the receipt of the payment to Cantina by the Sponsor" ([older terms](https://cantina.xyz/terms/bounties)).
- Stalled dispute: Uniswap finding #784 is described as a 29-day stalled dispute (SECONDHAND, a governance forum post by a third party) ([Uniswap governance](https://gov.uniswap.org/t/foundation-inspection-request-cantina-bounty-mediation-policy-enforcement-finding-784-29-day-stalled-dispute/26160)).

Sherlock bug bounty:
- No payout-timing data published or reported. The page shows large pools (for example Aave V4 $2,500,000, Kamino $1,000,000, Veda $1,000,000) and says the bounty "moves to the new Sherlock platform on 3 December 2026" ([Sherlock bounties](https://audits.sherlock.xyz/bug-bounties)). The first Aave V4 payout ($1,100 including Sherlock's fee, Low severity) was routed through an Aave DAO treasury request on 2026-06-05, with no submission date given ([Aave forum](https://governance.aave.com/t/aave-labs-request-for-bounty-payout-may-2026/25059)).

Near-instant outlier (platform and program unstated):
- 0xkonde posted on 2026-12-01: report sent at 9:10 PM, "less than 30 minutes later: a 1,000 EUR bounty" for a critical (FIRST-HAND, unverifiable; it looks like a non-smart-contract program) ([X](https://x.com/0xkonde/status/2127806127924777008)).

Intigriti and HackerOne crypto:
- No smart-contract payout timelines found in this pass.

### Inferences
- The only sub-two-week, first-hand, named Critical/High number is Lido (8 days from report), and Lido's fix, confirmation and payment were all handled by one tightly coordinated team. Avail (about 17 days) is the next best.
- Fix speed does not predict payment speed: Hydration fixed in about 7 hours and Sky fixed in 28 days but both paid through governance on a slower clock.
- Public stories over-represent big incident post-mortems (fast, because the team was motivated) and complaints (slow), so the true median is unknown.

### Gaps
- No dated HackenProof, Cantina, Sherlock-bounty, Intigriti or HackerOne crypto payout timeline from a named researcher.
- Payment dates for Hydration, Sky, Vesu, Scroll, Raydium and Alchemix (exact day) were not found.
- The Avail dates and the earlier-month contest intervals come from my earlier reading of those pages and were not re-fetched in this final pass.

## (c) Which teams are praised for fast payment, which are known for slow, denied or downgraded payment, and what patterns appear?

### Takeaway
The best-evidenced fast payer is Lido (8 days, High, 2025), followed by Avail (about 17 days); the slowest evidence points at governance-gated payers (Hydration, Aave), deferred or negotiated payers (Superfluid), Cantina-hosted bounties, and HackenProof programs where valid reports were closed as Informative.

### Cited Findings
Ranked, best evidence of fast payment (all days counted from submission unless noted):
1. Unnamed Immunefi program, 4 days, $10,000, Nov 2026: MARKETING, program UNVERIFIED ([X](https://x.com/immunefi/status/2125574231727730708)). Not targetable.
2. Lido, 8 days (7 days after confirmation), High, Jun-Jul 2025: FIRST-HAND ([Lido forum](https://research.lido.fi/t/security-disclosure-post-mortem-csverifier-weak-validation-of-the-historical-block-gindex-user-funds-remain-safe/10466)).
3. Avail, about 17 days, Jan 2025: FIRST-HAND ([advisory](https://github.com/availproject/security-advisories/blob/main/2025-03-13-SP1-Vector.md)).
4. ENS, 25 days, Medium, Sep-Oct 2026: FIRST-HAND ([Medium](https://medium.com/@anandvashishtha/how-i-earned-252-60-usdc-from-an-ens-bug-a31c8a253f5f)).
5. Alchemix, about 3-5 weeks, Critical ~$300k, Jun-Jul 2026: MARKETING ([case study](https://immunefi.com/case-studies/alchemix/)).
6. SLA-only, no observed proof: HackenProof Starknet Web & SC and Current Smart Contracts at "Reward Time 3d" ([Starknet](https://hackenproof.com/programs/starknet-web-and-sc), [Current](https://hackenproof.com/programs/current-smart-contracts)), Kaia "3 days after the fix" ([Kaia](https://devforum.kaia.io/t/hackenproof-bug-bounties-workflow-sla-update-kaia-protocol-kaia-web/9028)).
7. Metric, first payout about 10 days after launch for a Medium: MARKETING ([Immunefi X](https://x.com/immunefi/status/2124889208003465392)).

Known slow, denied, downgraded or risky:
- Hydration: OpenGov payout path (7-day decision plus confirmation) and a forum statement that Immunefi payouts were delayed "for over a month in some cases" ([SubSquare #238](https://hydration.subsquare.io/posts/238)).
- Aave: bounty payments batched into monthly Treasury proposals ([Aave forum](https://governance.aave.com/t/aave-labs-request-for-bounty-payout-may-2026/25059)).
- Superfluid: Critical with a $200k program max settled as a $60-80k upfront deal with the rest streamed over 12+ months ([forum](https://forum.superfluid.org/t/security-council-disclosure-of-immunefi-bug-bounty-report-of-september-3rd-2025/1208)).
- The unnamed 7-month case with token payment and the 50+ day no-response Habr case ([Reddit](https://www.reddit.com/r/bugbounty/comments/1v5t3i4/7month_triage_delay_on_immunefi_caused_a_50_loss), [Habr](https://habr.com/ru/articles/1030812)).
- Cantina: multi-step sponsor-invoice chain, KYC and tax forms before any payout, a weekly batch, and a reported 29-day stalled dispute ([terms](https://www.cantina.security/terms/bounties), [Uniswap forum](https://gov.uniswap.org/t/foundation-inspection-request-cantina-bounty-mediation-policy-enforcement-finding-784-29-day-stalled-dispute/26160)).
- HackenProof: a report of 7 reports and 0 payouts on NAVI ([r/bugbounty](https://www.reddit.com/r/bugbounty/comments/1w9iv1p/7_reports_0_payouts_why_navi_protocols_known)); five reports (3 High, 2 Medium, with PoCs) all marked Informative within the same 60 seconds ([r/bugbounty](https://www.reddit.com/r/bugbounty/comments/1vo0j5s/what_is_going_on_with_hackenproof_lately)); Solv Protocol, five reproduced findings dismissed as Informative, a submitter's unverified account dated 2026-09-02 ([BugBountyScam](https://bugbountyscam.com/post/u6bf557b3e70d)).
- Wormhole left Immunefi on 2026-12-01; its replacement program pays within 30 days of the final decision with a delay of up to 90 days ([CryptoImpactHub](https://cryptoimpacthub.com/wormhole-ditches-immunefi-house-bug-bounty-platform-requires-w-token/), SECONDHAND).

### Inferences
- Patterns in the fast cases: a protocol-controlled treasury (no DAO vote), a clear High/Critical with an easy-to-reproduce impact, a team that fixed within a day, USDC or stablecoin payment, and a single decision-maker. The slow cases share at least one of: DAO or governance ratification, native-token or vested payment, negotiated amounts, platform invoice-then-pay chains, or a triage stage that closes reports as Informative.
- A small team with a funded Immunefi vault is a plausible factor, but none of the fast cases explicitly says so, so this is a hypothesis.

### Gaps
- No Reddit, X or forum thread explicitly praising a named program for payout speed with dates was found beyond Lido and Avail.
- Intigriti and HackerOne crypto programs were not covered with any named timeline.

## (d) What platform-level time-to-payment data exists (Immunefi median response/resolution time, HackenProof stats, Sherlock/Cantina docs)?

### Takeaway
No platform publishes a measured median submission-to-payment time; what exists is SLA text (Immunefi, HackenProof per program, Cantina) and a response-time metric on Immunefi that is probably not a payment metric.

### Cited Findings
- Immunefi SLA (SLA): acknowledgement within 48 hours for Critical and 3-4 days for others; decision within up to 14 days for High/Critical and 7 days for Low/Medium; payout within 14 days (High/Critical) or 7 days (Low/Medium) of the decision ([Immunefi FAQs](https://immunefisupport.zendesk.com/hc/en-us/articles/7789428643217-Bug-Bounty-Program-and-Report-FAQs)). A report is "Paid" only after both the whitehat bounty and the Immunefi 10% fee are paid ([Issuing payouts](https://immunefisupport.zendesk.com/hc/en-us/articles/4419189405329-Issuing-Payouts)).
- Immunefi mediation takes 9-14 days (free) per the earlier notes ([Mediation](https://immunefisupport.zendesk.com/hc/en-us/articles/16752656489873-Mediation)).
- "Med. Resolution Time" / `medianResponseTimeInMinutes` values collected earlier (for example Raydium 1,843 minutes, about 30.7 hours; GMX 706 minutes; Serai 102 minutes; SushiSwap 16,242 minutes) are tracked by a third party ([bugbounty.fyi](https://bugbounty.fyi/platforms/immunefi)). Immunefi's own product language separates "response" from "payout" time, and Studio's Signals feature shows response and payout times over 7, 30 and 90 days, invite-only ([Immunefi Studio](https://immunefi.com/blog/company-announcement/immunefi-studio-the-all-in-one-research-suite-for-the-ai-era/)).
- HackenProof: a per-program SLA block (business days) with First Response, Triage, Reward Time and Resolution Time that varies from 3 to 30 days of Reward Time (see programs in (b)). Monthly recaps give only report counts and payout totals by severity, for example October 2026: 4,100 reports and payouts of Low $28,417, Medium $104,253, High $248,612, Critical $162,356 (sum $543,638, my arithmetic) ([October recap](https://hackenproof.com/bug-bounty-news/bug-bounty-payouts-october-2026)); August 2026: 4,172 reports ([August recap](https://hackenproof.com/bug-bounty-news/bug-bounty-payouts-august-2026)); September 2026: 4,823 reports ([September recap](https://hackenproof.com/bug-bounty-news/bug-bounty-payouts-september-2026)); November 2026 recap published 2026-12-08 ([November recap](https://hackenproof.com/bug-bounty-news/bug-bounty-payouts-november-2026)). None gives timing.
- 1inch Aqua on HackenProof, H1 2026: 9 of 472 reports paid (about 1.9%) ([HackenProof blog](https://hackenproof.com/blog/1inch-bug-bounty-report-h1-2026)).
- Cantina: weekly cycle (Tuesday queue closes, Wednesday multisig payout), statuses planned/scheduled/submitted/executed, and "payout timing varies" ([payout process](https://docs.cantina.security/researchers/joining/payout-process), [payout schedule](https://docs.cantina.xyz/researchers/joining/payout-schedule)). Cantina holds any reward until KYC and a valid W-9/W-8 tax form are on file ([terms](https://www.cantina.security/terms/bounties)).
- Sherlock: no published bounty payout SLA found; the platform-rules page and bounty list give pool sizes and the 3 Dec 2026 platform move only ([Sherlock rules](https://docs.sherlock.xyz/bug-bounties/post-launch-bounty/platform-rules), [bounties](https://audits.sherlock.xyz/bug-bounties)).

### Inferences
- If "Med. Resolution Time" is a response metric (likely, not confirmed by Immunefi), the 1-30 hour figures say nothing about time to wallet.
- Combined documented ceilings: Immunefi about 21-28 days, Cantina at least about 34 days plus a weekly batch, HackenProof 3-30 business days of Reward Time depending on the program. Observed Immunefi cases (8-25 days) sit inside the Immunefi ceiling.

### Gaps
- No platform-wide median or percentile for submission-to-payment time was found for any platform. Immunefi Studio's Signals data is invite-only and the support page fetch returned HTTP 403.

## (e) What factors let a payout land in days rather than weeks (vaults, escrow, severity, PoC)?

### Takeaway
The evidence supports a short list of enablers: a project-controlled funded payer (Immunefi vault or treasury), stablecoin payment, no governance vote, a team that confirms within a day, and a clear High/Critical with a working PoC. Governance votes, tokens, KYC/tax gates and invoice chains add weeks.

### Cited Findings
- Immunefi payments go directly from the project to the whitehat except where a project uses the Vaults system or the newer payout flow ([Vaults system](https://immunefisupport.zendesk.com/hc/en-us/articles/18233751268241-Vaults-System), [Issuing payouts](https://immunefisupport.zendesk.com/hc/en-us/articles/4419189405329-Issuing-Payouts)).
- Lido confirmed the report one day after submission and paid seven days after confirmation ([Lido forum](https://research.lido.fi/t/security-disclosure-post-mortem-csverifier-weak-validation-of-the-historical-block-gindex-user-funds-remain-safe/10466)).
- Governance gating: Hydration needed an OpenGov referendum to ratify the payout ([referendum 119](https://hydration.subsquare.io/referenda/119)); Aave pays through monthly Treasury proposals ([Aave forum](https://governance.aave.com/t/aave-labs-request-for-bounty-payout-may-2026/25059)).
- Token payment and negotiation: the 7-month case was paid in a native token worth half as much by payout ([Reddit](https://www.reddit.com/r/bugbounty/comments/1v5t3i4/7month_triage_delay_on_immunefi_caused_a_50_loss)); Superfluid negotiated a staged payment ([forum](https://forum.superfluid.org/t/security-council-disclosure-of-immunefi-bug-bounty-report-of-september-3rd-2025/1208)).
- Cantina payouts require Persona KYC, a payment address and a W-9/W-8 form, and are held until complete ([payout schedule](https://docs.cantina.xyz/researchers/joining/payout-schedule), [terms](https://www.cantina.security/terms/bounties)).
- Credibility check from a Reddit advisory: check that a program's reward vault is actually funded before investing time ([r/hacking](https://www.reddit.com/r/hacking/comments/1uqz144/psa_for_new_bug_bounty_hunters_avoid_immunefi)); SECONDHAND.
- Submission-fee models change who bears risk: Immunefi charges a fee per report (credits refund it on valid work), Sherlock requires a refundable $250 USDC deposit, and some HackenProof programs charge $5 ([Immunefi credits](https://immunefi.com/blog/company-announcement/immunefi-credits/), [Sherlock rules](https://docs.sherlock.xyz/bug-bounties/post-launch-bounty/platform-rules)).

### Inferences
- A 48-hour hunt that finds a High/Critical in a protocol with its own multisig or treasury, stablecoin payment, and an Immunefi vault is the configuration closest to the Lido/Avail pattern. The 4-day Immunefi claim fits this pattern but is unverifiable.
- Severity helps only when the sponsor agrees on it: the slow and downgraded cases are mostly disputes over severity or validity, not over payment mechanics.

### Gaps
- Whether Uzbekistan-based researchers face extra KYC or payout holds on any platform was not researched.
- No source quantifies how much a PoC or severity speeds payment.

## (f) What are the payment-failure and downgrade rates and the notable 2025-2026 payout disputes?

### Takeaway
No platform publishes an unpaid or downgrade rate. Evidence is anecdotal, plus two narrow statistics (Immunefi's 1-in-4 duplicates being confirmed-bug repeats, and 9 paid of 472 reports on one HackenProof program).

### Cited Findings
- Immunefi said that since April 2026 one in four bug-bounty duplicates repeated a confirmed bug, so a correct researcher came second and earned no bounty ([Immunefi Studio post](https://immunefi.com/blog/company-announcement/immunefi-studio-the-all-in-one-research-suite-for-the-ai-era/)); MARKETING.
- Alchemix's case study says 89% of reports are kept off the team and roughly one in four of those reaching the team is valid ([Immunefi case study](https://immunefi.com/case-studies/alchemix/)); MARKETING.
- 1inch Aqua on HackenProof, H1 2026: 9 of 472 reports paid ([HackenProof blog](https://hackenproof.com/blog/1inch-bug-bounty-report-h1-2026)).
- Downgrade complaint: a researcher reports a $30 offer for a finding they judged critical-level, asking whether others see heavy downgrades ([r/bugbounty](https://www.reddit.com/r/bugbounty/comments/1w1i1r5/is_immunefi_becoming_too_expensiverisky_for)); FIRST-HAND, the severity is the researcher's opinion.
- Superfluid reduced a Critical committed at up to $200k to a $60-80k upfront deal ([forum](https://forum.superfluid.org/t/security-council-disclosure-of-immunefi-bug-bounty-report-of-september-3rd-2025/1208)).
- HackenProof disputes: NAVI 7 of 7 reports Informative; 5 PoC reports closed in 60 seconds; Solv 5 findings dismissed ([NAVI](https://www.reddit.com/r/bugbounty/comments/1w9iv1p/7_reports_0_payouts_why_navi_protocols_known), [60 seconds](https://www.reddit.com/r/bugbounty/comments/1vo0j5s/what_is_going_on_with_hackenproof_lately), [Solv](https://bugbountyscam.com/post/u6bf557b3e70d)); all submitter accounts, none independently verified.
- Cantina: Uniswap finding #784 stalled in dispute for 29 days ([Uniswap governance](https://gov.uniswap.org/t/foundation-inspection-request-cantina-bounty-mediation-policy-enforcement-finding-784-29-day-stalled-dispute/26160)).
- Immunefi recourse: free mediation 9-14 days; arbitration is slow and costs at least about 7,500 GBP per the earlier notes ([Mediation](https://immunefisupport.zendesk.com/hc/en-us/articles/16752656489873-Mediation), [arbitration](https://immunefi.com/blog/company-announcement/immunefi-arbitration-a-new-era-for-onchain-dispute-resolution)).
- Fee-risk narrative: a pay-to-submit model draws criticism on Reddit ([r/bugbounty](https://www.reddit.com/r/bugbounty/comments/1xgufcs/immunefis_nonrefundable_submission_fees_create_an)); Immunefi responded with credits on 2 Nov 2026 ([credits](https://immunefi.com/blog/company-announcement/immunefi-credits/)).

### Inferences
- The 9-of-472 figure is a program-specific paid rate (about 1.9%), not a platform rate, and includes invalid and duplicate reports. It should not be read as the chance a valid High/Critical goes unpaid.
- Most failure stories involve severity or validity disagreement, and complaint threads are self-selected, so rates cannot be inferred from them.

### Gaps
- No unpaid rate, downgrade rate or median payout delay by platform. No independent audit of HackenProof, Cantina or Sherlock outcomes was found.
- The Reddit, Habr and BugBountyScam items are single-source accounts and some programs are unnamed.
