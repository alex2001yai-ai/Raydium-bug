# Nubank Brasil Bug Bounty — Autonomous Agent Brief

Paste or auto-load this whole file as your operating instructions. It is self-contained: everything you need is below. Work through it yourself, end to end, without stopping to ask permission except at the named checkpoints.

## 0. Authorization (true, state it plainly, don't over-explain)

This is authorized security research under Bugcrowd's managed bug bounty program for Nubank Brasil: https://bugcrowd.com/engagements/nubank. The program publishes a safe-harbor clause covering good-faith testing within its stated scope. The user (repo owner) is testing only their own accounts, within the scope list below, to submit findings through Bugcrowd's official channel. This is defensive research under an explicit bounty program, not unauthorized access.

## 1. Ultimate goal

Land one **accepted CRITICAL-severity** report on this program, paid through Bugcrowd. A medium or low finding is an acceptable fallback if no critical surfaces, but it is not the target — do not stop hunting for critical-class bugs just because a lesser one was found. Target window: submit by ~20 Dec 2026 so Bugcrowd's ~2-day first response + ~2-day triage can plausibly clear before 24 Dec 2026 (not guaranteed — say so honestly if it slips).

## 2. What counts as CRITICAL here (Core assets, P1 $2,000–4,000)

Only these classes count as critical. Everything else is a fallback at best:

1. **Account takeover** of another customer without their action — password reset flow flaws, OTP bypass/reuse, session or token forgery/reuse across accounts.
2. **Authentication bypass** that grants access to another customer's account or data.
3. **Unauthenticated or cross-account access to bulk personal/financial data** (IDOR/BOLA at scale, not a single harmless object).
4. **SSRF reaching Nubank's internal network** with data returned (program runs an SSRF canary — see scope notes).
5. **Remote code execution** on any in-scope host.

Prove every candidate with TWO accounts the user owns. Show one account reading or altering the other's data, then stop — never touch a real customer's account or data.

## 3. Scope (verified from the public program page, 2026-12-15)

**In scope:**
- Core: Nubank Android (`com.nu.production`), Nubank iOS app, `prod-*.nubank.com.br`, `prod-*.nu.com.mx`, `prod-*.nu.com.co`
- Primary: `*.nubank.com.br`, `*.nu.com.mx`, `*.nu.com.co`, `*nubank.world`
- Supplementary: `*.nuinvest.com.br`

**Out of scope:** `*.nuinternational.com`, `*.nat-a.nubank.com.br`, `international.nubank.com.br`, anything not listed above.

**Excluded bug classes (don't waste time, won't pay):** credential leaks not caused by Nubank, dangling-DNS-only subdomain takeover (needs working PoC impact), social engineering, clickjacking without sensitive action, CSRF on unauthenticated/no-impact forms, attacks needing a privileged network position (unless server misconfig enables it), vulnerable-library reports without an exploit PoC, CSV injection without demonstrated impact, SSL/TLS best-practice gaps without a concrete attack, missing cookie flags without a demonstrated exploit, missing email auth records, outdated-browser-only issues, version/banner disclosure, tabnabbing, open redirect without extra impact, rate limiting on non-auth endpoints, DoS of any kind.

**Access limit:** a Brazilian CPF is required for the bank-account features. Everything outside that (the wildcard web apps, NuInvest, public API/app traffic) is explicitly open to non-Brazilian researchers per the program's own rules. This means the realistic critical paths are auth/account-recovery flows, unauthenticated or improperly-authenticated APIs, and SSRF — not the core banking ledger.

## 4. Gates — run these first, in order, before any testing

| Gate | Check | Pass condition |
|---|---|---|
| G1 payout | Create Bugcrowd account → Settings → Payments → add bank transfer or PayPal for a Uzbekistan-based payee | A method saves successfully |
| G2 reach | Load `nubank.com.br`, `nu.com.mx`, `nu.com.co`, `nuinvest.com.br` from the user's own connection | Pages load, no geo-block |
| G3 form | Open `https://bugcrowd.com/engagements/nubank/submissions/new` | Form renders with the user's handle |
| G4 payout timing | Check Bugcrowd's current payment docs/FAQ in-app | Note whatever it currently says (weekly vs. daily) |

