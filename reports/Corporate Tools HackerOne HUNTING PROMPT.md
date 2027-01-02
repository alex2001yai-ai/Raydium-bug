# Corporate Tools — Hunting Prompt (HackerOne)

Separate from CrowdStrike (own file: `CrowdStrike HackerOne HUNTING PROMPT.md`) and from
Bykea. Paste the fenced prompt block below into an assistant/agent running in **your own
authorized testing environment** (your enrolled HackerOne account, your own proxy/tooling).
This document is prep — public research plus a runbook — not a live test. No request was
sent to any in-scope asset to produce it.

**Program:** `hackerone.com/corporatetools`, run by Corporate Tools LLC — parent company of
Epik (domain registrar), Northwest Registered Agent, RegisteredAgentsInc, OnlineAccount, and
AgentProcessing.

**My recommendation, with the deciding factor:** start with the **payment-tokenization
cluster and the MCP endpoint**. Deciding factor: a scope expansion on Nov 2, 2026 left
several dozen Critical-tier hosts at **zero resolved reports**, including a
program-sanctioned payment-tokenizer pentest instance and an in-scope MCP (Model Context
Protocol) endpoint — a bug class almost nobody has deep methodology for yet. Far more
under-hunted Critical surface here than on CrowdStrike's program.

---

## Ground truth (fetched live, December 2026)

**Program:** public, Gold Standard Safe Harbor + AI Research Safe Harbor, Signal requirement
0.0+ (trial reports below that), response efficiency >99%. Avg first response 16h, avg
triage 20h, avg time to bounty 1d4h. **$343,419 paid all-time, $147,121 in the last 90 days,
1,535 reports received in 90 days but only 347 resolved all-time** — this program is
currently getting swarmed; most incoming reports are duplicates or informative. A sharp,
well-evidenced report matters more here than speed.

**Rewards (CVSS-based):**
| Severity | Range | 90-day avg | Share of resolved reports |
|---|---|---|---|
| Low | $100–$250 | $223 | 27.7% |
| Medium | $300–$500 | $404 | 39.1% |
| High | $750–$1,000 | $870 | 23.6% |
| Critical | $2,000–$3,000 (up to **$5,000** on specific hosts/conditions, see below) | $4,007 | 9.6% |

**Critical cap raised to $5,000** when the finding is on `api.corporatetools.com`,
`www.onlineaccount.net`, `accounts.northwestregisteredagent.com`, `tokenizer.onlineaccount.net`,
or `securepay.onlineaccount-payments.com`; OR it's a validated API vulnerability on a
Critical-tier asset; OR it exposes/gives unauthorized access to PII. **Exception:** `epik.com`
assets are capped at $1,500 max regardless of severity (explicit policy carve-out).

**Scope structure:** every asset has a tier (Critical/High/Medium/Low) that caps its own
reward — severity ceiling varies per asset. 115 assets total; live list and a ready-made
Burp config are at `hackerone.com/corporatetools/policy_scopes` → "Download CSV" / "Download
Burp Suite Project Configuration File". Re-pull before testing — most of this table is dated
Nov 2, 2026, one entry Dec 10, 2026, so it moves.

**Curated scope highlights (Critical tier, zero or near-zero resolved reports unless noted):**

