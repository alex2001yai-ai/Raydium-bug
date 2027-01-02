Re-verify CT-MCP (unauthenticated MCP tool catalog disclosure + oauth-tool info leak on `mcp.northwestregisteredagent.com`) before submitting `CT-MCP SUBMIT PROMPT.md`. This is **not** new research — it's a freshness check on evidence that may have been captured a while ago. The program's own rules require personally verifying each finding right before submission, and servers get patched. Everything below is unauthenticated, read-only or already-known-to-fail — no account needed, nothing destructive, nothing stateful.

## Step 1 — tools/list still unauthenticated?
```bash
curl -s -D - -o /tmp/tools_list.json -X POST \
  -H "Content-Type: application/json" \
  -H "X-HackerOne-Handle: <handle>" \
  -d '{"jsonrpc":"2.0","method":"tools/list","id":1}' \
  https://mcp.northwestregisteredagent.com/
```
Confirm: HTTP 200, no auth required, and the response still contains ~126 tool definitions (`jq '.result.tools | length' /tmp/tools_list.json`). If this now returns 401/403, or a materially smaller catalog, **stop and report that — the finding has changed, don't submit the old numbers.**

## Step 2 — does an unauthenticated `noauth` tool still execute for real?
```bash
curl -s -i -X POST \
  -H "Content-Type: application/json" \
  -H "X-HackerOne-Handle: <handle>" \
  -d '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"public_check_company_name_tool","arguments":{"name":"HackerOne Recheck Test LLC","state":"ID"}},"id":2}' \
  https://mcp.northwestregisteredagent.com/
```
Confirm: HTTP 200 with a real `result.content` payload (not an auth error). Use a fresh, obviously-fictional name each time you run this (append today's date or similar) so repeated checks don't collide with earlier test runs.

## Step 3 — does the oauth-gated error still leak the auth mechanism, and still return 200 instead of 401/403?
```bash
curl -s -i -X POST \
  -H "Content-Type: application/json" \
  -H "X-HackerOne-Handle: <handle>" \
  -d '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"v2_client__get_companies_tool","arguments":{}},"id":3}' \
  https://mcp.northwestregisteredagent.com/
```
Confirm both still hold: (a) HTTP status is 200, not 401/403, and (b) the JSON-RPC `error.message` still names the auth mechanism and protected data types (currently: "access token your connector got... account, companies, orders or payments"). If the status code is now correct (401/403) or the message has been genericized, **the HTTP-status and info-leak parts of the finding are gone — note exactly what changed.**

## Step 4 — header fingerprint still present?
Check the response headers from any of the above for `server: uvicorn` and `x-agent-runtime-instance`. Note if either is now absent or different (framework migration, infra change) — minor, but keep the report accurate.

## Outcome
- **Everything in Steps 1-4 matches the existing draft exactly:** proceed to submit `CT-MCP SUBMIT PROMPT.md` as written — no changes needed.
- **Minor drift** (e.g. a different rotating instance ID — expected, it rotates by design; or a slightly different tool count from catalog updates): update only the specific numbers/snippets that changed, keep everything else.
- **Material change** (auth now required anywhere above, correct status codes now returned, or the leaking error message now sanitized): **do not submit the old draft.** Report exactly which behavior changed and when you observed it — a "this was reported too late, already fixed" note is itself useful information, not a failure.
