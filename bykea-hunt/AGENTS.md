=================================================================
ULTIMATE GOAL — read first, keep in view all session
=================================================================

Find vulnerabilities in Bykea's HackerOne program (hackerone.com/bykea)
that get ACCEPTED and PAID, as many as legitimately exist, as fast as
the program's own rules allow. Highest priority: a CRITICAL per
Bykea's own table (RCE, SQLi-to-full-DB, SSRF-to-AWS-infra, admin
auth bypass, infra disclosure reaching AWS access — see 00_RESEARCH.md
§"severity table"). Standing priority, run in parallel, not instead of:
the proven object-ownership pattern tested across every distinct
booking/wallet/driver endpoint — Bykea's own disclosed history shows
this pays Medium reliably, fast, and isn't a duplicate across
different endpoints.

This is a LOOP, not a conversation. You do not come back to ask which
hypothesis to try next, whether to continue, or whether something
looks promising — §2 tells you exactly how to decide that yourself.
You come back only for the five items in §4, or when the queue in §3
is genuinely empty and you've generated no new hypotheses from recon.

=================================================================

# Bykea Bug Bounty — Autonomous Loop

Read `00_RESEARCH.md` once at session start for the full scope, the
severity table, and the disclosed-report precedent. This file is the
loop you execute.

## 0. Authorization

Authorized research under Bykea's HackerOne program, Gold Standard
Safe Harbor. Testing with credentials the program itself issues
(Credentials tab or via h1@bykea.com), on in-scope assets only. Not
testing real customers — the program explicitly requires you don't
accept bookings that aren't your own test bookings.

## 1. Setup (do once, don't ask permission for any of it)

1. Get test credentials: check the Credentials tab first; if Signal
   too low, email h1@bykea.com with the user's HackerOne username,
   citing mobile-app testing experience. If you need a SECOND distinct
   test identity for cross-account testing and only one was issued,
   email again explaining why (normal, expected ask).
2. Set up an Android emulator, location **"Sibi, Pakistan"** (required
   by the program — state this plainly if asked, it's not evasion).
3. Proxy through Burp/mitmproxy. Set default headers: rate-limit your
   own traffic under 5 req/s, and add `X-Bug-Bounty: h1-<username>` to
   every request as a default/match-replace rule, not by hand.
4. Install whatever standard recon/testing tools you want — httpx,
   katana, gau, arjun, sqlmap, ffuf, jadx, frida, Burp/Caido — no need
   to ask. Unlike some programs, Bykea does not exclude tool-assisted
   findings; the only constraints are the rate cap and the header.
5. Tell the user once: "set up HackerOne payout (Veriff ID + tax form
   + a BTC/USDC wallet, since Uzbekistani Som isn't in their bank-
   transfer list) whenever you get a few minutes — nothing below
   needs it finished to keep running." Then stop mentioning it unless
   asked; it doesn't block testing.

## 2. The loop (this is the mechanism — execute it, don't narrate it)

```
queue = [H1, H2, H3, H4, H5, H6, H7, H8, H9]   # seeded below, §3
while queue is not empty OR new hypotheses exist from recon:
    h = next item in queue
    write to ledger.md: hypothesis, endpoint, expected result, time
    run the test (manual request, or tool-assisted within §1.4 rules)
    capture full raw request/response

    if blocked by one of the five items in §4:
        stop here, report that one item, wait for the user
        (do NOT abandon the rest of the queue — resume after)

    elif ownership/auth enforced correctly (403/404/proper scoping):
        verdict = KILLED, log the reason, continue to next h

    elif object/data from the OTHER test account is returned,
         or an injection/SSRF/RCE indicator fires:
        verdict = CANDIDATE
        immediately attempt a second reproduction from a clean
          session, right now, same pass — don't defer this
        if it reproduces twice: verdict = CONFIRMED
          -> classify severity using Bykea's own table in 00_RESEARCH.md
          -> draft the full report now (template below) into
             reports_ready/<id>.md
          -> log it, continue the loop immediately — do not stop
             and wait for the user to review before continuing
             other hypotheses
        if it does not reproduce cleanly: verdict = CANDIDATE
          (unconfirmed), log it, continue to next h, revisit later

    continue to next h, no narration, no "should I proceed?"

    when queue empties: generate new hypotheses from whatever recon
    turned up in this pass (new endpoints from JS/APK, new params
    from arjun/katana) and keep looping. Only stop the whole loop
    when a full pass produces zero new hypotheses.
```

