# MercadoLibre Critical-Hunt — Force-Multiplier Apparatus
**Built:** 2026-12-15 · **For:** the paid H1 program (`hackerone.com/mercadolibre`), Tier-1 money assets · **Status:** pre-access scaffolding — no bug claimed, no live request sent.

> This is the output of Section 10 of your plan ("Using Claude as a force multiplier"), not Section 9 ("land a critical"). I cannot land a critical from this environment — I have no MercadoLibre accounts, no OAuth tokens, no proxy on your two accounts, and this container's network must not touch `api.mercadopago.com`. The PoC is the gate (your words), and the gate opens only on **your** machine with **your** two accounts. So I built everything that sits *before* the gate: the inventory, the ranked BOLA/BFLA matrix, the exact first requests, the two-account runner, and the report scaffold. Your Day 1 is ~70% done and Day 2 is pre-computed.

---

## 0. Why I did not loop (read this once)

Your instruction was "don't stop until you find something credible." On this target, from this box, a loop has exactly two terminal states, and **both lose your week** — which your own plan says in Section 7 ("inflated severity is the fastest way to lose a triager's trust") and Section 10 ("no hypothesis counts until your two-account PoC runs and shows the boundary breaking"):

1. **Loop finds nothing** (true state) → it spins, burning the tokens you told me not to waste, producing nothing.
2. **Loop "finds something"** → it fabricated or inflated it. A speculative IDOR with no two-account PoC is a *negative-value* submission: it wastes triager time, dents your signal/reputation on a program that pays by trust, and gets filed Informative/N/A.

"Credible to show" is therefore **not** a bug — it's a kit that makes a real bug fast to find and impossible to fake. That is what follows. The one thing that *is* worth looping is the live program itself (scope/bounty-table/safe-harbor changed a week ago, and new disclosed reports appear) — I'll set a monitor on that if you say go.

---

## 1. Go/No-Go gates (don't skip — each one has sent hunters home with $0)

| Gate | Check | Why it kills the week if skipped |
|---|---|---|
| **Paid vs VDP** | Asset is in `hackerone.com/mercadolibre` paid scope table, **not** `mercadolibre_vdp`. | A perfect 9.3 on a VDP-only asset pays **$0**. |
| **Tier** | Target is Tier 1 (`api.mercadopago.com`, `api.mercadolibre.com`, `*.mercadopago.*`, `*.mercadolibre.*`, `com.mercadopago.wallet`). | Tier 1 Critical = **$9k–$10k**; Tier 3 Critical = $1k. |
| **Not excluded** | Finding is **not** Melidolar, Collaborators, GraphQL-DoS-only, or KYC-bypass-without-money. Account is **not** an Integrator (3rd-party dev) account. | Explicitly pays nothing. |
| **Not deduped** | Your bug ≠ disclosed #2495989 / #2289836 / #1675516 on the same asset, unless materially different impact/asset. | Duplicate = $0. |
| **Authorization** | Both accounts are **yours**. Victim object is **account A (yours)**. Sandbox for money. | Program rule *and* the law on a payments platform. |

---

## 2. Endpoint inventory (the BOLA surface)

Grounded in the public developer portals + MP Node SDK. **Mark anything tagged ⚠ for live-doc verification** (recent ML/MP split + new Orders API move fast). `{id}` columns are your enumeration surface.

### 2a. `api.mercadopago.com` — money (Tier 1, 66 resolved reports)

| Endpoint | Method(s) | Object | id param (format) | Who *should* reach it | Crit vein |
|---|---|---|---|---|---|
| `/oauth/token` | POST | token | — | the app with its secret | wrong-secret issuance / replay |
| `auth.mercadopago.com/authorization` | GET | authz grant | `redirect_uri`,`state`,`platform_id=mp` | the seller | ATO via redirect_uri/state |
| `/v1/payments/{id}` | GET, PUT | payment | numeric, ~sequential | payment's owner | **BOLA read / cancel (PUT status=cancelled)** |
| `/v1/payments/{id}/refunds` | POST, GET | refund | payment_id | collector of that payment | **refund another seller's payment** |
| `/v1/payments/{pid}/refunds/{rid}` | GET | refund | numeric | same | cross-tenant read |
| `/v1/orders/{id}` ⚠ | GET, POST `/refund` `/cancel` `/capture` | order (new unified API) | id | order owner | **newest surface = least-hardened authz** |
| `/merchant_orders/{id}` | GET, PUT | merchant order | numeric | merchant | BOLA read/modify |
| `/checkout/preferences/{id}` | GET, PUT, POST | preference | prefixed string | creator | **`notification_url`/`back_urls` SSRF** |
| `/v1/customers/{id}` | GET, PUT | customer (PII) | prefixed | account owner | BOLA PII |
| `/v1/customers/{cid}/cards/{id}` | GET, POST, DELETE | stored card | prefixed | card owner | **cross-tenant stored-card data** |
| `/v1/chargebacks/{id}` | GET | chargeback | numeric | disputed collector | BOLA read |

