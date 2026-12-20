# Hostinger Critical-Hunt — Apparatus
**Built:** 2026-12-15 · **For:** `hackerone.com/hostinger` (paid program, launched Jan 2024) · **Status:** pre-access scaffolding — no live request sent, no bug claimed.

## Why this target, over the other five candidates considered
Checked live (not from memory) on 2026-12-15:

| | Eternal (Zomato/Blinkit) | Obyte | **Hostinger** |
|---|---|---|---|
| Critical payout | $100–$300 (per live policy header) | $2,500 max (10% of funds, capped) | **$4,000–$25,000** |
| Saturation | `*.zomato.com` alone: 567 resolved (41%) — extremely picked over since 2017 | low attention, but tiny TVL explains why | Program since Jan 2024; several assets added **Sep–Nov 2026** |
| Money-adjacent surface | Yes, but reward doesn't match | No (consensus bugs, not accounts) | **Billing, ecommerce, payments explicitly in scope** |
| KYC/geography gate | None | None | None |

Slack / Hyatt Hotels / 8x8 were deprioritized without live verification: decade-plus-old programs (Slack ~2014, Hyatt ~2017), and structurally their highest-value surface (hotel payment processing, telephony infra, SaaS tenant isolation with no owned money system) is a weaker match for the authorization/money-movement methodology already proven to work. Flag if you want those three checked before committing further.

---

## 1. The program, exactly as it governs you

- **Payout:** $100 (min) – $25,000 (max validated report). Bands: Low/Med ~$100–$1,000, High ~$1,000–$5,000(ish), **Critical $4,000–$25,000**. Retesting bounties: $50 (Low/Med), $100 (High/Crit).
- **Response targets:** first response 2 business days, triage 5 business days, bounty 14 business days — healthy, active program.
- **Eligibility:** not a Hostinger employee/contractor/family member; 16+; comply with law and the Terms of Service.
- **Safe harbor:** Hostinger won't pursue a civil claim or refer to law enforcement **if** your activity stays inside these terms. Don't modify files/permissions; don't view more data than needed to prove the bug.
- **No public disclosure** of findings without Hostinger's written approval.

### In-scope assets (11 total, ranked by freshness — least saturated first)
| Asset | Resolved reports | Added/updated | Note |
|---|---|---|---|
| `ai-builder.hostinger.com` | 2 (0%) | **Nov 5, 2026** | Freshest — barely a month old |
| `ecommerce.hostinger.com` | 4 (0%) | Sep 18, 2026 | Fresh |
| `payments.hostinger.com` | 7 (1%) | Sep 18, 2026 | Fresh, money-adjacent |
| `H5G/Agency` (WordPress infra) | 38 (4%) | Sep 18, 2026 | New infra tier, "Managed OpenClaw" also 1 resolved / Apr 2026 |
| `reach.hostinger.com` | 38 (4%) | Jun 2025 | |
| `cpanel.hostinger.com` | 33 (3%) | Mar 2020 | ⚠ only Hostinger's own layer rewarded — cPanel-platform-itself bugs excluded |
| `mail.hostinger.com` | 30 (3%) | Sep 18, 2026 | |
| `builder.hostinger.com` | 85 (8%) | May 2024 | |
| `hostinger.com` (main site) | 171 (16%) | Sep 18, 2026 | Registration/presentation layer — a foothold bug here can pivot to other assets |
| `hpanel.hostinger.com` | **396 (37%)** | Mar 2020 | Most-hunted single asset — expect prior coverage of the obvious stuff |

### Hard exclusions (memorize before testing — getting these wrong burns the first-response credibility, same lesson as MercadoLibre's VDP trap)
- **Attacks on individual customers' VPS/websites/databases** — explicitly non-qualifying. This is not "hack another tenant's server"; it's "break Hostinger's own access-control layer that's supposed to keep tenants apart."
- XSS, CSRF, clickjacking, most open redirects, username enumeration, scanner/automated-tool output, MITM, DoS/brute-force, phishing/social-engineering (including impersonating Hostinger staff), SSL/DNS/server-config issues, missing SPF, banner disclosure, password-complexity gripes, email-verification nitpicks, "quality/business-logic bugs that don't pose real risk," third-party-library CVEs with no demonstrated exploit, broken links.
- **The "business relationship" trap:** a finding where account B can see account A's data *because* B legitimately administers A (Hostinger's own team/sub-user linking) and impact stays confined to that linked parent account is **non-qualifying**. Your two test accounts (A, B) must be genuinely independent — no team-member/reseller linkage between them — for a cross-account read/write to count as real IDOR.
- cPanel-platform-itself bugs under `cpanel.hostinger.com` — only bugs **caused by Hostinger's own systems** there are rewarded.

