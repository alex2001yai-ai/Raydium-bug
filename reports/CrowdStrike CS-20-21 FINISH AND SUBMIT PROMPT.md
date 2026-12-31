Finishes CS-20/21 and gets `CrowdStrike SSRF SUBMIT DRAFT.md` to literal submit-ready state. CS-20 (unauthenticated SSRF via hybrid-analysis.com's URL-submission widget) was already confirmed live once, but the draft still has an unfilled placeholder where the real raw evidence should be, and CS-21 (the follow-up that decides whether severity stays Medium or escalates) was written but never run. Everything below is browser + webhook.site only — no coding, no AI execution needed. Safety boundary, same as the original CS-21 file: redirect/scheme tests target **only infrastructure you control**, never CrowdStrike's internal ranges or cloud metadata.

## Step 0 — check whether the original evidence still exists
If you still have the webhook.site bin URL from when CS-20 was first run, open it and check its request log. Still there? Skip straight to Step 2 with that real log. Gone/expired? Do Step 1 first — it's two minutes.

## Step 1 — regenerate CS-20's evidence fresh (only if Step 0 came up empty)
1. Create a new webhook.site bin.
2. Go to `hybrid-analysis.com`, use the homepage's URL-submission option (not file upload), paste the bin's URL.
3. Wait ~90 seconds, then open the bin's request log.
4. Copy the **entire raw log** — every request's exact timestamp, source IP, full headers, method. Not a summary. This replaces the placeholder paragraph in the draft's Evidence section.

## Step 2 — CS-21, part 1: does the report reflect fetched content back?
1. Configure a custom response on a webhook.site bin: a distinctive body string (a random marker) and a custom response header with a unique value.
2. Submit that bin's URL to `hybrid-analysis.com` the same way as Step 1.
3. Open the resulting analysis report page. Check every section: does the actual response body or headers your endpoint sent appear anywhere (even partially — a text excerpt, a "response preview" field)? Or only fetch metadata (status code, timing, "URL was fetched")?
4. Record raw: exact text or screenshot either way, including an explicit "nothing from the destination appears" if that's the result.

## Step 3 — CS-21, part 2: redirect / scheme handling (your own infrastructure only)
1. On an endpoint you control, set up a URL that returns an HTTP 302 redirect to `file:///etc/hostname` (your own test box — not CrowdStrike's).
2. Submit that URL the same way. Does the sandbox follow it? Does anything in the report indicate an attempt to fetch a non-http(s) scheme (an error naming the scheme, a distinct timing signature)?
3. Also try a redirect to a non-standard port (e.g. `:4444`) on your own endpoint — note any behavioral difference from a standard-port target.
4. Report raw behavior only — don't guess at what it "probably" means.

## Step 4 — recompute severity from what Steps 2–3 actually showed (don't skip this even if it's a clean negative)
- **Nothing reflected back, no distinguishable scheme/redirect behavior:** the existing vector stands exactly as computed — `AV:N/AC:L/PR:N/UI:N/S:U/C:L/I:N/A:N`, **CVSS 5.3, Medium**. Confirm this explicitly in the draft rather than silently leaving it; a confirmed clean negative is a real result, not a non-event.
- **Content reflected back, even partially:** Confidentiality moves from Low to High. Recomputed: `AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:N/A:N` → ISS = 1−(1−0.56) = 0.56, Impact = 6.42×0.56 = 3.595, Exploitability (unchanged) = 3.887, Sum = 7.48 → **CVSS 7.5, High.** Use this only if Step 2 actually confirms reflection — recompute properly instead if what's observed differs from "simple partial reflection" (e.g. if it reflects enough to functionally be arbitrary content disclosure, treat that as its own, higher case and compute fresh rather than reusing this number).
- **`file://` redirect actually returns real local file content in the report:** this is a materially bigger escalation (effective local file read via the fetch path, not just blind SSRF) — stop, note it precisely, and compute a fresh vector rather than reusing either number above.

## Step 5 — finalize `CrowdStrike SSRF SUBMIT DRAFT.md`
1. Replace the Evidence section's placeholder paragraph with the real raw log from Step 1.
2. Update the CVSS line and the "Why it may still be scored higher" paragraph to match whichever outcome in Step 4 actually happened.
3. Add the CS-21 results as their own short subsection under Evidence or Impact — plainly, including a clean negative if that's what happened.
4. Do the one item the draft already flags as outstanding: check CrowdStrike's own HackerOne hacktivity page one more time for `hybrid-analysis.com` + SSRF, since the original duplicate check isn't exhaustive and time has passed.
5. Read the finished draft once, top to bottom, against HackerOne's actual report form fields (Title / Asset / Severity / Description / Impact / Remediation) before submitting — this file is the content, not a fill-in-the-form macro.
