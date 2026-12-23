# Pinterest (Bugcrowd) program terms: submission-to-payment timing (researched 2026-12-23)

## Core question: how long from submission to PAYMENT?

### Takeaway
Pinterest's brief promises no payment timeline. Public platform data gives the best estimate: publicly listed submissions accepted in the last 6 months took a median of 33 days from submission to acceptance (the stage at which Bugcrowd says the reward is normally issued), and Bugcrowd's docs put payout between daily business-day processing and a weekly Wednesday run after the reward.

### Cited Findings
Stage 1, submission to acceptance (my own calculation from the public activity feed, which gives each entry's `created_at` and `accepted_at`):
- Entries accepted 2026-06-23 to 2026-12-22 (n=86): median 33 days; 25th percentile 10; 75th 54; 90th 93; min 0; max 200. — [CrowdStream JSON, pages 1-5](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)
- Cumulative share of those 86: 21% within 7 days, 29% within 14, 48% within 30, 80% within 60, 88% within 90. — [CrowdStream JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)
- By priority: P1 n=1 (30 days); P2 n=3 (median 3 days, max 4); P3 n=37 (median 31, 90th pct 92); P4 n=45 (median 38, 90th pct 94). — [CrowdStream JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)
- Entries showing a reward amount and accepted since June 2026 (n=23): median 35 days submission to acceptance, range 3-74. — [CrowdStream JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)
- Recent examples (submitted -> accepted, amount): 2026-11-20 -> 3 Dec, $500; 2026-10-09 -> 24 Nov, $300; 2026-09-23 -> 9 Nov, $1,000; 2026-10-20 -> 29 Oct, $3,000; 2026-09-09 -> 9 Oct, $25,000 (P1). — [CrowdStream JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)

Stage 2, acceptance to reward issued:
- Bugcrowd researcher docs: "You will know your submission has been accepted as valid when its status changes from `Triaged` to `Unresolved`. When this happens, the Program Owner will reward your submission." — [Getting Rewarded](https://docs.bugcrowd.com/researchers/receiving-rewards/getting-rewarded/)
- Bugcrowd customer docs show this is a recommendation, not a rule: "You can reward a researcher at any point in the submission process. However, it is recommended that you reward researchers when you change a submission status from 'Triaged' to 'Unresolved'." — [Rewarding](https://docs.bugcrowd.com/customers/submission-management/rewarding)

Stage 3, reward issued to money sent (sources conflict, see below):
- "Payments are processed every business day." — [Rewarding](https://docs.bugcrowd.com/customers/submission-management/rewarding)
- "When the payment frequency is set to daily, the payments are sent daily regardless of the amount... The Daily payments are paid out Monday through Friday." — [Payment frequency docs](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/setting-up-payment-frequency/)
- "New rewards are held for an 8-hour cancellation period." A manually scheduled payment: "You will get paid within 24 hours or sooner." A researcher can also set a threshold (max $10,000) that holds payment until reached. — [Payment threshold FAQ](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/frequently-asked-questions-payment-threshold)
- CONFLICT: "Payments are sent on Wednesdays each week for rewards submitted by Tuesday midnight PST." — [Viewing Your Payments](https://docs.bugcrowd.com/researchers/payments/viewing-payments/)
- CONFLICT: "After your bug is accepted by the program owner, your reward will be paid out the following Wednesday. Note that to be paid on time, you will need to be rewarded by 12:00am PT Wednesday morning." — [Bugcrowd Hacker FAQ](https://www.bugcrowd.com/hackers/faqs/)
- "PayPal payments can take up to 24 hours or more to process." — [Payment methods FAQ](https://docs.bugcrowd.com/researchers/payments/frequently-asked-questions-payment-methods/)

Actual dated timelines from Pinterest's four publicly disclosed reports (primary, but OLD: 2018-2022):
| Report | Submitted | Accepted (Unresolved) | Reward created | Payment event | Fixed (Resolved) |
|---|---|---|---|---|---|
| P1, $5,000 ([nerdwell](https://bugcrowd.com/disclosures/0849f218-4132-4396-ba93-943861f07955/secret-board-name-exposure)) | 2018-12-28 | 2019-01-03 | 2019-01-03 (1 min later) | none logged | 2019-01-03 |
| [arthbajpai277, privilege escalations](https://bugcrowd.com/disclosures/e0e71bd1-789b-4304-be0e-a9bb4e23338e/multiple-privilege-escalations-using-a-low-privileged-user) | 2020-07-25 | 2020-08-11 | 2020-08-11 (17 min later) | none logged | 2020-11-01 |
| P4 ([arthbajpai277, race condition](https://bugcrowd.com/disclosures/03224a0c-6255-47a1-9b69-2cdb3f00e149/email-verification-bypass-using-race-condtion)) | 2021-08-12 | 2021-08-19 | 2021-08-19 (1 min later) | 2021-08-19 "distributed the payment" | 2021-08-25 |
| P3 ([pescobar](https://bugcrowd.com/disclosures/0e1a5b2b-4046-4ff9-9df7-9173560d2eaf/attacker-can-make-other-pinner-s-idea-pin-can-t-be-commented-and-the-analytics-on-idea-pin-page-can-t-be-seen-by-the-owner)) | 2022-07-02 | 2022-07-08 | 2022-07-27 (19 days later) | none logged | 2022-09-24 |

- Submission to reward created in those four: 6, 17, 7 and 25 days. In three of the four the fix came after the reward (by 6 days to ~2.7 months); in the P1 it was fixed the same day. — the disclosure pages linked in the table
- A 2018 researcher writeup (seen only as a third-party AI rewrite): reported 1 Dec 2018, triaged and rewarded $2,400 on 7 Dec 2018. — [bugbounty.wiki rewrite](https://bugbounty.wiki/r/pinterest-how-i-could-have-taken-over-any-pinterest-account)

### Inferences
- Typical expectation for a valid, unique report in late 2026: roughly 1 month to acceptance (half of cases), with 1 in 5 taking more than 60 days; then a few business days (up to about a week under the Wednesday schedule) for money to be sent, provided payout method, tax form and ID checks are already done. Stage 3 comes from Bugcrowd policy, not from Pinterest-specific payment records.
- Pinterest does not appear to wait for the fix before rewarding: 20 of the 24 feed entries with a visible amount were still `unresolved`, and the disclosed timelines show reward before resolution.
- Reward usually follows acceptance closely, but not always (19-day gap in the 2022 P3).

### Gaps
- No public field in the feed gives the reward-issued date or payment date; recent submission-to-payment time is therefore not directly observable.
- The feed includes only publicly listed accepted entries. Submissions still pending are invisible, so the delay figures can understate the wait (right-censoring). Acceptances cluster (38 of the 57 since 2026-09-23 fell in October 2026), so the sample may reflect a batch or backlog.
- Which Bugcrowd payout schedule is current (daily vs. Wednesday) cannot be settled from the docs. The Wednesday text looks older than the 2022-era "Daily Payouts" feature ([Bugcrowd blog, 2022](https://www.bugcrowd.com/blog/new-bugcrowd-platform-features-that-save-time-and-money)), but the pages carrying it are still live.
- No bank-transfer arrival time was found in the pages read.

## Current program URL, status, reward ranges, platform

### Takeaway
Public, active Bugcrowd bug bounty at bugcrowd.com/engagements/pinterest, running since 1 Aug 2015; P1 $10,000-$25,000 down to P4 $200-$500. No platform move found.

### Cited Findings
- "Status In progress", testing "Ongoing Started at Aug 01, 2015"; brief "Last Updated: 04 Nov 2025 14:51:44 GMT+0". — [Program page](https://bugcrowd.com/engagements/pinterest)
- Brief data: participation "open", state "in_progress", pausedReason null, rewardAllocation "pay_for_success" (a platform attribute; says nothing about timing). — [Latest brief JSON](https://bugcrowd.com/engagements/pinterest/changelog/404acb1a-eb4d-4fd9-9c00-ebbfce65d845.json)
- Rewards: P1 $10,000-$25,000; P2 $5,000-$8,000; P3 $1,000-$3,000; P4 $200-$500. "Please note: Rewards caps are strict and non-negotiable". — [Program page](https://bugcrowd.com/engagements/pinterest)
- Pinterest's own policy page: "The Pinterest bug bounty program is managed through Bugcrowd." — [Responsible disclosure statement](https://policy.pinterest.com/responsible-disclosure-statement)
- HackerOne has a Pinterest page, but it is an "External Program" listing whose policy link is bugcrowd.com/pinterest. — [hackerone.com/pinterest](https://hackerone.com/pinterest)
- Past time-limited multipliers (up to 1.5x): Dec 2023 and 31 Jan-7 Feb 2025. No later promotion appears in announcements (latest is 30 Oct 2025, about new features). — [Announcements JSON](https://bugcrowd.com/engagements/pinterest/announcements.json)

### Inferences
- The program is stable: no brief change in over a year and acceptances as recent as 22 Dec 2026.

### Gaps
- None material.

## What the brief and platform say about WHEN payment happens, and what can delay or block it

### Takeaway
The Pinterest brief has no payment-timing term at all (no "on triage", "on acceptance", "after fix", or batch wording). Timing is governed by Bugcrowd's platform process; the brief and Bugcrowd terms add eligibility conditions that can block payment.

### Cited Findings
Pinterest brief ([program page](https://bugcrowd.com/engagements/pinterest)), exact wording:
- "reward decisions are at the sole discretion of Pinterest's security team."
- "only those that meet the following eligibility requirements may receive a reward: The vulnerability must be a qualifying vulnerability (see Scope) / You must be first to submit the vulnerability / The vulnerability's root cause is not already known / We can't be legally prohibited from rewarding you / You may not publicly disclose the vulnerability without our explicit permission / Not be employed by Pinterest or its subsidiaries or related entities"
- "You are also responsible for any applicable taxes associated with any reward you receive. We may modify the terms of this program or terminate this program at any time. We will not apply changes to this program retroactively."
- "Any reports not providing the critical submission information listed above may experience delayed response times and/or reduced rewards. Well-written and concise reports with clear demonstrable impact are likely to be triaged/validated faster, and may be rewarded with a larger payout."
- Out-of-scope assets "will ultimately be marked as 'not applicable' and will not be eligible for monetary or points-based compensation."
- "If we see continued testing from our side of vulnerabilities that expose real user personal information, we may disqualify the report."
- API testing: "Please use your *@bugcrowdninja.com email in order for us to verify your participation in program and approve your apps quickly."
- "This bounty requires explicit permission to disclose the results of a submission."

Bugcrowd platform terms and docs:
- "You will qualify for a reward if you were the first eligible person to alert the Program Owner to a previously unknown issue AND the issue triggers a code or configuration change." (a qualification rule; it does not say payment waits for the change) — [Standard Disclosure Terms](https://www.bugcrowd.com/resources/hacker-resources/standard-disclosure-terms)
- "to get paid, you may need to: (a) provide additional verification and tax information, (b) fulfill various eligibility requirements and (c) agree to additional terms and conditions with a third party payment processor... monetary rewards which remain unclaimed or undeliverable for a period of six (6) months will be forfeited." — [same](https://www.bugcrowd.com/resources/hacker-resources/standard-disclosure-terms)
- Researchers must be at least 18 or the age of majority to receive money. — [same](https://www.bugcrowd.com/resources/hacker-resources/standard-disclosure-terms)
- "You must set up at least one payment method for you to receive any payouts" and then submit a tax form. — [Payment methods setup](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/)
- "If you do not submit the tax form, then you will not receive the payout." — [PayPal setup](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/setting-up-paypal-payment-method/)
- Identity verification "is now mandatory for all researchers before submitting reports to Managed Bug Bounty (MBB) programs" (from May 2026). — [ID verification docs](https://docs.bugcrowd.com/researchers/managing-account/account-settings/verifying-your-identity); [Bugcrowd blog, May 2026](https://www.bugcrowd.com/blog/continuing-our-work-to-reduce-ai-slop-submissions-and-protect-signal-quality)
- Payments can be paused by the researcher; minimum amounts apply to bank/wire transfers. — [Pausing payments](https://docs.bugcrowd.com/researchers/payments/viewing-payments/pausing-payments), [Bank transfer setup](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/setting-up-bank-transfer-payment-method/)
- Website terms exclude citizens/residents of sanctioned or embargoed countries and listed persons (website T&C, not the separate Researcher Terms). — [Bugcrowd Website T&C](https://www.bugcrowd.com/terms-and-conditions/)

### Inferences
- Duplicates get points, not cash ([Getting Rewarded](https://docs.bugcrowd.com/researchers/receiving-rewards/getting-rewarded/)), so the timelines above apply only to first, valid, unique reports.

### Gaps
- The separate Bugcrowd Researcher Terms and Conditions were not read.
- The brief does not label the program "Managed"; a third-party tracker says triage is "Managed by Bugcrowd" ([bugbounty.fyi](https://bugbounty.fyi/programs/pinterest)).

## Public program statistics

### Takeaway
The page advertises fast validation ("within 1 day") and a $1,233.89 average payout, but has no payment-time or reward-time metric.

### Cited Findings
- Live fetch 2026-12-23: "Vulnerabilities rewarded 1041"; "Validation within 1 day 75% of submissions are accepted or rejected within 1 day in last 3 months"; "Average payout $1,233.89 last 3 months". — [Program page](https://bugcrowd.com/engagements/pinterest)
- Other cached copies of the same page differ, showing the figures move: 1037 rewarded / $1,270.17 (cached copy listing activity to 21 Dec 2026); an older copy (activity to about early Oct 2026) 989 rewarded / "Validation within 17 days" / $918.18. — [Program page](https://bugcrowd.com/engagements/pinterest)
- Historical (July 2017 snapshot): 137 rewarded, "4 days average response time", $240.06 average payout (12 weeks). — [Wayback 2017-07-19](https://web.archive.org/web/20170719170344/https://bugcrowd.com/pinterest)
- Feed totals: 90 public entries (label "6 months"; older disclosed items also included). — [CrowdStream JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)

### Inferences
- "Validation within 1 day" is not time to reward. It covers accept-or-reject decisions on all submissions (likely dominated by quick rejections and first triage), whereas listed accepted reports took a median 33 days to reach acceptance. The exact definition of the metric was not checked.

### Gaps
- No public "time to reward" or "time to payment" statistic was found on the page.

## Pinterest engineering blog / announcements on payout practice or remediation SLAs

### Takeaway
No Pinterest publication found states a payout schedule or remediation SLA that would gate payment.

### Cited Findings
- Policy page only directs reports to Bugcrowd "to be eligible for a reward". — [Responsible disclosure statement](https://policy.pinterest.com/responsible-disclosure-statement)
- 2018 Pinterest engineering post (Bugcrowd repost) covers reward increases and VRT-based amounts, nothing on timing. — [Guest post](https://www.bugcrowd.com/blog/guest-post-the-next-era-of-bug-bounty-at-pinterest)
- 28 Sep 2023 announcement: "The new ranges will apply for all new submissions after October 2nd, 2023" and "we have revamped our internal triaging process"; no payment timing. — [Announcements JSON](https://bugcrowd.com/engagements/pinterest/announcements.json)
- 2014 launch post (kudos only at first; cash came later). — [Pinterest Engineering](https://medium.com/@Pinterest_Engineering/introducing-our-bug-bounty-program-d1f8532c34e5)

### Inferences
- None.

### Gaps
- Internal Pinterest reward-approval or remediation SLAs are not public.

## Did older versions of the brief state different reward timing?

### Takeaway
No. None of the 22 changelog versions (Aug 2018 - Nov 2025) or three Wayback snapshots (2016-2017) states when rewards are paid.

### Cited Findings
- 22 versions listed, 2018-08-24 to 2025-11-04; I downloaded all and searched them for payment/timing wording: none found beyond the "larger payout" sentence. — [Changelog JSON](https://bugcrowd.com/engagements/pinterest/changelog.json)
- Wayback snapshots dated 2016-03-14, 2017-02-15 and 2017-07-19 contain eligibility, tax and disclosure terms but no payment timing. — [2016-03](https://web.archive.org/web/20160314085402/https://bugcrowd.com/pinterest), [2017-02](https://web.archive.org/web/20170215090728/https://bugcrowd.com/pinterest), [2017-07](https://web.archive.org/web/20170719170344/https://bugcrowd.com/pinterest)
- Reward history: $50-$1,500 (2016) -> $100-$2,500 (early 2017) -> $100-$4,000 (mid 2017) — [Wayback](https://web.archive.org/web/20170719170344/https://bugcrowd.com/pinterest); P1 up to $15,001 (Nov 2018), P1 $20,000-$25,000 (Aug 2021), current ranges (Sep 2023). — [Changelog](https://bugcrowd.com/engagements/pinterest/changelog), [Announcements](https://bugcrowd.com/engagements/pinterest/announcements.json)
- The one ordering phrase in older briefs concerned a separate Google program: "After being rewarded and patched, certain vulnerabilities on our Android mobile app may qualify for an additional bounty through the Google Play Security Rewards Program." It is absent from the current (2025-11-04) version. — [2023-09-28 brief version](https://bugcrowd.com/engagements/pinterest/changelog/140eb848-37ed-4cfb-b17a-a6323d44b9cb)

### Inferences
- Pinterest has never put a payment-timing commitment in the public brief, at least in the versions available.

### Gaps
- Versions between the 2015 paid launch and Aug 2018 are covered only by the sampled snapshots, not exhaustively. Direct Wayback index queries were blocked by network policy.
