Check on CT-CLIENTIP (already recorded as confirmed: the `clientIP` field inside `window.corptoolsConfig`, embedded in `www.corporatetools.com/password-reset/` — no login required — reflects the real requesting IP back in server-rendered page source). That confirmation came from a single fetch, not a live multi-vantage-point test, so re-confirm it fresh before relying on it. The one thing that actually changes severity here (Low → Medium per the existing writeup) is whether a CDN ever serves **one visitor's** reflected IP to a **different** visitor. Pure GET requests only, no login, no account, nothing sent anywhere — do not attempt to write to, poison, or otherwise manipulate the cache beyond normal repeated page loads.

## Step 1 — reconfirm the base fact
1. `GET https://www.corporatetools.com/password-reset/` with no auth, no cookies from a prior session.
2. In the page source, find `window.corptoolsConfig` and read its `clientIP` value.
3. Confirm it matches the actual public IP of the machine making the request (check via any "what's my IP" method on that same machine first). If it doesn't match, or the field is gone/renamed, stop here and report that — the finding may no longer reproduce.

## Step 2 — cheap, decisive check: is this page even cacheable?
1. On the same response, record every caching-relevant header: `Cache-Control`, `CDN-Cache-Control`, `Age`, `X-Cache`, `Vary`, and whether `Set-Cookie` is present.
2. `Cache-Control: private`/`no-store`, or a `Set-Cookie` on the response, makes most CDNs bypass caching by default — if you see either, that's a strong signal (not absolute proof — some CDNs override origin headers) that the cross-user escalation path is closed. Note it either way.

## Step 3 — the actual escalation test: cross-visitor bleed
1. Request the same URL from **two genuinely different vantage points** (different networks — e.g. home connection, mobile data, a VPN exit node, a cloud VM in another region — anything that changes your apparent public IP), back to back.
2. For each response, compare the `clientIP` value in `corptoolsConfig` against *that specific request's own* real source IP.
3. Also note any cache-hit indicator on the second request (`X-Cache: HIT`, nonzero `Age`, etc.).
4. What you're looking for: does request B ever see request A's IP baked into the page instead of its own? That — not the base reflection itself — is the actual cross-user PII leak.

## Report raw, no severity assigned
- **Request B sees request A's IP (or any cache-hit marker lines up with a stale/wrong IP value):** real cross-user leak — this is the Medium escalation, report the exact headers and both IPs (redact the real IPs in anything that leaves your own notes, but you need them to compare).
- **Each request always sees its own correct IP, no matter the cache headers:** stays exactly as scoped — Low, server-side information disclosure (the server has no business embedding this value at all), not nothing, but not elevated. Say so plainly.
- **Step 2 alone rules out caching (`private`/`no-store`/`Set-Cookie`) before you even get to Step 3:** report that as the reason it caps at Low, and you can skip Step 3 — the result is the same, just cheaper to reach.
- **Base fact doesn't reproduce at all:** clean negative, log it, don't force a finding that isn't there.
