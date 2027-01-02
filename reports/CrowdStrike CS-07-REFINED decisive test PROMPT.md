Goal: resolve, today, the one open question blocking submission of CS-07 (Hybrid Analysis zero-auth report read). This uses ONLY access we already have — ACCOUNT-A on hybrid-analysis.com (RESTRICTED-tier API key, already issued) and the existing report `6b34d566a20b20e12e0fcddd` from the earlier test. No new signup, no waiting on anyone.

Already confirmed (do not re-test): `GET /bff/report/6b34d566a20b20e12e0fcddd` returns full report data (submit_name, hashes, size, environment, state, screenshots) with zero authentication — no account, no cookie, no API key. A bogus ID correctly 404'd, so this is a genuine ID-keyed lookup, not a blanket bypass.

Open question: is this intended (free-tier submissions are public by design, no privacy toggle exists) or a real authorization gap. Two checks, in order. Stop and report after either gives a clean yes — don't need both for a submittable finding, but run both if time allows since together they're stronger evidence.

## Check 1 — public-feed differential (do this first, fastest)
1. Find and call Hybrid Analysis's documented public feed endpoint (the one that lists the most recent public reports — check their API docs for the exact path, commonly something like `/api/v2/feed/latest` or similar; confirm the real path from docs rather than guessing it).
2. Check whether report `6b34d566a20b20e12e0fcddd` appears in that list. If the account has been idle and that report aged out of "latest," submit one fresh benign test file first and use its new report ID instead — same check, just current.
3. If the report does **NOT** appear in the documented public feed (i.e., by Hybrid Analysis's own stated design this specific report isn't part of the intentionally-public set), but the zero-auth `GET /bff/report/{id}` call still returns full data for it anyway — that's the result. Record the exact request/response for both the feed check and the BFF call.

## Check 2 — UI vs API scoping (stronger, run if time allows)
1. Log out completely (clear cookies, or use a clean incognito window — no ACCOUNT-A session, no API key in any request).
2. In an actual browser, navigate to the website's normal report page for the same ID (find the real URL pattern from the site itself — likely something under `/sample/` or `/report/`, not the raw `/bff/` API).
3. Record exactly what the website shows: full report, a login wall, a "not found," or something else.
4. In the same logged-out state, separately call `GET /bff/report/{id}` directly (curl or `fetch({credentials:'omit'})`) and confirm it still returns full data.
5. If step 3 shows the UI gating/hiding the report (login required, or treating it as not accessible) while step 4's raw API freely returns the same report's full data — that's a clean, unambiguous authorization bypass: the website's own access control and the internal API's access control disagree, and the API is the one that's wrong.

## Safety / scope
- Only use report IDs you created yourself (ACCOUNT-A's own submissions, or the existing `6b34d566a20b20e12e0fcddd`). Do not probe for or read any other real user's report ID — the public-feed check only needs to confirm *your own* report's public-listing status, not anyone else's data.
- If anything unexpected and sensitive appears (shouldn't, since this only touches your own submissions), stop, screenshot, don't retain copies beyond what's needed to report, per the program's stated policy.

## What to send back
For whichever check(s) you run: the exact requests and raw responses (feed listing content or absence, UI screenshot or behavior, BFF response). I'll write the submission once I see which result came back — High-severity framing (unauthenticated cross-tenant disclosure of non-public submission metadata/screenshots, CWE-306/862) if either check confirms the gap; if both checks come back showing the report genuinely was meant to be public all along, this stays closed exactly as already logged, and we look elsewhere.
