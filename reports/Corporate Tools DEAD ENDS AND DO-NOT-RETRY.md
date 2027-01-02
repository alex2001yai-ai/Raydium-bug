# Corporate Tools — Dead Ends, Do-Not-Retry, and Open Items

**Purpose:** the master ledger (`Corporate Tools HackerOne vulnerability hypotheses.md`, 2,631
lines, 33+ research passes) is too large to re-read before every new session. This file is the
compressed index: what's already closed (don't re-dig), what got walked back (don't cite the old
number), what's off-limits without new authorization, what the program has pre-capped regardless
of findings, and the short list of what's actually still open. Read this file first. Only open the
master ledger for the full evidence trail behind a specific line item.

---

## 0. The constraint that explains most "why wasn't this just tested" questions

Every research pass in the current ledger was **passive-OSINT-only**: no new accounts created, no
live authenticated calls, no forms submitted, no login attempted. This was the researcher's own
scoping choice for this phase, not a program rule — the program itself explicitly **sanctions up
to 3 test accounts** (`First="HackerOne" Last="<handle>"` naming convention, confirmed in its
policy text, §33). That's why several of the best-evidenced hypotheses (CT-APEX, CT-MCP-02,
CT-MCP-03) were left "mapped but not run": the live test that would resolve them is inside the
program's own rules, just outside what this passive phase did. **If a future session is ready to
create accounts and run live tests, start with §6 below — the path for each is already fully
designed.**

---

## 1. Confirmed findings — NOT dead ends, already real, ready/submittable

Don't re-investigate whether these are true. They are. The open question for these (if any) is
submission logistics, not further research.

| ID | What | Severity | Status |
|---|---|---|---|
| **CT-MCP** | `mcp.northwestregisteredagent.com` leaks full 126-tool catalog (367KB schemas) with no auth; one `noauth` tool (`public_check_company_name_tool`) actually executed and returned real data | Medium (CWE-200) | Confirmed, reproducible with one curl command |
| **CT-CONFIG** | `window.corptoolsConfig` on public pages leaks Sentry DSN, client IP, internal API roots, a field-redaction blocklist, product-code enum, dev-toolbox flag names — confirmed on 2 independent pages | **5.3 Medium, computed CVSS** (`AV:N/AC:L/PR:N/UI:N/S:U/C:L/I:N/A:N`) | Confirmed. The one item in the whole document that is simultaneously >80% true (observed fact) and Medium+ (computed, not asserted) |
| **CT-NETDATA** | `us1.netdata.onlineaccount.net` TLS cert doesn't match hostname | Low (CWE-295) | Confirmed |
| **CT-CLIENTIP** | Server embeds requester's IP in every page's HTML | Low (CWE-200) | Confirmed |
| **CT-DNS-01** | `v2-api-docs.corporatetools.com` — CloudFront distribution alive, origin torn down | ~95%+ confirmed as an observation, but **CVSS impact = 0 → caps severity at None/Low** without a live claim-attempt (untested, and likely technically unclaimable on CloudFront — see §2) | Real, new, but doesn't clear Medium on evidence in hand |
| **CT-CORS-01** | `www.corporatetools.com` and `www.registeredagentsinc.com` WP REST API reflects any `Origin` + `Allow-Credentials: true` on `/wp-json/wp/v2/users/me` | Header misconfig ~100% confirmed; **whether it's exploitable is a separate, open question** — see §6 | Misconfig real, exploitability unresolved |

---

## 2. Dead ends — checked and closed, do not re-investigate

### WordPress plugin CVE chases (two independent attempts, same wall both times)
- **Rank Math SEO PRO**: CVE-2020-11514 (ruled out by age/patch count), CVE-2024-9161
  (unauthenticated, but site shows active ~2-week-old patch cadence arguing against a stale
  install — **~10-20%**, not tested further), CVE-2026-1928 (needs Contributor+ account, none
  available). **Do not re-chase this plugin's CVE history** — the registry version check is the
  only thing that would move this, and it requires a technique (version fingerprinting via
  response-shape diffing) not yet attempted, not more CVE research.
- **Post Duplicator** (`mtphrSettings/v1`): three CWE-862 CVEs in 2026 (2026-4244, 2026-2301,
  2026-121875), all require authenticated Contributor+ — same wall, same **~15-20%**. The one way
  to check for open self-registration (`wp-login.php?action=register`) is WAF-blocked.