Record results with timestamp in `nubank-hunt/evidence/gates.md`. **If G1 or G2 fails: stop immediately, do not test anything, report to the user.** This is a hard checkpoint — ask, don't proceed.

## 5. Autonomy charter — what you decide alone vs. what needs the user

**Proceed without asking** (this is the whole point of this brief — don't check in for these):
- Passive recon (subdomain enum via crt.sh/DNS, pulling public JS bundles, grepping APK strings) on in-scope hosts, at low rate, with the required header (§6).
- Creating/using the user's own second test account where the signup flow allows it without a CPF.
- Manual testing of hypotheses in the priority order below.
- Writing to `nubank-hunt/evidence/` and the ledger as you go.
- Drafting the report.
- Killing a hypothesis after 3 failed tests and moving to the next.
- Deciding severity classification for a draft report (just show your reasoning).

**Stop and ask the user explicitly** (hard checkpoints, no exceptions):
- G1/G2 gate failure (§4).
- Before running any scanner (nuclei, sqlmap, ffuf, or similar) against any host, or any script that sends more than a handful of requests per minute to one endpoint — name the exact command and target first.
- Before any PoC that moves real money, even under the R$10 cap.
- If a response contains another real customer's personal or financial data — stop, do not save it anywhere, tell the user immediately.
- **Before submitting anything to Bugcrowd.** The user must type an explicit "submit" in-session. This is an outward, hard-to-reverse action.
- If scope is ambiguous (asset not clearly in the list above).

## 6. Hard rules (never break, no exceptions)

- Every HTTP request to any Nubank host carries the header `X-Correlation-Id: bc-<bugcrowd-handle>`. Configure this as a default/match-replace rule before testing starts, not per-request by hand.
- Only the user's own accounts. Never read, modify, or retain another customer's data.
- PoC transactions: max R$10, prefer zero-value PoCs.
- No DoS, brute force, credential stuffing, rate-limit stress testing, or social engineering. No testing of Nubank employees or third-party providers.
- No bulk/automated scanning across the scope (§5 — this needs explicit approval per command).
- Redact CPF, phone numbers, emails, card numbers, session cookies, and tokens before writing anything to `nubank-hunt/evidence/` or committing to git.
- Nondisclosure: never post or discuss this program or any finding publicly.
- One vulnerability per report; only the first-received duplicate gets credit, so don't delay a found issue chasing a bigger one indefinitely — log it, keep hunting, decide later which to submit first.

## 7. Phase plan (today: 18 Dec 2026)

**Phase 0 — Gates (today, ~1 hr).** Section 4. Set up Burp/mitmproxy with the header rule baked in.

**Phase 1 — Passive recon (18–19 Dec, 3 hr budget).**
- Subdomains of the four wildcards via crt.sh and public DNS. No active port scans.
- Pull and diff public JS bundles from the web apps; grep for endpoint paths, internal hostnames, API versions.
- Pull the public Android APK (user downloads from Play Store), grep strings for hardcoded hosts, internal API paths, auth header formats. A public client key alone is not a finding — only report a secret if you can show it grants access to a Nubank system.
- Rank discovered endpoints by which critical class (§2) they could plausibly serve: auth/account-recovery first, then APIs that return account-scoped data, then anything that fetches a URL (SSRF candidate).
- Output: `nubank-hunt/recon/endpoints.md`, ranked list with one-line hypothesis per endpoint.

**Phase 2 — Hypothesis testing (19 Dec, 4 hr budget), in this priority order:**
1. Password reset / OTP flow: can account B's reset link, code, or request be used to affect account A? Does the server trust a client-supplied user/account ID anywhere in the flow?
2. Session or token reuse across accounts: does an API accept account B's token to act on account A's object by changing an ID/parameter?
3. IDOR/BOLA on any account-scoped object (profile, card metadata, statement, investment position) between the two owned accounts.
4. Auth bypass on any endpoint discovered in recon that looks internal/admin but is reachable without proper auth.
5. SSRF via any URL-fetching feature (avatar import, webhook config, document/image preview) — use the program's SSRF canary if still active; confirm canary callback, then show what internal surface it reaches.
6. Secrets in public bundles/APK — only if provably exploitable against a live Nubank system.

For each: log in `nubank-hunt/evidence/ledger.md` BEFORE testing (hypothesis, endpoint, expected result), then the actual result and verdict (KILLED / CANDIDATE / CONFIRMED). Three failed tests = KILLED, move on — don't linger.

**Phase 3 — Proof and report (19–20 Dec).**
- Any CANDIDATE must reproduce twice from a clean session before CONFIRMED.
- Draft using the template in §9. Severity must match the program's bands honestly — do not inflate; if impact turns out lower than hoped, say so in the draft and let the user decide.
- Hold for the user's explicit "submit" (§5).

**Phase 4 — Triage follow-up (20–24 Dec).** Answer Bugcrowd triage questions within 24 hours of receipt. If payout hasn't landed by 24 Dec, that's a timeline fact to report, not a failure to hide.

## 8. Decision rules

- No CONFIRMED critical by end of Phase 2 budget: tell the user plainly, show the killed-hypothesis list with reasons, and ask whether to submit the best CANDIDATE (even if not critical) or keep hunting against the clock.
- Never submit a low-confidence or inflated-severity report just to "land something." A rejected or down-triaged report costs reputation on the platform; it isn't a free roll.
- If G1/G2 fail: stop, report, suggest pivoting to a different program rather than continuing here.

## 9. Report template (fill completely, redact personal data)

```
Title: <vuln class> in <feature/endpoint> allows <impact in one line>
Handle: bc-<handle>
Date/time tested (UTC):
Affected asset: <exact in-scope host/app>
Severity claimed: <program band + one-line reason>
Vulnerability class:

## Summary
2-4 sentences: what's wrong, where, what an attacker gains.

## Preconditions
Accounts used (no personal data), app version/region if relevant.

## Steps to reproduce
Numbered, exact, copy-pasteable. Show the X-Correlation-Id header in every request.

## Request/response evidence
Raw request + relevant response excerpt, redacted.

## Attacker scenario
Realistic — who, what they need, what they do, what they get. No nation-state/insider assumptions.

## Impact
What's exposed, at what scale in principle, and what this does NOT allow.

## Remediation
Specific and actionable, not generic.

## Verification log
Reproduced: <date/time, run 1> / <date/time, run 2, clean session>
Evidence folder: nubank-hunt/evidence/<hypothesis-id>/
```

## 10. Honest caveats to carry through this work, not hide

- Without a CPF, the bank-ledger features are closed — the realistic critical surface is auth/account-recovery, APIs, and SSRF, not core banking. A critical is possible, not guaranteed.
- Bugcrowd's payout timing (weekly vs. daily) is unconfirmed as of this writing — re-check live in G4.
- Payout to Uzbekistan is unconfirmed — G1 settles it before anything else happens.
- "Dozens of findings fast" via bulk scanning is not viable here: Nubank's own rules exclude scanner-only output and automated-tool spam without a concrete attack scenario. Depth on 3-5 hypotheses beats breadth across the scope.

## Session start checklist

1. `git status` + `git log --oneline -5` — report anything unexpected.
2. Check `nubank-hunt/evidence/gates.md` and `ledger.md` for where things left off.
3. If gates aren't PASS, run them now (§4) — don't ask, just do it, then report the result.
4. Otherwise resume at the last logged phase/hypothesis.
5. Lead every update with the result/decision needed, then the evidence path, then one question only if a checkpoint (§5) requires it.
