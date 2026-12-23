# Bugcrowd payout mechanics: submission to money received

Research date: 2026-12-23. Scope: platform-wide mechanics only. Nothing here is Pinterest-specific. Bugcrowd docs pages show no reliable "last updated" date, so "current" means "live on the docs site when retrieved".

## Stage-by-stage model

### Takeaway
After the reward is issued, payout is fast (processed every business day; PayPal same day, bank 1-2 business days officially). The slow and variable part is the customer: accepting the triaged report and clicking "Pay", which ranges from days to months.

### Cited Findings

**Official timing by stage**

| Stage | Who acts | Official timing |
|---|---|---|
| 1. Submitted to Triaged | Bugcrowd triage | P1 first touch listed as 1 business day, longer windows for P2-P5; "99+%" SLO hit rate claimed ([Managed Triage Guide, 2023](https://www.bugcrowd.com/wp-content/uploads/2023/11/Engineered-Triage-Guide.pdf)) |
| 2. Triaged to Unresolved (accepted) | Customer | Targets only: 5 days / 1 week ([Getting Started guide](https://docs.bugcrowd.com/customers/getting-started-with-bugcrowd/)), 7 days ([onboarding FAQ](https://docs.bugcrowd.com/customers/onboarding/with-bugcrowd)), 10 business days ([Viewing Tasks](https://docs.bugcrowd.com/customers/quick-start/viewing-tasks/)) |
| 3. Unresolved to reward issued | Customer | Recommended in the same step as acceptance ([Rewarding](https://docs.bugcrowd.com/customers/submission-management/rewarding)); task deadline 7 business days after acceptance ([Viewing Tasks](https://docs.bugcrowd.com/customers/quick-start/viewing-tasks/)) |
| 4. Reward issued to payment sent | Bugcrowd | 8-hour cancellation hold ([Threshold FAQ](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/frequently-asked-questions-payment-threshold)); daily payments Monday-Friday ([Payment Frequency](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/setting-up-payment-frequency/)) |
| 5. Payment sent to money received | PayPal / bank | PayPal same day, bank transfer 1-2 business days ([Payment Methods](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods)); PayPal "up to 24 hours or more" ([FAQ](https://docs.bugcrowd.com/researchers/payments/frequently-asked-questions-payment-methods)) |

**Researcher-reported durations (anecdotes)**

| Stage | Report | Date |
|---|---|---|
| 2 | P1 triaged in under 24h, still not accepted after 12+ days; later edit says "$10k in the bank" (payment date not stated) ([r/bugbounty](https://www.reddit.com/r/bugbounty/comments/1v033w1/what_does_triaged_state_on_bugcrowd_really_mean)) | submitted 3 July (2026) |
| 2+3+4+5 | "Exactly a week" from marked valid (points awarded) to getting paid, P4 ([r/bugbounty](https://www.reddit.com/r/bugbounty/comments/1wz9342/payment_after_issue_accepted_by_program_on)) | c. Oct 2026 |
| 3 | Another user in the same thread: 2+ months since acceptance and points, no payment ([r/bugbounty](https://www.reddit.com/r/bugbounty/comments/1wz9342/payment_after_issue_accepted_by_program_on)) | c. Oct 2026 |
| 3 | P2 marked Unresolved with points and apparently patched; 2 months with no bounty decision ([r/bugbounty](https://www.reddit.com/r/bugbounty/comments/1thy05n/found_what_i_believe_is_a_p1_on_a_bugcrowd)) | May 2026 |
| 4+5 | Payment sent 22 July, expected 27 July, still not in a Nepali bank on 1 Aug; commenters cite 4-5 days, 7 working days (SWIFT), and 7-14 days ([Facebook group](https://www.facebook.com/groups/theaskbuddie/posts/1036495512418482)) | Aug 2026 |

### Inferences
- With payment method and tax form already approved: reward issued to money received is about 0-2 business days for PayPal, about 1-3 business days for a domestic bank account, and about 3-10 calendar days for international SWIFT-type transfers. The SWIFT range rests on thin anecdotes.
- For a program meeting Bugcrowd's targets: triaged to money received is about 1-3 weeks. Adding the two task deadlines (10 + 7 business days) plus 1-2 business days of payout gives roughly 4 calendar weeks as a "slow but within target" bound.
- Outliers of 2+ months come from stages 2-3 (customer inaction), not from Bugcrowd's payment run.
- A realistic submission-to-payment planning figure for a responsive program is 1-4 weeks, with no upper guarantee. This is inference, not a published statistic.
- Holidays can stretch this around late December, since processing runs on US business days (Pacific Time) ([Days of Operation](https://docs.bugcrowd.com/researchers/onboarding/days-of-operation)).

### Gaps
- No published distribution of end-to-end submission-to-payment time.
- Researcher data points that separate "payment sent" from "payment received" are very few.

## When is a reward issued (trigger, approver, auto-reward rules)?

### Takeaway
The program owner issues the reward, normally when moving the report from Triaged to Unresolved; a fix (Resolved) is not required by the docs' recommended flow. The customer contract has a 5-business-day deemed-approval clause for Bugcrowd's reward recommendations, but I found no researcher-facing auto-accept or auto-reward rule.

### Cited Findings
- "You will know your submission has been accepted as valid when its status changes from Triaged to Unresolved. When this happens, the Program Owner will reward your submission." — [Getting Rewarded](https://docs.bugcrowd.com/researchers/receiving-rewards/getting-rewarded)
- Customers can reward at any point, but are advised to reward on the Triaged to Unresolved change. They click "Add Reward" then "Pay"; the amount cannot be changed after Pay. — [Rewarding](https://docs.bugcrowd.com/customers/submission-management/rewarding)
- Rewards can be cancelled within 8 hours, or later if unclaimed and no payment has been sent. — [Rewarding](https://docs.bugcrowd.com/customers/submission-management/rewarding)
- Substates: Unresolved (valid, needs fix) and Resolved (valid, fixed) are both "Accepted". — [Understanding Substates](https://docs.bugcrowd.com/researchers/reporting-managing-submissions/understanding-substates)
- Customer terms 2.6: Bugcrowd sends the customer a report of recommended rewards; the customer has five business days to approve or reject (only for out-of-scope or insufficient reproduction instructions). No notice in that window is deemed approval, and "Promptly following approval or deemed approval ... Bugcrowd will make payment". Applies "unless otherwise set forth in the applicable Order". — [Customer T&Cs](https://www.bugcrowd.com/customer-terms-and-conditions)
- Standard Disclosure Terms: you qualify if you are first AND the issue triggers a code or configuration change; program brief terms supersede. — [Standard Disclosure Terms](https://www.bugcrowd.com/resources/hacker-resources/standard-disclosure-terms)
- Customers are asked to reward "ideally, never more than seven days". — [Onboarding FAQ](https://docs.bugcrowd.com/customers/onboarding/with-bugcrowd)
- "The fastest path to a program's success is for its owner to accept and reward applicable triaged reports within two weeks of them being validated by Bugcrowd, and 90% of programs operate within this timeline." Reports older than two weeks are tagged "aging" and escalated to a Technical Customer Success Manager. — [Managed Triage Guide, 2023](https://www.bugcrowd.com/wp-content/uploads/2023/11/Engineered-Triage-Guide.pdf)
- Researcher comment: the report sits in the customer's queue until they click Add Award; points without money may be a bad sign because the payment screen pops up at the same click. — [r/bugbounty, c. Oct 2026](https://www.reddit.com/r/bugbounty/comments/1wz9342/payment_after_issue_accepted_by_program_on)

### Inferences
- The 5-day deemed approval is a contract term between Bugcrowd and the customer. It may not fire for self-managed reward clicks, and researchers cannot invoke it directly. Do not treat it as a guarantee that money follows 5 business days after triage.
- The customer deadlines are targets, not enforced limits; the anecdotes of 2+ months are consistent with that.

### Gaps
- No documentation says what happens if a customer never accepts or never rewards, beyond the "aging" escalation and the researcher "Request a Response" / support routes.
- The 5 / 7 day / 10 business day acceptance figures conflict across docs; I could not tell which is current policy.

## Payout timing, methods, thresholds, setup delays, restrictions, 2024-2026 changes

### Takeaway
Current methods are bank transfer and PayPal (Bitcoin for select programs), paid daily on business days. First payout can stall on tax-form setup/approval; since May 2026 identity verification is required before submitting to Managed Bug Bounty programs.

### Cited Findings
**Schedule**
- "Payments are processed every business day." — [Rewarding](https://docs.bugcrowd.com/customers/submission-management/rewarding)
- "Daily" frequency pays Monday through Friday; if that day's run has already happened, the next day. — [Payment Frequency](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/setting-up-payment-frequency/)
- Optional threshold mode accumulates rewards (maximum threshold $10,000); "Schedule Payment" pays within 24 hours or sooner; new rewards are held 8 hours first. — [Threshold FAQ](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/frequently-asked-questions-payment-threshold)
- CONFLICT: other live pages still say payments go out Wednesdays for rewards made by Tuesday midnight PST — [Viewing Your Payments](https://docs.bugcrowd.com/researchers/payments/viewing-payments/), [Pausing Payments](https://docs.bugcrowd.com/researchers/payments/viewing-payments/pausing-payments), [Hacker FAQ (indexed 2022)](https://www.bugcrowd.com/hackers/faqs)
- Trolley (payment processor) case study: Bugcrowd moved from weekly spreadsheet payments to daily payments (Trolley customer since 2020; page indexed 2023). — [Trolley](https://trolley.com/success-stories/bugcrowd)

**Methods and minimums**
- Bank transfer (1-2 business days) and PayPal (same day). — [Payment Methods](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods)
- Bitcoin for select programs; Bugcrowd covers fees from its account to the provider, not later fees. — [FAQ](https://docs.bugcrowd.com/researchers/payments/frequently-asked-questions-payment-methods)
- Processor minimums (effective 2022): about $1 ACH/EFT, about $3 SEPA/FPS and similar, $20 SWIFT wire; smaller amounts are not processed. — [Bank Transfer setup](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/setting-up-bank-transfer-payment-method)
- Payoneer appears in older Bugcrowd material but not in the current method list. — [older Microsoft blog](https://www.bugcrowd.com/blog/microsoft-selects-bugcrowd-to-expand-payment-options-and-pay-bug-hunters-faster) vs [Payment Methods](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods)

**First-time setup**
- At least one payment method is required, plus a tax form (W-9 for US persons, W-8BEN for others). — [Payment Methods](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods)
- Tax forms must be on file for payouts; bank account holder name must match the recipient; no third-party payments. — [Bank Transfer setup](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/setting-up-bank-transfer-payment-method)
- Researchers may need extra verification, tax information and third-party processor terms; rewards unclaimed or undeliverable for six months are forfeited. Minimum age is majority / 18. — [Standard Disclosure Terms](https://www.bugcrowd.com/resources/hacker-resources/standard-disclosure-terms)
- Anecdote (c. Aug 2026): a Uruguayan researcher waited on W-8BEN acceptance; a commenter fixed an expired form via support (missing tax ID number), then expected money within "several days". — [r/bugbounty](https://www.reddit.com/r/bugbounty/comments/1vfn2rx/how_to_payout_bounty_on_bugcrowd)

**2024-2026 changes**
- May 2026: identity verification (government ID plus live selfie, via Jumio) is mandatory before submitting to Managed Bug Bounty programs, excluding on-demand ones. Those already verified for payments need not repeat. — [Changelog](https://docs.bugcrowd.com/changelog/researchers/verifying-your-identity), [Verifying Your Identity](https://docs.bugcrowd.com/researchers/managing-account/account-settings/verifying-your-identity), [Blog, May 2026](https://www.bugcrowd.com/blog/continuing-our-work-to-reduce-ai-slop-submissions-and-protect-signal-quality)

### Inferences
- The Wednesday wording is very likely stale text from before the daily-payment system; the frequency, threshold and rewarding pages all describe daily processing.
- Setting up payment method and tax form before the first reward removes the main avoidable delay. For Managed programs, identity verification now happens before submission, so it should not delay payout.

### Gaps
- No official list of payout-restricted or sanctioned countries retrieved (Terms of Service page not read).
- No official duration for tax-form review/approval.
- No dated announcement of the switch to daily payments, and no 2024-2026 change to the payment rail found (not proof there was none).

## Does Bugcrowd publish median times?

### Takeaway
I found no platform-wide median time to reward or to payment. The closest public figure is the per-program "Validation within N days" statistic, which is about accept/reject, not payment.

### Cited Findings
- Engagement pages show "Validation within N days: 75% of submissions are accepted or rejected within N days in last 3 months" plus "Average payout" (a money amount, not a time). — [example: Bugcrowd's own engagement](https://bugcrowd.com/engagements/bugcrowd)
- Customer-only Insights track "Mean days to triage" and "Mean days to review" (Triaged to accepted). — [Insights Metrics Glossary](https://docs.bugcrowd.com/customers/reporting-security-program/insights-metrics-glossary/)
- The customer-only Program Health report includes "researcher payment time". — [Generating reports](https://docs.bugcrowd.com/generating-reports/)
- Inside the Mind of a Hacker 2026 surveys 2,000+ hackers; retrieved excerpts showed no payment-time statistic. — [report PDF](https://www.bugcrowd.com/wp-content/uploads/2026/01/Inside-the-Mind-of-a-Hacker-2026.pdf)
- The only platform-level acceptance+reward benchmark found is the "90% of programs within two weeks of validation" claim. — [Managed Triage Guide, 2023](https://www.bugcrowd.com/wp-content/uploads/2023/11/Engineered-Triage-Guide.pdf)

### Inferences
- Pinterest's engagement page "Validation within" figure is probably the best public program-specific proxy for stages 1-2; stages 4-5 come from the platform rules above. Stage 3 usually coincides with stage 2 but is not guaranteed to.

### Gaps
- Docs found do not define exactly which state change ends the "Validation within" clock.
- The full Inside the Mind of a Hacker PDF was not read end to end.

## What researchers report about payment delays (2024-2026)

### Takeaway
Reported delays are mostly customers not accepting or not rewarding, plus 2026 triage backlog; complaints about the payout step itself concern tax-form approval, international bank processing and fees. The sample is small and self-selected.

### Cited Findings
- One week from valid to paid, versus 2+ months with no payment, in one thread. — [r/bugbounty, c. Oct 2026](https://www.reddit.com/r/bugbounty/comments/1wz9342/payment_after_issue_accepted_by_program_on)
- P2 accepted and patched, two months of silence on the bounty, Request-a-Response expiring. — [r/bugbounty, May 2026](https://www.reddit.com/r/bugbounty/comments/1thy05n/found_what_i_believe_is_a_p1_on_a_bugcrowd)
- Accepted P1 left "Unresolved" for 5+ months while Bugcrowd reported it could not get a customer response (about fix/communication; reward status unclear). — [Infosec Exchange, Dec 2025](https://infosec.exchange/@SecureOwl/115798581533607182)
- Triage slowdown: reports waiting 10-25+ days versus 3-5 days previously. — [r/bugbounty, Mar 2026](https://www.reddit.com/r/bugbounty/comments/1s3g040/bugcrowd_triage_getting_slower_lately)
- Appeals and support are slow: support first reply from 4 days to 2 weeks; requests unanswered for weeks. — [Leon Becker blog, Sep 2026](https://blog.leonbecker.de/bugcrowd-is-currently-fundamentally-broken)
- International bank transfer delays and bank-side document checks (Nepal). — [Facebook group, Aug 2026](https://www.facebook.com/groups/theaskbuddie/posts/1036495512418482)
- A first cashout had about $60 deducted by the receiving bank as an international transfer fee. — [X, Dec 2025](https://x.com/YShahinzadeh/status/1995593396690501833)

### Inferences
- To shorten time to money: finish payment method and tax form early, use daily (not threshold) frequency, prefer PayPal if speed matters more than fees, and use Request a Response or support once acceptance passes about two weeks.

### Gaps
- No systematic or statistically meaningful data on payment delays; anecdotes skew toward problems.
- Several Reddit posts were read only as excerpts, and comment threads were not always fully retrievable.
- Firecrawl ran out of credits late in the research; Tavily and Parallel were used for the rest.
