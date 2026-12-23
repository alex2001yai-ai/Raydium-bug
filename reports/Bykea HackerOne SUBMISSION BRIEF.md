# Bykea HackerOne — Researcher Submission Brief

**Research only.** No requests were sent to Bykea's live systems, no account was created, and nothing was tested. This brief distills 24 rounds of OSINT-grounded hypothesis generation (see `Bykea HackerOne vulnerability hypotheses.md` for the full audit trail, including self-corrections) into one standalone, per-hypothesis page a human researcher can act from. Every severity label is **Bykea's own published reward line**, not a self-assessment. Each "verification step" is conceptual and is the researcher's to run **inside the program's rules** — it is the line between hypothesis and finding, and crossing it is the human's job, not this document's.

## Program testing rules (carry these into any live work)
- Emulator location must be **Sibi, Pakistan**; real OTPs are **dynamically generated, 4-digit** (provided test creds use a hardcoded 4-digit OTP).
- Send **`X-Bug-Bounty: <your-h1-username>`** on every request; stay under **5 req/s**.
- In-scope top reward band ($2000–5000 Critical): `com.bykea.pk`, `com.bykea.pk.partner`, iOS `1351179184`, `tomoe.bykea.net`, `api.bykea.net`, `kronos*`, `loadboard*`, `raptor*`, and all `*.bykea.net`. Lower band ($350–600 Critical): `googleplace*`, `geocode-beta`, `maps.bykea.net`, `bykea.com`, `leaflet-map`, `nominatim`, `*test*`.
- **Out of scope** (do not touch): `invoice.bykea.cash`, `sandbox.bykea.dev`, `tilismtechservices.com`, `tellocast.com`.
- Duplicate policy: same type + same endpoint as a prior report = duplicate; a known "mass" class on a *different* endpoint may still be closed as duplicate if internally flagged. Lead with a *distinct* endpoint and a crisp impact statement.

---

## CRITICAL TIER