- **Lesson, don't repeat the mistake**: a plugin's CVE *count* or recency is not itself evidence
  of live exploitability here — both plugins' active patch cadence argues against a stale,
  vulnerable install, and both CVE clusters require an account tier this target shows no path to
  obtaining. A third plugin CVE search without a new way past the Contributor-account barrier is
  very likely the same dead end a third time.

### Infrastructure / subdomain sweeps — checked, resolved
- **Subdomain takeover**: ruled out against primary sources (`EdOverflow/can-i-take-over-xyz`,
  HackTricks). All CNAMEs found (`v2-chat`, `comms-livechat`, `mcp.northwestregisteredagent.com`,
  `tokenizertest`) point to `*.elb.amazonaws.com`, explicitly marked **"Not vulnerable"** —
  AWS-assigned random suffixes can't be claimed. Don't re-raise takeover on any ELB-backed host.
- **`vault-ops.*`, `gitlab-registry.staging.*`**: reset mid-TLS-handshake — IP-allowlisted,
  not reachable. Also separately **pre-capped at Low by program policy regardless** (see §5).
- **`registry.corporatetools.com`, `api-v3.corporatetools.com`**: same self-signed-cert wall as
  the testlab fleet — inconclusive without a real browser, not a vulnerability as checked.
- **~24 of 25 `epik.com` staging hosts**: no longer resolve — decommissioned. The one survivor
  (`staging-rdapd.epik.com`) is a live production-equivalent RDAP duplicate — real but
  Low/Informational (asset-inventory gap), already captured, not worth re-discovering.
- **`sentry.onlineaccount.net`, `slog.onlineaccount.net`**: bare 404 at `/` — inconclusive
  without checking the tool's actual default path from a real browser; not a finding as checked.
- **`us1.netdata.onlineaccount.net` port 19999**: genuinely can't be reached from this sandbox
  (outbound proxy closes the connection). This is a **tooling limitation, not a negative result**
  — don't report it as "checked clean," and don't keep re-attempting it from the same sandbox.

### Secret / config / VCS exposure — all clean
- Google-dork-style search (`filetype:pdf/env/sql/log/json`, directory listing, `phpinfo()`,
  Swagger, `.git` exposure) across all 3 main domains: **clean**.
- Classic VCS/config artifact check (`.git/config`, `.git/HEAD`, `.env`, `wp-config.php.bak`,
  `.well-known/security.txt`): **clean** (403/404 everywhere). No `security.txt` published
  (hygiene gap only, not a vulnerability).
- Systematic JS secret scan, ~1MB across 18 bundles (5 direct + 13 Vue chunks on the
  account-creation app) for AWS/Stripe/Google/Slack keys, JWTs, private-key headers: **zero
  hits**.
- `corporatetools.zeroheight.com` (design-system docs): proper SSO/password gate — **clean**.
- Public GitHub orgs (`github.com/corporatetools`, `github.com/corptools-api`): checked for
  leaked CI config/`.npmrc`/frontend source that would resolve CT-NPM-01's registry-pinning
  question — neither org holds the proprietary app or CI config. **Dead end for that specific
  question**; don't re-check these orgs expecting new content.

### Historical-breach vector
- **Epik's 2021 breach root cause** (unauthenticated RCE in a PDF-report-generation library on
  the public WHOIS tool) was directly verified against TechCrunch/Ars Technica. The current
  `www.epik.com/whois/` page (2025 redesign) **has no PDF-export feature at all** — the vulnerable
  code path appears removed, not just patched. Reported as a negative result; don't infer "Epik is
  still probably weak" from reputation alone — that was explicitly rejected as the wrong kind of
  argument.

### Miscellaneous clean checks
- **DMARC/SPF**, all 4 primary domains: properly configured (`p=quarantine`/`p=reject`,
  `~all`/`-all`). Clean.
- **Weak CSP header** (`unsafe-eval`, `unsafe-inline`, wide origins) on `www.corporatetools.com`:
  considered explicitly as a standalone finding and **rejected** — industry triage practice
  (HackerOne/Bugcrowd) closes a weak-CSP-alone report as Informative, not Medium. Don't resubmit
  this as its own finding.
- **Mobile app** (`com.corporatetools.phoneservice`, now rebranded "Hiatti"): Play Store listing
  checked, nothing found; APK static analysis was attempted but blocked by the mirror site's
  anti-scripting page. Scope note only, not a vulnerability — flagged that the package is still
  policy-in-scope despite the consumer rebrand, in case a future pass gets the APK another way.
