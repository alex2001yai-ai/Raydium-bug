Follow-up to CS-20 (already confirmed: hybrid-analysis.com's homepage URL-submission feature makes an unauthenticated server-side fetch to any URL). This test checks one specific thing that would raise the CVSS Confidentiality score from Low to High: does the resulting analysis report reflect the fetched destination's actual response content back to the submitter, or does it only confirm a fetch happened? Still zero account, same proven flow. Does not touch any internal/private range or cloud metadata — only infrastructure you control.

## Step 1 — content reflection
1. Set up a second endpoint you control that returns a distinctive, unique response: a specific body string (e.g. a random marker, same style as the CS-08 canaries) and a custom response header with a unique value. (webhook.site lets you configure a custom response — use that, or any simple server you can stand up.)
2. Paste that URL into hybrid-analysis.com's homepage URL-submission field, same as CS-20.
3. Open the resulting report page and check every section: does it show the actual response body or headers your endpoint sent back (even partially — a screenshot, a text excerpt, a "response preview" field)? Or does it only show metadata about the request (status code, timing, "URL was fetched") with no content from the destination itself?
4. Report raw: exact text of what appears, screenshot if there's any content field at all, and explicitly state if nothing from the destination's actual response appears anywhere.

## Step 2 — redirect / scheme handling (same safety boundary, still your own infrastructure)
1. Set up a URL on your own endpoint that responds with an HTTP 302 redirect to `file:///etc/hostname` (or another harmless local-file scheme target on your own test box — not CrowdStrike's).
2. Submit that URL the same way. Does the sandbox follow the redirect, and if so, does anything in the report indicate it tried to fetch a non-http(s) scheme (an error message naming the scheme, a different timing signature, anything)?
3. Also try a redirect to a non-standard port on your own endpoint (e.g. `:4444`) — does the report behave differently than a standard-port target?

## Report raw, no severity assigned
- Content reflected back (even partially): meaningfully stronger finding — this alone could justify escalating the CVSS Confidentiality metric, tell me exactly what was shown and where.
- No content reflected, only fetch confirmation either way: that's consistent with the current Medium assessment — log it as the boundary we found, not a failure.
- Scheme/redirect behavior: report exactly what happened, don't guess at what it "probably" means — raw behavior only.
