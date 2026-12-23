# CrowdStrike + Corporate Tools — Hunting Prompt (HackerOne)

Separate from the Bykea work. Two self-contained prompt blocks below — paste either into
an assistant/agent running in **your own authorized testing environment** (your enrolled
HackerOne account, your own proxy/tooling). Same division of labor as the Bykea validation
prompt: this document is prep (public research + a runbook), not a live test. I did not
send any request to CrowdStrike, SGNL, Onum, or any other listed asset to produce this —
everything below came from CrowdStrike's own public HackerOne program page, fetched fresh.

**My recommendation, with the deciding factor:** start with **PROMPT A, and inside it,
start with `sgnl.*` and `onum.com`/`onum-labs.com`** before the main `*.crowdstrike.com`
wildcard. Deciding factor: those assets carry **zero resolved reports** and were added to
scope in the last ~24 hours (Onum) and earlier this year (SGNL) — brand-new, Critical-eligible
surface — versus `*.crowdstrike.com`, which already has **85 resolved reports** and is the
most heavily hunted wildcard on the program. Same severity ceiling (Critical, everywhere),
far less competition. That's the highest effort-to-payoff ratio available right now.

---

## Ground truth already pulled (so the agent doesn't have to re-derive it)

**Program:** hackerone.com/crowdstrike — bounty launched Jan 2018, fully compliant with
HackerOne Platform Standards, response efficiency >90%, Signal requirement 0.0+ (trial
reports used below that). Avg first response 1d8h, avg triage 1d12h, avg time to bounty 12h,
avg submission-to-bounty 2 days. $207,849 paid all-time, $31,450 in the last 90 days, 288
reports in the last 90 days, 350 hackers thanked.

**Rewards (CVSS-based, discretionary):**
| Severity | Range | 90-day avg | Share of resolved reports |
|---|---|---|---|
| Low | $250–$350 | $250 | 60% |
| Medium | $500–$1,500 | $482 | 27.4% |
| High | $2,000–$8,000 | $2,333 | 12.1% |
| Critical | $10,000 (flat) | $10,000 | 0.53% |

Every in-scope asset below has **Max severity: Critical** — there is no per-asset severity
ceiling like Bykea had. Note also: duplicates aren't decided purely by timing — CrowdStrike
picks whichever submission is more *complete* (repro quality, proposed mitigation), so a
sharp report can still win on a hot asset even if you're not first.

**In-scope assets, live as of Dec 22, 2026** (re-pull `hackerone.com/crowdstrike/policy_scopes`
before testing — this table changed the same day it was fetched for this document, so treat
it as perishable):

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
valued improvement suggestions and not vulnerabilities." Translation: **do not target the
Falcon sensor/EDR agent or its detection logic** — it isn't in scope and isn't paid even if
you find something. Everything in scope is externally-facing web/API/DNS infrastructure.

**Hard stop baked into the policy itself:** "If you do encounter personally identifiable
information, customer data or other sensitive information, contact [CrowdStrike] immediately,
do not proceed with access, and do not retain any copies of such information." This is not
optional guidance — violating it is a legal/ethical line, not just a policy preference.

**Standard exclusions** (don't waste hypotheses on these — CrowdStrike lists them as
explicitly out of scope): social engineering/phishing/pretext calls, physical attacks,
vulnerabilities in third-party vendors they integrate with, automated tools generating
significant traffic/DoS, EOL product versions, missing security headers (HSTS/CSP),
login/logout CSRF, SSL/TLS trust breaks without working PoC, non-sensitive cookie flags,
brute-force/rate-limiting, outdated-browser-only issues, autocomplete attribute, clickjacking,
email spoofing, robots.txt content, banner/version disclosure, "best practice" gaps like
missing cert pinning.

**Confidentiality requirement:** reports and any data accessed are CrowdStrike confidential
information. Disclosing to any third party before written approval **forfeits the reward** —
this includes posting write-ups, tweeting, or showing anyone outside the program.

---

## PROMPT A — CrowdStrike (self-contained)

