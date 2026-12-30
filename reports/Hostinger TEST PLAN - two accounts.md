# Hostinger Test Plan — two Premium accounts (coupon-provisioned)

Authorization: Hostinger Security Team issued a test coupon (2 uses, 1 month Premium Web Hosting each) on 2026-12-18 in reply to a bug-bounty coupon request. Testing is under Hostinger HackerOne Program Terms.

Time box: coupon expires ~Jan 1, 2027. Set up both accounts today/tomorrow.

Coupon constraints (from the security team email):
- 2 uses total → two independent test accounts (call them ACCOUNT-A and ACCOUNT-B).
- English (USA) must be selected as the site/checkout language or the coupon won't apply.
- Premium Web Hosting includes hPanel, Website Builder, and the AI Builder (Horizons) integrated backend.

Standing rules (carried from this engagement):
- Only ever act on YOUR OWN two accounts. Never touch another real tenant's data.
- Payment surfaces: test-card-network numbers only, never a real card.
- No destructive actions against shared infrastructure.
- Record raw observations (status, IDs, hosts, responses). Assign severity AFTER data, scored against the program's reward tiers — never before.

---

## STEP 0 — Create the two accounts (do first)

1. Use the coupon for ACCOUNT-A: hostinger.com, language English (USA), Premium Web Hosting, apply the coupon code (from the Hostinger Security Team email — kept out of this repo as a secret). Register with an email you control (your existing Google sign-in handles the primary account; the second account needs a distinct email).
2. Repeat for ACCOUNT-B (second coupon use, distinct email).
3. In each, note: the account ID / client ID, the hPanel URL, and (once you open AI Builder) any per-project IDs.

Keep a scratch note mapping: ACCOUNT-A id, ACCOUNT-B id, project ids, record ids. You'll need both accounts' identifiers to test isolation.

---

## STEP 1 — SCOPE GATE (decides everything downstream)

Before deep testing AI Builder, confirm the backend API runs on an IN-SCOPE host. In-scope hosts are exactly the 11 in `reports/Hostinger scope.md` (ai-builder.hostinger.com, hpanel.hostinger.com, builder.hostinger.com, ecommerce.hostinger.com, hostinger.com, payments.hostinger.com, mail.hostinger.com, cpanel.hostinger.com, reach.hostinger.com, Managed OpenClaw, H5G/Agency). There is NO wildcard — a sibling domain is out of scope.

Action (ACCOUNT-A):
1. Open AI Builder, create a project, ask it: "add a members area where users sign up and log in, and each user has a private profile record."
2. Open browser DevTools → Network.
3. Record the HOST of: the login/signup request, the Data-view record fetches, and any file upload.

Decision:
- If those requests go to an in-scope host (e.g. ai-builder.hostinger.com) → proceed to STEP 2, in scope.
- If they go to an unlisted host (e.g. something like *.hostingersite.com, or a preview domain) → STOP that track; the generated-app backend may be out of scope. Note the host and tell me; we re-aim at hpanel (STEP 3), which is definitely in scope.

---

## STEP 2 — AI Builder integrated-backend isolation (primary target; Critical if confirmed)

Hypothesis (to prove or kill, not to assume): the AI generates the backend's per-collection access rules from natural language, and those rules are permissive by default, allowing cross-user or cross-project record access.

Tests (only if STEP 1 says in-scope):
1. In ACCOUNT-A's project, as user U1, create a profile/record. Note its record ID and the API path used to read it.
2. Register a second app-user U2 in the SAME project. As U2 (U2's session token), try to read/update/delete U1's record by ID. Record the response.
   - U2 can read U1's private record → broken access control (IDOR), likely Critical.
   - U2 can modify/delete it → worse.
3. Cross-project: from ACCOUNT-B's project (different tenant entirely), try to hit ACCOUNT-A's project API/records by ID or project identifier. Cross-tenant access = Critical.
4. Inspect the generated access rules if the builder exposes them (Data view / schema). Capture the exact rule strings — they're the root-cause evidence.
5. Unauthenticated: replay a record-read request with no auth token. Does it still return data?

Capture for each: request (host, path, method, which user's token), response status + whether another user's/tenant's data came back. No payloads in the report — describe the request shape.

---

## STEP 3 — hPanel cross-account isolation (parallel; in-scope, but heavily hunted)

hpanel.hostinger.com holds 37% of all program reports, so dupe risk is high — but a genuine cross-tenant IDOR is still Critical. With two accounts you can test what classic hunters on a single account can't.

From ACCOUNT-A's authenticated session, attempt to reference ACCOUNT-B's resources by their IDs (captured in STEP 0):
- Websites / hosting orders, File Manager paths, databases, DNS zones, domains, email accounts, backups.
- For each service, find the request that loads a resource by ID, then swap in ACCOUNT-B's ID from ACCOUNT-A's session.

Record raw: does ACCOUNT-A's session return or modify ACCOUNT-B's resource? Any single yes is a Critical cross-account finding.

---

## STEP 4 — Secondary surfaces (only if time remains)

- App email abuse (Integrated Backend): the app-email feature lets the owner set sender display name, HTML, CC/BCC, sent from a Hostinger sending address. Test for header injection via the display name and whether arbitrary HTML/recipients enable phishing from Hostinger's reputation. Use only your own addresses as recipients.
- Credit-drain: AI features are "public unless you ask," rate-limited per user. On a deliberately-public AI feature in your own app, test whether per-user rate limiting is bypassable (fresh identifiers) to drive credit consumption. Measure against your own credit balance only.

---

## What to send me after testing
Raw per-test: host, path, method, which account/user made it, response status, and whether another user's or tenant's data was returned or changed. Screenshots of any cross-tenant data. I'll score severity against the reward tiers and draft the report — no severity assumed before your data lands.
