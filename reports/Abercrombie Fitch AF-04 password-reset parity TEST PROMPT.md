I am an authorized researcher on Abercrombie & Fitch's HackerOne bug bounty program (`abercrombie_fitch_bbp`). `abercrombie.com` and `hollisterco.com` are both in scope, Critical ceiling. The program's own text states these two brands share the same underlying e-commerce architecture. Self-registration via `@wearehackerone.com` email addresses is explicitly sanctioned by the program as the researcher account method — this is not a workaround, it's the prescribed approach.

This test requires no CVE claims, no crafted payloads, no WAF bypass, and no contested authorization questions — it's normal use of a sanctioned flow on two self-registered accounts. Everything here is functional testing of how the application behaves during its own intended password-reset process.

## Step 1 — set up
Self-register one test account on `abercrombie.com` and one on `hollisterco.com`, using `@wearehackerone.com` addresses, per the program's sanctioned method.

## Step 2 — baseline the reset flow on both brands
On each brand, separately, trigger "Forgot password" for your own test account and capture:
1. The exact reset link/token format (length, character set, whether it looks random vs structured/decodable like a JWT).
2. Whether the token appears in the URL itself (GET-based reset links can leak via browser history, Referer headers, or shared/cached links) or only in a POST body after following a link.
3. The full round-trip time from request to email delivery.

## Step 3 — test token lifecycle (do this on BOTH brands, compare)
1. **Single-use enforcement:** complete one password reset successfully, then try reusing the exact same reset link/token a second time. Does it still work?
2. **Expiry:** check if the token/link has any visible expiry (decode it if it looks like a JWT; otherwise wait a reasonable interval — e.g. 24-48 hours if practical, or check for a stated expiry window in the email/UI) and test whether an expired token is actually rejected, not just visually stale.
3. **Rate limiting:** trigger "Forgot password" for the same account 5-10 times in quick succession. Does the brand throttle, CAPTCHA-gate, or silently keep sending new valid tokens (each of which would need to be separately invalidated)?
4. **Old-token invalidation:** request a reset twice without using either link. Is the first token now invalid once the second is issued, or do both remain live simultaneously?

## Step 4 — user enumeration check (secondary, lower severity, still worth recording)
Trigger "Forgot password" for an email address that does NOT have an account on each brand. Compare the response (message text, response time, HTTP status) against a real account's response. A detectable difference is a valid, reportable (if lower-severity) finding on its own.

## Step 5 — the actual comparison that matters
Lay the two brands' results side by side for every check in Steps 3-4. The hypothesis is specifically that **one brand enforces a control the other doesn't** — e.g. Hollister allows token reuse where Abercrombie doesn't, or Abercrombie rate-limits where Hollister doesn't. A clean parity result (both equally strict, or both equally permissive) is also a valid, useful outcome — just not an asymmetry-based finding.

## Report raw
- Any single-use/expiry/rate-limit failure found on either brand: strong finding on its own, ATO-relevant (ability to indefinitely reuse or brute-force a reset token is a direct account-takeover path) — report with exact requests/responses regardless of whether the sibling brand shares the gap.
- An asymmetry where one brand lacks a control the other has: report this explicitly as the interesting part — it's evidence of exactly the shared-architecture-but-uneven-hardening pattern this test was built to find, strengthens the write-up regardless of which brand is weaker.
- Full parity, no issues on either brand: clean negative, say so plainly — this is useful coverage, not a failed test.
