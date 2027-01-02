Check on CT-RESET (new hypothesis, never tested): password-reset token strength and lifecycle. **Correction, 2026-12-31:** the first version of this prompt pointed at `POST https://api.corporatetools.com/auth/forgot-password` directly. That was wrong — confirmed from the SDK's own `base_request_javascript.js`, every call through that REST API (forgot-password included) requires a JWT signed with a developer `SECRET_KEY`/`ACCESS_KEY` (`Authorization: Bearer <token>`), the same developer credential that needs emailing `api@corporatetools.com` for. A raw call without it just 401s — nothing arrives, not because of spam or timing. Use the **real client-portal website's own "Forgot password?" link** instead — the ordinary, no-API-key path any end-user uses, reached from the login page after finishing signup at `https://www.corporatetools.com/create-account/`. Everything below still works identically through that path; only the entry point changes. **Every single step acts only on the researcher's own account.** No second account, no cross-account comparison, no reference to any identity but your own, no internal-infrastructure targeting. `X-HackerOne-Handle: <handle>` on every request. Uses the account already created for CT-APEX, or a fresh one under the program's 3-account allowance.

## Step 1 — collect your own tokens (ordinary use, not a security test by itself)
On the real client-portal login page, click "Forgot password?" and submit your own test account's email through the actual website form (not a raw API call). Do this 3-4 times in a row, a minute or two apart. Each time, retrieve the resulting email and record the full reset link / token.

## Step 2 — the actual check: compare your own tokens to each other
Lay the 3-4 tokens side by side. Record:
- Length and character set (hex? base64? digits only? a JWT with three dot-separated segments?).
- Whether consecutive tokens show any relationship to each other — incrementing, timestamp-shaped, or otherwise patterned — versus looking like independent random noise.

This step is pure observation of values already delivered to your own inbox. Nothing is guessed or submitted yet.

## Step 3 — baseline: use one token as intended
Click one of your saved reset links and submit a new password through the real website's reset-password page. Confirm it succeeds and you can log in with the new password. This is just normal, intended use of the feature on your own account. (If you'd rather drive it directly: the page itself calls `POST https://api.corporatetools.com/auth/reset-password` with body `{"token": "<token>", "password": "...", "password_confirmation": "..."}` — the page handles whatever auth that call needs, so there's nothing extra to add; clicking through the UI is simpler and sufficient.)

## Step 4 — single-use check
Click that exact same link again (same now-used token) and try submitting a password again. Record whether it succeeds again or is rejected.

## Step 5 — expiration check
Take one of the unused links from Step 1. Wait at least a few hours (longer if practical), then click it and try to complete the reset. Record whether it's still accepted.

## Step 6 — only if Step 2 found a real pattern
Using the pattern observed across your own prior tokens, predict what the *next* token would be. Request one more reset for your own account, and check your prediction against the token that actually arrives, before trying it. If it matches, that confirms guessability — report this without needing to try it against `reset-password` at all; the prediction match alone is the proof.

## Report raw, no severity assigned
- **Step 2: tokens look like independent random noise, reasonably long:** say so plainly — this rules out the Critical/High tiers regardless of what Steps 4-5 find.
- **Step 2: any visible pattern (short length, limited charset, sequential-looking, timestamp-shaped):** quote the actual tokens (redact/rotate the password used) and describe the pattern exactly.
- **Step 4: replay succeeds:** confirmed token reuse — note the response.
- **Step 4: replay rejected (401/403/410/etc.):** clean negative — name the exact status.
- **Step 5: stale token still accepted:** note how long after issuance it still worked.
- **Step 5: stale token rejected:** clean negative — name the exact status and, if given, the stated expiry.
- **Step 6: prediction matches:** this is the headline result — report the exact pattern and the matching prediction.
- **Step 6: prediction doesn't match, or no pattern was found to predict from:** clean negative on guessability — the token's entropy held up.

Separately, and only while doing Step 1 normally, note whether repeated `forgot-password` requests for your own email ever get throttled/rate-limited — relevant only to how severe a confirmed weak-token finding would be, not to whether the bug exists.