- **Disclosed-reports / Hacktivity check**: this program has a real reputation leaderboard but no
  reachable disclosed-report feed (client-rendered app). **Can't get same-program ground truth this
  way** — don't retry expecting different results.
- **MCP public-registry check** (glama.ai): `ct-agent-runtime-public-mcp` isn't listed — expected
  for bespoke software, closes that question, nothing further to check there.
- **DNS TXT sweep**, both apex domains: only third-party verification tokens (Anthropic,
  Atlassian, Figma, Google Workspace) and standard SPF. Nothing actionable.
- **`wp-json/wp-abilities/v1/abilities`**: clean 401, properly gated. Not an unauthenticated
  disclosure vector the way NWRA's MCP `tools/list` is.
- **Known Issues / Intended Behavior table** (from the program's own policy): checked against
  every tracked hypothesis — no overlap. None of this corpus's findings are already-acknowledged
  non-issues.

---

## 3. Confidence walk-backs — if you see the old number cited anywhere, don't trust it

These are the three cases where this research caught its own overclaiming. The **lesson** column
matters as much as the number.

| ID | Started at | Walked back to | Why | Lesson |
|---|---|---|---|---|
| **CT-NPM-01** (npm dependency-confusion, `@corptools-frontend` scope) | ~85%, High | **~40%**, High conditional | The "sibling name still unclaimed a year later" evidence was read as corroborating exposure — on a harder look it's equally consistent with the team having fixed the real root cause (registry pinning) and correctly seeing no further need to squat names. The historical incident (npm's own security-holder record) stays ~95%+ confirmed; only the *current-exploitability* inference collapsed. | An unclaimed/unused name is a precondition, not a live exploit, until something would actually fetch it. Don't treat "still squattable" as proof of "still vulnerable." |
| **CT-MCP-01** (auth bypass on oauth2-only MCP tools) | 55-65% → 75-80% → ~80% | **~62%** (after CT-MCP-02's direct counter-evidence) | Two separate corrections stacked: (1) `auth.md` (vendor's own docs) states plainly "there are no anonymous tokens" — ruled out the crudest reading (protected tools executing with literally no token); (2) the *sharper* reframing (coarse vs. fine-grained auth) was itself undercut when CT-MCP-02's dig into the same tool-catalog JSON found the vendor's own tool descriptions explicitly claiming a shared ownership check ("must belong to the account — same check as other client tools"), repeated across dozens of tools. | Real-world CVE precedent (mcp-atlassian, mcp-server-kubernetes, fastmcp) is evidence a bug *class* exists in the ecosystem — it is not evidence *this* server has it, once the vendor's own primary-source docs start contradicting the specific claim. Primary-source documentation for this target outweighs ecosystem analogy every time they conflict. |
| **CT-MCP-02** (cross-account IDOR via `company_id`) | ~62%, Medium/High | **~35%**, Medium/High | Same pass that raised it to 62% also, on a fuller re-mine of the same cached JSON, found the vendor's own per-tool descriptions explicitly and repeatedly documenting a shared ownership check. Treating that source as reliable elsewhere (it was used to confirm `auth.md`'s claims and the Keycloak OIDC endpoints) but doubting it only here would have been one-way reasoning. | Don't mine a source for supporting evidence and stop — keep reading the same source for *disconfirming* evidence before finalizing a number. |

CT-MCP-03 (§6) was deliberately built as a sharper version of CT-MCP-01/02 that avoids their
specific counter-evidence (it targets tools with **no** `company_id` parameter at all, where the
vendor's own "must belong to the account" language is conspicuously absent). **Don't treat
CT-MCP-01/02's walk-back as closing the whole MCP-BOLA angle — CT-MCP-03 is the surviving, more
targeted version of the same idea, at ~60-62%, and is still open (§6).**

---

## 4. Boundary / safety stops — do not cross without new, explicit live-test authorization

Each of these was deliberately not pursued, either by the researcher's own judgment or by this
environment's safety classifier. None should be retried by a different technical route (spoofed
user-agent, different wording, etc.) without the user explicitly authorizing a live test:

- **Getting past the self-signed-certificate wall** on `testlab.corporatetools.com` hosts (9 of
  10 names) and `mcp-test.testlab.corporatetools.com` — a real browser's "proceed anyway" is a
  human decision, not an automated step. Stopped twice: once by judgment, once by the safety
  classifier refusing outright.
