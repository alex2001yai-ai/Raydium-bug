Check on HOST-01 (new hypothesis, never tested): whether Hostinger's per-instance Managed OpenClaw dashboard (Environment / Terminal / Logs / reboot / delete at `hpanel.hostinger.com/applications/openclaw`) authorizes access by instance identifier alone, without checking that the identifier belongs to the authenticated session's own account. Everything below uses only two accounts you create and pay for yourself — there is no third-party victim at any point, so this is safe to run to full completion, not just document. Send `X-Bug-Bounty: prof_may` on any raw HTTP requests you make directly (not just browser clicks), per program rules. Stop and do not proceed past Step 3 if Step 2 already gives a clean negative.

## Step 0 — setup
1. Create two separate Hostinger accounts (A and B — different emails). Before paying for anything, check whether Managed OpenClaw / AI automation apps offers a monthly (non-annual) plan or a money-back guarantee — use the cheapest, most reversible option available.
2. Purchase one Managed OpenClaw instance on **each** account. Let them finish provisioning.

## Step 1 — establish ground truth on account A
1. Log into account A, open **hPanel → OpenClaw → Manage** on A's instance.
2. Open the **Environment** section, reveal all values (eye icon / "Show all values"), and record them — especially the gateway token and the default provider (AI Router / nexos.ai) API key. This is your known-correct baseline to check against later.
3. With browser DevTools' Network tab open, click into Environment, Terminal, and Logs once each. Record the exact request URL(s) and method(s) used to fetch each — specifically, find where the instance identifier appears (URL path segment, query parameter, or request body). This resolves the one open unknown in the writeup — don't skip it, the rest of the test depends on it.
4. Note A's **instance name** exactly as shown on its application card.

## Step 2 — the actual test, from account B's session
1. Log into account B (separate browser profile or incognito, so A's session cookie is never in play). Open B's own Manage dashboard once, so you have a legitimate authenticated request to compare against.
2. Using DevTools (or "Copy as fetch"/"Copy as cURL" + a terminal, or Burp/Postman if you prefer), take B's own authenticated request for the Environment section and substitute **account A's instance identifier** (from Step 1.3) in place of B's own.
3. Send it, still authenticated as B. Record the full raw response.
4. Repeat for Terminal and Logs only if Environment confirms positive — no need to touch the riskier Terminal check on a clean negative.

## Step 3 — if Step 2 confirms disclosure, test reuse (still both your own accounts, safe to complete)
1. Take the gateway token Step 2 revealed for A's instance and use it to actually log into A's OpenClaw web interface from B's side (or from a fresh browser context — the point is using the *disclosed* credential, not A's own session).
2. If that works, try one harmless, reversible action from there (e.g., edit a non-critical Environment variable, or just observe the Terminal prompt without running anything destructive) to confirm practical control, not just a token match.
3. Do **not** attempt reboot/delete of A's instance unless you want that specific escalation tier confirmed — it's optional, not required for a submittable finding.

## Report raw, no severity assigned (severity is computed in the writeup once the result is in)
- **B's request returns A's real values (gateway token matches your Step 1 baseline exactly):** confirmed disclosure — paste both the request (with B's own auth, A's substituted ID) and the response, redacting nothing between your own two accounts' data but redacting before this leaves your notes anywhere else.
- **B's request 403s/404s, or returns B's own instance's data instead of A's:** clean negative — say so plainly, name the exact status code and body, and note this rules out the hypothesis as stated (it may still be worth a quick look at whether the *instance name* itself is guessable/enumerable as a separate, weaker finding, but that's not this test).
- **Step 3 reuse works:** report exactly what the disclosed token let you do from B's side, and which specific actions you verified (Environment edit, Terminal access, reboot, delete) — the severity tier in the writeup depends on exactly which of these actually worked, so be precise, don't round up to "full control" without having tried the specific action.
- **Mixed result (e.g., Environment leaks but Terminal doesn't, or vice versa):** report each surface separately — this is a real, useful, partial-confirmation outcome, not a failure to report cleanly.
