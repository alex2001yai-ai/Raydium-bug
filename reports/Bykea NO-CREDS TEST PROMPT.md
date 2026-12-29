I am an authorized bug bounty researcher on HackerOne (handle: prof_may) testing the Bykea program (https://hackerone.com/bykea). I need you to help me run the following tests. ALL of these require NO login credentials — they are infrastructure reachability checks on in-scope assets.

IMPORTANT RULES FOR EVERY REQUEST:
- Add header: X-Bug-Bounty: prof_may
- Stay under 5 requests per second
- These are all in-scope under the *.bykea.net wildcard
- Do NOT modify, delete, or write anything — read-only checks only

---

## TEST 1: Kong Admin API on tomoe.bykea.net (Critical if exposed)

Bykea's scope table says tomoe.bykea.net is a "Kong API Gateway serving as the backend gateway for all mobile application traffic." Kong's Admin API listens on port 8001 (HTTP) or 8444 (HTTPS) by default. If exposed, it gives full control over all routing. Zero resolved reports on this asset ever.

Run these one at a time:

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://tomoe.bykea.net:8444/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" http://tomoe.bykea.net:8001/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://tomoe.bykea.net:8444/status --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://tomoe.bykea.net/ --connect-timeout 10
```

WHAT TO LOOK FOR:
- If port 8001 or 8444 returns a JSON response with Kong version info or route listings → CRITICAL. Screenshot everything.
- If /status returns JSON with server info → CRITICAL.
- If connection refused or timeout → Admin API is not exposed. Move on.

---

## TEST 2: Legacy dispatch panel — dis.bykea.net (Critical if alive)

Internet Archive confirms this was a dispatch back-office panel (2017-2019) with partner management, live tracking, attendance, and search. Served over plain HTTP port 80. If still alive, it's an orphaned admin surface.

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://dis.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" http://dis.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://dis.bykea.net/login --connect-timeout 10
```

WHAT TO LOOK FOR:
- Any HTTP response (even a login page) means the host is alive → screenshot it
- A login page without rate limiting or with default credentials → High to Critical
- If it shows /live_partners, /search, /addpartner without auth → CRITICAL
- Connection refused / no DNS → dead, move on

---

## TEST 3: CNIC search endpoint — bss2.bykea.net (Critical if alive and unauthed)

Internet Archive confirms bss2.bykea.net had a /cnic-search/{national-id} endpoint (2018-2019). CNIC is Pakistan's national ID. If alive and unauthenticated, it's a national-ID-to-PII oracle.

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://bss2.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" http://bss2.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://bss2.bykea.net:8443/ --connect-timeout 10
```

WHAT TO LOOK FOR:
- Any response = host is alive → screenshot. DO NOT send a real CNIC number.
- If the root returns a page or API info → note it
- Connection refused / no DNS → dead, move on

---

## TEST 4: Video service — video.bykea.net (High-Critical depending on content)

Certificate transparency confirms this host was provisioned September 2026. Not in scope table but covered by *.bykea.net wildcard. Function unknown — could be KYC video, safety recordings, or marketing CDN.

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://video.bykea.net/ --connect-timeout 10
```

```
curl -s -i -H "X-Bug-Bounty: prof_may" https://video.bykea.net/ --connect-timeout 10 2>&1 | head -20
```

WHAT TO LOOK FOR:
- Any response headers or body that reveals what the service does
- Directory listing or file access without auth → HIGH+
- Connection refused / no DNS → move on

---

## TEST 5: Orphaned internal services (High-Critical if alive)

These hosts were found via Internet Archive and certificate transparency. All in scope via *.bykea.net wildcard.

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://api-talos.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://belaz.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://betadispatch.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://betadispatch-backend.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://boleelagao.bykea.net/ --connect-timeout 10
```

WHAT TO LOOK FOR:
- Any host that responds (not connection-refused/timeout) is a live orphaned service → screenshot
- api-talos is the service behind a previous Critical bounty (H1:3085742) — if alive, check /talos/api/v1/ paths
- Any JSON API response, error page with stack trace, or debug info → HIGH+

---

## TEST 6: Staging/test wildcard — *test*.bykea.net (High-Critical if exposed)

Bykea's scope table lists *test*.bykea.net as Critical max severity with zero resolved reports ever. Staging environments often have weaker security.

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://test.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://apitest.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://staging-test.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://loadboardtest.bykea.net/ --connect-timeout 10
```

WHAT TO LOOK FOR:
- Any live response → screenshot. Staging hosts often have debug mode, default passwords, or real data
- If a login/dashboard appears → HIGH (note whether it requires credentials or not)

---

## TEST 7: Google Places proxy — googleplace*.bykea.net (High if proxying without auth)

Bykea uses Google Maps Platform (confirmed by Google's own case study). This proxy sits between the app and Google's API. Zero resolved reports ever.

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://googleplace.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://googleplaces.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://googleplace-api.bykea.net/ --connect-timeout 10
```

WHAT TO LOOK FOR:
- If it proxies a Places/geocoding request without requiring auth → attacker can run up Google Cloud billing on Bykea's key → HIGH
- If it returns a Google API key in any response or error → HIGH

---

## TEST 8: Financial ops service — kronos*.bykea.net (High-Critical if exposed)

Scope table says kronos "manages invoicing functionalities and financial operations." Zero resolved reports ever.

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://kronos.bykea.net/ --connect-timeout 10
```

```
curl -s -o /dev/null -w "%{http_code}" -H "X-Bug-Bounty: prof_may" https://kronos-api.bykea.net/ --connect-timeout 10
```

WHAT TO LOOK FOR:
- Any response = live financial service → screenshot
- API documentation, Swagger/OpenAPI pages, or unauthenticated data → CRITICAL

---

## AFTER TESTING

Report back with:
1. Which hosts responded (HTTP status code for each)
2. What the response looked like (headers, body preview)
3. Screenshots of anything that responded

I will write the HackerOne submission reports based on your results.

REMINDER: Do NOT:
- Send more than 5 requests per second
- Try to brute force any login
- Send real CNIC numbers or personal data
- Access, modify, or delete any data
- Test anything on *.bykea.dev or *.bykea.cash (out of scope)