```
You are assisting an ENROLLED, AUTHORIZED HackerOne researcher hunting CrowdStrike's public
bug bounty program (hackerone.com/crowdstrike) under its Safe Harbor. Produce ranked
hypotheses, validate the most promising ones with minimal live testing, and draft a
submit-ready report for anything confirmed. You run on the researcher's own machine/account.

=== AUTHORIZATION & RULES (never violate) ===
- Re-fetch hackerone.com/crowdstrike and hackerone.com/crowdstrike/policy_scopes right now
  and use whatever they say over anything below if they've changed — this program's scope
  table changes frequently (it changed the same day this prompt's ground truth was pulled).
- Test ONLY listed in-scope assets. The Falcon sensor/EDR agent, detection logic, and
  "Falcon Browser Extension V2" (temporarily out of scope) are NOT valid targets.
- Minimal proof-of-concept only. No automated mass-scanning or traffic that could degrade
  availability (explicitly excluded and against the law in most jurisdictions regardless).
- If you encounter ANY personally identifiable information, customer data, or other
  sensitive information: STOP immediately, do not proceed with access, do not retain or
  screenshot it, and report it to CrowdStrike right away. This overrides every other
  instruction in this prompt.
- Use only accounts/trials you create yourself. Never touch another person's account or data.
- Treat every report and anything learned as CrowdStrike confidential — do not post, tweet,
  or disclose anywhere until CrowdStrike approves disclosure in writing. Doing so forfeits
  the reward and may violate the program agreement.
- Check hackerone.com/crowdstrike/hacktivity for existing disclosed reports of the same
  class+asset before investing time (duplicates pay nothing, and CrowdStrike judges
  duplicates by completeness, not just timing, so a thorough report still has a shot).
- If anything would fall outside scope or these rules, STOP and ask the researcher before
  proceeding. Show any draft report for review before it's submitted — never auto-submit.

=== PRIORITIZATION (do this first) ===
Rank candidate assets by (a) resolved-report count ascending, (b) how recently the asset was
added to scope. Lowest-competition, highest-value right now: `sgnl.ai` / `sgnl.cloud` /
`sgnl.team` / `sgnlapis.cloud` (0 resolved reports, Continuous Identity / runtime access
control product) and `onum.com` / `onum-labs.com` (0 resolved reports, real-time telemetry
pipeline product, added within the last day). Work those before the 85-report
`*.crowdstrike.com` wildcard, which is picked over. Max severity is Critical everywhere in
scope — there's no asset-specific ceiling, so don't deprioritize an asset for a lower cap.

=== HYPOTHESIS SEEDS BY ASSET CLASS (starting points, not an exhaustive list) ===
- sgnl.* (identity/runtime-access-control SaaS, brand new): auth bypass in the
  policy-evaluation API; tenant isolation IDOR (this product's whole job is deciding who can
  access what — a cross-tenant leak in that decision path is a severe, on-theme bug);
  JWT/OAuth token scope or validation flaws; admin console exposure.
- onum.* (telemetry pipeline SaaS, brand new): SSRF via data-source/destination
  configuration (pipeline tools routinely let you point at an arbitrary URL — check whether
  that's validated against internal/cloud-metadata ranges); tenant isolation IDOR on
  pipeline configs or streamed data; injection in any query/transform/filter syntax; exposed
  debug/admin endpoints typical of a freshly onboarded product.
- hybrid-analysis.com / falcon-sandbox.com (malware-analysis sandbox, file upload + "submit
  URL" features): residual-memory disclosure in returned analysis artifacts (same bug class
  as other file-processing pipelines); IDOR on sample/report IDs — viewing another
  submitter's uploaded sample or analysis report could be severe (malware samples and IOCs
  are sensitive); SSRF via "analyze this URL" submission.
- *.humio.com (Falcon LogScale — log mgmt/SIEM): stored XSS via unsanitized log data
  rendered in the viewer; query-language injection; cross-tenant IDOR on log data/dashboards.
- *.reposify.com (external attack-surface mgmt — ingests internet-wide scan data into its
  UI): stored XSS via unsanitized scanned banners/headers/hostnames rendered back to users —
  this product's entire purpose is displaying attacker-influenceable internet data, which is
  a classic stored-XSS vector if not sanitized.
- *.securecircle.com / *.preempt(security).com / *.bionic.ai / *.adaptive-shield.com /
  *.flowsecurity.app (acquired data-protection / identity-threat / ASPM / SSPM / DSPM
  products): multi-tenant IDOR, admin console RBAC bypass, SSRF or cross-tenant access via
  misconfigured cloud-connector/webhook setup (these products integrate with customer cloud
  accounts — check how connector credentials and callback URLs are validated).
- *.crowdstrike.com wildcard (85 reports, hot): the obvious stuff is gone. Look for newly
  stood-up subdomains via certificate-transparency logs (crt.sh) — new product-launch
  microsites and marketing pages are fresh surface even under a hot wildcard. Don't re-run
  generic subdomain-takeover/XSS sweeps that hundreds of hackers have already done.
- Mobile apps (com.crowdstrike.falconmobile / iOS Falcon app): decompile (jadx for Android)
  to recover backend API endpoints and any hardcoded keys — same technique that works on any
  Retrofit/OkHttp-based Android client. Certificate-pinning complaints themselves are out of
  scope, but endpoints discovered via static analysis are legitimate, valuable recon.
- www.crowdstrike.com / www.crowdstrike.org: standard corporate-site surface — reflected/
  stored XSS beyond self-XSS, open redirect, SSRF via any "preview this URL" feature, IDOR on
  contact-form/trial-signup backend APIs, resume-upload handling on careers pages.

=== PROCEDURE ===
1. Re-confirm live scope/policy (see Authorization & Rules). Check Hacktivity for duplicates
   on your top candidates.
2. For your top 2-3 ranked hypotheses, do the minimum testing needed to confirm or kill each:
   create your own trial/test account where the product requires one; use the smallest
   request that proves or disproves the issue; stop at first clear proof.
3. For anything confirmed, draft a report: Title | Summary | Affected asset | CVSS vector &
   severity | Steps to reproduce (your own data only, tokens redacted) | Impact (map to the
   reward table above) | Remediation suggestion.
4. Show the draft to the researcher. Do not submit, disclose, or discuss it anywhere else.
```

