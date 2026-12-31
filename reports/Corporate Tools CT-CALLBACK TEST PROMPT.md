**Note, 2026-12-31:** this combined prompt (SSRF + cross-account check together) was blocked by a safety classifier on the assistant asked to run it. If that happens again, use `Corporate Tools CT-CALLBACK BOLA-ONLY TEST PROMPT.md` instead — same BOLA question, SSRF/cloud-metadata portion entirely removed, read-only step first.

Check on CT-CALLBACK (new hypothesis, never tested): SSRF via `POST /callbacks` (`{"url": "..."}`) and cross-account BOLA via `DELETE /callbacks/{callback_id}` on `api.corporatetools.com`. Both endpoints are confirmed to exist exactly as named, verbatim from Corporate Tools' own public SDK (`github.com/corptools-api/CorpTools-API-Examples`) — this is not inference. Carry every standing program rule: `X-HackerOne-Handle: <handle>` on every request, max 3 test accounts (First="HackerOne" Last="<handle>"), never a real card, never complete a real filing/charge, no malware/web shells. Stop at Step 2 if it already gives a clean negative — do not proceed to internal-range targets without a benign baseline first.

## Step 0 — setup
1. Register two test accounts, A and B, per program naming rules.
2. Under account A, generate API credentials (`access_key`/`secret_key`) via Account Settings → API Management, same as CT-APEX's setup.

## Step 1 — SSRF baseline (safe, proves the feature works, zero risk)
1. Stand up a listener you control (webhook.site, or your own small HTTP server) that returns a distinctive marker.
2. As account A: `POST https://api.corporatetools.com/callbacks` with body `{"url": "<your listener URL>"}`.
3. Trigger any action in your own account that would plausibly fire a callback event (an order, a filing status change, anything observable) and confirm your listener actually receives a POST with a `{"data": "<JWT>"}` body. This is just normal use of the documented feature — record the raw request/response for both steps.

## Step 2 — SSRF target test (the actual check)
1. Register a second callback (or delete and re-register) with `url` pointed at `http://169.254.169.254/latest/meta-data/` (cloud metadata) first — do not go further than observing whether a connection attempt happens (error text, timing difference, or your own internal-facing listener receiving a hit if you can position one there). **If you get back actual metadata/credential content: stop immediately, do not use or retrieve anything further, and report that fact alone — do not pursue AWS access with it.**
2. If that's inconclusive, try `http://127.0.0.1:<port>` and a non-standard port against your own baseline listener, to characterize what the registration endpoint does and does not validate.
3. Report the raw outcome either way — a clean rejection (e.g., a 400 on anything not resolving to a public address) is a clean, valid negative.

## Step 3 — cross-account BOLA (independent of Step 1/2's result — run this regardless)
1. As account A, note the `callback_id` returned by Step 1's `POST /callbacks` (or from a fresh `GET /callbacks` listing).
2. As account B (separate session/credentials), call `DELETE https://api.corporatetools.com/callbacks/{A's callback_id}`.
3. Confirm the result by checking `GET /callbacks` as account A afterward — did A's callback actually disappear?
4. Also try, as account B: `GET https://api.corporatetools.com/callbacks/{A's callback_id}` (singular form — not shown in the official examples, but worth a quick check since the DELETE route uses this exact path shape) and `POST https://api.corporatetools.com/callbacks` reusing A's callback_id if the API accepts a client-supplied ID anywhere (check the full response body from Step 1 for whether `callback_id` was something you supplied or only something the server returned — that determines whether a "hijack via re-registration" sub-test is even possible).

## Report raw, no severity assigned (severity is computed in the writeup once the result is in)
- **Step 2 shows any evidence of reaching a non-public target:** report the exact request, the exact response/behavioral signal, and explicitly whether any content came back — this distinction (blind vs. non-blind SSRF) is what separates Medium from something the program's own discretion might call much higher.
- **Step 2 gives a clean rejection on every non-public target tried:** clean negative on the SSRF side — say so plainly, this still leaves Step 3 as its own independent result.
- **Step 3: B's DELETE succeeds (A's callback actually disappears):** confirmed BOLA — paste both requests and A's before/after `GET /callbacks` listing as proof.
- **Step 3: B's DELETE 403s/404s, or A's callback is still present afterward:** clean negative — name the exact status code and body.
- **Any hijack/overwrite sub-test from Step 3.4 that works:** report exactly what was possible (read another account's URL, overwrite it, both) — this is the tier that changes the severity computation the most, so be precise about which specific action succeeded.
