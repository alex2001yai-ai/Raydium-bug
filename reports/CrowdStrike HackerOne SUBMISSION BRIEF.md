# CrowdStrike HackerOne — Researcher Submission Brief

**Research only.** No requests were sent to any CrowdStrike-owned or CrowdStrike-acquired
asset to produce this document. This brief distills three rounds of primary-source-grounded
hypothesis development (see `CrowdStrike HackerOne vulnerability hypotheses.md` for the full
audit trail, including the round where a hypothesis was deflated rather than confirmed) into
one actionable page. CS-APEX gets the full draft-report treatment below because it's the
furthest along; everything else gets the condensed brief format. Every placeholder marked
`[PASTE ... HERE]` must be filled with your own real, observed output before anything here
leaves draft status — **nothing in this file has been tested, and nothing should be
submitted until you've personally run the steps below and the result matches the claim.**

---

## DRAFT REPORT — CS-APEX: Broken Object Level Authorization across the SGNL Access/Config API

**STATUS: DRAFT. Do not submit as-is.** This is a fill-in-the-blanks report scaffold, not a
confirmed finding. Run the steps, paste real output into every placeholder, and only then
decide whether to file it — and at what severity, which depends on which endpoint(s)
actually respond with someone else's data (see "Severity depends on the result" below).

### Title (draft)
Broken Object Level Authorization (BOLA) in SGNL Access/Config API — unscoped
`integrationSecretId` / `connectorSecretId` / `tenantId` / `principalId` / `directoryId`
allow cross-tenant [secret disclosure / role disclosure / tenant disclosure — pick based on
which step below actually returns data]

### Weakness
CWE-639 (Authorization Bypass Through User-Controlled Key) — OWASP API Security Top 10,
API1:2023 Broken Object Level Authorization.

### Affected asset
`sgnlapis.cloud` — specifically your own tenant's base URL, `https://<clientName>.sgnlapis.cloud`.

