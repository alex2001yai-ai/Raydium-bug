**STATUS: draft for your review before submitting to HackerOne. Check every fact below against your own records before pasting into the report form — especially the exact IPs/timestamps, which should come from the raw webhook.site capture, not this draft.**

## Title
Unauthenticated Server-Side Request Forgery (SSRF) via hybrid-analysis.com URL submission

## Asset
`hybrid-analysis.com` — in scope, Critical max severity (CrowdStrike HackerOne program)

## Severity / CWE
CWE-918 (Server-Side Request Forgery). Recommended severity: **High.**
Rationale: a confirmed, unauthenticated, server-side HTTP fetch to an arbitrary attacker-supplied URL is a real SSRF primitive on its own, independent of what internal targets it can reach — that's the baseline most programs score as High. This report does not claim internal-network or cloud-metadata reachability was confirmed (see "Not tested" below); the severity recommendation rests only on what was directly observed.

## Summary
The homepage's "paste a URL" submission feature (an alternative to file upload, for analyzing a suspicious URL instead of a file) causes `hybrid-analysis.com`'s backend infrastructure to make a real, unauthenticated outbound HTTP request to the submitted URL. No account, login, or API key is required to trigger this. The request pattern (multiple requests from multiple distinct source IPs, full browser-style headers, one fetch firing immediately on paste before any "Analyze" action was clicked) indicates this is a genuine server-side fetch/render, not a client-side preview.

## Steps to reproduce
1. Go to `hybrid-analysis.com` (no login).
2. Use the homepage's URL-submission option (as opposed to file upload).
3. Paste a URL you control that logs incoming requests (e.g. a webhook.site bin).
4. Observe: your endpoint receives one or more server-side requests originating from CrowdStrike-operated backend infrastructure, with no authentication performed anywhere in this flow.

## Evidence
Target: a private webhook.site bin created for this test (URL kept out of this repo — it's a live, reusable evidence-collection endpoint; use your own bin's URL directly in the actual HackerOne submission).

Within ~90 seconds of pasting the URL, 5 separate GET requests arrived at the bin, from 4 distinct source IPs:
- `64.124.12.162` (×2 — Denver, Zayo Group range)
- `4.230.144.132`
- `184.72.235.81` (AWS EC2 address range)
- `89.36.76.139`

User-Agent on these requests: `Mozilla/5.0 (Windows NT 4.0; WOW64) ... Chrome/37.0.2049.0` — a full browser-style UA, consistent with a headless-browser-based fetch/render rather than a simple HTTP client. One request fired automatically the instant the URL was pasted, before any explicit "Analyze"/submit action — i.e. the backend begins fetching on input, not only on explicit user confirmation.

*(Replace this paragraph with the exact raw webhook.site log — timestamps, full headers, and request count — before submitting. Do not rely on this summary alone as the evidence in the actual report.)*

## Impact
An unauthenticated party can cause CrowdStrike's backend infrastructure to issue arbitrary outbound HTTP requests. At minimum this allows:
- Using CrowdStrike's own infrastructure as a request proxy / for basic network reconnaissance against arbitrary third-party or internal targets.
- Confirming liveness/behavior of internal services that may not expect to be reachable from outside, if this fetch path is not isolated from CrowdStrike's internal network.

The multiple distinct source IPs observed (including an AWS EC2-range address) suggest a load-balanced or distributed fetch infrastructure — worth noting for CrowdStrike's own internal triage, since it may indicate several backend hosts share this unvalidated-fetch code path, not just one.

## Not tested (explicitly, so this isn't overstated)
Internal-network and cloud-metadata-endpoint reachability (e.g. `169.254.169.254`, `localhost`, private IP ranges) was **not tested** as part of this report — testing stopped at confirming the baseline unauthenticated server-side fetch. We recommend CrowdStrike's own team verify, as part of triage, whether this fetch path can reach internal services or cloud instance metadata, since that would raise the real-world impact substantially (potential credential/token exposure via IMDS) beyond what this report itself demonstrates.

## Suggested remediation
- Validate/allowlist the destination of any server-initiated fetch triggered by unauthenticated user input; at minimum block RFC1918 private ranges, loopback, link-local (`169.254.0.0/16`, including cloud metadata addresses), and non-HTTP(S) schemes.
- Consider whether this URL-analysis feature needs server-side rendering/fetch at all for unauthenticated users, or whether it should require authentication given the risk profile of a fetch-on-arbitrary-input feature.
