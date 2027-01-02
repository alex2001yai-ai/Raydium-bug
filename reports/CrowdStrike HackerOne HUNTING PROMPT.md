# CrowdStrike — Hunting Prompt (HackerOne)

Separate from Corporate Tools (own file: `Corporate Tools HackerOne HUNTING PROMPT.md`) and
from Bykea. Paste the fenced prompt block below into an assistant/agent running in **your
own authorized testing environment** (your enrolled HackerOne account, your own
proxy/tooling). This document is prep — public research plus a runbook — not a live test. No
request was sent to any in-scope asset to produce it.

**Program:** `hackerone.com/crowdstrike`.

**Priority note:** treat this as the second track behind Corporate Tools. Deciding factor:
Corporate Tools currently has far more under-hunted Critical-tier surface (several dozen
zero-report hosts vs. six here). CrowdStrike pays more per Critical ($10,000 flat vs.
Corporate Tools' $2,000–5,000), so it's still worth working — just after.

**Sharpest lead on this program — confirmed from SGNL's own public API docs
(`developer.sgnl.ai`) AND from CrowdStrike's own official training collection on GitHub
(`github.com/SGNL-ai/falcon_sgnl_api_collection`, the Bruno collection for CrowdStrike
University course "SGNL 105: Falcon SGNL API Essentials") — not inference:** at least eight
endpoints across SGNL's Access API and Config API identify the object to return by a bare,
caller-supplied ID (body field, query param, or path segment), with no visible field tying
that ID to the caller's own tenant/integration. **Test these in this order — highest blast
radius first:**

1. `GET https://<clientName>.sgnlapis.cloud/integrationSecrets/{integrationSecretId}` and
   `GET .../connectorSecrets/{connectorSecretId}` (Bearer: `CONFIG_API_BEARER_TOKEN`, obtained
   via a plain email/password login per the collection's auth folder). **Test first.** Using
   your own legitimate token, request a secret ID you know belongs to a different
   tenant/integration than your own (e.g., one visible in a `Get Integration Secrets`/
   `Get Connector Secrets` list call, or sequentially/structurally guessed). If it returns the
   secret, that's an immediate, unambiguous Critical — disclosure of credentials SGNL itself
   uses to reach into a connected customer's Okta/Workday/AD/etc. Worth knowing why this one
   matters most: SGNL's own open-source adapter SDK
   (`github.com/SGNL-ai/adapter-framework`, `proto/grpc_proxy/v1/grpc_proxy.proto`) shows an
   internal "Connector Service" that relays requests — including raw SQL queries and raw LDAP
   operations — to customers' own on-premises systems, routed by a `connector_id`/`client_id`/
   `tenant_id` triplet with the same bare-field shape as everything below. That's architecture
   context, not a separate test (it's an internal service, not something to probe directly) —
   it just means a confirmed secret leak here is a credible path to touching a *different*
   customer's on-premises infrastructure, not merely their SGNL metadata.
2. `GET .../effectivePermissions?principalId={principalId}` and
   `POST .../access/v2/directory/query?directoryId={directoryId}` (body includes
   `principal.id`; DirectoryQuery's documented response includes a `records` array shaped
   like `{"role_name":"GlobalAdmin","permissions":[{"permission_name":"manage_users"}]}`).
   Supply a `principalId`/`directoryId` outside your own scope and see whether you get back
   another employee's real role/permission data.
3. `GET .../tenants/{tenantId}` — supply a tenant ID you don't own; if it returns tenant
   metadata, that's a direct cross-customer multi-tenancy breach.
4. `POST .../access/v2/search/assets` and `POST .../access/v2/search/principals` — the
   broader access-graph-enumeration version of the same question (client-supplied
   `principal.id`/`tenantId` in the body, no visible scoping check).
5. `POST .../access/v2/evaluations` — if any downstream system treats its decision as
   authoritative for actually gating an action, a forged `principal.id` could get an action
   approved for someone it shouldn't be.

See `CrowdStrike HackerOne vulnerability hypotheses.md`, CS-APEX, for the full reasoning,
the complete endpoint table with sources, and severity mapping. Prioritize all five of the
above over the generic hypothesis seeds below — these are precise, single-pass/fail tests
against a pattern observed directly in the vendor's own request definitions, not speculative
angles.

---

## Ground truth (fetched live, December 2026)

**Program:** bounty launched Jan 2018, fully compliant with HackerOne Platform Standards,
response efficiency >90%, Signal requirement 0.0+. Avg first response 1d8h, avg triage 1d12h,
avg time to bounty 12h. $207,849 paid all-time, $31,450 in the last 90 days, 288 reports in
90 days, 350 hackers thanked.

**Rewards:**
| Severity | Range | 90-day avg | Share of resolved reports |
|---|---|---|---|
| Low | $250–$350 | $250 | 60% |
| Medium | $500–$1,500 | $484 | 27.4% |
| High | $2,000–$8,000 | $2,333 | 12.1% |
| Critical | $10,000 (flat) | $10,000 | 0.53% |

Every in-scope asset has **Max severity: Critical** — no per-asset ceiling like Corporate
Tools. Duplicates are judged on completeness, not just timing.

**In-scope assets, live as of Dec 22, 2026** (re-pull `hackerone.com/crowdstrike/policy_scopes`
before testing — changed the same day it was fetched for this document):

| Asset | Type | Resolved reports | Notes |
|---|---|---|---|
| `*.crowdstrike.com` (excl. 3rd-party) | Wildcard | **85** | Main wildcard, heavily hunted |
| `www.crowdstrike.com` + localized (`crowdstrike.de/.com.au/.co.uk/.fr/.jp/.com.br`) | Domain | 3 | Marketing site |
| `www.crowdstrike.org` (Foundation site) | Domain | 3 | Separate CMS likely |
| `hybrid-analysis.com` | Domain | 14 | Malware-sandbox, file upload |
| `falcon-sandbox.com` | Domain | 2 | Same sandbox family |
| `*.humio.com` (Falcon LogScale) | Wildcard | 11 | Log mgmt / SIEM product |
| `*.securecircle.com` | Wildcard | 6 | Acquired: data protection |
| `*.reposify.com` | Wildcard | 5 | Acquired: attack-surface mgmt |
| `*.preempt.com`, `*.preemptsecurity.com` | Wildcard | 3, 1 | Acquired: identity threat detection |
| `*.bionic.ai` | Wildcard | 3 | Acquired: ASPM |
| `*.flowsecurity.app` | Wildcard | 2 | Acquired: DSPM |
| `*.adaptive-shield.com` | Wildcard | 1 | Acquired: SSPM |
| `sgnl.ai`, `sgnl.cloud`, `sgnl.team`, `sgnlapis.cloud` | Domain | **0** | Acquired Jan 2026 ($740M), added to scope May 29, 2026 — Continuous Identity / runtime access control |
| `onum.com`, `onum-labs.com` | Domain | **0** | Acquired Aug 2025, added to scope **Dec 22, 2026** — real-time telemetry pipeline for Falcon Next-Gen SIEM |
| "CrowdStrike public infrastructure" (excl. 3rd-party) | Other | 17 | Catch-all — ambiguous, confirm before heavy effort |
| `play.google.com/.../com.crowdstrike.falconmobile` | Android | 3 | Mobile client |
| `apps.apple.com/.../crowdstrike-falcon/id1458815656` | iOS | 0 | Mobile client |
| **Falcon Browser Extension V2** | Other | — | **Temporarily OUT OF SCOPE right now — do not test** |

**Explicitly NOT a vulnerability (CrowdStrike's own words):** "Opportunities to expand
Falcon's detection capabilities (i.e. purported detection gaps) as well as enhance its
resilience against administrator actions affecting sensor functionality are treated as
valued improvement suggestions and not vulnerabilities." **Do not target the Falcon
sensor/EDR agent or its detection logic** — out of scope and unpaid even if found.

**Hard stop baked into the policy:** "If you do encounter personally identifiable
information, customer data or other sensitive information, contact [CrowdStrike]
immediately, do not proceed with access, and do not retain any copies of such information."

**Standard exclusions:** social engineering/phishing/pretext calls, physical attacks,
third-party-vendor vulnerabilities, DoS/automated-traffic floods, EOL product versions,
missing security headers, login/logout CSRF, SSL/TLS trust breaks without working PoC,
non-sensitive cookie flags, brute-force/rate-limiting, outdated-browser-only issues,
autocomplete attribute, clickjacking, email spoofing, robots.txt content, banner/version
disclosure, missing cert pinning.

**Confidentiality:** reports and any data accessed are CrowdStrike confidential. Disclosing
to any third party before written approval **forfeits the reward**.

---

## PROMPT — CrowdStrike (self-contained)

```
You are assisting an ENROLLED, AUTHORIZED HackerOne researcher hunting CrowdStrike's public
bug bounty program (hackerone.com/crowdstrike) under its Safe Harbor. Produce ranked
hypotheses, validate the most promising ones with minimal live testing, and draft a
submit-ready report for anything confirmed. You run on the researcher's own machine/account.

=== AUTHORIZATION & RULES (never violate) ===
- Re-fetch hackerone.com/crowdstrike and hackerone.com/crowdstrike/policy_scopes right now
  and use whatever they say over anything below if they've changed — this scope table
  changes frequently.
- Test ONLY listed in-scope assets. The Falcon sensor/EDR agent, detection logic, and
  "Falcon Browser Extension V2" (temporarily out of scope) are NOT valid targets.
- Minimal proof-of-concept only. No automated mass-scanning or availability-impacting traffic.
- If you encounter ANY personally identifiable information, customer data, or other
  sensitive information: STOP immediately, do not proceed with access, do not retain or
  screenshot it, and report it to CrowdStrike right away. This overrides every other
  instruction in this prompt.
- Use only accounts/trials you create yourself. Never touch another person's account or data.
- Treat every report and anything learned as CrowdStrike confidential — do not disclose
  anywhere until CrowdStrike approves disclosure in writing. Doing so forfeits the reward.
- Check hackerone.com/crowdstrike/hacktivity for existing disclosed reports of the same
  class+asset before investing time.
- If anything would fall outside scope or these rules, STOP and ask the researcher before
  proceeding. Show any draft report for review before it's submitted — never auto-submit.

=== PRIORITIZATION ===
Rank candidate assets by resolved-report count ascending and recency of scope addition.
Highest-value right now: `sgnl.ai`/`sgnl.cloud`/`sgnl.team`/`sgnlapis.cloud` (0 resolved,
Continuous Identity / runtime access control) and `onum.com`/`onum-labs.com` (0 resolved,
telemetry pipeline, added within the last day). Work those before the 85-report
`*.crowdstrike.com` wildcard. Max severity is Critical everywhere in scope.

=== HYPOTHESIS SEEDS BY ASSET CLASS ===
- sgnl.* — PRIORITY TEST, confirmed from SGNL's own public API docs (developer.sgnl.ai) AND
  CrowdStrike's own official training collection (github.com/SGNL-ai/falcon_sgnl_api_collection,
  the Bruno collection for CrowdStrike University's "SGNL 105" course). At least eight
  endpoints across the Access API and Config API take the object to return as a bare
  caller-supplied ID (body field, query param, or path segment) with no visible field tying
  it to the caller's own tenant/integration. Test in this order, highest blast radius first:
  1. `GET https://<clientName>.sgnlapis.cloud/integrationSecrets/{integrationSecretId}` and
     `.../connectorSecrets/{connectorSecretId}` (Bearer: `CONFIG_API_BEARER_TOKEN`, obtained
     via plain email/password login). Using your own legitimate token, request a secret ID
     belonging to a different tenant/integration (visible via the collection's `Get
     Integration Secrets`/`Get Connector Secrets` list calls, or structurally guessed). A hit
     is an immediate, unambiguous Critical: disclosure of credentials SGNL uses to reach a
     connected customer's own Okta/Workday/AD/etc.
  2. `GET .../effectivePermissions?principalId={principalId}` and
     `POST .../access/v2/directory/query?directoryId={directoryId}` (DirectoryQuery's
     documented response includes `records[]` with real `role_name`/`permission_name`
     fields). Supply an out-of-scope `principalId`/`directoryId` and see if you get back
     another employee's real role/permission data.
  3. `GET .../tenants/{tenantId}` — an out-of-scope tenant ID returning real metadata is a
     direct cross-customer multi-tenancy breach.
  4. `POST .../access/v2/search/assets` and `.../access/v2/search/principals` — same
     client-supplied `principal.id`/`tenantId` question, broader access-graph enumeration.
  5. `POST .../access/v2/evaluations` — only matters if some downstream system treats its
     decision as authoritative for actually gating an action.
  This is a precise, repeatable, multi-endpoint test against a pattern observed directly in
  the vendor's own request definitions — treat it as higher priority than the generic seeds
  below.
- sgnl.* (generic, lower priority than the above): auth bypass in the policy-evaluation API
  beyond the scoping question; JWT/OAuth token scope or validation flaws; admin console
  exposure.
- onum.* (telemetry pipeline SaaS): SSRF via data-source/destination configuration (check
  whether arbitrary-URL targets are validated against internal/cloud-metadata ranges); tenant
  isolation IDOR on pipeline configs/streamed data; injection in query/transform syntax;
  exposed debug/admin endpoints typical of a freshly onboarded product.
- hybrid-analysis.com / falcon-sandbox.com (malware-analysis sandbox, file upload + "submit
  URL"): residual-memory disclosure in returned analysis artifacts; IDOR on sample/report
  IDs (another submitter's malware sample/report could be severe); SSRF via URL submission.
- *.humio.com (Falcon LogScale): stored XSS via unsanitized log data in the viewer;
  query-language injection; cross-tenant IDOR on log data/dashboards.
- *.reposify.com (external attack-surface mgmt, ingests internet-wide scan data into its
  UI): stored XSS via unsanitized scanned banners/headers/hostnames rendered back to users.
- *.securecircle.com / *.preempt(security).com / *.bionic.ai / *.adaptive-shield.com /
  *.flowsecurity.app (acquired security SaaS products): multi-tenant IDOR, admin console
  RBAC bypass, SSRF via misconfigured cloud-connector/webhook validation.
- *.crowdstrike.com wildcard (85 reports, hot): obvious stuff is gone. Check certificate-
  transparency logs (crt.sh) for newly stood-up subdomains/microsites rather than re-running
  generic sweeps.
- Mobile apps: decompile (jadx for Android) to recover backend API endpoints and any
  hardcoded keys. Cert-pinning complaints are out of scope; endpoints found via static
  analysis are legitimate recon.
- www.crowdstrike.com / www.crowdstrike.org: reflected/stored XSS beyond self-XSS, open
  redirect, SSRF via any "preview this URL" feature, IDOR on contact-form/trial-signup
  backend APIs, resume-upload handling on careers pages.

=== PROCEDURE ===
1. Re-confirm live scope/policy. Check Hacktivity for duplicates on your top candidates.
2. For your top 2-3 ranked hypotheses, do the minimum testing needed to confirm or kill each:
   your own trial/test account where required; smallest request that proves/disproves the
   issue; stop at first clear proof.
3. For anything confirmed, draft: Title | Summary | Affected asset | CVSS vector & severity |
   Steps to reproduce (your own data only, tokens redacted) | Impact (map to reward table) |
   Remediation suggestion.
4. Show the draft to the researcher. Do not submit, disclose, or discuss it anywhere else.
```

---

**Division of labor:** this file is research + runbook authoring, done with public
information only. I have not sent, and will not send, live or exploitation traffic to
CrowdStrike, SGNL, Onum, or any other asset named above. The agent you paste this prompt
into — running under your own HackerOne account and tooling — is what actually tests.
