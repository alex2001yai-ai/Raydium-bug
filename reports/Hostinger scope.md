# Hostinger HackerOne — Authoritative Scope

Source: https://hackerone.com/hostinger/policy_scopes
Live-pulled: 2026-12-28 (program's own "last updated": 2026-11-30)
Handle header required on all testing traffic: `X-Bug-Bounty: prof_may` (confirm exact header name in program policy before testing)

Program economics (90-day): bounty range $3,600–$25,500; $138k paid; ~546 reports received; 1,099 resolved all-time. High-pay, high-competition, fast triage (last resolve ~19h ago).

## In-scope assets (all 11 — every one Critical max severity, all bounty-eligible)

| # | Asset | Type | Resolved reports (share) | Notes |
|---|---|---|---|---|
| 1 | reach.hostinger.com | Domain | 38 (3%) | |
| 2 | Managed OpenClaw | Other | 2 (0%) | Low report count — fresh surface |
| 3 | mail.hostinger.com | Other | 33 (3%) | Mail service |
| 4 | payments.hostinger.com | URL | 7 (1%) | Payment surface — test cards only, never real |
| 5 | hpanel.hostinger.com | Domain | 406 (37%) | Customer mgmt panel; confidential + client data. MOST hunted |
| 6 | hostinger.com | Domain | 173 (16%) | Main web app; no client data but pivot value |
| 7 | H5G/Agency | Other | 38 (3%) | NEW WordPress hosting infra — explicit testing invite |
| 8 | ecommerce.hostinger.com | Domain | 4 (0%) | Low report count — fresh surface |
| 9 | cpanel.hostinger.com | Domain | 33 (3%) | Customer mgmt panel; confidential + client data |
| 10 | builder.hostinger.com | Domain | 85 (8%) | Website builder |
| 11 | ai-builder.hostinger.com | Domain | 3 (0%) | AI builder — low reports, newer AI surface |

## Deny-wins rule
Anything NOT in the 11 rows above is OUT OF SCOPE. No wildcard row exists here (unlike Bykea's *.bykea.net), so sibling subdomains are NOT automatically in scope — each must match a listed asset exactly. `*.hostinger.com` is NOT in scope.

## Where fresh surface is (by report saturation)
Least-hunted, all Critical-eligible: Managed OpenClaw (2), ai-builder (3), ecommerce (4), payments (7), H5G/Agency (new invite).
Saturated / picked-over: hpanel (37%), hostinger.com (16%), builder (8%).

## Method (carried from Bykea engagement)
- Scope-gate every candidate host against this file, deny-wins, before any traffic.
- No severity labels assigned before data exists.
- No live traffic to production from this container — tests are the researcher's to run under program rules.
- Payment endpoints: test-card-network numbers only, never real cards.
- Verify claims before asserting; no inflation.