| Asset | Notes |
|---|---|
| `tokenizer.onlineaccount.net` | Production payment-card tokenization API. Test-card numbers only. One of the $5,000-cap hosts. |
| `securepay.onlineaccount-payments.com` + `embed.securepay.onlineaccount-payments.com` | Production payment iframe/checkout. Same test-card-only rule. |
| `tokenizertest.corporatetools.com` | **Explicitly sanctioned pentest instance** of the tokenizer — separate from production, in scope for penetration testing. Lowest-risk place to start on this class. |
| `mcp.northwestregisteredagent.com` | In-scope MCP (Model Context Protocol) endpoint. Program explicitly scopes cross-customer data/action leaks and auth bypass on AI/MCP assets as valid (jailbreaks/prompt leakage are not). |
| `iam.corporatetools.com`, `id.corporatetools.com`, `id.epik.com`, `id.northwestregisteredagent.com`, `id.registeredagentsinc.com`, `2fa-enroll.corporatetools.com`, `accounts.*` (per-brand) | Identity/auth/2FA infrastructure. |
| `esign.corporatetools.com` | E-signature service — this business files real state paperwork, so IDOR on signed documents has real-world legal weight. |
| `legal-portal.corporatetools.com`, `legal-api.corporatetools.com`, `v2-legal.corporatetools.com` | Legal-document handling (formation docs, operating agreements). |
| `digitalwallets.corporatetools.com`, `quickpay.corporatetools.com`, `quickpay.registeredagentsinc.com` | More payment-adjacent surface. |
| **Website Hosting platform** (customer containers, shared DB, host servers) | "Other" asset type, 3 resolved reports already. Program rules explicitly warn against pivoting from your own hosting container to other tenants' — meaning cross-tenant container/DB isolation is exactly the bug class they're worried about. |
| `workflows*.corporatetools.com`, `stageline*.corporatetools.com`, `v2*.corporatetools.com` | Formation-wizard / workflow product, almost entirely zero-report. |

**Heavily-hunted, deprioritize:** the three wildcards `*.onlineaccount.net` (53 resolved),
`*.epik.com` (59 resolved), `*.corporatetools.com` (45 resolved) — these are Low-tier catch-alls
for undocumented/ephemeral subdomains and have absorbed most of the easy finds already.
`northwestregisteredagent.com` itself (27 resolved) is also well-picked-over.

