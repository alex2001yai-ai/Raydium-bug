# Bykea (HackerOne) — Research Notes

Verified 2026-12-20 from https://hackerone.com/bykea, /policy_scopes, /safe_harbor,
and disclosed report #2867022. Payout facts from HackerOne's own payment docs.

## Program facts

- Gold Standard Safe Harbor, Platform Standards compliant, Top Response Efficiency (>90%).
- Signal requirement: 0.0+ — new/low-signal hackers use HackerOne's trial-report mechanism.
- Collaboration enabled, retesting included.
- Live averages (will drift, re-check before relying on them): first response ~6h,
  triage ~7h, time to bounty ~1h, submission-to-bounty ~8h, resolution ~14h.
- Published response targets (the stable commitment): First response 1-2 days,
  Triage 1-3 days, Bounty 1-7 days.
- Fast Payment badge: paid within 1 month of report, max.
- Last scope/reward update: 30 Jan 2026 — re-check live before relying on exact figures.

## Getting test access (no CPF-style wall — the Nubank blocker does not exist here)

- Signal 3+: self-claim from the program's **Credentials** tab.
- Below Signal 3: email `h1@bykea.com` with your username, citing a valid submission
  elsewhere or mobile-app testing experience. Low bar — just ask.
- Provided test credentials use a **hardcoded 4-digit OTP** (real accounts generate
  OTP dynamically). This is explicitly allowed for testing.
- Mandatory for all testing: Android emulator with **location set to "Sibi, Pakistan."**
  This is the program's own instruction, not evasion — state it plainly if asked.
- Need to know whether the credentials tab issues ONE or TWO+ distinct test identities.
  Cross-account IDOR testing needs two. If only one is issued, request a second via
  email, citing the need to test cross-account authorization (this is a normal,
  expected ask for this kind of testing).

## Scope (18 assets, verified 2026-12-20)

Reward tier A — Low $50 / Med $100-200 / High $750-1500 / Critical $2000-5000:
- `com.bykea.pk` (customer Android), `com.bykea.pk.partner` (driver Android),
  `1351179184` (customer iOS)
- `tomoe.bykea.net` (Kong API gateway, all mobile traffic)
- `api.bykea.net` (core booking-creation microservice — 13% of all resolved reports)
- `raptor*.bykea.net` (auth microservice)
- `loadboard*.bykea.net` (driver booking view/accept microservice)
- `kronos*.bykea.net` (invoicing/financial microservice)
- `*.bykea.net` (catch-all wildcard — 38% of all resolved reports)
- `*test*.bykea.net`

Reward tier B — Med $50 / High $100-300 / Critical $350-600:
- `googleplace*.bykea.net`, `geocode-beta.bykea.net`, `maps.bykea.net`,
  `leaflet-map.bykea.net`, `nominatim.bykea.net`, `bykea.com` (WordPress marketing site)

Out of scope: `www.tilismtechservices.com`, `*.tellocast.com` (third party).

Tier B assets (maps/geocode/nominatim/googleplace) are almost certainly proxy
microservices to Google Maps / OpenStreetMap — prime SSRF candidates (see H7).

## Bykea's own severity → payout table (USE THIS, not a generic bar)

| Vulnerability | Bounty | Severity |
|---|---|---|
| Full RCE / command injection | $5000 | Critical |
| SQLi leading to full DB disclosure | $2000 | Critical |
| Insecure deserialization → RCE | $750-5000 | High-Critical |
| SSRF, non-blind (max if reaches AWS infra + RCE) | $750-5000 | High-Critical |
| Server-side info disclosure of sensitive app/infra data (max if AWS admin access) | $750-5000 | High-Critical |
| Admin/support interface auth bypass, full access | $1200 | Critical |
| LFI/RFI, no sandbox restriction | $1000 | High |
| Server-side info disclosure of personal data (≥1000 PII records) | $750 | High |
| Customer/driver auth bypass or account takeover | $750 | **High, not Critical** — note this, it differs from generic assumptions |
| Admin/support blind XSS | $750 | High |
| Reflected XSS with demonstrable impact | $100 | Medium |
| Stored XSS | $150 | Medium |
| Blind SSRF (no exfil), dedicated proxies | $50-100 | Low-Medium |
| Subdomain takeover | $50 | Low |

