# Budget six weeks for Pinterest payouts

Expect **about 6 weeks** from submitting a valid, first-to-report bug to having the money, and **about 4 to 5 months** on a slow run. Both totals are estimates built stage by stage. **No public source gives the date money arrived** for any Pinterest report, so there is no measured submission-to-payment figure, and Pinterest's brief promises no timeline ([program brief](https://bugcrowd.com/engagements/pinterest/changelog/404acb1a-eb4d-4fd9-9c00-ebbfce65d845.json)). The spread comes mainly from **how long Pinterest takes to accept the report**: a median of 33 days and a 90th percentile of 93 days for listed reports accepted from late June to late December 2026 ([public accepted-reports feed](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)). Once a reward is issued, payout usually takes days.

## A typical report takes six weeks, a slow one months

| Stage | Typical path | Slow path | How solid |
|---|---|---|---|
| Submission to acceptance | 33 days | 93 days | **Measured**: median and 90th percentile of 86 reports ([feed](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)) |
| Acceptance to reward issued | Up to 1 week | About 4 weeks | **Estimate** from scattered bounds; no median exists |
| Reward issued to money sent | About 1 business day | Up to 8 days | **Bugcrowd policy**; its pages conflict |
| Money sent to received | 0 to 2 business days | 3 to 10 days | **Policy** ([payment methods](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods)); slow figure covers international transfers and rests on thin anecdotes ([one example](https://www.facebook.com/groups/theaskbuddie/posts/1036495512418482)) |
| **Submission to money** | **About 6 weeks (5 to 7)** | **About 4 to 5 months** | **Estimate**, not a median or percentile |

The totals are planning scenarios. The stages come from different samples and from policy, so adding them does not produce a true end-to-end median. The slow path is not a ceiling: one report took 200 days just to reach acceptance.

Bugcrowd disagrees with itself on the payout run. One page says payments are processed **every business day** after an 8-hour cancellation window ([rewarding docs](https://docs.bugcrowd.com/customers/submission-management/rewarding)). Another still says **Wednesdays**, for rewards submitted by Tuesday midnight PST ([payments docs](https://docs.bugcrowd.com/researchers/payments/viewing-payments/)). The typical path assumes daily runs; the slow path allows for the Wednesday wait.

## Recent evidence stops at the reward, not the money

Comparing submission times with archived copies of the feed gives limits for individual reports. All run to reward issued, so payout time comes on top.

| Report | Submission to reward issued | Source |
|---|---|---|
| P4, $500, filed 20 Nov 2026 | Under 22 days | [Archived 11 Dec](https://web.archive.org/web/20261211223817id_/https://bugcrowd.com/engagements/pinterest/crowdstream.json?is_preview=true) |
| P1, $25,000, filed 9 Sep 2026 | Under 33 days | [Archived 12 Oct](https://web.archive.org/web/20261012044750id_/https://bugcrowd.com/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures) |
| P4, $300, filed 19 Aug 2026 | Under 50 days | [Archived 8 Oct](https://web.archive.org/web/20261008011857id_/https://bugcrowd.com/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures) |
| P3, $1,000, filed 15 Aug 2026 | 71 to 130 days | [No cash on 26 Oct](https://web.archive.org/web/20261026025845id_/https://bugcrowd.com/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures), [cash by 23 Dec](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=2) |
| P4, $200, filed 12 Aug 2025 | 99 days: 72 to acceptance, 27 more to reward, with repeated follow-ups | [Researcher's own account](https://www.linkedin.com/posts/mohammedalqi_securityresearcher-bugbounty-activity-7396760478468808705-8ISu) |

An "under" figure reflects when the feed happened to be archived, so the reward could have landed much earlier. The archived copies were read through a connected fetch tool after direct access from this environment failed.

Exact reward timestamps turned up only in five disclosed reports from 2018 to 2022. They took [2.7](https://bugcrowd.com/disclosures/bf6f1ebf-df4f-410c-aaf0-e25b373b2f75/pinterest-lite-can-be-opened-via-launcheractivity-to-load-arbitrary-urls-and-execute-javascript-in-a-webview), [6.6](https://bugcrowd.com/disclosures/0849f218-4132-4396-ba93-943861f07955/secret-board-name-exposure), [7.5](https://bugcrowd.com/disclosures/03224a0c-6255-47a1-9b69-2cdb3f00e149/email-verification-bypass-using-race-condtion), [17.4](https://bugcrowd.com/disclosures/e0e71bd1-789b-4304-be0e-a9bb4e23338e/multiple-privilege-escalations-using-a-low-privileged-user) and [25.4](https://bugcrowd.com/disclosures/0e1a5b2b-4046-4ff9-9df7-9173560d2eaf/attacker-can-make-other-pinner-s-idea-pin-can-t-be-commented-and-the-analytics-on-idea-pin-page-can-t-be-seen-by-the-owner) days from submission to first reward. **Do not plan on these**: they are old, few and self-selected. The 2021 report's "distributed the payment" log line carries the same second as the reward's creation, so it does not show when money arrived.

## The wait for acceptance decides the spread

Of the 86 reports, **48% were accepted within 30 days of submission, 80% within 60 and 88% within 90**, with a range of 0 to 200 days ([feed](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)). The 23 that show a cash amount look similar: median 35 days, middle half about 12 to 48. The program page's fast validation figure counts rejections as well as acceptances ([program page](https://bugcrowd.com/engagements/pinterest)), so it does not tell you how long a valid report waits.

Severity explains little between the two common tiers, with medians of 31 days for P3 and 38 for P4. The three P2s were accepted within 4 days, too few to rely on. The fix does not hold up payment either: **20 of the 23 reports showing cash were still marked unfixed**.

The reward step is the second source of delay. Cash has appeared [about a day after acceptance](https://web.archive.org/web/20261008011857id_/https://bugcrowd.com/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures), while other reports showed none [about three weeks after](https://web.archive.org/web/20250604004622id_/https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures).

## Private logs would change the estimate most

Activity logs and Bugcrowd Payments pages from a few recent Pinterest hunters would replace these scenarios with real totals. The next factor is whether October 2026 was unusual: **38 of the 86 acceptances fell in that month**, which looks like a backlog being cleared. Excluding October lowers the median to about 28 days. December's eight acceptances had a median of only 5 days, but that leaves out every report still pending, so it flatters the current queue.

Your own setup can add delay. Payouts require a payment method and tax form, and rewards left unclaimed or undeliverable for six months are forfeited ([Bugcrowd terms](https://www.bugcrowd.com/resources/hacker-resources/standard-disclosure-terms)). A payment threshold, if you set one, holds money until you reach it ([threshold FAQ](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/frequently-asked-questions-payment-threshold)). Holidays also matter now, since processing follows US business days ([days of operation](https://docs.bugcrowd.com/researchers/onboarding/days-of-operation)). None of this timeline applies to duplicates, which earn points and no cash ([reward docs](https://docs.bugcrowd.com/researchers/receiving-rewards/getting-rewarded)).

## Conclusion

Watch for acceptance (the change to "Unresolved"), not triage. If the money has a deadline, plan on the slow path, because nothing public commits Pinterest to the typical one.

If an accepted report still has no reward after about two weeks, ask through Bugcrowd. Its 2023 triage guide sets two weeks from validation as the mark for accepting and rewarding, after which it flags reports as aging ([Managed Triage Guide](https://www.bugcrowd.com/wp-content/uploads/2023/11/Engineered-Triage-Guide.pdf)). Record your submission, acceptance, reward and receipt dates: the last of these is the figure no public source has.
