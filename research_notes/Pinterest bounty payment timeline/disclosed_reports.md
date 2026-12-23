# Pinterest (Bugcrowd) disclosed reports and public activity data: submission to reward/payment

Data pulled 2026-12-23 (UTC) from public, logged-out Bugcrowd endpoints.

## What Pinterest submissions appear in CrowdStream and disclosed reports?

### Takeaway
Pinterest's public CrowdStream JSON returned 90 entries (86 accepted within the last 6 months plus 4 older disclosed ones). Platform-wide there are 5 disclosed Pinterest reports: those 4 and a Pinterest Lite report whose engagement shows "Undisclosed".

### Cited Findings
- Pinterest CrowdStream returns `totalCount: 90`, 5 pages, `cutoff_date_label: "6 months"`. Each entry has `created_at` (timestamp), `accepted_at` (date only), `closed_at`, `priority`, `substate`, and sometimes `amount` — [CrowdStream JSON p1](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1) (pages 2 to 5 use `?page=N`)
- The disclosures filter returns exactly 4 Pinterest-engagement reports — [filtered JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1&filter_by=disclosures)
- A scan of all 44 pages (867 entries) of the platform-wide disclosed list found those 4 plus "Pinterest Lite can be opened via LauncherActivity..." — [platform disclosures JSON](https://bugcrowd.com/crowdstream.json?page=1&filter_by=disclosures)
- Current program statistics: `rewardedVulnerabilities: 1041`, `averagePayout: "$1,233.89"`, `validationWithin: "1 day"` (request with `Accept: application/json`) — [statistics JSON](https://bugcrowd.com/engagements/pinterest/statistics)
- All 90 entries are saved locally in `pinterest_crowdstream_2026-12-23.csv` (same folder as these notes). The 6-month window rolls, so older entries will drop off.

### Inferences
- 90 is the number of publicly listed accepted items, not the number of Pinterest submissions. Pending, duplicate and rejected reports are not in it.

### Gaps
- Total Pinterest submission volume and any non-accepted reports are not public in what was checked.

## For each disclosed report, what does the activity timeline show?

### Takeaway
These 5 reports are the only Bugcrowd cases found with an exact reward timestamp. Submission to first reward was 2.7, 6.6, 7.5, 17.4 and 25.4 days (median 7.5, mean 11.9). All are from 2018 to 2022; none is from 2023 to 2026.

### Cited Findings

Timestamps are UTC, observed in the public activity log embedded in each disclosure page. "n/a" means no such event or value is in the public log. "Rewarded" is the `submission.reward_created` event.

| # | Report | Priority | Cash | Submitted | Triaged | Accepted (unresolved) | Rewarded | Paid event | Resolved | Sub to reward (days) |
|---|---|---|---|---|---|---|---|---|---|---|
| D4 | [Secret Board Name Exposure](https://bugcrowd.com/disclosures/0849f218-4132-4396-ba93-943861f07955/secret-board-name-exposure) | P1 | $5,000 | 2018-12-28 09:36:03 | 2019-01-03 17:22:33 | 2019-01-03 22:40:25 | 2019-01-03 22:41:05 | n/a | 2019-01-03 23:46:42 | **6.55** |
| D5 | [Pinterest Lite LauncherActivity WebView](https://bugcrowd.com/disclosures/bf6f1ebf-df4f-410c-aaf0-e25b373b2f75/pinterest-lite-can-be-opened-via-launcheractivity-to-load-arbitrary-urls-and-execute-javascript-in-a-webview) | P4 | $600 ($200 x 3) | 2020-04-11 04:51:31 | n/a | 2020-04-13 21:27:55 | 2020-04-13 21:34:06 (then 04-16 23:23:09 and 05-29 21:24:11) | n/a | 2020-11-01 04:40:14 | **2.70** (5.77 and 48.69 for 2nd and 3rd $200) |
| D3 | [Multiple privilege escalations using a low privileged user](https://bugcrowd.com/disclosures/e0e71bd1-789b-4304-be0e-a9bb4e23338e/multiple-privilege-escalations-using-a-low-privileged-user) | P4 set in log; page header says Unassigned | hidden | 2020-07-25 10:22:29 | 2020-08-11 15:55:50 | 2020-08-11 18:38:53 | 2020-08-11 18:55:41 | n/a | 2020-11-01 22:39:47 | **17.36** |
| D2 | [Email Verification Bypass using Race Condtion](https://bugcrowd.com/disclosures/03224a0c-6255-47a1-9b69-2cdb3f00e149/email-verification-bypass-using-race-condtion) | P4 | hidden | 2021-08-12 09:42:55 (CrowdStream says 09:25:42) | n/a | 2021-08-19 22:46:44 | 2021-08-19 22:47:38 | 2021-08-19 22:47:38 `monetary_reward.finalized`, "distributed the payment" | 2021-08-25 19:15:11 | **7.54** |
| D1 | [Attacker Can Make Other Pinner's Idea Pin Can't Be Commented...](https://bugcrowd.com/disclosures/0e1a5b2b-4046-4ff9-9df7-9173560d2eaf/attacker-can-make-other-pinner-s-idea-pin-can-t-be-commented-and-the-analytics-on-idea-pin-page-can-t-be-seen-by-the-owner) | P3 | hidden | 2022-07-02 11:37:00 (CrowdStream says 11:07:22) | 2022-07-07 16:38:07 | 2022-07-08 20:44:43 | 2022-07-27 21:45:20 | n/a | 2022-09-24 00:05:53 | **25.42** |

- Lag from acceptance to first reward: D4 40 seconds, D5 6 minutes, D3 17 minutes, D2 54 seconds, D1 19 days (same disclosure URLs as above).
- D2 was a two-researcher collaboration (`collaborative: true`). It is the only one of the five with a `monetary_reward.finalized` event — [D2](https://bugcrowd.com/disclosures/03224a0c-6255-47a1-9b69-2cdb3f00e149/email-verification-bypass-using-race-condtion)

Non-Bugcrowd-log case (researcher writeup, secondary rendering):
- CSRF account takeover: reported 1 Dec 2018, triaged 7 Dec, "rewarded a bounty of $2400" 7 Dec, fixed 7 Dec (6 days; no times, no payment date) — [bugbounty.wiki summary](https://bugbounty.wiki/r/pinterest-how-i-could-have-taken-over-any-pinterest-account). It states it was written with AI from the original at infosecflash.com, which failed with a DNS error. A [NOSEC translation](http://nosec.org/home/detail/2203.html) confirms the bug and source, but the fetched text showed no timeline.

Reward issued to money sent (platform-wide Bugcrowd policy, not Pinterest-specific):
- "Payments are sent on Wednesdays each week for rewards submitted by Tuesday midnight PST." — [Bugcrowd researcher docs](https://docs.bugcrowd.com/researchers/payments/viewing-payments/)
- "After your bug is accepted by the program owner, your reward will be paid out the following Wednesday." — [Hacker FAQ](https://www.bugcrowd.com/hackers/faqs)
- Conflicting: "Payments are processed every business day." — [customer rewarding docs](https://docs.bugcrowd.com/customers/submission-management/rewarding)
- Rewards have an 8-hour cancellation window, after which they are "processed for payment" — [Rewards page docs](https://docs.bugcrowd.com/customers/quick-start/the-rewards-page)
- With a payment threshold set, rewards accumulate until the threshold is reached; a manually scheduled payment arrives "within 24 hours or sooner" — [threshold FAQ](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/frequently-asked-questions-payment-threshold)
- One Reddit user (program not named) reported "exactly a week" from marked valid with points to getting paid; another asked about a 2+ month wait with points but no payment — [r/bugbounty thread](https://www.reddit.com/r/bugbounty/comments/1wz9342/payment_after_issue_accepted_by_program_on)

### Inferences
- When Pinterest rewarded, it usually did so at acceptance (4 of 5), so submission to reward was mostly set by time to acceptance. The sample is small, old and self-selected (disclosed reports).
- "distributed the payment" in D2 coincides to the second with reward creation, so it most likely records the reward split between collaborators, not money arriving in a bank or PayPal account. Do not present it as a confirmed receipt date.
- Under the weekly Wednesday schedule, money would be sent up to about 8 days after the reward; under daily processing, sooner. Receipt time also depends on payment method and threshold settings.
- The current docs may not describe how payments worked in 2018 to 2022.

### Gaps
- No public "money received" date exists for any Pinterest case found.
- Cash amounts for D1, D2 and D3 are not shown.

## Does CrowdStream expose accepted and reward or disclosure dates for recent Pinterest entries?

### Takeaway
It exposes submission time and acceptance date, but no reward or payment date. For the 23 recent cash-rewarded entries, submission to acceptance has a median of 35 days (quartiles 11.5 and 48, range 3 to 74). This is only a proxy for submission to reward.

### Cited Findings
- The only date fields on entries are `created_at`, `accepted_at`, `closed_at`, `claimed_at` (null on all four disclosed and the $25,000 entry inspected) and `disclosed_at` (disclosed only). No reward or paid field exists — [CrowdStream JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)

All 23 recent entries showing a cash amount. Source for each row: `https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=N` (N = last column; page positions shift as new items arrive, so match on ID). Reward date and paid date are **not available** for every row.

| ID | Priority | Cash | Submitted (UTC) | Accepted | Resolved (UTC) | Sub to accept (days) | Page |
|---|---|---|---|---|---|---|---|
| f807cbe3 | P4 | $500 | 2026-11-20 07:02:11 | 2026-12-03 | n/a | 13 | 1 |
| 60082039 | P3 | $3,000 | 2026-10-26 09:10:16 | 2026-10-29 | n/a | 3 | 2 |
| ae415f92 | P3 | $1,000 | 2026-10-22 22:47:44 | 2026-10-28 | n/a | 6 | 2 |
| 0ca1012c | P3 | $3,000 | 2026-10-20 19:17:43 | 2026-10-29 | n/a | 9 | 2 |
| 01a6a082 | P4 | $500 | 2026-10-15 18:28:07 | 2026-10-21 | n/a | 6 | 2 |
| 0a81ce74 | P4 | $300 | 2026-10-09 02:06:57 | 2026-11-24 | n/a | 46 | 1 |
| aa956773 | P4 | $300 | 2026-10-06 10:58:14 | 2026-10-15 | n/a | 9 | 2 |
| ca118e89 | P3 | $1,000 | 2026-09-23 21:25:09 | 2026-11-09 | 2026-11-09 15:10:12 | 47 | 1 |
| fd9d72d2 | P4 | $300 | 2026-09-22 01:48:08 | 2026-10-02 | n/a | 10 | 3 |
| ac702cb4 | P4 | $500 | 2026-09-19 18:01:08 | 2026-10-07 | n/a | 18 | 3 |
| 0812328c | P4 | $300 | 2026-09-10 19:04:11 | 2026-10-15 | n/a | 35 | 2 |
| db993b8d | P1 | $25,000 | 2026-09-09 08:10:51 | 2026-10-09 | 2026-10-09 23:41:15 | 30 | 3 |
| b4622387 | P4 | $300 | 2026-08-28 13:26:10 | 2026-10-20 | n/a | 53 | 2 |
| 1d664192 | P4 | $300 | 2026-08-19 14:53:18 | 2026-10-07 | n/a | 49 | 3 |
| 2085399e | P3 | $1,000 | 2026-08-19 06:38:52 | 2026-10-30 | 2026-10-30 11:51:02 | 72 | 1 |
| 1f0514ef | P3 | $1,000 | 2026-08-15 11:05:00 | 2026-10-23 | n/a | 69 | 2 |
| e82b9646 | P3 | $1,000 | 2026-07-17 01:01:44 | 2026-09-29 | n/a | 74 | 3 |
| b1720181 | P3 | $1,000 | 2026-06-27 21:19:59 | 2026-08-19 | n/a | 53 | 4 |
| 94730212 | P4 | $200 | 2026-06-21 07:27:09 | 2026-07-17 | n/a | 26 | 4 |
| b0974d97 | P4 | $300 | 2026-06-01 15:15:52 | 2026-06-30 | n/a | 29 | 4 |
| ce813e1f | P4 | $300 | 2026-05-27 12:42:53 | 2026-07-13 | n/a | 47 | 4 |
| 64625743 | P4 | $500 | 2026-05-27 09:54:50 | 2026-07-08 | n/a | 42 | 4 |
| 26af0ac3 | P4 | $200 | 2026-05-09 15:07:26 | 2026-06-23 | n/a | 45 | 5 |

Aggregates computed from the same JSON (accept date minus submit date):

| Set | n | Median days | 25th to 75th | Range |
|---|---|---|---|---|
| All recent accepted entries | 86 | 33 | 10 to 53.75 | 0 to 200 |
| Cash shown | 23 | 35 | 11.5 to 48 | 3 to 74 |
| Cash shown, submitted May to Sep 2026 | 16 | 46 | not computed | 10 to 74 |
| Cash shown, submitted Oct to Nov 2026 | 7 | 9 | not computed | 3 to 46 |
| P3, cash shown | 8 | 50 | 8.25 to 69.75 | 3 to 74 |
| P4, cash shown | 14 | 32 | 14.25 to 45.75 | 6 to 53 |

- 38 of the 86 recent entries were accepted in October 2026, against 5 to 13 in each other month from June to December (June and December partial) — [CrowdStream JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)
- 65 entries have no `amount` field at all. One (048365e3, P2, submitted and accepted 2026-10-14, resolved 2026-12-22) has `amount: null` with the amount set as visible — [CrowdStream JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)
- The program brief says reward decisions are at Pinterest's sole discretion; no payment timing commitment was found in its text — [brief JSON](https://bugcrowd.com/engagements/pinterest/changelog/404acb1a-eb4d-4fd9-9c00-ebbfce65d845.json)

### Inferences
- A cash amount shown means the reward had been issued by 2026-12-23. It does not say when.
- Acceptance is not a strict bound on reward date: a customer can reward at any point ([docs](https://docs.bugcrowd.com/customers/submission-management/rewarding)). D1 shows a 19-day lag after acceptance.
- If Pinterest still rewards at acceptance, typical submission to reward for mature 2026 cash cases is roughly 5 to 7 weeks, plus the payment batch. This is an estimate, not an observation.
- The Oct to Nov 2026 figure is biased low: slow reports from those months have not yet been accepted, so they are not listed. The window is also filtered by acceptance date.
- A missing `amount` field cannot distinguish "not yet paid" from "amount hidden" or "points only".

### Gaps
- Reward date and paid date for every 2023 to 2026 Pinterest case.

## Are there archives, repos or other sources, and what was checked without result?

### Takeaway
No public collection was found that adds reward or payment dates for Pinterest. No historic CrowdStream data was recovered.

### Cited Findings
- [bugbounty.wiki's Pinterest page](https://bugbounty.wiki/program/pinterest) lists 6 items: D1 to D4, the CSRF writeup, and "From staging to 0 click account takeover". The last is about an anonymized private program ("*.akme.com"), so it is not evidence about Pinterest — [item page](https://bugbounty.wiki/r/pinterest-from-staging-to-0-click-account-takeover)
- GitHub repository search for "bugcrowd pinterest disclosure" returned 0 results; "bugcrowd crowdstream" returned 3 automation or recon scripts — [GitHub search API](https://api.github.com/search/repositories?q=bugcrowd+crowdstream)
- A Wayback snapshot of the program page (2024-08-12) shows only program stats in the fetched text: 742 rewarded, validation within 8 days, average payout $666.15 — [snapshot](https://web.archive.org/web/20240812225531/https://bugcrowd.com/pinterest)
- A March 2026 Reddit thread on Pinterest discusses rising triage estimates (11 to 18 days) and gives no payment timing — [r/bugbounty](https://www.reddit.com/r/bugbounty/comments/1s8inta/pinterest_bugcrowd_triage_time_steadily)

### Inferences
- The missing figure (2023 to 2026 submission to payment) most likely has to come from the user's own or other hunters' private activity logs and Bugcrowd Payments page, which record reward and remittance dates.

### Gaps
- Wayback index (CDX) queries timed out through two fetch tools, and direct access from this environment was blocked by network egress policy. Older CrowdStream snapshots were therefore not checked.
- Firecrawl was unavailable (connected account out of credits).
- One researcher profile's public statistics API was inspected: it shows yearly finding counts, not reward dates. Other researchers' profiles were not checked.
- X/Twitter posts were not searched directly. Web searches found no 2023 to 2026 hunter account giving Pinterest submission-to-payment dates.
- No login was used and no non-public report was accessed.