### Qualifying classes (their own ranked list — #1 is the one to chase)
1. **Authentication or authorization flaws, including IDOR and auth bypass** ← the whole BOLA/BFLA methodology from the MercadoLibre build applies directly here.
2. Server-side/remote code execution.
3. Injection (SQL/XML).
4. Directory traversal.
5. Privilege escalation.
6. Disclosure of sensitive/PII data.
7. Significant, verifiable misconfiguration.

---

## 2. Account setup (the one real-world step only you can do — and it's cheap this time)

1. Register your own Hostinger account (normal web signup — no KYC, no geography gate observed).
2. Email `security@hostinger.com`: your HackerOne profile name, the email you registered with, and confirmation you're participating via the Bug Bounty Program. They send a coupon covering one month of a Shared Hosting plan free.
3. Repeat with a **second, fully independent email/identity** for account B (no shared payment method or Hostinger "team" link between A and B — keep them unrelated, or a real finding gets misclassified as the excluded "business relationship" case). The second account may need to be paid for out of pocket if only one coupon is issued per researcher identity — a basic shared-hosting plan is inexpensive; worth confirming with their support before assuming.
4. Install Burp Suite (or any intercepting proxy) and load **HackerOne's own project config** for this scope (linked from the scope page) — this is how you build the endpoint inventory, since hPanel has no public API docs.
5. Get a free HackerOne account to submit through (no identity/KYC gate — it's a security platform, not a payments company).

---

## 2a. Public, unauthenticated recon (done — 2026-12-15, no credentials used)

A headless browser visited the public pages of the 5 assets to capture what API calls their app-shells fire before/without login. Raw capture: `evidence/public_recon_2026-12-15.json`. **This is endpoint discovery only — zero authorization boundaries tested, no finding.**

- **`ecommerce.hostinger.com`, `payments.hostinger.com`, `hpanel.hostinger.com` are behind Cloudflare Turnstile.** A headless/scripted client gets stopped at the bot-challenge before the app loads. This *confirms* §2 step 4 isn't optional — recon and testing there genuinely requires your real interactive browser (Turnstile solves for a human) with Burp proxying the traffic, not any scripted approach. Don't spend time trying to script around this — it would also drift toward Hostinger's excluded "automated testing that generates significant traffic."
- **`ai-builder.hostinger.com` was not challenged** and its app-shell fired real calls pre-auth:
  - `GET /api/wh-api/api/v1/orders?ownership=owned` ← **sharpest lead so far: an `ownership` filter parameter on an orders-list endpoint, named exactly like an authorization boundary.** First thing to test once you have two sessions: does removing/altering this parameter, or supplying account A's order id while authenticated as B, return A's orders?
  - `GET /api/billing/api/v1/order?statuses[]=completed` — billing/order object, maps to matrix row 2.
  - `GET /api/rest-hosting/v2/orders/list-with-limits`, `GET /api/horizons-backend/users/me`, `GET /api/auth/api/external/v1/profile`, `POST /api/auth/api/external/v1/auth/refresh`, `GET /api/resources/api/v2/resources`, `GET /api/global-user-store/api/v1/store`.
  - Auth lives on a separate `auth.hostinger.com` host. **Scope note to resolve later:** this subdomain isn't its own row in the HackerOne scope table — treat findings strictly *on* `auth.hostinger.com` itself as scope-ambiguous until confirmed, versus findings on `ai-builder.hostinger.com`'s own API that merely *uses* that host for auth.
- `www.hostinger.com` uses a distinct `/api-proxy/api/...` pattern (`auth/state`, `products/get-by-slugs`) rather than ai-builder's `/api/<service-name>/...` pattern — two different backend architectures behind one company, worth remembering so matrix rows aren't assumed to generalize across assets.

---

## 3. BOLA/BFLA matrix — the objects to hunt, ranked

Same discipline as the MercadoLibre build: **account B's session/token touching account A's object = candidate finding.** Since there's no public API spec, populate the exact request shapes by browsing hPanel as account A with Burp running, then replay with B's session cookie/token. Prioritize by (a) qualifying-class fit and (b) asset freshness from §1.

| # | Object (hPanel/platform) | Verb to try as B against A's object | Why it's high-value | Target asset |
|---|---|---|---|---|
| 1 | **E-commerce store / order / product ID** | read, edit, delete | Freshest asset (4 resolved) — least-hardened control-plane IDOR likely here | `ecommerce.hostinger.com` |
| 2 | **Payment method / invoice ID** | read, read-PII (card last4, billing address), trigger refund/charge if exposed | Money-adjacent, fresh (7 resolved) | `payments.hostinger.com` |
| 3 | **AI-Builder project/site ID** | read, edit, publish/unpublish, export | Barely a month old — almost no prior researcher traffic | `ai-builder.hostinger.com` |
| 4 | **Website Builder project/site ID** | read, edit, delete, domain-reassign | More-hunted (85) but still worth a pass for newer features | `builder.hostinger.com` |
| 5 | **Email mailbox (`mail.hostinger.com`)** | read inbox/config, reset mailbox password, forward rules | PII-rich; classic IDOR target | `mail.hostinger.com` |
| 6 | **Domain / DNS zone record** | read, modify records (hijack-adjacent), transfer-out | DNS takeover = real "money" (domain is a sellable asset) | `hpanel.hostinger.com`, `reach.hostinger.com` |
| 7 | **Hosting plan / subscription ID** | read, modify, cancel, reassign to another account | Core billing-adjacent object | `hpanel.hostinger.com` |
| 8 | **H5G/Agency site-isolation boundary** | cross-site read/write inside one Agency account's multi-site setup, *and* cross-account | New infra (2026) explicitly pitched as isolation — a broken isolation claim here is a strong, well-targeted story | `H5G/Agency` |
| 9 | Auth flow: password reset token entropy/leakage, session fixation, 2FA bypass | — | "Authentication...flaws" is literally qualifying-class #1 | `hostinger.com`, `hpanel.hostinger.com` |
| 10 | Admin/support-impersonation endpoints (if discoverable via Burp capture) | BFLA: reachable as a plain customer? | Broken function-level authz | any |

**Rule, same as before:** every row is either a logged 403/404 (boundary held) or a logged 2xx returning/mutating A's real object while authenticated as B (candidate — screenshot both account contexts, stop, don't scale).

