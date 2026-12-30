Easy, fast, no new tools — reuses the exact anonymous homepage widget already proven working today. hybrid-analysis.com's homepage offers "paste a URL" as an alternative to file upload — the sandbox fetches that URL server-side. Test: does it fetch internal/private-range targets with no validation. Different bug class from CS-07/08/18 (SSRF, not XSS/escaping).

## Step 1 — baseline
Paste a URL pointing at something you control (a request-bin style service like webhook.site, or your own tiny logging endpoint) into the homepage's URL-submission field. Submit. Confirm your endpoint received a request, and record exactly what hit it (headers, User-Agent, source IP if visible) — this proves it's a real server-side fetch.

## Step 2 — internal/metadata probing
One at a time, submit:
1. `http://169.254.169.254/latest/meta-data/` (AWS-style metadata; also try `http://metadata.google.internal/computeMetadata/v1/` for GCP)
2. `http://localhost/` and `http://127.0.0.1/`
3. A deliberately unroutable address (e.g. `http://10.255.255.1/`) as a timeout baseline

For each, check the resulting report page / any error or status shown — does it differ between the public-internet baseline, localhost, and metadata-range targets? A different error/timeout signature is meaningful even without full data back.

## Report raw
- Fetches your own endpoint with no validation (Step 1 only): real finding, High on its own.
- Internal/metadata targets behave differently from public ones: stronger, describe exactly what differed, don't round up to more than what you actually saw.
- Everything behaves identically / URL submission doesn't actually trigger a server-side fetch: clean negative, log it.

No severity assigned until the result's in.
