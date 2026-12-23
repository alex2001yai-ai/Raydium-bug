# Pinterest (Bugcrowd) submission-to-payment: first-hand researcher accounts (compiled 2026-12-23)

## Which writeups include a disclosure timeline for a Pinterest report?

### Takeaway
Seven dated first-hand accounts give submission-to-reward times of 2.7, 6, 6.5, 7.5, 17.4, 25.4 and 99 days (median about 7.5 days), but only one of them (99 days, 2025) falls in 2023-2026. None of the seven gives the date money arrived, so submission-to-payment cannot be computed from any of them.

### Cited Findings

Times are UTC. "Reward" means the reward was issued or posted on Bugcrowd, not that money arrived. Payment date is "not stated" in every story.

- **S7 (2025, the only recent one), Muhammad Alqi Fahrezi.** P4, $200. Submitted 2025-08-12; triaged 2025-08-23; fix date not stated; reward 2025-11-19. Submission to reward 99 days; submission to payment not computable. Quote: "I was rewarded with a $200 bounty from Pinterest, but it took them three months to issue the reward. - Submitted: Aug 12, 2025 - Triaged: Aug 23, 2025 - Follow-up: Sep 12, 2025 - Follow-up by Bugcrowd Support: Sep 16, 2025 - Follow-up again: Oct 8, 2025 - Accepted with severity reduced to P4: Oct 23, 2025 (but no reward yet) - Follow-up regarding reward: Nov 7, 2025 - Follow-up again: Nov 18, 2025 - Reward issued ($200): Nov 19, 2025" — [LinkedIn post](https://www.linkedin.com/posts/mohammedalqi_securityresearcher-bugbounty-activity-7396760478468808705-8ISu)
- **S6 (2018), Arnold Anthony, CSRF account takeover.** $2,400; severity not captured. Reported 2018-12-01; triaged, rewarded and fixed all on 2018-12-07. Submission to reward 6 days. Quote (timeline rows): "1st December 2018 Vulnerability reported / 7th December 2018 Triaged / 7th December 2018 Pinterest rewarded a bounty of $2400 / 7th December 2018 Vulnerability fixed" — [bugbounty.wiki (rewrite of the original)](https://bugbounty.wiki/r/pinterest-how-i-could-have-taken-over-any-pinterest-account)
  - The same four dates appear in a Chinese translation: "2018.12.1 漏洞上报 / 2018.12.7 漏洞分类 / 2018.12.7 Pinterest发放我$2400美金奖励 / 2018.12.7 漏洞修复" — [sechub.in](https://sechub.in/view/1529867)
- **S1 (2018-19), nerdwell, "Secret Board Name Exposure".** P1, $5,000, 40 points. submission.created 2018-12-28T09:36:03Z; triaged 2019-01-03T17:22:33Z; unresolved 2019-01-03T22:40:25Z; reward_created $5,000 2019-01-03T22:41:05Z; resolved 2019-01-03T23:46:42Z. Submission to reward 6.5 days (over the New Year holiday). The report summary says it came from a CTF-style bounty Pinterest posted in 2018, so it may not be typical. Source is the activity feed embedded in the page — [Bugcrowd disclosure](https://bugcrowd.com/disclosures/0849f218-4132-4396-ba93-943861f07955/secret-board-name-exposure)
- **S2 (2022), pescobar, Idea Pin comment/analytics bug.** P3, 10 points, cash amount not shown. submission.created 2022-07-02T11:37:00Z; triaged 07-07T16:38:07Z; unresolved 07-08T20:44:43Z; researcher comments 07-15 to 07-26 (text not public); Bugcrowd support blocker 07-27T14:47Z; reward_created 07-27T21:45:20Z; resolved 2022-09-24T00:05:53Z. Submission to reward 25.4 days — [Bugcrowd disclosure](https://bugcrowd.com/disclosures/0e1a5b2b-4046-4ff9-9df7-9173560d2eaf/attacker-can-make-other-pinner-s-idea-pin-can-t-be-commented-and-the-analytics-on-idea-pin-page-can-t-be-seen-by-the-owner)
- **S3 (2021), arthbajpai277 with a collaborator, email verification bypass by race condition.** P4, 5 points, cash amount not shown. submission.created 2021-08-12T09:42:55Z; not_applicable 08-19T19:00:38Z; re-opened as unresolved 08-19T22:46:44Z; reward_created 08-19T22:47:38Z; resolved 08-25T19:15:11Z. Submission to reward 7.5 days — [Bugcrowd disclosure](https://bugcrowd.com/disclosures/03224a0c-6255-47a1-9b69-2cdb3f00e149/email-verification-bypass-using-race-condtion)
- **S4 (2020), arthbajpai277, multiple privilege escalations.** P4, 10 points, cash amount not shown. submission.created 2020-07-25T10:22:29Z; wont_fix 07-29 then re-opened; triaged 08-11T15:55:50Z; unresolved 08-11T18:38:53Z; reward_created 08-11T18:55:41Z; resolved 2020-11-01T22:39:47Z. Submission to reward 17.4 days — [Bugcrowd disclosure](https://bugcrowd.com/disclosures/e0e71bd1-789b-4304-be0e-a9bb4e23338e/multiple-privilege-escalations-using-a-low-privileged-user)
- **S5 (2020), Abhishek00, Pinterest Lite Android WebView.** P4, three $200 reward events ($600). submission.created 2020-04-11T04:51:31Z; unresolved 04-13T21:27:55Z; $200 on 04-13T21:34:06Z; $200 on 04-16T23:23:09Z; $200 on 05-29T21:24:11Z; resolved 2020-11-01T04:40:14Z. Submission to first reward 2.7 days, to last 48.7 days. The page labels the engagement "Undisclosed"; the title and actor names are Pinterest's — [Bugcrowd disclosure](https://bugcrowd.com/disclosures/bf6f1ebf-df4f-410c-aaf0-e25b373b2f75/pinterest-lite-can-be-opened-via-launcheractivity-to-load-arbitrary-urls-and-execute-javascript-in-a-webview)

Reward posts with no submission date (no duration computable):

- Abolfazl Mesbah, posted 2025-09-14: "Thrilled to announce I just earned a $2000 bounty from Pinterest" — [LinkedIn](https://www.linkedin.com/posts/mesbahdev_bugbounty-cybersecurity-pinterest-activity-7373035882909589505-sR7u)
- Redza Permana, "my first P2 (High) finding on Pinterest"; no amount or dates — [LinkedIn](https://www.linkedin.com/posts/rdzsp_bugbounty-bugbountytips-bugcrowd-activity-7408926177643569152-jrPp)

### Inferences
- Five of the seven dated accounts are Bugcrowd-recorded events, so their reward timestamps are strong. S6 and S7 are researcher-reported.
- The 99-day case is the only recent data point and was posted as a complaint, so it is likely the slow end rather than typical. One case cannot establish a typical value.
- A rough submission-to-payment estimate would be submission-to-reward plus Bugcrowd's payment processing (a few business days if the payment method and tax form are already set up). This is a construction, not an observed Pinterest figure.

### Gaps
- No account anywhere states the date the money arrived.
- Only one dated account from 2023-2026.
- Excluded: the 2022 [rdzsp Medium post](https://medium.com/@rdzsp/getting-paid-with-just-picking-color-bug-bounty-d3dbbac277fa). Its timeline is for a redacted private program, not Pinterest.
- Reddit comment threads could not be retrieved (403, archive errors), including a [2026 r/bugbounty thread on Pinterest triage time](https://www.reddit.com/r/bugbounty/comments/1s8inta/pinterest_bugcrowd_triage_time_steadily).
- Non-English coverage was limited. YouTube descriptions and conference slides were not systematically searched.
- The original S6 blog on infosecflash.com is unreachable.

## Does Pinterest reward at triage/validation, or only after the fix is deployed?

### Takeaway
The evidence consistently shows rewards are issued at or after validation and before the report is marked Resolved; waiting for the fix is not required. The delay from validation to reward ranges from about one minute to several weeks.

### Cited Findings
- S1: reward about 1 minute after "unresolved" (validated, not fixed) and about 1 hour before "resolved" — [Bugcrowd](https://bugcrowd.com/disclosures/0849f218-4132-4396-ba93-943861f07955/secret-board-name-exposure)
- S2: reward 19 days after validation, about 58 days before resolved — [Bugcrowd](https://bugcrowd.com/disclosures/0e1a5b2b-4046-4ff9-9df7-9173560d2eaf/attacker-can-make-other-pinner-s-idea-pin-can-t-be-commented-and-the-analytics-on-idea-pin-page-can-t-be-seen-by-the-owner)
- S3: reward about 1 minute after validation, about 6 days before resolved — [Bugcrowd](https://bugcrowd.com/disclosures/03224a0c-6255-47a1-9b69-2cdb3f00e149/email-verification-bypass-using-race-condtion)
- S4: reward 17 minutes after validation, about 82 days before resolved — [Bugcrowd](https://bugcrowd.com/disclosures/e0e71bd1-789b-4304-be0e-a9bb4e23338e/multiple-privilege-escalations-using-a-low-privileged-user)
- S5: first reward 6 minutes after validation, about 200 days before resolved — [Bugcrowd](https://bugcrowd.com/disclosures/bf6f1ebf-df4f-410c-aaf0-e25b373b2f75/pinterest-lite-can-be-opened-via-launcheractivity-to-load-arbitrary-urls-and-execute-javascript-in-a-webview)
- 2026 accepted-reports feed: several reports show a dollar amount while still "unresolved" at retrieval, e.g. J0ck3r $3,000 (submitted 2026-10-20, accepted 10-29), whatschema $3,000 (10-26, 10-29), g3rm97 $500 (11-20, 12-03), hungnqdz $300 (10-09, 11-24). The feed gives no reward date — [Pinterest CrowdStream](https://bugcrowd.com/engagements/pinterest/crowdstream.json?filter_by=accepted)
- S7 (2025): reward came 27 days after "Accepted" (Oct 23 to Nov 19) and only after two more follow-ups — [LinkedIn](https://www.linkedin.com/posts/mohammedalqi_securityresearcher-bugbounty-activity-7396760478468808705-8ISu)
- The program brief says "reward decisions are at the sole discretion of Pinterest's security team"; no promise about reward timing was seen in the parts reviewed — [program brief changelog](https://bugcrowd.com/engagements/pinterest/changelog/404acb1a-eb4d-4fd9-9c00-ebbfce65d845.json)
- Bugcrowd's general guidance: the program owner rewards when a submission moves from Triaged to Unresolved — [researcher docs](https://docs.bugcrowd.com/researchers/receiving-rewards/getting-rewarded/); rewards can be given at any point and "Payments are processed every business day" — [customer docs](https://docs.bugcrowd.com/customers/submission-management/rewarding)
- After reward, Bugcrowd's docs give bank transfer as 1-2 business days and PayPal as same day, with a tax form required — [payment methods](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods)

### Inferences
- "Rewarded on validation" is the normal pattern, but it is not guaranteed to be immediate (S2 19 days, S7 27 days).
- Dollar amounts on unresolved reports in the 2026 feed indicate Pinterest still rewards before the fix today.

### Gaps
- No Pinterest statement saying rewards are issued at triage.
- The 2026 feed cannot show how long acceptance-to-reward takes.

## Any reports of delayed, disputed or missing payments for Pinterest specifically?

### Takeaway
One explicit delay complaint (2025, three months to reward) and some severity-downgrade disputes were found. No report of a Pinterest reward that was never paid, or of money failing to arrive after reward, was found.

### Cited Findings
- Delay: "it took them three months to issue the reward"; severity was also reduced to P4 — [Fahrezi, LinkedIn](https://www.linkedin.com/posts/mohammedalqi_securityresearcher-bugbounty-activity-7396760478468808705-8ISu)
- A commenter on that post, Redza Permana (who has posted about his own Pinterest findings), wrote in Indonesian, roughly "you have to keep asking 'any update?'" (translation mine) — [same post](https://www.linkedin.com/posts/mohammedalqi_securityresearcher-bugbounty-activity-7396760478468808705-8ISu)
- Severity dispute (2026): "Started as P2 triaged, finished as P4 — not sure why the severity was lowered." In the comments the author says in Arabic that unfortunately this was not the first time (translation mine). No dates or payment complaint — [mohammed ashraf, LinkedIn](https://www.linkedin.com/posts/mohammed-ashraf-%D9%85%D8%AD%D9%85%D8%AF-%D8%A2%D9%84-%D8%BA%D9%88%D9%8A%D9%86%D9%85-0574ab331_bugcrowd-hackerone-synack-activity-7437257240761327618-EMP_)
- Reports initially closed and then re-opened and rewarded: S3 (not_applicable to unresolved in under 4 hours) — [Bugcrowd](https://bugcrowd.com/disclosures/03224a0c-6255-47a1-9b69-2cdb3f00e149/email-verification-bypass-using-race-condtion); S4 (wont_fix, then triaged 13 days later) — [Bugcrowd](https://bugcrowd.com/disclosures/e0e71bd1-789b-4304-be0e-a9bb4e23338e/multiple-privilege-escalations-using-a-low-privileged-user)
- Amount complaint, not timing (2020): a Hacker News user listed Pinterest among programs whose payout per hour worked was below minimum wage — [HN](https://news.ycombinator.com/item?id=25335874)

### Inferences
- S2's repeated researcher comments and a support intervention hours before the reward suggest the researcher may have been chasing it, but the comment text is hidden.

### Gaps
- Absence of missing-payment reports is not proof none happened; Reddit and private Discord or Telegram discussions were not accessible.
- General Bugcrowd payment-delay complaints exist but were not tied to Pinterest and are left out.

## Do any accounts refer to Pinterest on a different platform (HackerOne) or pre-Bugcrowd?

### Takeaway
No HackerOne or pre-Bugcrowd payment account was found. Pinterest's paid program has run on Bugcrowd since 2015.

### Cited Findings
- Pinterest's program launched on Bugcrowd unpaid (kudos) in May 2014 — [Pinterest Engineering, 2014](https://medium.com/@Pinterest_Engineering/introducing-our-bug-bounty-program-d1f8532c34e5)
- Cash rewards began in March 2015 — [SecurityWeek, 2015](https://www.securityweek.com/pinterest-starts-paying-researchers-who-report-vulnerabilities)
- Pinterest credits "Heroes of Pinterest" who helped before Bugcrowd; no timing or payment data — [responsible disclosure statement](https://policy.pinterest.com/responsible-disclosure-statement)
- hackerone.com/pinterest is an unclaimed, community-maintained directory page that says it is not affiliated with Pinterest — [HackerOne](https://hackerone.com/pinterest)
- 2015 API XSS found by Vulnerability Lab: patched about two weeks after notification; no reward or payment information — [Threatpost](https://threatpost.com/pinterest-fixes-validation-vulnerability-in-api/113581/)

### Inferences
- All payment timing for Pinterest should be read as Bugcrowd timing.

### Gaps
- None of the searches surfaced a HackerOne-era Pinterest report.
