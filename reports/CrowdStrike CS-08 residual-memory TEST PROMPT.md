I am an authorized researcher on CrowdStrike's HackerOne program (handle: prof_may). hybrid-analysis.com is in scope (Critical max severity). **No account, no API key, no signup needed for this version of the test** — use the public homepage's own "Drag & Drop For Instant Analysis" upload widget (hybrid-analysis.com, no login required, max 250MB/1 file) for both submissions, and the public report page (`hybrid-analysis.com/sample/{hash}?environmentId=...`) to check results — the same fully-anonymous surface already confirmed open in the CS-07 test. (ACCOUNT-A's API key turned out not to actually be available when we went to use it — don't block on finding it; this anonymous path doesn't need it at all.) This tests ONE specific, falsifiable thing: whether one sandbox job's generated artifacts (memory strings, screenshots, dropped files) can contain residual data from a DIFFERENT job — i.e. the sandbox VM/host isn't cleanly reset between detonations. Report raw findings only. Do not assume a leak exists — the canary either shows up in Job 2's data or it doesn't.

## Known constraint (state this plainly in your results, don't gloss over it)
Anonymous/public-tier submissions may show less data than an authenticated RESTRICTED-tier key would (e.g. full memory-dump/file downloads likely still need an account regardless of tier). So this test uses only what the public report page and/or the zero-auth `GET /bff/report/{id}` actually expose — confirm exactly which fields/sections are visible before relying on them. If something looks gated, note that as a result, not a failure to work around.

## Method: plant a canary, check if it leaks into an unrelated job

### Step 1 — Job 1 (the "victim" job, carries the canary)
1. Generate one random, unique marker string you will not reuse anywhere else (e.g. a UUID like `a1b2c3d4-canary-9f8e7d6c5b4a`). Write it down.
2. Create a benign file that will actually DETONATE in the sandbox (plain text won't run — that's why the first submission's sandbox run errored). Use something that executes harmlessly and causes the marker to appear in a way that could plausibly end up in process memory, on-screen, or in a dropped file — for example:
   - A small `.bat` or `.ps1` script that does something benign (e.g. prints a message, creates a text file) and includes the marker string in what it prints or writes, OR
   - A harmless Office macro-free document whose visible text body contains the marker.
   Keep it genuinely harmless — no real functionality beyond making the marker show up somewhere the sandbox would capture (console output, a created file, window title, etc).
3. Submit it via the **public homepage's drag-and-drop widget** (hybrid-analysis.com, no account). Record the returned report URL/hash (call it JOB-1).
4. Wait for analysis to finish (the page itself shows progress). Confirm via the public report page that JOB-1 completed with an actual detonation this time (not an immediate error like the first test).

### Step 2 — Job 2 (the "test" job, no canary, submitted right after)
1. Immediately after Job 1 completes, submit a SECOND, DIFFERENT benign file the same way — same public drag-and-drop widget, same mechanism (something that will actually detonate) but containing NO reference to the canary string at all. Record this report URL/hash (JOB-2).
2. Wait for Job 2 to complete the same way.

### Step 3 — Check Job 2's artifacts for Job 1's canary
Using only what the public report page (and/or the zero-auth `GET /bff/report/{id}`) actually shows:
1. Pull everything available for JOB-2 — summary fields, state, screenshots, any strings/text content the page itself includes (process names, extracted strings, network indicators, dropped-file names/content if visible without an account).
2. Search all of it for the exact canary string from Job 1.
3. Also check: does JOB-2's dropped-files list contain the filename you used in JOB-1? Does anything in JOB-2's process list, window titles, or extracted strings reference JOB-1 at all?

### Step 4 — Repeat once more as a sanity check
Run Steps 1–3 again with a NEW canary and two NEW jobs, back-to-back. A single occurrence could be coincidence or a one-off VM fluke; a repeat is a real pattern.

## What counts, report raw — no severity assigned
- **Canary found in a different job's data, both runs:** residual-memory / unclean-sandbox-reset disclosure, likely High–Critical (a different customer's or a different submission's sensitive data could leak the same way). Record the exact field/route where it appeared, with the raw snippet.
- **Canary found once, not the repeat:** note it as inconclusive, don't submit — run the repeat again before deciding anything.
- **Canary never found in either run:** clean negative. Log it the same way CS-07 was logged (tested, not pursued) and move to the next target — don't force a finding that isn't there.

For every step, report: which route was called, HTTP status, and the exact raw content relevant to the canary search (or "not present"). No interpretation beyond that — we decide severity together once the data is in.
