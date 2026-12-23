# Corporate Tools HackerOne — Researcher Submission Brief

**Research only.** No request was sent to Corporate Tools, Epik, Northwest Registered Agent,
RegisteredAgentsInc, or OnlineAccount's applications, and no account or API key was created,
to produce this document — with the one exception already recorded in full in
`Corporate Tools HackerOne vulnerability hypotheses.md` (plain, unauthenticated DNS/page-load
checks on discovered test hosts, stopped before anything resembling exploitation or
bypassing a protection control). This brief distills that document into one
fill-in-the-blanks page. **Nothing here is tested. Every `[PASTE ... HERE]` placeholder must
hold your own real, observed output before this leaves draft status.**

**On confidence:** a bare, client-supplied object ID in a request body or path is the normal
shape for *any* account-scoped REST API — Stripe's own API looks the same from the client
side, and Stripe enforces ownership correctly. Finding this shape in Corporate Tools' example
code means the question below is well-posed and cheap to test, not that it's likely to come
back positive. Run the steps because they're an easy, unambiguous way to get a real answer —
not because the answer is assumed.

## Program testing rules (carry these into any live work)
- `X-HackerOne-Handle: <your-h1-username>` on every request.
- Max **3 test accounts**, named First="HackerOne" Last="<handle>".
- On payment hosts: card-network test numbers only, never real. Redact card data before
  including it anywhere.
- **Never complete a real filing or a real charge.** Stop before the final submit/pay step.
- No malware/web shells/persistent code. Don't contact live chat/support except one
  "HackerOne test by `<handle>`, please close" message if unavoidable.
- Ephemeral/dev subdomains need a full Evidence Bundle within 1 week of PoC.
- You must personally verify and reproduce before submitting — AI-assisted research is
  allowed, but unverified AI-generated reports are closed Informative, and repeated
  unverified submissions can get a researcher removed from the program.

---

## DRAFT REPORT — CT-APEX: Broken Object Level Authorization (and possible unauthorized write) on `api.corporatetools.com`

**STATUS: DRAFT. Do not submit as-is.**

