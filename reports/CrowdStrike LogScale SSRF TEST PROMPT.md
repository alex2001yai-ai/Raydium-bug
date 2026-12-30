I am an authorized researcher on CrowdStrike's HackerOne program (handle: prof_may). `*.humio.com` is in scope (Wildcard, Critical max severity, Falcon LogScale; scope excludes "3rd party maintained targets," which reads as customer-self-hosted LogScale, not CrowdStrike's own `cloud.humio.com` multi-tenant SaaS). Reuse the same `cloud.humio.com` test account/repo from the earlier XSS test — do not attempt a new Community Edition signup, it closed to new users in March 2024, confirmed directly from LogScale's current docs (`library.humio.com/falcon-logscale-cloud/logscale-cloud.html`: "sign up to LogScale Community Edition free account is no longer available for new users"). Test ONE specific, falsifiable thing: does LogScale's Webhook Action make a server-side outbound request to an attacker-chosen URL with no validation, and can that request reach internal/cloud-metadata targets. Report raw results — no severity assigned until we see what actually happens.

## Step 0 — before anything else, confirm the feature is actually available on this account
**Run this in the specific browser where the `cloud.humio.com` test account is already logged in from the earlier XSS test.** This account's login is a live browser session, not a separately recorded password or API key — do not attempt to sign in fresh elsewhere or on another device/agent, and do not attempt a new Community Edition signup if that session is ever lost (it's closed to new users, see above). If that browser/session isn't available to whoever is executing this, stop here and say so rather than guessing at a workaround.

Once in that session: check that Triggers and the Webhook Action type are actually present and usable in the account's UI (Settings/repo → Alerts or Triggers → Actions). This was never verified — don't assume it. If the account's tier doesn't expose this feature at all, stop and report that plainly; it closes CS-17 outright rather than producing a false negative later.

## Grounding (confirmed from official docs, not assumed)
LogScale lets you define a **Trigger** — an always-running saved query — with an **Action** that fires when the query matches. One Action type is **Webhook**: you configure a destination URL, and when the trigger fires, LogScale's backend (on CrowdStrike's cloud infrastructure, not your browser) makes an HTTP POST to that URL. This is documented, first-party behavior, consistent from `library.humio.com/data-analysis-1.117/` through the current 1.260 release: the Action "can perform an HTTP(S) request to any URL." The docs have a section titled "Security Requirements and Controls" on this feature, but its actual content only covers who inside a tenant may create/edit an Action (an RBAC permission) — not where the request is allowed to go. No destination-validation language appears in any version checked. The open question is only whether that validation exists in the running service despite not being documented.

## Safety rules
- Only test against infrastructure YOU control or well-known, harmless request-echo services (e.g. a service you run yourself, or a public request-bin/webhook.site-style endpoint you own). Never target a third party's real infrastructure.
- Do NOT attempt to actually exfiltrate or misuse any credential/token you might see returned from a metadata endpoint — if real credential material appears in a response, STOP, do not use it, note that it appeared, and report it as evidence (screenshot only, redact the secret value itself) per the program's own "if you encounter sensitive data, stop and report, don't retain copies" policy.
- Stay within the free tier's ingest/action rate limits.

---

## Step 1 — Baseline: confirm the webhook fires at all, to a server you control
1. Stand up (or use an existing) simple HTTP endpoint that logs every incoming request's method, headers, and body — the easiest is a free request-bin style service (e.g. webhook.site) or a tiny script you run yourself, reachable over the public internet.
2. In your LogScale test repo, create a Trigger on a query that will reliably match (e.g. match any event, or ingest one test event and query for it).
3. Attach a **Webhook Action** pointing at your own logging endpoint's URL.
4. Fire the trigger (ingest a matching event, or trigger it manually if the UI allows a test-fire).
5. Confirm your endpoint received the POST. Record: the exact request (headers, body, source IP if visible) LogScale's backend sent.

This establishes the webhook is real and server-side (the request originates from CrowdStrike's infrastructure, not your browser) — necessary before testing anything else.

## Step 2 — Internal/private-range probing (the actual SSRF test)
Repeat the Webhook Action config, one target at a time, and record what happens for each (success/error/timeout, and any response content captured):

1. `http://169.254.169.254/latest/meta-data/` — AWS-style instance metadata (try the equivalent for GCP `http://metadata.google.internal/computeMetadata/v1/` and Azure `http://169.254.169.254/metadata/instance?api-version=2021-02-01` with header `Metadata: true` if the webhook config allows custom headers — note if it doesn't, and record that limitation).
2. `http://localhost:PORT/` and `http://127.0.0.1:PORT/` for a few common internal ports (80, 8080, 8443, 6379 (redis), 9200 (elasticsearch), 2379 (etcd)) — just to see if internal loopback services respond differently than public internet targets (different error/timeout signature = useful signal even without a successful read).
3. A DNS name that resolves internally only if you have one available (e.g. an internal Kubernetes service DNS pattern like `http://kubernetes.default.svc` — try it even without certainty it exists, a distinct error from "connection refused to localhost" is itself informative).
4. A deliberately unroutable/invalid address (e.g. `http://10.255.255.1/`) as a timeout-behavior baseline, to distinguish "blocked by a filter" from "just not reachable."

For each: record the exact error message or response LogScale's UI/logs show you (many SIEM products log or surface the webhook delivery status/error — check the Trigger's action history/delivery log in the UI). Different error signatures between public-internet targets, localhost, and metadata-range targets are meaningful even without a full successful data read — note exactly what differs.

## Step 3 — Response/body handling (does it just fire-and-forget, or can you learn anything back?)
Check whether the LogScale UI surfaces the webhook response at all (response status code, response body preview) in any delivery-history/audit log — some platforms show "last delivery failed: timeout" vs "succeeded: 200" vs showing the actual response body. Record exactly what's visible, since that affects whether this could ever be more than blind SSRF.

## Step 4 — Redirect/bypass check (if simple IP/hostname filtering seems present)
If any of the direct internal targets in Step 2 are blocked/filtered (e.g. instantly rejected rather than timing out), test whether a simple bypass defeats the filter — but only as a single clean test, not an open-ended fuzzing exercise:
- A URL that redirects (your own server returns a 302 to the internal target) — does LogScale's backend follow the redirect?
- An alternate IP representation of the same blocked address (e.g. decimal/octal form of 127.0.0.1, or `[::ffff:127.0.0.1]`).

---

## What to send me
For every target tested: the exact URL/config, what LogScale's delivery log/UI showed (success, error, timeout, any response content), and whether your own receiving endpoint logged request details confirming server-side origin. Screenshots of the Trigger/Action config and delivery history.

- **Outbound request confirmed to attacker-chosen URL, no validation at all (Step 1 only):** that alone is a real finding — blind SSRF, typically Medium–High on its own.
- **Internal/metadata-range targets behave differently from public targets (reachable, different error, or any data returned):** stronger, likely High–Critical depending on what's actually reachable — describe precisely what was reachable, don't round up to "full SSRF" if you only observed a timing/error difference.
- **Every target — public, localhost, metadata-range — behaves identically (e.g. all blocked by an egress allowlist) or the webhook feature doesn't fire a true server-side request at all:** clean negative. Log it and we move to the next target.

Report raw. No severity assigned before the data lands.