**Bykea's own hint, verbatim:** SSRF "except dedicated proxies (if leveraged to AWS
infra and RCE then max bounty)" and info disclosure "(Infrastructure compromise like
admin access to AWS will be eligible for max reward)." They are telling you what
they're most afraid of. Weight SSRF-to-AWS-metadata and infra-disclosure-to-AWS-access
accordingly.

## Proven attack surface — disclosed report #2867022 (resolved, paid, Nov-Dec 2024)

`/acknowledged_the_offer` and `/accept` on the booking API failed to validate that
the caller owned the `trip_id` in the request — any authenticated user could
substitute another user's trip ID and force a passenger into a ride (PII exposed to
driver) or force a driver to accept a cancelled/offline trip. Reported Low, Bykea
corrected it to **Medium** during triage (not Critical — calibrate expectations:
this bug class pays Medium here, not Critical, per their own table's "account
takeover" line being High at best).

**Dedup rule:** same vuln type + same endpoint = duplicate. This exact endpoint pair
is resolved and would be a dup. The pattern (object-ownership not validated) is
**not** a dup on any *other* endpoint — booking cancel/rate/complain/track,
invoice/receipt view, wallet actions, driver-side loadboard actions are all
distinct endpoints and fair game for the same hypothesis class.

## Tooling — more permissive here than Nubank

Bykea does **not** exclude scanner-assisted findings the way Nubank did. The only
tooling constraints are:
- Keep all requests under 5 requests/second.
- `X-Bug-Bounty: h1-<username>` header on every request.
No prohibition on sqlmap/ffuf/nuclei-class tools at that rate. This genuinely opens
more breadth than Nubank allowed — use it, within the rate cap.

Hard safe-harbor violations (not negotiable, strict enforcement stated): social
engineering, DoS/DDoS, accepting real customer bookings during testing, touching
real user data.

## Payout setup (HackerOne account-level, one-time, reusable for every future program)

Three steps, done once in HackerOne Settings → Rewards and Payments → Payment Setup:
1. **Identity verification via Veriff** (government ID scan, valid 12 months).
2. **Payment method.** Options: Bank Transfer (Currencycloud), PayPal, BTC/USDC wallet.
   - Uzbekistani Som is **not** in HackerOne's supported bank-transfer currency list.
   - PayPal's own country support for Uzbekistan is uncertain — verify in-app before relying on it.
   - **Recommendation: set up BTC or USDC wallet first.** It's country-agnostic,
     $15 minimum, 1-2 day payout, no currency-support question at all.
   - USD-via-SWIFT to a local bank is a possible fallback if the bank accepts it —
     test only after crypto is confirmed working, don't block on it.
3. **Tax form** (W-8BEN for non-US persons) — needed regardless of payout method.

This is the one thing in this whole plan that truly only the user can do (real ID,
real tax info). Everything else below runs without that being finished — recon and
most hypothesis testing don't require a payout method, only identity-verified test
access does, which goes through steps described above (Signal/Credentials tab),
separate from the Veriff/tax-form payout gate.

## Honest calibration

- 2.17% of Bykea's resolved reports are Critical; 54% are Low. A critical is
  possible, not the base rate. Don't inflate a Medium hoping it reads as more.
- The proven IDOR-ownership pattern pays **Medium** here (per the disclosed
  precedent), not Critical — still a real, fast, accepted payout, just not the
  headline number. Testing it across many distinct endpoints is a legitimate
  volume strategy; it is not a volume strategy for criticals specifically.
- Real criticals here look like: RCE, SQLi-to-full-DB, SSRF-to-AWS-metadata,
  admin-interface auth bypass, or infra disclosure reaching AWS credentials/admin.
  These take real exploitation work, not just ID substitution.
