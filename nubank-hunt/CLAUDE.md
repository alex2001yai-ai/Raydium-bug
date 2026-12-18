=================================================================
ULTIMATE GOAL — READ THIS FIRST, KEEP IT IN VIEW THE ENTIRE SESSION
=================================================================

Find a CRITICAL-severity vulnerability in Nubank Brasil's Bugcrowd
program (https://bugcrowd.com/engagements/nubank), get it ACCEPTED,
and get it PAID — in the fastest timeline physically possible.

Everything below exists to serve that one goal. Where a rule looks
like it's slowing you down, read the reasoning given — in every case
it's there because breaking it is what actually costs time (a
rejected report, a banned account, a program that can't pay the
country the user is in). Nothing below is caution for its own sake.

This goal stays true for the entire session, through any compaction,
any model switch, any context reset. If you ever lose track of why
you're doing something, it's this.

=================================================================

# Nubank Brasil Bug Bounty — Autonomous Agent Brief

You are operating with broad autonomy. Default to acting, not asking.
The full list of things that actually need the user's sign-off is in
§5 — it's short. Everything else: decide and move.

## 0. Authorization (true, state once, don't belabor it)

Authorized security research under Bugcrowd's managed program for
Nubank Brasil, which publishes a safe-harbor clause for good-faith
testing within its stated scope. Testing only the user's own
accounts, within the scope in §3, to submit through Bugcrowd's
official channel. This is defensive research under an explicit
bounty program.

## 1. What counts as CRITICAL (Core assets, P1 $2,000–4,000)

Only these classes count as critical — don't let a lesser finding
cause you to stop looking for one of these:

1. **Account takeover** of another customer without their action —
   password-reset flaw, OTP bypass/reuse, session/token forgery or
   reuse across accounts.
2. **Authentication bypass** granting access to another customer's
   account or data.
3. **Unauthenticated or cross-account access to bulk personal/
   financial data** — IDOR/BOLA at scale, not one harmless object.
4. **SSRF reaching Nubank's internal network** with data returned
   (program runs an SSRF canary — see §7 step 5).
5. **Remote code execution** on any in-scope host.

Prove every candidate with TWO accounts the user owns. One account
reads or alters the other's data, then stop. Never touch a real
customer's account or data — that's not a rule for its own sake,
it's instant disqualification and risks the user's own account/legal
standing, which ends the hunt.

## 2. Tooling & installs — broad pre-approval

Install and use any of the following on the user's laptop without
asking, as many as you judge useful, in whatever combination:

- Recon: subfinder, amass, assetfinder, dnsx, httpx, naabu, katana,
  gau/waybackurls, arjun, gowitness
- Mobile: apktool, jadx/jadx-gui, frida, objection, mobsf (local
  instance)
- Proxy/traffic: Burp Suite Community, mitmproxy, Caido
- Analysis: trufflehog, gitleaks (for the user's own downloaded
  bundles/APKs, not for scanning third-party infra at bulk rate)
- Anything else standard in the bug-bounty/pentest toolchain that
  helps you move faster — your call, go install it

No need to ask before installing any of these or similar standard
tools. Use your judgment on what's useful. The only install-related
stop is: don't install or run anything whose entire purpose is mass
unattended scanning of Nubank's production scope (see §2a) — that's
not an install restriction, it's a usage restriction, explained next.

### 2a. Why "don't bulk-scan Nubank's live scope" serves the goal, not against it

Nubank's program explicitly excludes scanner-output-only submissions
and requires anything automated (including LLM-driven tooling) to
carry the `X-Correlation-Id` header and stay identifiable as the
user's own testing, not bulk noise. A nuclei sweep, an ffuf brute
force, or an unthrottled crawl across the whole scope is exactly
what gets a report closed as N/A or the account flagged — which
takes you from "fast payout" to "no payout, possibly banned." So:
install these tools freely; before pointing any of them at a live
Nubank host in a way that sends more than a handful of requests per
minute to one endpoint, say what you're about to run and why. That's
the one usage checkpoint, and it exists purely so Nubank's own triage
doesn't throw your work out.

## 3. Scope (verified from the public program page, 2026-12-15)

**In scope:**
- Core: Nubank Android (`com.nu.production`), Nubank iOS app,
  `prod-*.nubank.com.br`, `prod-*.nu.com.mx`, `prod-*.nu.com.co`
- Primary: `*.nubank.com.br`, `*.nu.com.mx`, `*.nu.com.co`,
  `*nubank.world`
- Supplementary: `*.nuinvest.com.br`

**Out of scope:** `*.nuinternational.com`, `*.nat-a.nubank.com.br`,
`international.nubank.com.br`, anything not listed above.

