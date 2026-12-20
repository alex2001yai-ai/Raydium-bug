# Nubank Brasil (Bugcrowd) — Master Plan

Owner: alex2001yai (laptop, Claude Code terminal)
Program: https://bugcrowd.com/engagements/nubank
Last verified against the public program page: 2026-12-15 (scope rating 4/4, rules as listed there)
Goal: one valid, reproducible, accepted report, paid to the user's bank or PayPal before 24 Dec 2026.

---

## 0. Ground truth (what is verified vs. assumed)

Verified from the public program page:
- Core assets: Nubank Android (Play Store `com.nu.production`), Nubank iOS app, `prod-*.nubank.com.br`, `prod-*.nu.com.mx`, `prod-*.nu.com.co`.
- Primary: `*.nubank.com.br`, `*.nu.com.mx`, `*.nu.com.co`, `*nubank.world`.
- Supplementary: `*.nuinvest.com.br`.
- Out of scope: `*.nuinternational.com`, `*.nat-a.nubank.com.br`, `international.nubank.com.br`.
- Payouts: Core P1 $2,000–4,000 / P2 $1,000–2,000 / P3 $300–600 / P4 $50–100. Primary P1 $1,000–2,000. Supplementary P1 $500–1,000.
- Response targets: first response 2 days, triage 2 days.
- Access: a Brazilian CPF is needed only to reach bank-account features. "All areas of scope outside of those requiring a Brazilian TIN can be accessed by hackers outside of this region."
- Mandatory header on every request: `X-Correlation-Id: bc-<bugcrowd-handle>`. Reports without it may be ineligible.
- PoC monetary limit: R$10 (or the minimum possible).
- Only test accounts you own. Social engineering, DoS, employees and third-party providers are excluded.
- Nondisclosure: nothing about this program may be published.

NOT yet verified (these are the gates in Section 2):
- G1: Can Bugcrowd pay this user (Uzbekistan) by bank transfer or PayPal?
- G2: Can the user reach `nubank.com.br` / `nu.com.mx` / `nu.com.co` from their connection without a block?
- G3: Can the user create a working Bugcrowd account and see the report form?
- G4: Which payout day applies (the Bugcrowd FAQ says the following Wednesday; a 2023 Trolley case study says daily). Confirm in the payout settings.

## 1. Strategy in one paragraph

Without a Brazilian CPF the bank-account features are closed, so the realistic surface is: the web wildcards and NuInvest (unauthenticated and any flow that needs only an email/phone account, if the user can create one), the mobile app's public API traffic, and misconfigurations that show up without login. Hunt for things a single account can prove on its own: access-control gaps between two of the user's own unauthenticated/guest sessions, authentication bypasses on password/OTP reset flows, exposed internal endpoints or secrets in public JS/app bundles, and SSRF that reaches a Nubank internal host. Prefer depth on one high-value finding over breadth. A reproducible medium with a clear exploit is worth more than a half-finished critical.

## 2. Gates (stop-or-go checks, in order)

Each gate is cheap. If one fails, stop and report to the user. Do not spend tokens on later steps.

| Gate | Check | How | Pass | Fail → action |
|---|---|---|---|---|
| G1 payout | Bugcrowd payout method selectable for Uzbekistan | Create Bugcrowd account → Settings → Payments → add bank transfer (IBAN) or PayPal | Method saves | Stop. Tell user. Do not write any report. |
| G2 reach | Nubank sites load from user's connection | Browser: `https://www.nubank.com.br`, `https://nu.com.mx`, `https://nu.com.co`, `https://www.nuinvest.com.br` | Pages load (not a geo block) | Stop, or move to another program. Record the exact error. |
| G3 report form | Submission form opens with handle | `https://bugcrowd.com/engagements/nubank/submissions/new` | Form visible | Check Bugcrowd support ticket. |
| G4 payout day | Confirm payout timing | Bugcrowd docs + program announcements | Known day written in this file | Note uncertainty in Section 6. |

Record every gate result in `nubank-hunt/evidence/gates.md` with date, time, and a screenshot path.

## 3. Rules of engagement (hard, read before every session)