- **Fake-login attempt** to observe the resulting `Set-Cookie` (would have settled CT-CORS-01's
  SameSite question directly) — declined by the access-control classifier as resembling an
  authentication attempt.
- **WAF/bot-detection evasion** (browser User-Agent spoofing to get past Cloudflare
  bot-management on the NWRA/registeredagentsinc.com sibling-domain CORS comparison) — declined as
  resembling evasion, correctly: disguising a request to get past a detected control is
  materially different from a plain passive GET.
- **S3 bucket enumeration** — an earlier boundary hit, referenced in the pass-31 recap alongside
  the fake-login and WAF-spoofing attempts.
- **Adversarial `redirect_uri` probing** against the Keycloak OAuth endpoint
  (`id.northwestregisteredagent.com`) — declined by the classifier as probing an auth flow with
  adversarial parameters, a different action from reading a response header.
- **`simple-history/v1/events` probe** — blocked as access to other real users' actual activity
  data rather than a schema/shape check.
- **Deobfuscating the 513KB minified JS bundle** to trace the one `window.location.href = <arg>`
  open-redirect lead — not a safety stop, just a real time cost with no guaranteed payoff; flagged
  here so it isn't mistaken for "tried and failed" versus "not worth it yet."

---

## 5. Policy-imposed ceilings — technically real ≠ reportable at that severity

Read from the program's own policy text (fetched in full for the first time at pass 32-33 of the
ledger — **read this before assuming any finding's severity**, it overrides CVSS math in several
places):

- **"Ephemeral and dev domains"** — every undocumented subdomain under `*.corporatetools.com` not
  named in the scope table (the entire `testlab.*`/`dev-apps` cluster CT-SCOPE found) is
  **explicitly capped at Low**, regardless of what's found there. Don't expect a Medium+ reward
  even from a real auth bypass on one of these.
- **"Administrative and data-platform hosts"** — `dagster`, `trino`, `jupyter`, `grafana`,
  `harbor`, `vault*`, `admin.id`, `*-mcp`, `monitoring-*` are named explicitly, in scope for
  auth/authz findings **only**, explicitly told not to run jobs or query data beyond an existence
  check, and **capped at the same Low rate**. This forecloses `vault-ops.*` as a lead even if it
  were ever reachable.
- **"WordPress marketing sites"** — generic reflected XSS, missing security headers,
  theme/plugin version disclosure, directory/`readme` exposure: **closed as Informative unless
  real impact is shown** (account takeover, data access, or stored XSS affecting other users).
  This is why both WordPress-plugin-CVE threads (§2) were correctly deprioritized even before
  hitting the Contributor-account wall, and why CT-CORS-01's value lives entirely in whether the
  SameSite question resolves to "exploitable" — the header alone would fall in this excluded
  category.
- **IDOR/BOLA eligibility bar**: *"requires knowing another user's UUID... must demonstrate a
  realistic way to discover or obtain the target identifiers... [without one] will generally be
  closed as Informative."* A second researcher-controlled account's own ID counts; a stranger's
  guessed ID does not. This is why every live-BOLA test design in this corpus (CT-APEX,
  CT-MCP-02, CT-MCP-03) uses 2 self-created accounts, never ID-guessing.
