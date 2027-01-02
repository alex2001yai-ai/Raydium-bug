I am an authorized researcher on Abercrombie & Fitch's HackerOne bug bounty program (`abercrombie_fitch_bbp`). `abercrombie.com`/`anfcorp.com`/`corporate.abercrombie.com` are in scope, Critical ceiling. Their e-commerce platform is confirmed to be IBM WebSphere Commerce / HCL Commerce (via the `storeId`/`catalogId`/`langId` URL parameter fingerprint, matched against HCL's own documentation). Their program rules explicitly welcome testing against disclosed CVEs ("leveraging public POCs will not result in reduced bounty") but also exclude "known vulnerable libraries without a working PoC" — so this needs a real demonstrated result, not just a version match.

**Do this in strict order. Stop at Step 1 if the gate fails — don't proceed to speculative endpoint-hunting against a patched system.**

## Step 1 — MANDATORY GATE: confirm the actual version
Check raw HTTP response headers (browser devtools Network tab, or `curl -I`) on a normal page load of `abercrombie.com`, `anfcorp.com`, and `corporate.abercrombie.com` — look for `Server`, `X-Powered-By`, or any WebSphere/HCL-identifying header. Also check if any error page (a deliberately malformed but harmless request — e.g. requesting a nonexistent resource under a `/webapp/wcs/` style path, not a crafted exploit payload) returns a verbose stack trace revealing version info.

Three CVEs to check version ranges against (all confirmed via HCL's own security bulletins, all unauthenticated, none have public PoC code):
- **CVE-2026-107939** (CVSS 7.5): vulnerable if on WebSphere Commerce 8.0-8.0.4.20, HCL Commerce 9.0.1.0-9.0.1.14, or 9.1.0-9.1.11. Patched at 8.0.4.21+/9.0.1.15+/9.1.12+ (or 9.1.22+).
- **CVE-2026-107950** (CVSS 8.2): vulnerable if on WebSphere Commerce 8.0.4.0-8.0.4.30, HCL Commerce 9.0.1.0-9.0.1.21, or 9.1.0-9.1.21. Patched only at 9.1.22+ for the 9.1 line (no sub-patch listed for 8.0/9.0.1 other than the specific jar).
- **CVE-2026-140900** (CVSS 9.8 Critical): vulnerable if on HCL Commerce 8.0.0.0-8.0.4.30. No version is listed as safe within the 8.0.x line in what's publicly documented — if they're on 8.0.x at all, this needs closer checking.

**If the version can't be determined, or comes back clearly patched/outside all three ranges: stop here, report that, and don't proceed further.**

## Step 2 — only if Step 1 shows a potentially-vulnerable version
None of the three bulletins publish the exact vulnerable endpoint — this is where real investigative work starts, not a scripted test:
1. For CVE-2026-107939 (unauthenticated user-profile info disclosure): look for any REST endpoint under a `/wcs/resources/` or similar path pattern that returns profile/customer data, and check whether it can be reached or enumerated without a valid session.
2. For CVE-2026-107950 (XXE in Storefront REST API): identify which REST endpoints accept XML input (check `Content-Type: application/xml` support on any API endpoint found during normal use), and — using only an out-of-band canary (e.g. a reference to a URL you control, to detect external entity resolution via a callback, NOT an attempt to read actual local files like `/etc/passwd`) — check whether external entity resolution occurs at all. Confirming the *class* of behavior (does it attempt to resolve an external entity) is enough to report; don't escalate to attempting real file disclosure against production.
3. For CVE-2026-140900 (CVSS 9.8, auth bypass/DoS/info-disclosure): no technical detail is public at all for this one. Don't attempt speculative exploitation — if the version matches, report that fact with the exact version evidence and let Abercrombie & Fitch's own triage team confirm internally; this one is too undocumented to safely test blind.

## Report raw
- Version confirmed patched or outside all ranges: clean negative, stop, say so plainly — this is a fully valid, useful outcome, not a failure.
- Version confirmed vulnerable, Step 2 investigation finds a real reachable endpoint showing the documented impact class: strong finding, exact endpoint/request/response, no further escalation beyond confirming the vulnerability class exists.
- Version inconclusive: say so explicitly, don't guess — note exactly what was checked and why it didn't resolve.
