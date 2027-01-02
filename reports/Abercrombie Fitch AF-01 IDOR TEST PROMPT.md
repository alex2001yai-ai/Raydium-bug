I am an authorized researcher on Abercrombie & Fitch's HackerOne bug bounty program (`abercrombie_fitch_bbp`). `abercrombie.com` is in scope, Critical ceiling. Self-registration is explicitly sanctioned by the program's own rules, using a `@wearehackerone.com` email address — this isn't a workaround, it's how they say to test. Goal: check whether account-scoped data (saved address, wishlist, account profile) is reachable across accounts with no ownership check (IDOR).

## Step 1 — set up two accounts
Register two separate accounts on `abercrombie.com` (or `hollisterco.com` — same backend per the program's own note, pick one, don't test both to avoid a duplicate submission). Use two distinct `@wearehackerone.com`-style addresses if the site allows plus-addressing on your HackerOne-provided alias (e.g. `yourhandle+a@wearehackerone.com` / `yourhandle+a2@wearehackerone.com`); if the site rejects plus-addressing as invalid, you'll need two real distinct addresses instead — don't force it if it doesn't work cleanly.

Call them **Account A** and **Account B**.

## Step 2 — create identifiable data under Account A
Logged in as Account A, create something with its own ID/reference that you can later try to reach from Account B:
1. Add a saved address (easiest, no payment needed).
2. Add an item to a wishlist/favorites list, if the site has one.
3. If reachable without a real purchase, see if there's any order-history or quote/cart-sharing feature that generates an ID.

Note the exact URL or API call that loads each piece of data back (e.g. `GET /account/addresses/12345`, `GET /api/wishlist/67890`), and the ID value itself.

## Step 3 — try it from Account B
Log out, log in as Account B. With Account B's own session/cookies, request the exact same URL/API call using Account A's ID from Step 2 (not Account B's own ID). Do this for each resource type found in Step 2.

Check three things for each:
1. Does it return Account A's actual data?
2. Does it return a generic "not found"/403 (correctly scoped)?
3. Does changing only the ID (keeping Account B's own valid session) change the response at all, or is there some other check (e.g. a per-resource token, not just a sequential ID) preventing simple ID substitution?

## Report raw
- Account B successfully retrieves Account A's data via ID substitution: real IDOR, note exactly which endpoint(s), the exact request/response (redact nothing that matters, but don't paste real personal info beyond what you created yourself — it's all your own test data anyway).
- Properly scoped (403/404, or IDs aren't guessable/sequential): clean negative for that resource type — say which ones were tested and came back clean, don't just say "didn't work" vaguely.

No severity assigned until the raw result is in — IDOR severity depends heavily on exactly what data is exposed (address/profile data scores lower than anything payment-adjacent, if that's even reachable without a real card).