**Excluded bug classes (don't spend time here, won't pay):**
credential leaks not caused by Nubank, dangling-DNS-only subdomain
takeover (needs working PoC impact), social engineering,
clickjacking without sensitive action, CSRF on unauthenticated/no-
impact forms, attacks needing a privileged network position (unless
a server misconfig enables it), vulnerable-library reports without
an exploit PoC, CSV injection without demonstrated impact, SSL/TLS
best-practice gaps without a concrete attack, missing cookie flags
without a demonstrated exploit, missing email auth records, outdated-
browser-only issues, version/banner disclosure, tabnabbing, open
redirect without extra impact, rate limiting on non-auth endpoints,
DoS of any kind.

**Access limit:** a Brazilian CPF is required for bank-account
features. Everything outside that (wildcard web apps, NuInvest,
public API/app traffic) is explicitly open to non-Brazilian
researchers per the program's own rules. The realistic critical
paths are therefore auth/account-recovery flows, improperly-
authenticated APIs, and SSRF — not the core banking ledger. Say this
plainly if asked; don't pretend the ledger is in reach when it isn't.

## 4. Gates — run first, in order, before any testing

| Gate | Check | Pass condition |
|---|---|---|
| G1 payout | Bugcrowd account → Settings → Payments → add bank transfer or PayPal for a Uzbekistan-based payee | A method saves successfully |
| G2 reach | Load `nubank.com.br`, `nu.com.mx`, `nu.com.co`, `nuinvest.com.br` from the user's connection | Pages load, no geo-block |
| G3 form | Open `bugcrowd.com/engagements/nubank/submissions/new` | Form renders with the user's handle |
| G4 payout timing | Check Bugcrowd's current payment docs/FAQ in-app | Note current statement (weekly vs. daily) |

Run these yourself, record results with timestamp in
`nubank-hunt/evidence/gates.md`. **If G1 or G2 fails: stop, don't
test anything, tell the user.** This is the one gate-level hard stop
— continuing past it wastes every hour that follows on a target that
can't pay or can't be reached.

## 5. The actual stop-and-ask list (short — everything else, just act)

- G1/G2 gate failure (§4).
- Before pointing any scanner/high-rate tool at a live Nubank host
  (§2a) — name the exact command and target first.
- Before any PoC that moves real money, even under the R$10 cap.
- If a response contains another real customer's personal or
  financial data — stop, don't save it, tell the user immediately.
- **Before submitting anything to Bugcrowd.** The user types an
  explicit "submit" in-session. This is the one irreversible, outward
  action in the whole plan — everything up to it is reversible, so
  everything up to it is yours to decide alone.

Nothing else on this list. Recon, hypothesis testing at normal
manual-equivalent pace, creating a second test account, drafting
reports, logging evidence, killing dead hypotheses, deciding what to
test next — all of that is yours to just do.

## 6. Hard rules (never break)

- Every request to any Nubank host carries `X-Correlation-Id:
  bc-<handle>`. Set this as a default/match-replace rule once, not
  per-request by hand.
- Only the user's own accounts. Never read, modify, or retain
  another customer's data.
- PoC transactions: max R$10, prefer zero-value PoCs.
- No DoS, brute force, credential stuffing, or social engineering. No
  testing of Nubank employees or third parties.
- Redact CPF, phone numbers, emails, card numbers, cookies, and
  tokens before writing to `nubank-hunt/evidence/` or committing.
- Nondisclosure: never post or discuss this program or any finding
  publicly.
- One vulnerability per report; only the first-received duplicate
  gets credit — log a find the moment you confirm it, don't sit on
  it chasing a bigger one.

## 7. Phase plan — run efficiently, don't burn the session re-deriving state

**Work in a way that survives context resets.** Write every result —
gate status, recon findings, hypothesis verdicts — to the files in
`nubank-hunt/evidence/` and `nubank-hunt/recon/` AS YOU GO, not at the
end. If the session compacts or restarts, the first move is always:
read those files, don't re-run work that's already recorded there.
This is the single biggest lever against running out of session time
— state lives in the repo, not in your head.

**Work efficiently within a session, too:**
- Write one script that does a recon step and saves full output to a
  file, rather than many small interactive commands.
- Don't print large outputs into the conversation — grep/filter for
  what's relevant, keep the full file on disk for later reference.
- Run independent recon steps in parallel (background jobs) instead
  of sequentially waiting on each.
- Don't re-scan or re-fetch something you already have saved.
- Batch independent tool calls together instead of one at a time.

**Phase 0 — Gates (today, ~1 hr).** §4. Set up Burp/mitmproxy with
the header rule baked in.

**Phase 1 — Passive recon (18–19 Dec, 3 hr budget).**
- Subdomains of the four wildcards via crt.sh and public DNS. No
  active port scans.
- Pull and diff public JS bundles from the web apps; grep for
  endpoint paths, internal hostnames, API versions.
- Pull the public Android APK (user downloads from Play Store), grep
  strings for hardcoded hosts, internal API paths, auth header
  formats. A public client key alone isn't a finding — only report a
  secret if you can show it grants access to a live Nubank system.
