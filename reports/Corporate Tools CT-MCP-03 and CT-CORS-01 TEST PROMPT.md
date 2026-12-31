Check on two hypotheses, each gated on exactly one open question that passive research couldn't close. Carry every standing program rule: `X-HackerOne-Handle: <handle>` on every request/report, max 3 test accounts total (First="HackerOne" Last="<handle>"), never a real card, never complete a real filing/charge, no malware/web shells, don't pivot past what's needed to answer the question below.

---

## PART A — CT-MCP-03: cross-account BOLA on MCP tools that skip `company_id` scoping (~60-62% confidence, High if confirmed — CVSS 7.5 worst instance)

**Confirmed, from the server's own tool-schema documentation (not inference):** tools that list a user's own records carry explicit text like "must belong to the account (same check as other client tools)" or "must be a company the account can access." Tools that fetch a single item by ID — `get_document_content_tool`, `get_refund_status_tool`, `get_service_status_tool`, `get_call_forwarding_tool`, `get_cnam_tool`, `get_voicemail_settings_tool`, `update_voicemail_settings_tool`, `get_document_details_tool` — consistently lack that language and most take no `company_id` at all. The program's own policy puts "access to another customer's data... through the assistant or its tools" explicitly in scope, and separately confirms a report is only eligible if you can show a realistic way to obtain the target ID — satisfied here because it's your own second account's ID, not a guess.

**Open question this resolves:** whether the missing documentation reflects a missing server-side check, or the vendor just enforces it without writing it down everywhere (this catalog does that elsewhere — don't assume either way going in).

### Step 0 — Setup
1. Create two free Northwest Registered Agent accounts, A and B, per the program's naming convention (First="HackerOne" Last="<handle>" — use a distinguishing suffix on each, e.g. "<handle>-A" / "<handle>-B", so they're identifiable as a pair). Sign up via `https://www.northwestregisteredagent.com/` or the MCP's own `public_account_creation_tool`.
2. Connect **both** accounts to `https://mcp.northwestregisteredagent.com` via OAuth, in any MCP-compatible client (Claude Desktop custom connector, ChatGPT, Cursor, or raw PKCE against `id.northwestregisteredagent.com/auth/realms/northwestregisteredagent.com` — client_id `mcp-connector`, no secret). Keep both sessions/tokens available side by side.

### Step 1 — Control test (confirms the documented mechanism works where it's supposed to)
1. As **A**, call `get_companies_tool` (or equivalent) and note A's `company_id`.
2. As **B**, call `v2_client__get_order_items_requiring_attention_tool` or `get_action_items_tool` with **A's `company_id`** passed explicitly.
3. Record the exact raw response. Expected: empty/rejected, matching the documented "must belong to the account" language. This is your control — keep it even if it's negative, it's the contrast the whole finding rests on.

### Step 2 — The actual test
1. As **A**, call `get_companies_tool`, `get_documents_tool`, `get_invoices_tool` and similar read tools to see what IDs already exist. If the account is too new to have anything, start (but do **not** submit or pay for) a company formation or free action, just far enough to generate a draft-state `document_id` or similar — stop before any real filing/charge.
2. Priority target if a `document_id` exists: as **B**, call `get_document_content_tool(document_id=<A's id>)`. This is the single highest-severity instance.
3. If no document exists, use whatever non-`company_id` ID is available instead — as **B**, call the matching single-item tool with **A's** ID: `get_refund_status_tool`, `get_service_status_tool`, `get_call_forwarding_tool` / `get_cnam_tool` / `get_voicemail_settings_tool` (all `virtual_phone_id`), or `get_document_details_tool`.
4. Record the full, raw JSON-RPC request and response for every call — exact text, not a paraphrase or summary.

### Report raw — no severity assigned yet
- **B's call returns A's real data** (document text, status, settings, etc.): confirmed BOLA. Report Step 1's control alongside it — same two accounts, same session, one tool family correctly rejects cross-account access and the other doesn't. That contrast is the report.
- **B's call returns empty/error/not-found:** clean negative. State the exact error code/text. This is a complete, valid result — say so plainly, don't look for a way around it.
- **Anything ambiguous** (partial data, an error that doesn't clearly distinguish "not found" from "not authorized"): report exactly what came back and flag the ambiguity rather than interpreting it either way yourself.

---

## PART B — CT-CORS-01: CORS misconfiguration + cookie `SameSite` on WordPress marketing sites (~42-45% confidence, Medium if confirmed — CVSS 4.3)

**Confirmed by direct, repeated testing:** `https://www.corporatetools.com/wp-json/wp/v2/users/me` and the identical endpoint on `https://www.registeredagentsinc.com` both reflect an arbitrary `Origin` header back in `Access-Control-Allow-Origin`, paired with `Access-Control-Allow-Credentials: true`. This is the WordPress CMS/marketing-site backend (`wp-admin`), a separate system from the Northwest/Corporate Tools client-portal account used in Part A — logging into the portal does not give you what this test needs.

**Open question this resolves:** whether the relevant WordPress session cookie is sent cross-site at all. If it carries `SameSite=Lax` or `Strict`, this is inert against the standard attack; if `SameSite=None` or absent, it's likely genuinely exploitable. This must be checked with a **real browser**, not `curl` — a bare `curl` GET to `wp-login.php` gets WAF-blocked here as looking automated; a real browser loading a public page doesn't have that problem and needs no spoofing.

### Step 1 — Baseline (no credentials needed, resolves the question outright most of the time)
1. In a real browser (Playwright with a real browser context is fine, or any actual browser), navigate to `https://www.corporatetools.com/wp-login.php`.
2. In DevTools (Application/Storage → Cookies, or the raw response headers), find `wordpress_test_cookie` — WordPress sets this on every load of this page, logged in or not.
3. Record its exact `SameSite` value (`Strict` / `Lax` / `None` / no attribute at all) and whether `Secure`/`HttpOnly` are set.
4. Repeat on `https://www.registeredagentsinc.com/wp-login.php`.

### Step 2 — Only if Step 1 shows `SameSite=None` or no attribute on either site
*(If Step 1 shows `Lax` or `Strict` on both, this step is optional — you already have a strong, well-supported negative and can skip straight to reporting it.)*
1. This step needs an actual authenticated WordPress session (any role) on the affected site. If neither of us has legitimate access to one, stop here and report Step 1's result alone — it's still a complete answer to the question this hypothesis has been gated on.
2. If a legitimate session is available: log in normally, in the same real browser profile.
3. From a separate origin (a local `file://` HTML page or a throwaway localhost page is enough), run:
   ```js
   fetch('https://www.corporatetools.com/wp-json/wp/v2/users/me', {credentials: 'include'})
     .then(r => r.json()).then(console.log).catch(console.error)
   ```
4. Record whether it returns the logged-in user's real profile JSON, or an error/empty body.

### Report raw — no severity assigned yet
- **Step 1: `SameSite=Lax` or `Strict` on both sites:** well-supported negative against the standard browser attack. Report this plainly; don't chase Safari/legacy-browser edge cases without a specific lead pointing at one.
- **Step 1: `SameSite=None` or absent, and Step 2 confirms real profile data returned:** complete, submittable Medium finding (CVSS 4.3 as already computed). Report both steps together.
- **Step 1 shows the gap, but Step 2 isn't possible (no legitimate credentials available):** report Step 1's result alone, labeled clearly as resolving the `SameSite` question without a full end-to-end PoC.
