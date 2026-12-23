# Pinterest (Bugcrowd): acceptance-to-reward lag, bounds from public data

Data pulled 2026-12-23 about 02:28 to 03:00 UTC, logged out. "Capture" means a Wayback Machine snapshot; its timestamp is UTC. "Accepted" is the date-only `accepted_at` field. Upper bounds are counted from 00:00 UTC on the accepted date to the first observation that shows cash, so they are deliberately generous. "Reward issued" does not mean money received.

## Does a cash amount mean the reward was issued, and what are the tightest bounds from the current snapshot?

### Takeaway
Yes: in a test on 160 public disclosures, all 14 shown amounts matched logged reward events. From the current snapshot alone the tightest bound is 20 days (one $500 entry); a Wayback capture tightens that entry to under 9 days (next section). The 5 newest acceptances hide their amounts, so nothing can be said about them.

### Cited Findings

**Is the assumption true?**
- Bugcrowd docs: the feed shows reward amount "based on the configured visibility settings". Researchers have a "Show rewards" toggle, and program owners can also set CrowdStream visibility per submission. The docs do not state when the amount first appears. — [Viewing Activity Feed in CrowdStream](https://docs.bugcrowd.com/researchers/reporting-managing-submissions/viewing-program-activity-feed-in-crowdstream)
- Test run for this note on the 160 entries in pages 1 to 8 of the platform-wide disclosed list (accepted Jan 2025 to Dec 2026, mostly from mid-2025 on), comparing each feed entry with its activity log — [disclosed list JSON](https://bugcrowd.com/crowdstream.json?page=1&filter_by=disclosures), pages 2 to 8 use `?page=N`:

| Feed state | n | Has a `submission.reward_created` event |
|---|---|---|
| Cash amount shown | 14 | 14 (shown amount equals the sum of the events in all 14) |
| `amount: null` | 92 | 0 |
| No `amount` key | 54 | 8 |

- A reward can be cancelled within 8 hours, or later if unclaimed and unpaid. So "issued" is not "paid". — [Rewarding docs](https://docs.bugcrowd.com/customers/submission-management/rewarding)
- `accepted_at` equalled the UTC date of the first move into an accepted state in 159 of the same 160 reports. In the other one the report had left the accepted state and returned, and the later date was shown. — [disclosed list JSON](https://bugcrowd.com/crowdstream.json?page=1&filter_by=disclosures)
- This reset happens on Pinterest too: entry 4dcdeb01 showed "accepted 23 Oct 2026" (P3) in a [26 Oct capture](https://web.archive.org/web/20261026025845id_/https://bugcrowd.com/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures) and shows 24 Nov 2026 (P4) in the [live feed](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1) now.

**Tightest bounds from the current snapshot alone** — [Pinterest CrowdStream JSON, pages 1 to 5](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)

| ID | Priority | Cash | Accepted | Lag is at most (calendar days to 23 Dec) |
|---|---|---|---|---|
| f807cbe3 | P4 | $500 | 2026-12-03 | 20 |
| 0a81ce74 | P4 | $300 | 2026-11-24 | 29 |
| ca118e89 | P3 | $1,000 | 2026-11-09 | 44 |
| 2085399e | P3 | $1,000 | 2026-10-30 | 54 |
| 0ca1012c / 60082039 | P3 | $3,000 each | 2026-10-29 | 55 |

**Recently accepted entries, by what the feed shows** — [same JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)

| Accepted within last | Total | Cash | `amount: null` | No `amount` key |
|---|---|---|---|---|
| 14 days | 5 | 0 | 0 | 5 |
| 30 days | 11 | 2 | 0 | 9 |
| 60 days | 30 | 7 | 0 | 23 |
| 90 days | 57 | 17 | 1 | 39 |

- Since 1 Oct 2026, 17 Pinterest entries have a visible amount field: 16 show cash and 1 shows null. — [same JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)
- The null one is 048365e3: P2, accepted 2026-10-14, resolved 2026-12-22, 20 points, still no cash after about 70 days. — [same JSON, page 3](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=3)

**Can "not yet rewarded" be told apart from hidden or points-only?**
- Hidden can be told apart from null. When the amount is hidden, both `amount` and `points` keys are missing. When visible but with no cash, the keys are present and `amount` is null. — [Pinterest CrowdStream JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)
- A missing key does not mean unrewarded: Pinterest's 2020 to 2022 disclosed reports 03224a0c, e0e71bd1 and 0e1a5b2b show no amount in the feed, yet each log has a reward event, e.g. [e0e71bd1](https://bugcrowd.com/disclosures/e0e71bd1-789b-4304-be0e-a9bb4e23338e/multiple-privilege-escalations-using-a-low-privileged-user).

### Inferences
- `amount: null` means "no cash reward recorded at that moment". It cannot separate "pending" from "will get points only".
- Current-snapshot bounds are loose mostly because nobody observed these entries earlier, not because rewards took that long.
- A later bonus would raise the shown total, so cash shown proves that at least one reward had been issued.

### Gaps
- For 65 of the 90 current entries the amount is hidden and the lag cannot be bounded at all.
- The 160-report test is a self-selected set (disclosed reports), mostly from other programs.

## Do archived snapshots show an entry without an amount and later with one, or tighten the bounds?

### Takeaway
Yes. One 2026 entry is bracketed on both sides (more than 2 days, at most 61 days), and several captures give tight upper bounds: about 1, 2, 3, 7 and 9 days. Other captures show visible entries still without cash 19 to 23 days after acceptance, so Pinterest does not always reward at acceptance.

### Cited Findings

**The two-sided bracket**
- 1f0514ef (P3, accepted 2026-10-23) had `amount: null` in the [capture of 2026-10-26 02:58](https://web.archive.org/web/20261026025845id_/https://bugcrowd.com/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures) and shows $1,000 in the [live feed](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=2) on 23 Dec. Lag: more than 2.1 days, less than 61.1 days.

**Tight upper bounds (cash already visible at capture)**

| ID | Priority | Cash | Accepted | Capture showing cash | Lag is less than |
|---|---|---|---|---|---|
| 1d664192 | P4 | $300 | 2026-10-07 | [2026-10-08 01:18](https://web.archive.org/web/20261008011857id_/https://bugcrowd.com/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures) | 1.1 days |
| 52032a49 | P3 | $3,000 | 2026-01-10 | [2026-01-11 17:56](https://web.archive.org/web/20260111175624id_/https://bugcrowd.com/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures) | 1.8 days |
| db993b8d | P1 | $25,000 | 2026-10-09 | [2026-10-12 04:47](https://web.archive.org/web/20261012044750id_/https://bugcrowd.com/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures) | 3.2 days |
| 8e5f5639 | P3 | $1,000 | 2025-05-28 | [2025-06-04 00:46](https://web.archive.org/web/20250604004622id_/https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures) | 7.1 days |
| f807cbe3 | P4 | $500 | 2026-12-03 | [2026-12-11 22:38](https://web.archive.org/web/20261211223817id_/https://bugcrowd.com/engagements/pinterest/crowdstream.json?is_preview=true) | 9 days (8 calendar) |

**Entries with no cash at capture (lower bounds, if they were ever paid)**
- The [2025-06-04 capture](https://web.archive.org/web/20250604004622id_/https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures) has 15 visible-amount entries accepted 2 to 28 May 2025: 10 with cash, 5 null. The 5 nulls are all P4: ef0d7987 (more than 19 days), bc5aab1c and 7233d60e (more than 20), e111f558 and 392a966b (more than 22). No later capture of them was found.
- The 10 cash entries in that capture were all rewarded within 7 to 33 calendar days at most; five of them were accepted 12 to 15 May, like the nulls, and had cash within 23 days at most. — [same capture](https://web.archive.org/web/20250604004622id_/https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures)
- The [2023-11-29 capture](https://web.archive.org/web/20231129204757id_/https://bugcrowd.com/pinterest/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures) has 4 cash entries (at most 15, 21, 34 and 34 days) and 1 null at 2 days (56f36e97).

**All archived visible-amount Pinterest observations, by age at capture** (calendar days; one per entry per band; computed from the captures linked here)

| Days since acceptance | Entries | Cash already | Null |
|---|---|---|---|
| 0 to 3 | 5 | 3 | 2 |
| 4 to 10 | 2 | 2 | 0 |
| 11 to 23 | 13 | 8 | 5 |
| 24 to 40 | 5 | 5 | 0 |

**Related observations**
- One researcher reported acceptance on 23 Oct 2025 and reward on 19 Nov 2025 (27 days), after chasing. This is self-reported, not from the feed. — [LinkedIn post](https://www.linkedin.com/posts/mohammedalqi_securityresearcher-bugbounty-activity-7396760478468808705-8ISu)
- Program counter "vulnerabilities rewarded": 898 on [2026-01-27](https://web.archive.org/web/20260127155835id_/https://bugcrowd.com/engagements/pinterest/statistics), 1035 on [2026-12-11](https://web.archive.org/web/20261211223817id_/https://bugcrowd.com/engagements/pinterest/statistics), 1041 on [2026-12-23](https://bugcrowd.com/engagements/pinterest/statistics).

**Archive coverage and how it was retrieved**
- Wayback holds few Pinterest feed captures: two full first pages ([2023-11-29](https://web.archive.org/web/20231129204757id_/https://bugcrowd.com/pinterest/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures), [2025-06-04](https://web.archive.org/web/20250604004622id_/https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1&filter_by=accepted%2Cdisclosures)) and a few 3-entry "preview" files — [CDX listing](https://web.archive.org/cdx/search/cdx?url=bugcrowd.com/engagements/pinterest&matchType=prefix&output=json&limit=500). The four preview files opened from 2024 and January 2026 show no amounts.
- Platform-wide feed captures also catch Pinterest entries occasionally — [CDX 2025 onward](https://web.archive.org/cdx/search/cdx?url=bugcrowd.com/crowdstream.json&matchType=prefix&from=202501&output=json&limit=400&fl=timestamp,original&filter=statuscode:200), [CDX 2023 to 2024](https://web.archive.org/cdx/search/cdx?url=bugcrowd.com/crowdstream.json&matchType=prefix&from=2023&to=202412&output=json&limit=400&fl=timestamp,original&filter=statuscode:200). All 36 listed captures (11 from 2023 to 2024, 25 from 2025 to 2026) were read.
- archive.today: the prefix listing for `bugcrowd.com/engagements/pinterest*` said "No results"; the request for the legacy prefix returned a CAPTCHA, and it was not pursued. — [archive.today listing](https://archive.ph/bugcrowd.com/engagements/pinterest*)
- Retrieval note: direct `curl` connections to web.archive.org and archive.ph were reset from this environment, the WebFetch tool declined web.archive.org, and Tavily extract failed on it. The captures were read through Parallel Search `web_fetch`, a tool named in the task. `web.archive.org/robots.txt` returned 404 through that tool.
- Common Crawl index: the Pinterest captures returned were HTML pages or redirects, no feed JSON — [index list](https://index.commoncrawl.org/collinfo.json). Coverage is very partial: only 15 of 78 index and Pinterest-URL queries for 2023 to 2026 got an answer, all from 2026 indexes; the rest timed out, returned 504 or were not reached.

### Inferences
- Rewards are sometimes issued within a day or two of acceptance, and sometimes are still absent three weeks later. There is no single fixed lag.
- The age table is not a survival curve: the bands contain different entries, the sample is tiny, and some nulls may be permanent points-only decisions.
- The counter rose by 6 between 11 and 23 Dec 2026, while the live feed lists 5 acceptances dated after 11 Dec. This suggests rewards are still being issued in December, but the counter cannot be matched to particular reports and is not a lag measurement.
- For planning: a reward within about a week of acceptance is plausible and observed, but several weeks is also observed. No median can be computed from this data.

### Gaps
- Only one entry has a true before/after pair, and its bracket is wide (2 to 61 days).
- Nothing observable for acceptances after 3 Dec 2026.
- Most captured Pinterest entries hide their amounts.

## Does any public Bugcrowd page or JSON expose a reward date for recent Pinterest reports?

### Takeaway
No. The only public reward timestamps found are in disclosure activity logs, and no Pinterest disclosure newer than 2022 is listed.

### Cited Findings
- CrowdStream entries carry `created_at`, `accepted_at`, `closed_at`, `claimed_at`, `disclosed_at` only. No reward date. — [CrowdStream JSON](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1)
- Statistics JSON has only a rewarded count, average payout and validation time. — [statistics](https://bugcrowd.com/engagements/pinterest/statistics)
- Announcements carry program news and promotions; a keyword scan found no statement about reward timing. — [announcements JSON](https://bugcrowd.com/engagements/pinterest/announcements.json)
- Hall of fame JSON has usernames and points, no dates. — [hall of fame](https://bugcrowd.com/engagements/pinterest/hall_of_fames.json)
- Public researcher profile JSON (one profile inspected) gives points per program, yearly finding counts and badges, with no per-report reward date. — [example endpoint](https://bugcrowd.com/profile-service/v1/profiles/Agustin7/performanceStatistics)
- Pinterest's only disclosed reports with reward events in this feed date from 2019 to 2022. — [filtered disclosures](https://bugcrowd.com/engagements/pinterest/crowdstream.json?page=1&filter_by=disclosures)

### Inferences
- A measured 2025 to 2026 lag would need private activity logs (a hunter's own submission history or payments page).
- Saving today's feed again in the coming days and diffing it would bracket the lag for any entry that is currently visible with `amount: null` or newly appears that way.

### Gaps
- Logged-in views (Hacker Portal CrowdStream, payments page) were not accessed.