### Title (draft)
Broken Object Level Authorization across Corporate Tools API (`/companies/{id}`,
`/documents/{id}`, `/invoices/{id}`, `/resources/{id}`) [and unauthorized write via `PATCH
/companies`, and/or cross-account payment-method use via `POST /invoices/pay` and/or `POST
/shopping-cart/checkout`, if those steps below confirm them] — cross-account data disclosure
[and entity-record tampering / unauthorized use of another account's payment method]

### Weakness
CWE-639 (Authorization Bypass Through User-Controlled Key) — OWASP API1:2023 Broken Object
Level Authorization. If the PATCH step confirms: also CWE-284 (Improper Access Control) with
an integrity impact. If the invoices/pay step confirms: this becomes a financial-fraud-
facilitation finding, not just an access-control one — lead with it over the other two if so.

### Affected asset
`api.corporatetools.com` — one of the program's own named $5,000-cap Critical hosts.

### Summary (draft — tighten after you have a result)
Corporate Tools' own published API documentation (`docs.corporatetools.com`) and official
example repository (`github.com/corptools-api/CorpTools-API-Examples`) show that
`GET /companies/{company_id}`, `GET /documents/{document_id}` (and `/download`),
`GET /invoices/{id}`, `GET /resources/{resource_id}`, and `GET
/order-items/requiring-attention?company_ids=[...]` all identify the object to return by a
bare ID supplied by the caller, authenticated only by a per-request JWT that proves the
*request* is genuine — not that the *object* belongs to the caller. `PATCH /companies`
accepts a company identifier in the request body alongside fields to overwrite
(`name`, `home_state`, `entity_type`). [Once tested: "Testing confirmed that a valid API key
for one account can retrieve/modify another account's ⟨company record / legal document /
invoice / resource⟩ by supplying its ID directly."]

### Steps to Reproduce
This test needs no victim account — it fits entirely inside the program's own 3-test-account
allowance.

1. Register two test accounts (`First="HackerOne" Last="<handle>"` — this still counts as 2
   of your 3 permitted accounts). Call them **A** and **B**.
2. Under account A: create/register a company entity (note its `company_id`), and generate or
   locate a document associated with it (note its `document_id`).
3. Under account B: `Account Settings → API Management → API Keys` → generate an
   `access_key`/`secret_key`.
4. Using **account B's** credentials, sign and send:
   ```
   GET https://api.corporatetools.com/companies/{account A's company_id}
   ```
   (JWT header `access_key: <B's access_key>`; payload `{"path": "/companies/{id}", "content":
   sha256("").hexdigest()}` signed with B's `secret_key`, HS256 — see `request.py` in the
   official examples repo for the exact construction.)
   **[PASTE REQUEST + FULL RESPONSE HERE]**
5. Repeat using account B's key against account A's `document_id`:
   ```
   GET https://api.corporatetools.com/documents/{account A's document_id}
   ```
   **[PASTE REQUEST + FULL RESPONSE HERE — if a PDF downloads, note that fact rather than
   pasting binary content; redact anything personally identifying before saving it anywhere
   outside your own report draft]**
6. **Only if step 4 or 5 confirms cross-account disclosure**, test the write side, carefully:
   ```
   PATCH https://api.corporatetools.com/companies
   Body: {"companies":[{"company": "{account A's company_id}", "name": "<unchanged-but-
   distinguishable test value>", "home_state": "<A's real value>", "entity_type": "<A's real
   value>"}]}
   ```
   signed with **account B's** key. Change the absolute minimum (ideally nothing that matters
   — e.g. resubmit A's own existing values back, or append a harmless marker to the name) and
   immediately verify + revert using **account A's own key** afterward.
   **[PASTE REQUEST + RESPONSE HERE, AND CONFIRM REVERSION]**
7. **Last, and only with test-card-network numbers — never a real card, per the program's own
   hard rule:** add a test-card payment method under account A, note its `payment_method_id`.
   Create an invoice under account B. Using **account B's** key, call:
   ```
   POST https://api.corporatetools.com/invoices/pay
   Body: {"payment_token": "{account A's payment_method_id}", "invoice_ids": ["{account B's
   invoice_id}"]}
   ```
   This stays safe even if it fully executes: both the payment method and the invoice belong
   to the researcher's own two test accounts, so no real third party's money or data is ever
   at risk. **[PASTE REQUEST + RESPONSE HERE — does B's invoice get marked paid using A's
   payment method?]**
8. **Same idea, a second independent endpoint:** add an item to account A's cart (note its
   cart-item ID) alongside the test-card payment method from step 7. Using **account B's**
   key, call:
   ```
   POST https://api.corporatetools.com/shopping-cart/checkout
   Body: {"company_ids": ["{account A's company_id}"], "item_ids": ["{account A's cart-item
   ID}"], "payment_token": "{account A's payment_method_id}"}
   ```
   **[PASTE REQUEST + RESPONSE HERE — does checkout succeed and produce an invoice, using
   account A's company/cart/payment method but account B's key?]** A positive result here is
   independent evidence from a second endpoint, not a repeat of step 7's finding.

### Severity depends on the result
- **If step 4/5 return account A's real data to account B's key:** Critical under the
  program's own "validated API vulnerability on a Critical-tier asset" / "unauthorized access
  to PII" lines ($2,000–5,000). File with both endpoints as one report (same root cause).
- **If step 6 also confirms the write landed:** unauthorized modification of another
  business's legal entity data is a materially larger integrity impact than disclosure alone
  — lead with it. Say explicitly in the report that you reverted the change immediately.
- **If step 7 and/or step 8 confirms the cross-account payment:** this outranks both of the
  above — lead the report with it. Unauthorized use of another account's payment instrument
  is a direct financial-fraud-facilitation finding, not just an access-control one. Say
  explicitly that the test used only test-card numbers and your own two sanctioned accounts.
  If both endpoints confirm, report them together as one root cause, not two separate bugs.
- **If everything 403s/404s:** do not submit. Note the negative result in your own records —
  it meaningfully narrows CT-APEX — and move to CT-SCOPE or CT-03 below instead.

### Recommended Remediation
Every endpoint above should check, server-side, that the object ID in the request belongs to
the tenant/account identified by the authenticated `access_key` — independent of whether the
request's signature is valid. Prefer 404 over 403 for an out-of-scope ID to avoid an
existence oracle. For `PATCH /companies` specifically, the ownership check should happen
before any field is written, not just before the response is returned.

### Supporting material checklist
- [ ] Full request/response pairs for every step, with account B's key and account A's
      object IDs visible but secret_key values redacted.
- [ ] A note that A and B are both the researcher's own sanctioned test accounts (pre-empt
      the obvious reviewer question).
- [ ] If the write step ran: explicit confirmation of the revert, with its own request/response.

---

## Condensed brief — CT-SCOPE, if CT-APEX doesn't confirm

**Surface:** `*.testlab.corporatetools.com` — a ~700-host undocumented ephemeral test fleet
found via certificate transparency (not in the published scope table), plus
`id.staging.northwestregisteredagent.com`. **Verification step (human):** re-run
`https://crt.sh/?q=%25.corporatetools.com&output=json` (and the sibling brand domains) from
your own machine/browser, work out the real nesting convention
(`*.at.two.one.<name>.testlab.corporatetools.com`), and check anything that loads past the
WAF and certificate issues for no-auth access or debug output. Carry the Evidence Bundle
rules — these are ephemeral/dev subdomains by the program's own definition.

## Priority order
1. **CT-APEX** — cheapest, clearest, self-contained test; highest severity ceiling (write).
2. **CT-SCOPE** — needs a human browser session to resolve the WAF/cert ambiguity first.
3. **CT-03 / CT-04** (payment cluster, cross-account IDOR on the web UI) — solid but more
   anticipated by the program's own documentation.