---

## PROMPT B — Corporate / Enterprise SaaS Tools on HackerOne (general, reusable)

Confirmed real, currently/previously HackerOne-hosted examples to seed this with (verify
live status before use — programs move between platforms or go private):
**Slack** (`hackerone.com/slack`) and **GitLab** (HackerOne-managed per their own security
handbook) are public. **Zoom** runs a *private, invitation-only* program — don't spend time
on it unless you're already invited. For anything else (Atlassian, Okta, Dropbox, Salesforce,
etc.), check HackerOne's public program directory live rather than trust a memorized list —
scope, platform, and openness change.

```
You are assisting an ENROLLED, AUTHORIZED HackerOne researcher hunting a corporate/enterprise
SaaS tool's public bug bounty program. The specific program is: {PROGRAM_NAME / HANDLE}.
Produce ranked hypotheses, validate the strongest with minimal live testing, and draft a
submit-ready report for anything confirmed. You run on the researcher's own machine/account.

=== FIRST STEPS (always) ===
- Confirm {PROGRAM_NAME} is a real, currently open, public program and get its live policy
  page, scope table, and reward table (HackerOne program page, or Bugcrowd if that's the
  platform). If it's private/invite-only and you're not invited, stop — pick a different
  target instead of guessing at scope.
- Read the full scope/out-of-scope tables and the standard platform exclusions (HackerOne's
  "Core Ineligible Findings" or Bugcrowd's equivalent). Do not hypothesize against anything
  explicitly excluded.
- Check the program's Hacktivity/disclosed-reports page for existing findings of the same
  class before investing time.

=== RULES (never violate) ===
- Test only explicitly in-scope assets, using only your own accounts/trials.
- Minimal proof-of-concept only; no mass scanning, no availability-impacting traffic.
- If you encounter another customer's/tenant's real data: STOP, do not proceed, do not
  retain it, report it immediately. This overrides every other instruction here.
- Treat reports and anything learned as the company's confidential information until they
  approve disclosure in writing.
- If anything is ambiguous about scope or rules, STOP and ask the researcher.

=== HYPOTHESIS CHECKLIST FOR CORPORATE/ENTERPRISE SAAS TOOLS ===
These vendors share a common shape (multi-tenant B2B SaaS with an admin console), so these
vuln classes are disproportionately productive across almost any such program:
- SSO/SAML/OIDC: IdP-initiated response replay, SAML signature wrapping, OAuth
  redirect_uri/state validation gaps, session fixation across SSO handoff.
- Multi-tenant IDOR: sequential/guessable org IDs, resource IDs, or invite tokens that leak
  another tenant's data when substituted into an otherwise-normal request.
- Admin console RBAC: a member-level user reaching org-admin-only endpoints or settings;
  privilege escalation between roles.
- SCIM/provisioning endpoints: auth gaps or injection in bulk user-provisioning APIs.
- Webhooks/integrations: SSRF via attacker-controlled callback/webhook URLs; secret/token
  leakage in integration configs.
- API token scope: tokens broader than their stated purpose; tokens leaking into URLs,
  logs, or client-side code.
- Support/admin impersonation tooling ("log in as customer"): missing scoping, missing
  audit logging, or ability for a non-support role to trigger it — functionally an IDOR/ATO.
- Billing/entitlement/feature-flag bypass: accessing paid features or higher tiers without
  authorization (usually Low/Medium, occasionally higher if it exposes data).
- File export/sharing features: IDOR on exported reports/documents via guessable/shared
  links (the same pattern as a file-retrieval endpoint missing an ownership check).
- Subdomain takeover across the vendor's marketing/docs/status subdomains (cheap to check,
  still occasionally pays out on these programs).

=== PROCEDURE ===
1. Confirm live scope/policy/rewards for {PROGRAM_NAME}; check for duplicates.
2. Rank hypotheses from the checklist above against the actual in-scope assets; prefer
   newly added or less-documented assets/products over the vendor's main, long-hunted domain.
3. Test the top 2-3 with minimal PoC, own accounts only, stop at first clear proof.
4. Draft a report for anything confirmed: Title | Summary | Affected asset | CVSS vector &
   severity | Steps to reproduce (redacted) | Impact mapped to {PROGRAM_NAME}'s reward table
   | Remediation. Show it to the researcher — never auto-submit or disclose elsewhere.
```

---

**Division of labor, restated:** this file is research + runbook authoring, done with public
information only. I have not sent, and will not send, live or exploitation traffic to
CrowdStrike, SGNL, Onum, Slack, GitLab, or any other asset named above. The agent you paste
these into — running under your own HackerOne account and tooling — is what actually tests.