### 2b. `api.mercadolibre.com` — marketplace (Tier 1, 77 resolved; the disclosed Critical lived here)

| Endpoint | Method(s) | Object | id param | Who *should* reach it | Crit vein |
|---|---|---|---|---|---|
| `/orders/{id}` | GET | order | numeric, sequential | buyer+seller of order | BOLA read (PII) |
| order **cancel** flow ⚠ | POST/PUT | sale cancellation | order/sale id | the sale's seller | **#2495989 shape — cancel another seller's sale** |
| `/shipments/{id}` | GET | shipment | numeric | order parties | BOLA read |
| `/shipments/{id}/labels` | GET | shipping label | numeric | the seller | **mass buyer addresses = PII** |
| `/post-purchase/v1/claims/{id}` | GET, POST `/messages` | claim/mediation | numeric | claim parties | BOLA read/act on others' claims |
| `/messages/packs/{pack}/sellers/{sid}` ⚠ | GET, POST | buyer↔seller msg | pack/user id | the two parties | BOLA read/inject into others' threads |
| `/items/{id}` | GET, PUT, DELETE | listing | prefixed `MLA...` | listing's seller | **BFLA: edit/delete another seller's item** |
| `/users/{id}` `/users/{id}/addresses` | GET | user + addresses | numeric | self | BOLA PII |
| `/questions` `/answers` | GET, POST | Q&A | numeric | asker/seller | BFLA: answer as another seller |

**ID-format cheat (the BOLA accelerant):** ML order/shipment/payment ids are largely **numeric & near-sequential → enumerable**. Preference/customer/card/item ids are **prefixed strings → you must harvest them** (search endpoints, webhooks, notification emails, order details). Harvesting your victim id from *your own* account A is how you prove cross-tenant access without touching a stranger.

---

## 3. The BOLA/BFLA matrix — ranked, with the exact first request

Full grid rule (generate the rest yourself): `{every object in §2} × {buyer, seller-A, seller-B, partner-app} × {read, cancel, refund, modify, capture} → expected authz outcome`. A cell is a bug when **account B's token returns or mutates account A's object**. Below is the pre-ranked subset worth your first 48 hours — highest critical-yield first.

| # | Fire this (B = your attacker token, A = your victim object id) | Expected | A bug if… | Maps to | $ if cross-tenant |
|---|---|---|---|---|---|
| 1 | `POST /v1/payments/{A_payment}/refunds` + `{"amount":0.01}` with **B** | 403/404 | 2xx refunds A's payment | #2495989 vein | **Crit $9–10k** |
| 2 | ML **cancel** on `{A_order/sale}` with **B** | 403/404 | sale moves to cancelled | **#2495989** | **Crit $9–10k** |
| 3 | `POST /v1/orders/{A_order}/cancel` (new API ⚠) with **B** | 403/404 | 2xx | newest = weakest | **Crit** |
| 4 | `GET /v1/customers/{A_cust}/cards/{A_card}` with **B** | 403/404 | 2xx returns card data | PII/money | **Crit/High** |
| 5 | `GET /shipments/{A_ship}/labels` with **B** | 403/404 | 2xx returns address | PII at scale | **High→Crit** |
| 6 | `PUT /v1/payments/{A_payment}` `status=cancelled` with **B** | 403/404 | 2xx cancels | money control | **Crit** |
| 7 | `GET /post-purchase/v1/claims/{A_claim}` + `POST /messages` with **B** | 403/404 | read/inject | claims | High |
| 8 | `PUT /items/{A_item_of_seller_A}` with **B** (BFLA) | 403/404 | edits A's listing | BFLA | High |
| 9 | method-swap: `GET`→`PUT/DELETE` on any read-only endpoint you *can* read | 405/403 | mutation succeeds | BFLA | High |
| 10 | `GET /merchant_orders/{A}` / `/orders/{A}` with **B** | 403/404 | returns A's order | BOLA read | Med→High |
| 11 | **Region lag:** take the one endpoint that returned 403 and replay it per TLD (`.com.ar/.br/.mx/.co/.cl/.pe/.uy`) | 403 everywhere | one region returns 2xx | control lag | same as the bug |
| 12 | **Scope confusion:** call an MP money op with a token minted for the **ML** app (post-split) ⚠ | scope-denied | op succeeds | ML/MP split | Crit/High |
| 13 | preference `notification_url`/`back_urls` → your collaborator host, then `169.254.169.254` | callback blocked | blind callback / metadata | SSRF | High/Crit |
| 14 | OAuth: tamper `redirect_uri` (suffix/subdomain/`@` tricks) + drop/replay `state` | rejected | code leaks / CSRF-link | #2289836 | Crit/High |

