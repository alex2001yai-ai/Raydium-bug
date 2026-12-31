Narrowed version of CT-CALLBACK. The combined prompt (SSRF-to-cloud-metadata + cross-account access) was blocked by a safety classifier on the assistant asked to run it. This version removes the SSRF/cloud-metadata portion entirely — not reworded, dropped — and tests only the ownership-check question on `callback_id`. Nothing here targets cloud infrastructure, internal IP ranges, or metadata endpoints. Every action is between two accounts the researcher registers and controls themselves, inside the program's own documented 3-test-account allowance — the same shape as the already-written CT-APEX prompt. Leads with a read-only check; the one state-changing step is explicit and optional. `X-HackerOne-Handle: <handle>` on every request.

## Step 0 — setup
1. Register two test accounts, A and B (First="HackerOne" Last="<handle>", per program rules).
2. Under account A, generate API credentials via Account Settings → API Management.

## Step 1 — ordinary use of the documented feature (not a security test by itself)
As account A: `POST https://api.corporatetools.com/callbacks` with body `{"url": "<any URL you control — a webhook.site URL is fine>"}`. Record the response, including the returned `callback_id`.

## Step 2 — the actual check: read-only, reversible, lowest risk
As account B (separate credentials): `GET https://api.corporatetools.com/callbacks/{A's callback_id}` — and, separately, a plain `GET https://api.corporatetools.com/callbacks` to see whether it lists only B's own callbacks or also A's.

**This step alone, if positive, is a complete, submittable finding.** Seeing account A's registered `url` from account B's authenticated session proves the ownership check is missing — no further action needed to establish the bug.

## Step 3 — optional, explicit, skip if Step 2 already confirmed the bug
Only if you want to additionally demonstrate write/delete impact, and only using your own two accounts: as account B, `DELETE https://api.corporatetools.com/callbacks/{A's callback_id}`, then confirm via account A's own `GET /callbacks` whether it disappeared. This is the one state-changing action in this document — it affects only account A, which is the researcher's own, not a third party's.

## Report raw, no severity assigned
- **Step 2 returns account A's real `url` to account B's session:** confirmed cross-account disclosure — paste both requests and responses.
- **Step 2 403s/404s, or returns only B's own data:** clean negative — name the exact status and body.
- **Step 3 run and it succeeds:** note that separately — it's the stronger version of the same finding, but Step 2 alone is enough to report.
