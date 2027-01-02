I am an authorized researcher on Abercrombie & Fitch's HackerOne bug bounty program (`abercrombie_fitch_bbp`). `abercrombie.com` is in scope, Critical ceiling. Motivated by a public App Store review (2024-03-22, "Data leak") describing unprompted items appearing in someone's cart — treat that as a lead for a specific test, not a confirmed bug (it's one old anonymous review, could easily be long since fixed, and the "data leak" framing in that review is likely an unrelated credential-reuse false-attribution — the only part worth testing is the cart-bleed behavior itself). Same two self-registered test accounts as AF-01 — reuse them if that test already set them up.

## Step 1 — header inspection (no account needed for this part)
Load the cart page and account page as a logged-in user and check the raw HTTP response headers (browser devtools Network tab, "Response Headers") for:
- `Cache-Control` — is it `private`/`no-store` (correct for personalized content) or `public`/missing (a red flag)?
- `Vary` — does it include `Cookie` or `Authorization` (correct — tells any cache to key on the session) or is it absent/narrow (red flag — a shared cache could serve one user's page to another)?
- `Age`, `X-Cache`, `CF-Cache-Status`, or any similar cache-indicator header — is this page actually being served from a cache layer at all?

Report these raw for both the cart page and the account/profile page, regardless of what they show.

## Step 2 — reproduction attempt, two accounts
1. Log in as Account A. Add one distinctive, unusual item to cart (something you'd notice immediately if it showed up elsewhere) — note the exact cart page URL.
2. From a **separate browser profile/incognito window with its own IP if easy (e.g. phone on cellular vs. laptop on wifi, or a VPN)** — this matters because a cache-bleed bug, if real, is more likely to surface across genuinely different network paths/cache nodes — log in as Account B and load the cart page.
3. Does Account B's cart show Account A's item? Try this a few times in quick succession (within seconds of each other), since cache-bleed bugs are often timing-dependent (a cache entry gets reused briefly before the correct per-user response replaces it).
4. Also try loading the cart page as Account B **immediately after** Account A adds the item (race-condition style — both requests within 1-2 seconds of each other), since this is the classic trigger pattern for this bug class.

## Report raw
- Headers show `Cache-Control: public` (or missing) + missing/narrow `Vary` on personalized pages, with evidence of an actual cache layer present (`X-Cache`/`CF-Cache-Status` etc.): real finding even without a successful cross-account reproduction — a cache-control misconfiguration on personalized content is reportable on its own, say so explicitly if reproduction didn't succeed but the headers are wrong.
- Cross-account bleed actually reproduced: strongest result — exact steps, timing, headers from both requests, screenshots.
- Headers correct (private/no-store, proper Vary) and no bleed reproducible after several attempts: clean negative — say explicitly this was tried multiple times with tight timing, not just once.

No severity assigned until the raw result is in — this could range from a low-impact caching nitpick to a real high-severity cross-account data exposure depending on exactly what's found.
