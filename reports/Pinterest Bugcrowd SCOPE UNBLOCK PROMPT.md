# Scope-unblock prompt — Pinterest Bugcrowd page (for a session with a real browser)

Paste the block below into a Claude Code session that has **Claude in Chrome** (or the built-in browser) connected — i.e. one running where you can approve a browser-extension/computer-use tool. The live page at `bugcrowd.com/pinterest` is client-side-rendered JavaScript; a plain automated fetch (what the research session has) gets back an empty shell with no content. A real browser renders it normally, which is the entire fix. This is read-only page reading — no testing, no submissions, nothing adversarial — so it needs nothing beyond normal web browsing.

---

```
Load the chrome-browser (or built-in-browser) skill first if one is listed for you, then use it
to open a real, rendered copy of Pinterest's bug bounty program page for research purposes.

TASK: Navigate to https://bugcrowd.com/pinterest in the connected browser.

- If the page requires a Bugcrowd login to show full scope/reward details, STOP and tell me —
  do not attempt to log in or create an account yourself. I'll log in myself if needed, or we'll
  work with whatever is visible logged-out.
- Once the page is loaded and rendered, read it (scroll as needed to reach every section) and
  extract the following, quoting exact text/figures/domain names rather than paraphrasing:

  1. FULL IN-SCOPE TARGETS TABLE — every domain, subdomain, mobile app (Android/iOS package
     name if shown), and API listed, with its category (website/API/mobile) and any per-target
     max reward or special note (e.g. "P1 only", testing restrictions specific to that target).
  2. FULL OUT-OF-SCOPE LIST — every explicitly excluded domain/subdomain/asset.
  3. REWARD TABLE — the complete payout structure by priority tier (P1 through P5), with the
     exact dollar range shown for each tier right now (not a promo/temporary rate unless you
     note it's a promo and give its expiry date too).
  4. RULES OF ENGAGEMENT — rate limits, any required test-account setup, any required
     identifying header or marker, geographic/IP restrictions, prohibited techniques (automated
     scanning, DoS, social engineering, physical testing, etc.), and anything about which
     accounts researchers may use.
  5. DISCLOSURE POLICY / SAFE HARBOR wording, and any stated response-time SLA.
  6. EXCLUDED / NOT-REWARDED VULNERABILITY CLASSES — the bullet list of findings marked
     out-of-scope-by-policy (self-XSS, missing security headers, clickjacking without impact,
     rate limiting, etc.) — capture this list in full, it's usually long.
  7. Whether `*.instapaper.com` currently appears anywhere in the scope or out-of-scope list
     (we believe Pinterest no longer owns Instapaper and expect it's gone, but confirm either way).
  8. Any mention of a SEPARATE mobile-app bounty path — e.g. Android findings additionally
     qualifying for Google's Play Security Rewards Program, or iOS findings for Apple's own
     program — and what that note says exactly.
  9. SUBMISSION REQUIREMENTS — what a report must include, whether Bugcrowd's VRT
     (Vulnerability Rating Taxonomy) is referenced for priority assignment.
  10. Any "last updated" date on the page or its policy, and whether the page shows the program
      as currently active/accepting submissions (vs. paused).

- Report back in clean markdown, organized under those 10 numbered headings, so it can be
  pasted directly into a research document. If any item isn't present on the page, say
  "not shown" rather than guessing or filling from general Bugcrowd knowledge.
- Do nothing else on the site — no account creation, no submitting anything, no navigating
  beyond this program's own scope/policy page and its directly linked sub-sections (e.g. a
  separate "Targets" or "Rewards" tab on the same program, if the page has one).
```

---

Once you have that output, send it back (paste it into our conversation, or drop it in this repo) and I'll fold it straight into `Pinterest Bugcrowd vulnerability hypotheses.md` as the confirmed Step 1 baseline, replacing the "reconstructed from secondary sources" caveat with real data.