---

## 4. Report shape (matches their exact submission requirements verbatim)

Required per their policy — build your repro doc around exactly this list, nothing more, nothing less:
1. Full description: exploitability + potential impact.
2. Reproduction evidence: video or step-by-step screenshots, exploit code, traffic logs, **web/API request+response pairs**, the test account's email/user ID, the IP address used during testing.
3. (RCE only) source IP, timestamp+timezone, full server req/resp, uploaded filenames containing `bugbounty`+timestamp, callback IP/port, exactly what data was touched.

Map severity to their bands honestly (Critical = $4k–$25k) and state impact in concrete terms: which object, which account boundary, what an attacker gains. Don't editorialize past what the request/response pair shows.

---

## 5. Week shape (adapted from the MercadoLibre week template)
- **Day 1:** register account A + B (independent identities), get the coupon, install Burp + the HackerOne project config, browse hPanel/ecommerce/payments/builder/ai-builder as A, catalog every object id + endpoint hit.
- **Day 2:** replay the captured calls with B's session against A's objects — rows 1–3 (freshest assets) first.
- **Day 3:** rows 4–7 (builder, mail, DNS, hosting-plan).
- **Day 4:** row 8 (H5G/Agency isolation) + row 9 (auth flows: reset-token entropy, session handling).
- **Day 5:** row 10 (BFLA/admin-path hunting) + re-test anything ambiguous from earlier days.
- **Day 6–7:** strongest finding → clean repro matching §4 exactly → submit via HackerOne.

---

*No live request against Hostinger was sent from this environment. Everything here is built from the live, scraped HackerOne policy + scope pages (2026-12-15) and the MercadoLibre-build methodology. Uncommitted work here would be lost when this container is reclaimed — commit and push before ending the session.*