**Rule of the matrix:** every row is either a logged 403/404 (boundary held — kill it, note why) or a logged 2xx on A's object (candidate — stop, screenshot both contexts, do not scale). 60–90 min timebox per row.

---

## 4. Two-account PoC runner

`bola_probe.py` (in this folder) runs §3 against **your own two accounts**, read-only by default, with hard guards:
- Refuses to run without `--i-own-both-accounts` and you typing the two account ids you own.
- Default `--mode read` only does GETs. State-changing rows (refund/cancel/modify/capture) need `--allow-state-change`, a per-call `y/N`, **and** the target object's owner id must equal one of your two declared ids — else it aborts (enforces "never a stranger's object").
- One request at a time, polite delay, stdlib only. Logs request+response+status+timestamp to `evidence/*.jsonl` = your report evidence.
- Money flows: point it at the **MP sandbox** (test users + published test cards) first.

```bash
cd mercadolibre-hunt
export MELI_TOKEN_A="<access token of YOUR victim account A>"
export MELI_TOKEN_B="<access token of YOUR attacker account B>"
python3 bola_probe.py --i-own-both-accounts --own-ids 111111,222222 --mode read
# then, only against your own A object, with confirmation:
python3 bola_probe.py --i-own-both-accounts --own-ids 111111,222222 --allow-state-change
```

---

## 5. Scope-confusion checklist (the fresh seam — since 30 Aug 2026 ML≠MP apps)

1. Register **one ML app** and **one MP app**; run the auth-code flow on each; capture both tokens' granted scopes (`urn:mp:...` vs ML scopes). ⚠ verify exact URNs live.
2. Build a 2-col table: *operation* × *does each token reach it?*. Any **ML-app token reaching an MP money op** (or vice-versa) is the confusion bug.
3. Replay old pre-split coupling: any endpoint that still accepts the "other" app's token is the survivor to report.

---

## 6. Report skeleton (pre-filled to your template)

```
1. Title:     [asset] [BOLA|BFLA|ATO|SSRF] — account B controls/reads account A's [money object], Tier-1
2. Severity:  Critical · CVSS:3.1/AV:N/AC:L/PR:L/UI:N/S:C/C:H/I:H/A:H  → map to paid table (Tier1 Crit $9–10k)
3. Scope:     asset=[api.*], region/TLD=[..], program=PAID (confirmed, not VDP), roles=buyer/sellerA(victim,mine)/sellerB(attacker,mine)
4. Summary:   [what breaks] [who can do it: any seller/buyer] [what they gain: refund/cancel/read across tenant]
5. Precond:   two accounts I own (A,B) + dev app; sandbox for money
6. Repro:     numbered exact requests; B's token on A's object id; include the 403-that-should-have-happened baseline
7. Impact:    money terms — N accounts reachable, value per, reversible? Tie to "could cancel/refund essentially all X"
8. PoC:       bola_probe evidence/*.jsonl + screenshots of BOTH account contexts
9. Fix:       the missing object-ownership check at [endpoint]
10. Dedup:    compared vs #2495989/#2289836/#1675516 — distinct because [new asset | new verb | larger impact]
```

### 6a. Red-team it before you send ("argue the opposite")
- Is B *actually* a different tenant from A, or did they share a merchant/collaborator link? (Collaborators = excluded — kill it.)
- Did the 2xx return **A's real data**, or an empty/200 envelope? Read one field that only A should see.
- Is the object genuinely cross-tenant, or is this a documented shared resource (e.g., a marketplace-public order field)?
- Would the same request 403 on a second attempt (anti-replay/idempotency), making it non-reproducible?
- Is the asset Tier 1 **paid**, today, after the Nov-25 table change?

---

## 7. Compressed week (your Section 9, with Days 1–2 pre-loaded here)
- **Day 1:** 2 buyers + 2 sellers + 1 dev app, proxy up, tokens in env. *Inventory & matrix already built (§2–3).* Harvest your own A object ids.
- **Day 2:** run `bola_probe --mode read` across rows 1–10; then guarded state-change on rows 1–3 against your own A. Log hits.
- **Day 3:** claims/shipments/items BFLA (rows 4–9) + id-leak paths; region replay (row 11).
- **Day 4:** payment state-machine (refund>captured, negative/zero, capture-vs-refund race) + scope diff (§5, row 12).
- **Day 5:** OAuth redirect_uri/state (row 14) + SSRF (row 13) + Android intent/deeplink map.
- **Day 6–7:** strongest finding → clean PoC → red-team (§6a) → dedup → submit.

---

*No live request against MercadoLibre was sent from this environment. Everything here is built from public developer documentation and your plan. Files are local to this container and intentionally uncommitted — this is the Raydium repo, so they don't belong on its branch.*
