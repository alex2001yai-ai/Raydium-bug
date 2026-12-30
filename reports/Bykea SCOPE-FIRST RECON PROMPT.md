You have bb-methodology, /scope, and claude-bughunter:recon skills. I am an authorized HackerOne researcher (handle: prof_may) on the Bykea program. Do the following IN ORDER and STOP at any gate that fails. Do not infer, do not pre-assign severity, do not walk past root until told to.

## GATE 0 — Establish authoritative scope (do this before anything else)

Do NOT trust any hostname list in this prompt as in-scope. The candidate list below is unverified input, not a scope claim.

1. Pull Bykea's LIVE scope from the program page (hackerone.com/bykea → Scope tab). The scope table is client-rendered, so use whatever authenticated/API method your tooling has to get the real structured asset list — not a plain fetch, not Wayback, not CT logs, not any pasted summary.
2. Write the result to scope.md as the source of truth, with the retrieval date. If you cannot deterministically retrieve the live scope table, STOP and tell me — do not proceed on an inferred scope.

## GATE 1 — Deny-wins scope check on each candidate

Run /scope against each hostname below. Deny-wins: anything /scope does not affirmatively confirm as in-scope is DROPPED, no exceptions. Report a table: hostname | /scope verdict | reason.

Flag explicitly: several of these are only *inferred* to be covered by a `*.bykea.net` wildcard and were never listed in any scope table. Treat wildcard-coverage inference with suspicion — if /scope + the live scope.md don't confirm the wildcard genuinely covers that exact subdomain, drop it.

Candidate hostnames (UNVERIFIED — for /scope to adjudicate, not to assume):
- tomoe.bykea.net
- kronos.bykea.net
- dis.bykea.net
- bss2.bykea.net
- video.bykea.net
- api-talos.bykea.net
- belaz.bykea.net
- betadispatch.bykea.net
- betadispatch-backend.bykea.net
- boleelagao.bykea.net
- test.bykea.net / apitest.bykea.net / loadboardtest.bykea.net
- googleplace.bykea.net

## GATE 2 — Root reachability ONLY, for scope-confirmed hosts only

For ONLY the hosts that cleared Gate 1, do a minimal reachability check — root path only:

- Method: GET, root path `/` only. Do NOT request `/login`, `/live_partners`, `/addpartner`, `/search`, `/cnic-search/...`, admin paths, or any functional endpoint. Those are auth-behavior probes, not connectivity, and need a separate decision after we see the root data.
- Header on every request: `X-Bug-Bounty: prof_may`
- Rate: under 5 requests/second, sequential.
- Capture: HTTP status code, response headers, and the first ~500 bytes of body. Nothing more.

## GATE 3 — Report raw data, no interpretation

Report a plain table: hostname | status code | notable headers (Server, Via, any gateway banner) | body preview.

Do NOT assign severity. Do NOT write "critical if", "this means", or predict a vulnerability. Just the raw observations. We decide next steps together after seeing real data, scored against Bykea's actual published reward table — not before.

If any gate fails or any host is unreachable, say so plainly. Do not fabricate or infer a result you did not observe.

---

ANSWER TO "should /scope run first": Yes. Gate 0 and Gate 1 above ARE that step, and nothing downstream runs until they pass. If Gate 0 can't deterministically pull live scope, stop there and report back — that's the correct outcome, not a blocker to work around.
