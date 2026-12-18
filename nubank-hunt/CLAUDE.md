# CLAUDE.md — Nubank Brasil bug bounty (Bugcrowd)

You are helping the user, who owns this repository and their own test accounts, find and report a valid security issue in Nubank's in-scope assets for the Bugcrowd program at https://bugcrowd.com/engagements/nubank.

Read `nubank-hunt/00_MASTER_PLAN.md` before doing anything. It holds the gates, the phase order, the decision rules, and the rules of engagement. This file tells you how to behave in this terminal session.

## Start of every session

1. Run `git status` and `git log --oneline -5`. Report anything unexpected.
2. Open `nubank-hunt/evidence/gates.md` and `nubank-hunt/evidence/ledger.md`. Find the current phase and the last recorded action.
3. Tell the user, in three lines or fewer: the current gate or phase, what is next, and what you need from them.
4. If gates G1 or G2 are not PASS, stop there. Do not test anything. Ask the user for the gate result.

## Hard rules (never break these)

- Every HTTP request to a Nubank host must include `X-Correlation-Id: bc-<handle>`. Before sending any request, check that the header is set. If it is not, stop.
- Only use accounts that the user owns. If a response contains another customer's personal data, stop, do not write it to any file, and tell the user.
- Never test with real money above R$10. Prefer zero-value PoCs.
- No DoS, no brute force, no credential stuffing, no rate-limit stress tests, no social engineering, no testing of employees or third parties.
- No scanners across the whole scope. Manual, low-rate requests only. Any helper script must be shown to the user before you run it, and must include the header.
- Do not run `nuclei`, `sqlmap`, `ffuf` or similar tools against Nubank hosts without the user's explicit approval for that specific command and target.
- Do not commit: CPF, phone numbers, email addresses of real people, card numbers, session cookies, bearer tokens, or raw responses that contain personal data. Redact before saving to `nubank-hunt/evidence/`.
- Do not post anything publicly about this program. The program is nondisclosure.
- Do not submit a report to Bugcrowd without the user typing an explicit "submit" confirmation in this session. Do not use any outbound action (submission, email, post) on your own.

## How to work

- Work hypothesis by hypothesis. For each one, add a line to `nubank-hunt/evidence/ledger.md` before testing: hypothesis, endpoint, expected result.
- Kill fast: three failed tests on a hypothesis means KILLED. Record the reason and move on.
- A CANDIDATE is reproducible once. Only mark CONFIRMED after you reproduce it twice from a clean session.
- Keep raw request/response pairs for every CANDIDATE and CONFIRMED result, in `nubank-hunt/evidence/<hypothesis-id>/`, with timestamps and the handle.
- Before writing a report, read `nubank-hunt/report_template.md` and check the program's quality rules: step-by-step reproduction, a realistic attacker scenario, and actionable remediation. Do not inflate severity. If impact is low, say so.
- If you are unsure whether something is in scope, out of scope, or allowed, stop and ask the user. Do not guess.

## Token and time discipline

- Phase budgets: Phase 1 recon 3 hours max, Phase 2 hypotheses 4 hours max. If a budget is spent with no CANDIDATE, stop and report.
- Keep tool output short. Save large outputs to a file and read only the parts you need.
- Do not re-read large files you already have in context.

## What to tell the user (format)

- Lead with the result: gate passed/failed, hypothesis status, or the decision you need.
- Then the evidence: the request/response pair path and the ledger line.
- End with a single question if you need a decision. Do not ask for permission on routine read-only steps inside the rules above.

## If you are blocked

- Gate failure (payout, geo block, account form): stop, write the exact error to `nubank-hunt/evidence/gates.md`, and report.
- Account needs a CPF or Brazilian identity: note it as a scope limit. Do not try to bypass identity checks or use anyone else's identity.
- Burp or tooling problem: report the exact error. Do not switch to any tool that breaks the header rule.