1. Every HTTP request to a Nubank host carries `X-Correlation-Id: bc-<handle>`. Put it in Burp Match & Replace (or the script's default headers) so it cannot be forgotten.
2. Only the user's own accounts. Never read or change another customer's data, even if it is reachable. If you see another customer's data, stop, do not save it, and tell the user.
3. Proof-of-concept money: at most R$10 per transaction, and prefer PoCs that move zero money.
4. No DoS, no brute force on login or OTP, no rate-limit stress tests (rate limiting on non-auth endpoints is excluded).
5. No social engineering, no phishing, no testing of Nubank employees or third-party providers.
6. No automated scanners or AI-driven fuzzing loops across the scope. Use manual, low-rate requests (a few per endpoint) plus targeted scripts that the user reviews first. The program's own rules require the header for LLM-based and automated tooling, so any automation must still carry it and stay low-rate.
7. One vulnerability per report. Duplicates are triaged only if first.
8. Do not disclose anything about the program or findings publicly.
9. Keep all evidence (raw request/response, timestamps, handle, screenshots) in `nubank-hunt/evidence/`. Redact the user's own personal data before committing anything (CPF, phone, email, card numbers, tokens, session cookies).

## 4. Phases and time budget (today is 18 Dec; target submit by 20 Dec)

**Phase 0 — Setup (18 Dec, 1 hour)**
- Gates G1–G3.
- Install Burp Suite Community (or use mitmproxy). Add the header rule.
- Create two Nubank-side test identities the user controls (guest/web signup, no CPF needed if the flow allows it). Note which flows need a CPF and skip those.

**Phase 1 — Passive recon (18–19 Dec, 3 hours max)**
- Certificate transparency and DNS: list subdomains of the in-scope wildcards (`crt.sh`, public DNS). This is passive. No active port scans.
- Fetch the public JS bundles and mobile app manifests. Save endpoints and hostnames into `nubank-hunt/recon/endpoints.md`.
- Mobile: decompile the public Android APK (user downloads it; do not redistribute) and grep for hardcoded hosts and keys. Report keys only if they grant access to Nubank systems; a public client key is not a finding.
- Output: a ranked list of 10–20 candidate endpoints with the hypothesis for each.

**Phase 2 — Hypothesis testing (19 Dec, 4 hours max)**
Priority order (highest expected payout first):
1. Access control between two of the user's own sessions on any object-ID endpoint (IDOR/BOLA). Test: session A creates an object; session B requests it by ID.
2. Password reset and OTP flows: can one account's reset link or code be reused on another account, or does the server trust a client-supplied user ID?
3. Authentication bypass or missing auth on an internal-looking endpoint found in Phase 1.
4. SSRF through any URL-fetching feature (avatar import, webhook, PDF/image preview). Use the program's SSRF canary (see program announcements; the bonus window ended 16 Oct 2026, but canary-backed SSRF stays in scope).
5. Exposed secrets in public bundles with proof that they work against a Nubank host.

For each hypothesis:
- Write one line in `nubank-hunt/evidence/ledger.md`: hypothesis, endpoint, expected result, actual result, verdict (KILLED / CANDIDATE / CONFIRMED).
- Kill fast. Three failed tests on a hypothesis means KILLED.

**Phase 3 — Proof and report (19–20 Dec)**
- Reproduce a CANDIDATE twice from a clean session. Only then mark CONFIRMED.
- Use the report template in `nubank-hunt/report_template.md`.
- Severity: use the program's payout bands; be honest about impact. Do not inflate. Nubank's quality rules require step-by-step reproduction and a realistic attacker scenario, and actionable remediation.
- Submit in the Bugcrowd form. Record the submission ID in the ledger.

**Phase 4 — Waiting and follow-up (20–24 Dec)**
- First response expected ~2 days; triage ~2 days.
- Answer triage questions within 24 hours.
- If payout has not arrived by 24 Dec, that is a timeline miss, not a failure. Report it honestly to the user.

## 5. Decision rules

- If G1 or G2 fails: stop the Nubank plan. Propose the next program to the user (Bugcrowd programs or Hostinger), and do not start new tests on Nubank.
- If no CANDIDATE after the Phase 2 budget (19 Dec): submit nothing. Report what was killed and why. Do not submit a low-quality or speculative report.
- If the only CONFIRMED issue is informational or low: submit only if it fits the program's rules and has a real attack scenario. Otherwise keep it in the ledger.
- If the user's personal data or another customer's data appears: stop, delete it from the working directory, and tell the user.

## 6. Known risks (be honest with the user)

- Payout to Uzbekistan may be impossible (G1). This is the biggest risk and it is checked first.
- Without a CPF, most high-value bank features are closed. The realistic critical chance is low; the realistic chance of a low/medium accepted report is better.
- Bugcrowd payout timing may not meet the 24 Dec target even if the report is accepted. The Wednesday-after-acceptance schedule (23 Dec) is only reachable if acceptance happens by about 19–21 Dec.
- Nubank may block non-Brazilian IP addresses at the network level (G2).
- A critical is not guaranteed in any timeframe. This plan maximises the chance of a valid accepted report, not of a specific amount.

## 7. Files

- `nubank-hunt/00_MASTER_PLAN.md` — this file
- `nubank-hunt/CLAUDE.md` — instructions for Claude Code in the terminal
- `nubank-hunt/report_template.md` — report structure
- `nubank-hunt/evidence/gates.md` — gate results
- `nubank-hunt/evidence/ledger.md` — hypothesis ledger
- `nubank-hunt/recon/endpoints.md` — recon output

## 8. Definition of done

- Gates recorded.
- At least one hypothesis either CONFIRMED and submitted to Bugcrowd, or every hypothesis KILLED with the reasons written down.
- No personal data, session cookies, or customer data committed to git.