### BYK-TALOS — Residual server-memory disclosure on a talos file-pipeline sibling path
- **Bykea line / bounty:** "Server-side information disclosure (memory leaks) of infrastructure data" → **High–Critical, up to max ($5000)**.
- **Surface (endpoints recovered by static APK analysis of the in-scope apps):** the talos base host (set from remote config under prefs key `"talos"`; `*.bykea.net`, top reward band) serves a matched file pair — upload `POST /talos/api/v1/files/upload` (the disclosed Critical) and its retrieval sibling **`GET /talos/api/v1/show/content?entity_type=…&file_name=…&user_type=…`** (same `UploadGetFileResponse` type, same base URL).
- **Hypothesis:** H1 **#3228011** (disclosed, paid, **Critical**) proved that the talos pipeline staged uploads on the server before S3 and leaked **chunks of server memory into the uploaded files**. The hypothesis is that a **sibling path of the same pipeline** (a different upload type, a download/serve path, or a processing step) still exhibits the same residual-memory behavior after the disclosed instance was patched.
- **Evidence:** #3228011 (mechanism + Critical triage, identical service); talos confirmed in scope (`api-talos.bykea.net`); residual-memory/staged-file class (CWE-200/201/212).
- **Verification step (human):** exercise `GET /talos/api/v1/show/content` (the retrieval sibling) and inspect the returned bytes for non-zeroed residual memory (stray ASCII, other requests' data, non-image padding); then the other upload flows (`api/v2/trips/upload-cnic`, `api/v2/driver/update/selfie`, `api/v1/driver/support-chat/media`, `uploadCarImageFile` which trusts a client `@Url` + `x-api-key`).
- **Why it's the apex:** severity is confirmed **twice independently** — the disclosed Critical report *and* Bykea's reward table — on a confirmed in-scope max-band surface. The only unknown is which sibling path, recoverable via APK static analysis (no testing) or the live test.
- **Duplicate caution:** must be a genuinely distinct endpoint from `/files/upload`; lead with the distinct path + the infrastructure-disclosure impact.

### BYK-31 — File-processing RCE on the talos / upload pipeline
- **Bykea line / bounty:** "Full Remote Code Execution / Command Injection" → **Critical, $5000** (the top line).
- **Surface:** talos upload surface + any avatar/KYC/document upload that is *processed* server-side.
- **Hypothesis:** #3228011 proves the pipeline does server-side file handling and already mishandles buffers. If any upload path passes files to a native processor (**ImageMagick / Ghostscript / ffmpeg / ExifTool**), a crafted file can reach command execution (ImageTragick-class).
- **Evidence:** #3228011 (server-side file handling confirmed); upload surface confirmed in scope.
- **Verification step (human):** fingerprint which processor runs on uploads via benign format/metadata behavior; if a known-vulnerable processor handles untrusted input, that is the RCE candidate (craft per its specific CVE).
- **Note:** highest ceiling of any hypothesis; lower existence-confidence than BYK-TALOS (depends on which processor is wired in).

### BYK-29 — NoSQL injection on a MongoDB-backed booking/trip/bid endpoint
- **Bykea line / bounty:** "Injections (SQLi/NoSQLi) leading to full DB sensitive-data disclosure" → **Critical, $2000**.
- **Surface / endpoints:** MongoDB confirmed (H1 **#3249406** "MongoDB Query Logs & Schema Leak"; ObjectIds on `dis`/batch objects). Parameter-rich endpoints: `GET /api/v1/bookings/{booking_id}?_id=…&token_id=…`, `GET /api/v2/bids/{booking_id}`, `POST /api/v1/trips/create {_id,service_code,customer_bid,…}`, `GET boleelagao.bykea.net/v1/config?service_code=…&trip_id=…`.
- **Hypothesis:** if any endpoint interpolates a client value into a Mongo query without type-casting, operator injection (a typed object where a scalar id/param is expected) bypasses filters or dumps collections.
- **Verification step (human):** submit a typed object in place of a scalar id/param; a filter/authorization change or an anomalous result set indicates injection.
- **Note:** best-grounded of the "new" Criticals — confirmed datastore + confirmed injectable parameters.

### BYK-30 — SSRF via the map/geocoding proxy fleet → AWS IMDS
- **Bykea line / bounty:** "SSRF, non-blind … if leveraged to AWS infra and RCE then max bounty" → **High–Critical, up to $5000**.
- **Surface:** the proxy-by-design fleet — `geocode-beta`, `maps.bykea.net`, `nominatim`, `leaflet-map`, `googleplace*` — whose function is fetching external resources.
- **Hypothesis:** a geocode/places/tile endpoint that fetches a client-influenced URL/upstream can be pointed at `http://169.254.169.254/latest/meta-data/` or internal services → infrastructure compromise.
- **Verification step (human):** identify a URL/upstream/callback parameter; direct it at an internal/metadata address; a non-blind reply or timing differential confirms reachability. (If blind only → BYK-37, Low–Medium.)
- **Note:** mapping hosts are lower reward band, but Bykea's SSRF line escalates to **max** when it reaches AWS infra.

### BYK-26 / BYK-06 — Admin/support or gateway interface authentication bypass
- **Bykea line / bounty:** "Admin/support interface authentication bypass with full access" → **Critical, $1200**.
- **Surface:** `dis.bykea.net` (plain-HTTP dispatch back-office; archived routes `/addpartner`, `/update`, `/live_partners`, `/search`, `/attendance`, `/print`); **APK-recovered admin routes reachable from the mobile API** — `api/v1/admin/ad-categories`, **`api/v1/admin/ad-categories-backoffice`**, `api/v1/admin/ad-categories2`, `api/v1/admin/cities`; `tomoe.bykea.net` — static analysis confirms it as the hardcoded **`TRUSTED_HOST`** (`FollowupInterceptor`), i.e. an active privileged authenticated backend, not a zombie (Kong-gateway angle still unconfirmed).
- **Hypothesis:** an admin/dispatch surface reachable without authentication, or a gateway admin API (e.g. Kong Admin, CVE-2020-11710) exposed unauthenticated.
- **Verification step (human):** check liveness and auth posture at the **status-code level first**; confirm whether any unauthenticated admin/gateway function is exposed before anything further.
- **Caveat:** liveness of these archived/zero-report hosts is unconfirmed; this is premise-contingent.

---

## HIGH TIER (Bykea's table caps these below Critical)

### BYK-32 — LFR / path traversal (and IDOR) on `/talos/api/v1/show/content` — **$1000 / $750**
"Local file access and manipulation (LFR, RFI) without jail/sandbox/chroot/file-type restrictions." **APK-recovered endpoint: `GET /talos/api/v1/show/content?entity_type=…&file_name=…&user_type=…`** — it returns a server file selected by the client-supplied `file_name`. Hypothesis: path traversal via `file_name` → arbitrary file read ($1000 LFR line); and the `user_type`/`entity_type`/`file_name` trio is an **IDOR** to fetch another user's uploaded document — CNIC, license, selfie → cross-user PII ($750). Verify: supply a traversal sequence in `file_name`, and another user's identifiers in the type params, on an endpoint that appears to lack canonicalization/ownership checks.

### BYK-33 — Customer/driver account takeover — **$750**
Surface: `raptor.bykea.net/v2/authenticate/customer` + **APK-recovered OTP/auth endpoints** — driver: `api/v1/driver/otp/generate`, `api/v1/driver/otp/verify`, `api/v1/driver/signup/otp/verify`, `api/v1/driver/offline/ride/otp`, `api/v1/common/relogin`, `api/v1/common/authenticators`; customer: `api/v1/users/register`, `/verifyUser`, `/relogin`, `/checkUser`. Grounded in the confirmed **4-digit OTP** (10⁴ space) and the confirmed **token-in-URL (CWE-598)** pattern (`?_id=&token_id=`); Bykea's security.txt keeps ATO-capable rate-limiting **in scope**. (A `GET api/v2/csrf/token` exists in both apps — also test anti-CSRF posture.) Vectors (conceptual): OTP brute-force (weak lockout), OTP leakage in an API response, reset identifier-confusion, token leakage via logs/`Referer`. Verify: whether OTP-verify/reset enforces lockout and binds the OTP to the correct identifier.

### BYK-34 — Stored/blind XSS in the dispatch/support back-office — **$750**
"Admin/support interface blind XSS." Surface: `dis.bykea.net` console. Attacker-controlled fields that flow into it: free-text **pickup/dropoff addresses** (per H1 **#2374730**), names, vehicle/profile fields, support-chat text. Hypothesis: a script-bearing field value is stored, then executes in a dispatcher/agent's privileged session. Verify: whether the console output-encodes these fields (and whether it is reachable — liveness archived-only).

### Bulk-PII IDOR (BYK-APEX / 27 / 11) — **$750** ("≥1000 records")
Target **list/search/export** endpoints (dispatch `/live_partners`, `/search`; a CNIC-search on `bss2`; paginated bookings/partner listings) where a missing/strippable ownership filter returns many records — not single-record ID-swapping. Grounded in a confirmed IDOR history (H1 **#2867022**, Medium) + the `_id`+`token_id`-in-URL auth model. Verify: whether any list/search endpoint lacks per-caller scoping.

---

## MEDIUM / LOW TIER (completeness)
- **BYK-36** Reflected/stored XSS on customer-facing web (`bykea.com`, map/utility web apps) — **$100 / $150 Medium**.
- **BYK-37** Blind SSRF via the dedicated map/geocoding proxies — **$50–100 Low–Medium** (the blind sibling of BYK-30).
- **BYK-35** Subdomain takeover of an archived/zombie `*.bykea.net` host (dangling CNAME to a claimable cloud resource) — **$50 Low**. Candidate list: `betadispatch`, `betadispatch-backend`, `api-talos`, `belaz`, `bss2`, `dis`, `video`, `boleelagao`, plus the map/utility and internal-service names. Verify via passive DNS (dangling CNAME/ALIAS to an unclaimed resource).

---

## Priority order for a researcher
1. **BYK-TALOS** — best-grounded Critical (identical mechanism to a paid Critical; twice-confirmed severity).
2. **BYK-31** — highest ceiling ($5000 RCE), same confirmed surface.
3. **BYK-29** — NoSQLi ($2000), confirmed datastore + injectable params.
4. **BYK-30** — SSRF → IMDS (max-bounty escalation path).
5. **BYK-32 / BYK-33 / BYK-34** — High tier, each on a confirmed surface.

**One reward line is intentionally not hypothesized:** insecure-deserialization→RCE — grounding it needs backend-stack detail that is not public. It is the honest gap, recoverable only via APK/behavioral analysis.