**Tech stack (from the program's own asset tags):** Ruby on Rails + PostgreSQL on AWS
(RDS, DynamoDB, WAF), AngularJS (legacy, not modern Angular) on some frontends, Elasticsearch,
Docker-based hosting. Points toward Rails-specific classes (mass assignment / strong-params
gaps, unsafe deserialization), legacy-AngularJS client-side template injection, and
Elasticsearch query injection where user input reaches a search backend.

**Known-issues / intended-behavior — do NOT hypothesize these as bugs:**
- `*.onlineaccount.net`: a low-privilege user viewing **their own** account's company details — intended.
- `*.epik.com`: a renter viewing the lease contract or DNS/forwarding settings for **a domain they rent** — intended.
- `*.epik.com`: info shown when a domain is removed from NameLiquidate — intended.
- **The actual bug**, if there is one, is the *same features but across the ownership boundary* — e.g., viewing another account's company details, another renter's lease/DNS settings. Aim hypotheses at the authorization check on the identifier, not the feature itself.
- CSRF on `*.epik.com` — current moratorium, closed as Informative regardless of validity (they're mid-fix).
- XSS on "Dashboard" inputs specifically — same, excluded until a generic fix ships.
- "Blind UUID" IDOR with no realistic way to learn the target ID — downgraded/rejected; your IDOR hypothesis needs a plausible path to *discovering* the victim identifier, not just guessing a UUID.

**Hard procedural rules unique to this program (not optional):**
- **Every request must carry `X-HackerOne-Handle: <your-handle>`.** Required for correlating
  activity, especially on short-lived ephemeral subdomains.
- Test accounts: first name "HackerOne", last name your H1 handle; **max 3 accounts**.
- **Never complete a real filing or a real charge.** This business files real paperwork with
  state governments and processes real payments — stop before the final submit/pay step, use
  card-network test numbers only. An accidental real filing/charge must be reported
  immediately, never disputed/charged back yourself.
- No malware, web shells, or persistent code — even for a PoC. Prove file-upload/RCE with a
  harmless file or a command that just prints a unique string, and remove it after.
- Do not contact live chat, support, or consultation-request forms — these reach real staff.
  If unavoidable to prove an issue, one message only: "HackerOne test by <handle>, please
  close," then stop.
- **Ephemeral/dev subdomains** (anything under `*.corporatetools.com` not explicitly named in
  scope) require a full **Evidence Bundle** submitted **within 1 week of PoC execution**:
  timestamp, proof of the handle header, full raw HTTP trail, the affected subdomain, vuln
  type, proof of impact, numbered repro steps, screenshots/video. Missing items → closed as
  Informative, unverifiable.
- AI-assisted research is explicitly allowed, but **you must personally verify every finding
  with a working reproduction** — unverified AI-generated reports are closed as Informative,
  and repeated unverified submissions can get a researcher removed from the program. This
  applies directly to the agent running this prompt: it must reproduce, not just theorize.
- Duplicates: the same root cause across multiple hosts within one brand = one payable
  finding (first report wins). **Exception:** the same root cause on an Epik asset vs. a
  non-Epik asset counts as two separate findings.

---

## PROMPT — Corporate Tools (self-contained)

```
You are assisting an ENROLLED, AUTHORIZED HackerOne researcher hunting the Corporate Tools
program (hackerone.com/corporatetools) under its Safe Harbor. Produce ranked hypotheses,
validate the strongest with minimal live testing, and draft a submit-ready report for
anything you personally reproduce. You run on the researcher's own machine/account.

=== AUTHORIZATION & RULES (never violate) ===
- Re-fetch hackerone.com/corporatetools and hackerone.com/corporatetools/policy_scopes (or
  its CSV export) right now; this scope table changes frequently. Use live data over anything
  below if they differ.
- Test ONLY listed in-scope assets, at the tier shown (tier caps the reward; wildcards are
  Low-capped).
- EVERY request must carry header `X-HackerOne-Handle: <researcher-handle>`.
- Create at most 3 test accounts, named First="HackerOne" Last="<handle>".
- On any payment-related host (tokenizer.onlineaccount.net, securepay.onlineaccount-
  payments.com, embed.securepay..., tokenizertest.corporatetools.com): use ONLY card-network
  test numbers, never a real card. Redact any card data that appears in a response before
  including it in a report.
- NEVER complete a real filing or a real charge. This company files real state paperwork and
  processes real payments. Stop before the final submit/pay step on any workflow. If a real
  filing or charge happens by accident, report it immediately in your report; do not dispute
  or chargeback it yourself.
- NO malware, web shells, or persistent code, even to prove RCE/upload issues — use a
  harmless file or a command that only prints a unique string, and delete it after.
- Do not contact live chat, support email, or consultation/call-back forms. If a test truly
  requires it, send exactly one message: "HackerOne test by <handle>, please close." Then stop.
- Stop immediately on any personal information (PII) belonging to anyone but your own test
  accounts: do not collect, download, or retain more than the single minimum record needed
  (redacted) to prove the issue. Report it and delete it once the report is closed.
- Known intended behavior (NOT bugs): a user viewing their OWN account/company details
  (onlineaccount.net), a renter viewing THEIR OWN domain's lease/DNS settings (epik.com), or
  info shown when a domain leaves NameLiquidate. Only the cross-account/cross-renter version
  of these is a candidate bug.
- Do not report: CSRF on *.epik.com (active moratorium), XSS specifically on Dashboard
  inputs (known, excluded pending a generic fix), or "blind UUID" IDOR with no realistic way
  to discover the target ID.
- For ephemeral/dev subdomains (anything under *.corporatetools.com not explicitly named in
  scope): you MUST submit within 1 week of running the PoC, with a complete Evidence Bundle
  (see Output below) or it will be closed as unverifiable.
- You must personally verify and reproduce any finding before drafting a report. Do not
  submit anything based on inference alone.
- If anything is ambiguous about scope or these rules, STOP and ask the researcher. Show any
  draft report for review before it is submitted — never auto-submit.

=== PRIORITIZATION ===
Work the zero/near-zero-resolved-report Critical-tier hosts added Nov 2, 2026 before the
heavily-hunted wildcards (*.onlineaccount.net: 53 resolved, *.epik.com: 59, *.corporatetools.com:
45) or northwestregisteredagent.com (27 resolved). Priority order:
1. Payment/PCI cluster: tokenizertest.corporatetools.com (sanctioned pentest instance, start
   here — lowest risk) → tokenizer.onlineaccount.net → securepay.onlineaccount-payments.com /
   embed.securepay.onlineaccount-payments.com. All Critical-tier, $5,000-cap-eligible.
2. mcp.northwestregisteredagent.com — in-scope MCP endpoint. Few hunters have deep MCP
   methodology yet; look for cross-customer data/action access through the assistant's tools,
   and auth bypass on the MCP endpoint itself (jailbreaks/prompt leakage are explicitly OUT
   of scope here — don't waste time on those).
3. Identity/auth cluster: iam.corporatetools.com, id.*.{corporatetools.com,epik.com,
   northwestregisteredagent.com,registeredagentsinc.com}, 2fa-enroll.corporatetools.com,
   accounts.* per brand.
4. esign.corporatetools.com and legal-portal/legal-api/v2-legal.corporatetools.com — document
   IDOR here has outsized real-world impact (real legal/formation documents).
5. "Website Hosting platform" (customer containers/shared DB) — if you provision a hosting
   container yourself, look for cross-tenant escape, but do not actually pivot into another
   customer's container/data once you've proven the path exists.
6. workflows*/stageline*/v2*.corporatetools.com — newer product surface, low competition.

=== HYPOTHESIS SEEDS ===
- Tech stack is Ruby on Rails + PostgreSQL on AWS, legacy AngularJS on some frontends,
  Elasticsearch, Docker hosting. Consider Rails mass-assignment/strong-parameter gaps, unsafe
  deserialization, AngularJS (1.x) client-side template injection / sandbox-escape-era XSS,
  and Elasticsearch query injection wherever user input reaches a search feature.
- IDOR across the "own account only" boundary on company details, domain lease/DNS settings,
  e-signed documents, legal filings, and payment methods/tokenized cards — the program's own
  "known issues" list confirms these features exist and are meant to be account-scoped; a
  missing ownership check is the gap to look for.
- SSRF or injection in any workflow/stageline/builder feature that accepts a URL or
  configuration input (formation wizards often integrate with external data sources).
- Cross-tenant data exposure in the shared hosting platform (containers/shared database).
- MCP endpoint: tool-call authorization — does the MCP server verify the calling customer
  owns the resource a tool call references, or does it trust client-supplied identifiers?

=== PROCEDURE ===
1. Confirm live scope/policy; check hackerone.com/corporatetools/hacktivity for duplicates on
   your top candidates.
2. Test your top 2-3 ranked hypotheses with minimal PoC, your own accounts only (max 3), stop
   at first clear proof. Respect the payment/filing/PII hard stops above at all times.
3. For anything you personally reproduced, draft a report with:
   - Title | Summary | Affected asset (exact hostname) | CVSS vector & severity | Steps to
     reproduce (your own data only, tokens/card data redacted) | Impact mapped to the reward
     table | Remediation suggestion.
   - If the asset is an ephemeral/dev subdomain, also include the full Evidence Bundle:
     timestamp of PoC, proof of the X-HackerOne-Handle header, complete raw HTTP trail,
     affected subdomain, vulnerability type, proof of impact, numbered repro steps, and
     screenshots/video — and submit within 1 week of the PoC.
4. Show the draft to the researcher. Do not submit, disclose, or discuss it anywhere else.
```

---

**Division of labor:** this file is research + runbook authoring, done with public
information only. I have not sent, and will not send, live or exploitation traffic to
Corporate Tools, Epik, Northwest Registered Agent, RegisteredAgentsInc, or OnlineAccount. The
agent you paste this prompt into — running under your own HackerOne account and tooling — is
what actually tests.
