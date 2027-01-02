I am an authorized researcher on CrowdStrike's HackerOne program (handle: prof_may). `*.humio.com` is in scope (Wildcard, Critical max severity, Falcon LogScale). This is fully self-serve — no CrowdStrike contact, no provisioned tenant needed. Test ONE specific, falsifiable thing: does LogScale render ingested log-field content as raw HTML (stored XSS) anywhere in its UI, and can that reach a second viewer's session via a shared dashboard/saved search. Report raw results — screenshots and exact behavior, no severity assigned until we see it.

## Why this is testable with zero outreach
Falcon LogScale Community Edition is genuinely self-serve: sign up directly at `cloud.humio.com` (or `cloud.us.humio.com`) using Google, GitHub, or Bitbucket — no corporate email, no credit card, no trial period, "ongoing access." You provision your own test org and ingest only data you create yourself. Nothing here touches another customer's real data.

## Safety rules — read before testing
- Use ONLY a harmless, non-destructive proof-of-concept payload: `<img src=x onerror="alert(document.domain)">` or equivalent. Never anything that exfiltrates data, calls an external attacker-controlled server, or persists beyond your own test repo.
- Only ever act within YOUR OWN self-created org/repo. Never touch another real customer's LogScale instance or data.
- Stay within the free tier's rate/ingest limits.
- If account signup hits a 1-per-IP-per-day limit (as it did on hybrid-analysis.com), note that plainly and run the single-account tests (Steps 1–3) first before attempting the second-viewer escalation (Step 4).

---

## Step 1 — Set up your own test environment
1. Sign up at `cloud.humio.com` with Google/GitHub/Bitbucket (ACCOUNT-A). Create a new repository/view for testing (e.g. `xss-test`).
2. Ingest one log event containing the harmless payload in a field value — pick the most attacker-realistic field you can (e.g. a field named `user_agent`, `url`, `message`, or `referrer`, since those are the fields a real attacker could actually control by hitting someone's web server and getting it logged). Use the ingest API or the UI's manual "send test event" feature if available.
   Example event (JSON, sent via the ingest API or equivalent):
   ```json
   {"message": "GET /login", "user_agent": "<img src=x onerror=\"alert(document.domain)\">", "referrer": "normal-value"}
   ```
3. Record exactly how you ingested it (API endpoint, or UI feature used) and the raw field value sent.

## Step 2 — Check every place that renders this event
For each surface below, record: does the payload execute (alert fires, or any DOM/script evidence) or does it render as literal escaped text (`&lt;img...`)? Screenshot each.
1. **Event list / search results view** — run a query that returns your test event, look at the raw event row.
2. **Expanded/detail view of a single event** (click into it).
3. **Live Tail** (real-time log stream view), if available on Community Edition.
4. **Dashboard widget** — create a simple dashboard/visualization that surfaces this field (e.g. a table or list widget), view it.
5. **Saved search** — save the query, reopen the saved search.
6. **Any export/preview feature** (CSV/JSON export preview, if the UI shows a rendered preview rather than a raw file download).
7. **Field name injection, separately:** repeat with the PAYLOAD IN THE FIELD NAME itself (not just the value) if your ingest method allows an arbitrary/dynamic field name — some renderers escape values but not labels.

## Step 3 — Check for a mitigating Content-Security-Policy
Open DevTools → Network, reload any page where the payload rendered as raw HTML (if any did). Check the response headers for a `Content-Security-Policy` header that blocks inline script execution. Record whether one is present and what it allows — a strict CSP could prevent `onerror=` style payloads from actually running even if the HTML isn't escaped, which matters for real-world impact.

## Step 4 — Escalation check: does it reach a SECOND viewer (do this only if Steps 1–3 show real unescaped rendering)
This is what pushes it from "self-XSS" to a real stored-XSS finding: does a *different* identity viewing your shared content also get hit?
1. If the dashboard/saved search has a "share" feature, generate a share link.
2. Open that link in a completely separate browser profile/incognito window, logged in as a SECOND self-serve identity you create (ACCOUNT-B, same signup process, different email) — or, if signup is rate-limited, open the share link logged OUT entirely and note whether it requires login at all.
3. Record: does the payload execute in that second session/context too?

---

## What to send me
For every surface tested: which one, exact payload used, screenshot, and a plain yes/no on whether it executed as script or rendered as safe escaped text. Note the CSP header result. Note whether Step 4 (second-viewer escalation) was reachable and what happened.

- **Executes as script, in at least one surface, confirmed with a screenshot:** real stored XSS. If it also fires for a second viewer (Step 4) or in a shared/exported context, that's the stronger, higher-severity version — flag that distinction clearly, don't conflate the two.
- **Everywhere renders as escaped text:** clean negative. Log it the same way CS-07 was logged (tested, not pursued) and we move to the next self-serve target.

Report raw. No severity assigned before the data lands.