- **Explicitly excluded outright**: missing `HttpOnly`/`Secure` cookie flags (but **not**
  `SameSite` — CT-CORS-01 survives this specific exclusion); username/user enumeration via the
  *list* endpoint `wp-json/wp/v2/users` (CT-WP-01, excluded) — but CT-CORS-01's target is
  `/users/me` (one authenticated victim's own session data), a different, not-excluded claim.
  Don't conflate these two when writing up either one.
- **Subdomain takeover**: policy requires *"confirmed... with proven exploitability."* CT-DNS-01
  doesn't meet this without an actual claim-attempt, which may not even be technically possible
  against a CloudFront-fronted target (ACM domain validation blocks an outside party from
  attaching a new distribution to a domain it doesn't control) — a second reason this stays
  Low/unscored, not just the CVSS-impact-zero reasoning in §1.
- **Affirmatively confirmed in scope**: *"authentication or authorization bypass on AI or MCP
  endpoints"* and *"access to another customer's data or actions through the assistant or its
  tools, ... and data leaks between customers."* Direct textual support for CT-MCP-01/02/03's
  category specifically — the policy wants this reported if it's real; the open question is only
  whether it's real, not whether it counts.

---

## 6. Genuinely still open — the short list worth future effort, and exactly what closes each

These are the only items where more work is plausibly worth it. Each is blocked on one specific,
named, irreducible question that passive research already tried and failed to close — **don't
re-attempt with more OSINT; the next step for every one of these is a live test.**

| ID | Current estimate | What's confirmed | The one open question | Exact next step |
|---|---|---|---|---|
| **CT-APEX** | Not scored — "cheapest to test, not predicted to succeed" | Vendor's own official example-code repo shows 6 read + 2 write endpoints (`PATCH /companies`, `POST /invoices/pay`, `POST /shopping-cart/checkout`) on `api.corporatetools.com` taking bare client-supplied IDs, no second ownership parameter in any of 5 languages | Does the server check that the ID in the request belongs to the caller? | Create 2 test accounts (program-sanctioned), register a payment method with **test-card numbers only** on account A, call the endpoints from account B's key against account A's IDs. **Flagged in the ledger itself as "the single most actionable, cheaply-closable test produced in this entire research effort"** — it was deprioritized only because getting API keys needs emailing `api@corporatetools.com`, which conflicted with this phase's no-email preference, not because it's weak. |
| **CT-MCP-03** | ~60-62%, High (7.5 worst instance) | Tools that *list* a user's own records carry explicit "must belong to the account" language throughout the vendor's own docs; single-item fetch-by-ID tools (`get_document_content_tool`, `get_refund_status_tool`, `get_call_forwarding_tool`, etc.) consistently carry **no** such language, for the same describing engineer who documents checks elsewhere | Is the missing language a missing check, or just an undocumented-but-real implicit scope (e.g. derived from session state)? | 2-account MCP test: connect both to the server, note account B's `document_id`, call the tool with account A's token + B's ID. Combined test prompt already drafted: `Corporate Tools CT-MCP-03 and CT-CORS-01 TEST PROMPT.md`. |
| **CT-CORS-01** | ~42-45%, Medium (4.3), confirmed on 2 brand domains | `Access-Control-Allow-Origin` reflects any injected Origin + `Allow-Credentials: true` on `/wp-json/wp/v2/users/me`, reproduced on `corporatetools.com` and `registeredagentsinc.com` | Does the browser actually attach the WordPress session cookie to a cross-origin fetch — i.e., what's the cookie's `SameSite` value? (WordPress core sets no explicit `SameSite`, which defaults to `Lax` in modern browsers — would NOT send it on this request type, but this is a documented-default inference, never site-confirmed) | One real browser login, then inspect `Set-Cookie` on the resulting request. Two passive attempts already failed (WAF-blocked `wp-login.php` GET; plugin enumeration found no SameSite-remediation plugin, weak evidence either way) — **don't retry passively a third time**, this needs an actual authenticated browser session. |
| **CT-SENTRY** | Not numerically scored | Sentry DSN (org + project ID) is exposed in `corptoolsConfig` | Does the DSN allow read access, or only write? | One API call against the Sentry DSN's auth component — zero new accounts needed. Never attempted this phase. |
| **CT-06** | Not tested | `forgot-password` shape looks clean from request-code alone | Does the response actually differ for a known-real address (`api@corporatetools.com`, published) vs. a fake one? | Two unauthenticated requests, zero accounts. Cheap, but Low severity even if confirmed — low priority, not a dead end, just never run. |
| **`registeredagentsinc.com` CORS scope** | Inconclusive | Whether CT-CORS-01 extends beyond the 2 confirmed domains | Cloudflare bot-management intercepted the comparison request before it reached WordPress | Needs a real browser (same as above), not a curl retry. |

---

## 7. File-hygiene flags

- **`Corporate Tools HackerOne SUBMISSION BRIEF.md`** (Dec 23, 13:42) — predates essentially all
  MCP/CORS/NPM work. Do not use as current status.
- **`Corporate Tools HackerOne DRAFT REPORT - CT-MCP.md`** (Dec 29, 14:58) — predates the Dec 31
  walk-backs to CT-MCP-01 (80%→62%) and the discovery of CT-MCP-02 entirely. **Re-verify against
  this file and the master ledger's final wrap-up table (line 2612+) before submitting anything
  from it.**
- The master ledger's own authoritative final-status table (2 rows: CT-MCP-03, CT-CORS-01) is at
  the very end of the file, line ~2612-2631. Everything in §6 above is consistent with it; this
  file is the superset covering the other ~25 IDs that table doesn't.