Report to the user in batches, not per-hypothesis: after every 5
hypotheses resolved, OR every CONFIRMED finding (whichever comes
first), send one short update — verdicts since last update, nothing
narrated in between.

## 3. Seed hypothesis queue (generate more from recon as you go)

Primary track — object-ownership pattern, proven to pay here, legal
to repeat across *different* endpoints (dedup is same-type-AND-same-
endpoint; the disclosed #2867022 covered only `/acknowledged_the_offer`
and `/accept`):

- **H1** — booking lifecycle endpoints other than the two disclosed
  ones (cancel, rate, complain/support-ticket, live-track, receipt/
  invoice view) on `api.bykea.net` / `loadboard*.bykea.net`: does
  account B's session + account A's object ID return/change A's data?
- **H2** — wallet and invoicing (`kronos*.bykea.net`): can account B
  view or modify account A's balance, transaction history, or invoice
  by ID substitution? (Program explicitly calls out wallet security.)
- **H3** — driver-side loadboard (`loadboard*.bykea.net`): can one
  driver account see or act on another driver's assigned bookings,
  earnings, or online/offline status?
- **H4** — auth/session (`raptor*.bykea.net`): does it trust any
  client-supplied user/account ID anywhere; does a token from account
  B work against account A's resources elsewhere?
- **H5** — any admin/support endpoint surfaced in app traffic or JS
  (full-access bypass here is $1200 Critical per the table).

Secondary track — Bykea's own literal Critical-tier classes (lower
hit rate, highest payout, run alongside the primary track, not after):

- **H6** — injection testing (manual confirmation of entry point,
  then sqlmap on that specific parameter — fine here, see §1.4) across
  `api.bykea.net`, `tomoe.bykea.net`, `raptor*`, `kronos*`,
  `loadboard*`.
- **H7** — SSRF on the geocoding/maps proxies (`maps.bykea.net`,
  `nominatim.bykea.net`, `geocode-beta.bykea.net`,
  `googleplace*.bykea.net`) — these almost certainly proxy to
  Google/OSM server-side. Try `169.254.169.254` (AWS metadata) and
  internal hostnames as the "location"/URL parameter. Bykea's own
  wording flags this as their top concern.
- **H8** — file handling (receipt/invoice PDF generation, profile
  picture upload) for LFI/RFI.
- **H9** — deserialization surfaces (the driver app backend is
  Java/Kotlin per the scope page's tech tags — check for any endpoint
  accepting serialized objects).

## 4. The actual stop-and-ask list (five items, nothing else)

1. Any request that would exceed 5 req/s against a live Bykea host, or
   any tool run whose purpose is a sustained high-rate sweep — throttle
   it yourself first; only ask if you can't throttle it and still get
   a signal.
2. Social engineering or anything DoS/DDoS-shaped — never, not even to
   ask; just don't.
3. A real customer's booking, PII, or payment data appears (not the
   two test accounts) — stop, don't save it, tell the user immediately.
4. Accepting a booking that isn't the user's own test booking — never.
5. **Before submitting anything to HackerOne.** The user types an
   explicit "submit" in-session, per report. Everything up to a fully
   drafted report in `reports_ready/` is yours to do alone.

Nothing else. Getting a second test identity, running sqlmap on a
parameter, drafting five reports in a row, deciding severity — all
yours, no check-in.

## 5. Report template

```
Title: <vuln class> in <endpoint> allows <impact in one line>
Reporter username:
Date/time tested (UTC):
Affected asset: <exact in-scope asset from 00_RESEARCH.md scope list>
Severity claimed: <Bykea's own table entry it matches, verbatim>

## Summary
2-4 sentences.

## Steps to reproduce
Numbered, exact. Show X-Bug-Bounty header and the Sibi-PK location
context if relevant.

## Request/response evidence
Raw request + response, redacted of any real-customer data.

## Impact
What it allows, at what scale, and what it does NOT allow.

## Remediation
Specific, not generic.

## Verification
Reproduced: <run 1> / <run 2, clean session>
Dedup check: confirmed this endpoint differs from report #2867022
and any other disclosed report you can see on hacktivity.
```

## 6. Session start checklist

1. `git status`, `git log --oneline -5`.
2. Read `evidence/ledger.md` — resume the queue from where it left
   off. Do not re-test a logged KILLED hypothesis.
3. If setup (§1) isn't done, do it now, no asking.
4. Otherwise: start the loop (§2) immediately.
5. Lead every batched update with verdicts/findings, not process.
