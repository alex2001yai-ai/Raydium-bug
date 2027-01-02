Follow-up recon, Bykea program, handle prof_may. Scope is already settled: tomoe.bykea.net is confirmed in-scope (it fell under the *.bykea.net wildcard row and your engine/scope.py pass marked it IN-SCOPE on 2026-12-30). So no new scope gate — this is a narrow port-reachability check on an already-confirmed host.

## Context (not an instruction to interpret ahead of data)
Earlier root check on tomoe.bykea.net:443 returned a Cloudflare 403 edge block. Kong's control-plane Admin API, if present, listens on different ports (8001 plaintext, 8444 TLS) that are NOT necessarily behind the same Cloudflare proxy. This checks only whether those ports answer at root. Nothing beyond root `/`.

## The check — root path only, two ports

Sequential, under 5 req/sec, header `X-Bug-Bounty: prof_may` on every request. Request only `/`. Do NOT request Kong admin routes (`/services`, `/routes`, `/plugins`, `/consumers`, `/status`, etc.) — if root answers with something other than a WAF block or a timeout, STOP and report it; walking admin routes is a separate decision we make after seeing root.

```
curl -s -i --connect-timeout 10 -H "X-Bug-Bounty: prof_may" http://tomoe.bykea.net:8001/
```

```
curl -s -i --connect-timeout 10 -H "X-Bug-Bounty: prof_may" https://tomoe.bykea.net:8444/
```

(If 8444 fails TLS verification, note that it failed verification — do NOT add -k / --insecure, just report the TLS error.)

## Report — raw only

Per port: status code (or the connection error, e.g. timeout / connection refused / TLS failure), response headers, first ~500 bytes of body. No severity, no "this means", no vuln prediction. Just what the ports returned.

Three plausible shapes, named here only so you report precisely — not to steer the verdict:
- connection refused / timeout (port closed or filtered)
- a Cloudflare / WAF block page (edge-shielded like 443)
- an actual service response at root

Whichever it is, report it raw. We judge it together after.