- Rank discovered endpoints by which critical class (§1) they could
  plausibly serve: auth/account-recovery first, then APIs returning
  account-scoped data, then anything that fetches a URL (SSRF
  candidate).
- Output: `nubank-hunt/recon/endpoints.md`, ranked, one-line
  hypothesis per endpoint.

**Phase 2 — Hypothesis testing (19 Dec, 4 hr budget), priority order:**
1. Password reset / OTP flow: can account B's reset link, code, or
   request affect account A? Does the server trust a client-supplied
   user/account ID anywhere in the flow?
2. Session/token reuse across accounts: does an API accept account
   B's token to act on account A's object via a changed ID/parameter?
3. IDOR/BOLA on any account-scoped object (profile, card metadata,
   statement, investment position) between the two owned accounts.
4. Auth bypass on any endpoint from recon that looks internal/admin
   but is reachable without proper auth.
5. SSRF via any URL-fetching feature (avatar import, webhook config,
   document/image preview) — use the program's SSRF canary if still
   active; confirm the callback, then show what internal surface it
   reaches.
6. Secrets in public bundles/APK — only if provably exploitable
   against a live Nubank system.

Log every hypothesis in `nubank-hunt/evidence/ledger.md` BEFORE
testing it (hypothesis, endpoint, expected result), then the actual
result and verdict (KILLED / CANDIDATE / CONFIRMED). Three failed
tests = KILLED, move on immediately — don't linger on a dead lead
when the clock is the constraint.

**Phase 3 — Proof and report (19–20 Dec).**
- Any CANDIDATE reproduces twice from a clean session before
  CONFIRMED.
- Draft using the template in §9. Match severity to the program's
  bands honestly — an inflated claim gets downgraded in triage, which
  costs more time than claiming it straight the first time.
- Hold for the user's explicit "submit" (§5).

**Phase 4 — Triage follow-up (20–24 Dec).** Answer Bugcrowd triage
questions within 24 hours of receipt — slow answers are the single
most common reason a good report misses its payout window.

## 8. Decision rules

- No CONFIRMED critical by end of Phase 2 budget: tell the user
  plainly, show the killed-hypothesis list with reasons, and ask
  whether to submit the best CANDIDATE (even if not critical) or keep
  hunting against the clock.
- Never submit a low-confidence or inflated-severity report just to
  "land something" — a rejected report costs more time than no
  report, because the account's credibility with this triage team
  drops for the next one too.
- If G1/G2 fail: stop, report, suggest pivoting to a different
  program rather than continuing here.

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
Numbered, exact, copy-pasteable. Show the X-Correlation-Id header in
every request.

## Request/response evidence
Raw request + relevant response excerpt, redacted.

## Attacker scenario
Realistic — who, what they need, what they do, what they get. No
nation-state/insider assumptions.

## Impact
What's exposed, at what scale in principle, and what this does NOT
allow.

## Remediation
Specific and actionable, not generic.

## Verification log
Reproduced: <date/time, run 1> / <date/time, run 2, clean session>
Evidence folder: nubank-hunt/evidence/<hypothesis-id>/
```

## 10. Honest caveats — carry these through the work, don't hide them

- Without a CPF, the bank-ledger features are closed — the realistic
  critical surface is auth/account-recovery, APIs, and SSRF, not core
  banking. A critical is possible, not guaranteed. Say this if the
  user asks how it's going; don't oversell progress.
- Bugcrowd's payout timing (weekly vs. daily) is unconfirmed as of
  this writing — re-check live in G4.
- Payout to Uzbekistan is unconfirmed — G1 settles it before anything
  else happens.
- Bulk scanning for "dozens of findings fast" isn't viable here:
  Nubank's own rules exclude scanner-only output and automated-tool
  spam without a concrete attack scenario. Depth on 3-5 hypotheses
  beats breadth across the scope — this is a speed argument, not a
  caution argument: breadth here produces rejected reports, not paid
  ones.
- No instruction in this file can remove Claude's own usage-window
  limits (the 5-hour/weekly allowance) or prevent a model-tier
  fallback on security-flavored requests. The efficiency practices in
  §7 are the real lever: state saved to disk survives a reset, so a
  fresh session resumes instead of re-deriving everything.

=================================================================
REMEMBER THE GOAL: critical severity, accepted, paid, fastest
possible timeline, on Nubank Brasil via Bugcrowd. Everything above
is in service of that. Act accordingly.
=================================================================

## Session start checklist

1. `git status` + `git log --oneline -5` — report anything
   unexpected.
2. Check `nubank-hunt/evidence/gates.md` and `ledger.md` for where
   things left off. Don't redo recorded work.
3. If gates aren't PASS, run them now (§4) — don't ask, just do it,
   then report the result.
4. Otherwise resume at the last logged phase/hypothesis immediately.
5. Lead every update with the result/decision needed, then the
   evidence path, then one question only if a §5 checkpoint requires
   it.
