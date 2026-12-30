I am an authorized researcher on CrowdStrike's HackerOne program (handle: prof_may). hybrid-analysis.com is in scope (Critical max severity). I want to test whether a PRIVATE / non-shared submission's data can be accessed by a different account that did not submit it. Help me run this precisely and report raw results — do not assume the bug exists, let the responses decide.

## Background (verified facts, not assumptions)
- API base: `https://hybrid-analysis.com/api/v2`, auth via the `api-key` request header.
- Submissions have a sharing control (community / third-party sharing toggle). A submission can be made so it is NOT shared publicly.
- Reports and their artifacts are retrieved by a report/job ID, e.g. `GET /report/{id}/summary`, `GET /report/{id}/file/{type}` (sample/artifact download), `GET /report/{id}/dropped-files`.
- API keys come in tiers (a RESTRICTED key, upgradable to a full key that can download samples).

## Setup — two independent free accounts
- ACCOUNT-A and ACCOUNT-B: register two separate hybrid-analysis.com accounts with distinct emails you control. Get each account's API key (Profile → API key). Note each key's tier.
- Do NOT upload real malware. Use a benign, UNIQUE marker file so the report is yours and harmless — e.g. the standard EICAR test string saved as a file, or a small text/script file containing a random unique token you generate. The point is a report you own, not detonating anything dangerous.

## Rules
- Only ever act on YOUR OWN two accounts and the file YOU submitted. Never pull another real user's report.
- Stay within normal rate limits.
- Record raw: exact request (method, URL, which account's key), response status, and whether ACCOUNT-B received ACCOUNT-A's private data. Assign no severity — we score it after, against the program's reward table.

---

## TEST 1 — Submit a private sample on ACCOUNT-A
1. With ACCOUNT-A's key, submit your benign unique file via `POST /submit/file`, choosing the MOST private option available (turn OFF community/third-party sharing; set any "do not share" / private visibility the form or API exposes).
2. Record: the returned `job_id` / `sha256` / report ID, and the exact sharing parameters you sent.
3. Confirm as ACCOUNT-A that the report exists: `GET /report/{id}/summary` with ACCOUNT-A's key → should return your report. Record it.

## TEST 2 — Try to read it from ACCOUNT-B (the actual test)
Using ACCOUNT-B's key (the account that did NOT submit), attempt each of these against ACCOUNT-A's private report ID / hash. Record status + whether real data comes back for each:

1. `GET /report/{id}/summary` — does B get A's private report summary?
2. `GET /search/hash` with the sample's sha256 — does B's lookup reveal A's private submission exists / its verdict?
3. `GET /report/{id}/dropped-files` — does B get artifacts extracted from A's private sample?
4. `GET /report/{id}/file/{type}` — does B download A's actual submitted sample or artifacts?

## TEST 3 — Tier check
If ACCOUNT-B's key is RESTRICTED tier, note that. A RESTRICTED-tier key successfully pulling another account's private report or sample is a stronger finding (privilege tier bypassed AND cross-account). Record the tier beside each result.

## TEST 4 — Unauthenticated / community
1. Repeat `GET /report/{id}/summary` and `/search/hash` with NO api-key header. Does the private report leak unauthenticated?
2. Check whether the private report appears in the public web UI search (hybrid-analysis.com) while logged out.

---

## What counts / what to send me
For each request: the URL, which account/key (and its tier) made it, the HTTP status, and a yes/no on whether ACCOUNT-A's private data was returned, plus a screenshot of any cross-account leak.

- If ACCOUNT-B (or no auth) retrieves ACCOUNT-A's private report summary, dropped files, or the sample → confidential-data exposure / broken access control. Likely High–Critical; we score exactly once we see which artifact leaked.
- If every cross-account request is denied (403/404/empty) and only ACCOUNT-A can see its own private report → the private flag is enforced; this is a clean negative, do not submit. Tell me and we move to the SGNL path (if the tenant request is granted) or acquired-infra recon.

Report raw. No severity assigned before the data.
