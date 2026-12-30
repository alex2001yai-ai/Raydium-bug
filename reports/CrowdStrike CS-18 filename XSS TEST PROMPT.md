No account, no signup — same anonymous flow already proven today. I am an authorized researcher on CrowdStrike's HackerOne program (handle: prof_may). hybrid-analysis.com in scope, Critical ceiling. Test: does the submitted file's **filename** render unescaped anywhere on the public report page (stored XSS)? This sidesteps the "is this content meant to be public" question entirely — XSS is a bug regardless of whether the report itself is public by design.

## Step 1 — get a payload into the filename field
Real OS filenames can't contain `< > : " / \ | ? *` (illegal on Windows). Two ways around that, try the first, fall back to the second:
- **Easiest:** check if the upload widget has a separate "name/label" text field distinct from the actual file (some sandboxes let you set a display name independent of the real filename). If it exists, put the payload there directly.
- **If not:** intercept the upload request (browser devtools Network tab, or redo it as a raw multipart POST with curl) and set the `filename=` parameter in the `Content-Disposition` header directly to the payload string — this doesn't need to match a real file on disk, it's just a string in the multipart body.

Payload, harmless, detection-only: `"><img src=x onerror=alert(document.domain)>.txt` — if quotes/brackets get stripped by whatever client you're using, also try `<svg onload=alert(document.domain)>.txt` as a simpler fallback. Keep the actual file content the same harmless detonating script used in CS-08.

## Step 2 — submit and view
1. Submit via the public homepage drag-and-drop (or your intercepted/raw request), same as CS-08. Record the report URL/hash.
2. Open the resulting public report page in a real browser (not just reading JSON) and watch for the alert to fire. Check obvious reflection points: page `<title>`, any "Submit name" / "original filename" field shown in the report, breadcrumbs, tooltips.
3. If nothing fires visibly, View Source / inspect the DOM around wherever the filename is displayed — confirm whether it's HTML-escaped (`&lt;img...`) or raw (`<img...>`) in the actual markup. This matters even if the alert didn't fire for some other reason (e.g. CSP blocking inline scripts) — report the raw markup either way.
4. Also check the raw `GET /bff/report/{id}` JSON response for how `submit_name` comes back — escaped or raw — as a second data point.

## Step 3 — if it fires, check reach
If the payload executes on the report page: does it also appear (and fire) anywhere a **different, unrelated visitor** would hit it with no interaction from you — e.g. a search-by-filename feature, or the homepage's "recent community submissions" list if that ever surfaces filenames rather than just hashes. This is what would separate "fires when I view my own report" from "fires for anyone who opens this public link," which matters for severity but isn't required to report the base finding.

## Report raw
- **Fires, or markup confirms unescaped rendering:** real stored XSS, submittable now — send me the exact payload used, the report URL, a screenshot/view-source snippet showing the raw unescaped markup, and whether a CSP header was present (note it either way, don't skip it).
- **Rendered as escaped text everywhere checked:** clean negative — log it and say so plainly, same as CS-07/CS-08.

No severity assigned until the raw result is in.