### Summary (draft — tighten after you have a result)
SGNL's own public API reference (`developer.sgnl.ai`) and official training collection
(`github.com/SGNL-ai/falcon_sgnl_api_collection`, published for CrowdStrike University's
"SGNL 105" course) show at least eight endpoints across the Access API and Config API that
identify the object to return by a bare, caller-supplied identifier — a body field, query
parameter, or path segment — with no visible field binding that identifier to the caller's
own tenant or integration. [Once tested: "Testing confirmed that a valid token for one
tenant/integration can retrieve ⟨secrets / role data / tenant metadata⟩ belonging to a
different ⟨tenant/integration/principal⟩, by supplying its ID directly."]

### Steps to Reproduce
**Before you start — the one real complication with testing this:** a BOLA/IDOR claim needs
two distinct tenants/integrations to be conclusive — your own, and a second one whose object
ID you're supplying. If your program access only gives you one legitimate SGNL
tenant/integration, the cleanest paths are: (a) if your plan or trial allows a second,
independent signup, use that as "tenant B" and only ever touch tenant B's own data with
tenant B's own consent (you created both, so this stays within your own authorized testing);
or (b) if you can't stand up a second tenant, message CrowdStrike's triage team through
HackerOne *before* testing to ask whether they can provide a second scoped credential or
confirm how they want cross-tenant authorization claims tested — this is a standard,
expected ask for exactly this bug class and won't count against you. Don't guess at or touch
a real third-party customer's tenant ID.

1. Obtain a valid `CONFIG_API_BEARER_TOKEN` for your own tenant (via
   `signInWithPassword` or SSO, per the official collection's `Falcon SGNL Client Auth`
   folder) and, separately, a `PROTECTED_SYSTEM_BEARER_TOKEN` for your own integration.
2. **Secrets (test first — highest severity if it hits):**
   ```
   GET https://<clientName>.sgnlapis.cloud/integrationSecrets/{integrationSecretId}
   Authorization: Bearer {your own CONFIG_API_BEARER_TOKEN}
   ```
   Use an `integrationSecretId` you've established belongs to your own *second* tenant (see
   above), not your current one. Repeat for
   `GET .../connectorSecrets/{connectorSecretId}`.
   **[PASTE REQUEST + FULL RESPONSE HERE — both the secrets call and, if it returns 200, the
   actual secret value returned (redact the real secret before pasting anywhere outside your
   own report draft — HackerOne's report body is fine, this working file is not)]**
3. **Role/permission disclosure:**
   ```
   GET https://<clientName>.sgnlapis.cloud/effectivePermissions?principalId={other-principalId}
   Authorization: Bearer {your own CONFIG_API_BEARER_TOKEN}
   ```
   and
   ```
   POST https://<clientName>.sgnlapis.cloud/access/v2/directory/query?directoryId={other-directoryId}
   Authorization: Bearer {your own PROTECTED_SYSTEM_BEARER_TOKEN}
   Body: {"principal":{"id":"{other-principalId}"},"query":{"action":"read","assetId":"{any-asset-id}"}}
   ```
   **[PASTE REQUEST + RESPONSE HERE]**
4. **Tenant disclosure:**
   ```
   GET https://<clientName>.sgnlapis.cloud/tenants/{other-tenantId}
   Authorization: Bearer {your own CONFIG_API_BEARER_TOKEN}
   ```
   **[PASTE REQUEST + RESPONSE HERE]**
5. **Broader access-graph enumeration (lower priority, do last):**
   `POST .../access/v2/search/assets` and `.../access/v2/search/principals` with an
   out-of-scope `principal.id`/`tenantId`. **[PASTE REQUEST + RESPONSE HERE]**

### Severity depends on the result
- **If step 2 (secrets) returns another tenant's actual secret value:** this is Critical
  ($10,000 flat per CrowdStrike's own reward table) without much argument — it's direct
  disclosure of credentials used to reach a connected customer's own systems. File it as-is,
  with the secret value redacted in the report body and the raw evidence offered privately
  per the program's instructions.
- **If only step 3/4 (role/permission or tenant metadata) returns cross-scope data, but
  secrets don't leak:** still very likely Critical under "unauthorized access to
  infrastructure/access-control data," but write the impact section conservatively — you're
  disclosing role/tenant metadata, not credentials, so don't overstate it as credential
  theft. Mention the secrets endpoints as a *recommended follow-up test* for CrowdStrike's
  own triage team rather than claiming that result yourself.
- **If nothing cross-scope returns (every request above comes back 403/404, or scoped to
  your own tenant only):** do not submit this. The pattern observed in the documentation
  didn't hold up under test — note that in your own records, and move to CS-04/CS-05 (Onum)
  or CS-07 (Hybrid Analysis) below. A negative result here is informative, not wasted work.

### Recommended Remediation (for the report's "fix suggestion" field)
Every object-identifying parameter on these endpoints (`integrationSecretId`,
`connectorSecretId`, `tenantId`, `principalId`, `directoryId`) should be checked server-side
against the authenticated token's own stored tenant/integration grant before the object is
looked up — not just validated as well-formed. Prefer returning 404 over 403 for an
out-of-scope ID, so the endpoint doesn't become an existence oracle for IDs outside the
caller's own scope.

### Supporting material checklist (attach to the actual HackerOne report)
- [ ] Full HTTP request/response pairs for every step above (secrets redacted in the public
      report body; offered unredacted through the program's private-evidence channel).
- [ ] A one-line note on how "tenant B" was obtained (your own second signup, or
      triage-provided credential) — reviewers will ask, so pre-empt it.
- [ ] Timestamps and the `X-Request-Id` header value from each response (both APIs echo it;
      useful for CrowdStrike's own log correlation during triage).

---

## Condensed briefs — next-best hypotheses if CS-APEX doesn't confirm

### CS-04 / CS-05 — Onum SSRF / masking-bypass (Critical, zero resolved reports)
**Surface:** `onum.com`/`onum-labs.com`, added to scope the same day as this research
(Dec 22, 2026). **Hypothesis:** SSRF via destination/enrichment config (unvalidated
client-influenced URL target reaching internal/cloud-metadata ranges), or a masking/redaction
bypass leaking sensitive fields downstream. **Caveat, stated plainly:** no public Onum API
documentation or GitHub org was found this round (checked both) — this remains the least
primary-source-grounded Tier-S hypothesis in the set. **Verification step (human):** find a
pipeline destination/enrichment field that accepts a URL or callback target; probe for
internal/metadata-range reachability the same way you would any SSRF candidate.

### CS-07 — Hybrid Analysis private-submission flag bypass (High–Critical, narrowed this round)
**Surface:** `hybrid-analysis.com`. **Hypothesis, narrowed:** not "any hash lookup is a bug"
(that's the intended public-sharing model) but specifically whether `GET
/api/v2/report/{id}/summary` and `.../file/{type}` — confirmed via the official `VxAPI`
client to require only the lowest ("RESTRICTED") privilege tier — honor a separate
private/no-share flag set at submission time. **Verification step (human):** submit a sample
as private from one test account; attempt both endpoints with a *different* account's
RESTRICTED-tier key against that report's ID.

### CS-09 — Hybrid Analysis cross-account quota disclosure — **do not pursue**
Checked against the official client this round: the real endpoint is `GET
/api/v2/key/current`, scoped to whichever key is in the request header, with no id parameter
to substitute. The original hypothesis (a client-supplied account identifier) doesn't match
the real API. Kept here only so it isn't re-proposed from the same third-party source later.

---

## Priority order
1. **CS-APEX**, secrets endpoints first — highest severity, clearest single test, two
   independent primary sources plus an internal-protocol severity amplifier.
2. **CS-04/CS-05** (Onum) — same Critical ceiling and zero resolved reports, but less
   source-grounded; worth a documentation pass before testing if time allows.
3. **CS-07** (Hybrid Analysis) — narrower than originally framed, but still a concrete,
   cheap test on a program with 14 resolved reports (less under-hunted than the above two).
