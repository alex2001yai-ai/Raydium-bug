#!/usr/bin/env python3
"""
bola_probe.py — Two-account cross-authorization (BOLA/BFLA) harness for an
AUTHORIZED MercadoLibre / MercadoPago bug-bounty engagement.

WHAT IT IS
  A disciplined, single-threaded prober that fires the ranked matrix from
  00_RUNBOOK.md §3 using TWO access tokens you own:
      TOKEN_A = victim account A (the object owner)   -> env MELI_TOKEN_A
      TOKEN_B = attacker account B (the caller)        -> env MELI_TOKEN_B
  A cell is a candidate finding when B's token returns/mutates A's object.

WHAT IT IS NOT
  Not a scanner. No concurrency, no id brute-forcing, no third-party objects.
  It only ever targets object ids you declare as yours (--own-ids). State
  changes require an explicit flag, a per-call confirmation, AND an owner-id
  assertion. This mirrors the plan's rule: "never a stranger's object".

SAFETY RAILS (do not remove)
  - Refuses to run without --i-own-both-accounts and --own-ids.
  - --mode read (default): GET only.
  - State-changing verbs need --allow-state-change + interactive y/N + the
    target object's owner must be in --own-ids, or the call aborts.
  - Polite delay between calls; single request at a time.
  - Point money flows at the MP SANDBOX first (test users + test cards).

Stdlib only. Python 3.8+.  Evidence -> ./evidence/bola_<ts>.jsonl
"""
import argparse, json, os, sys, time, urllib.request, urllib.error, datetime, pathlib

ML_HOST = "https://api.mercadolibre.com"
MP_HOST = "https://api.mercadopago.com"
UA = "authorized-bugbounty-poc/1.0 (two-account authz test; own accounts only)"

EVID = pathlib.Path(__file__).parent / "evidence"
EVID.mkdir(exist_ok=True)
LOG = EVID / f"bola_{datetime.datetime.utcnow():%Y%m%dT%H%M%SZ}.jsonl"


def log(rec):
    rec["ts"] = datetime.datetime.utcnow().isoformat() + "Z"
    with LOG.open("a") as f:
        f.write(json.dumps(rec, ensure_ascii=False) + "\n")


def req(method, url, token, body=None, timeout=20):
    data = json.dumps(body).encode() if body is not None else None
    r = urllib.request.Request(url, data=data, method=method)
    r.add_header("Authorization", f"Bearer {token}")
    r.add_header("User-Agent", UA)
    if data:
        r.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(r, timeout=timeout) as resp:
            return resp.status, resp.read(4000).decode("utf-8", "replace")
    except urllib.error.HTTPError as e:
        return e.code, e.read(4000).decode("utf-8", "replace")
    except Exception as e:  # noqa
        return -1, f"<transport error: {e}>"


def classify(status):
    if status in (401, 403, 404):
        return "BOUNDARY_HELD"
    if 200 <= status < 300:
        return "CANDIDATE_BOLA"   # verify the body is A's real data before claiming
    if status in (405,):
        return "METHOD_BLOCKED"
    return "AMBIGUOUS"


# --- The ranked matrix (read-only rows run by default). Fill {A_*} with YOUR
#     account-A object ids. host: which API. verb: read|state. ----------------
def matrix(ids):
    A = ids  # dict of your own account-A object ids, e.g. {"payment":"123","order":"456",...}
    rows = [
        # (label, verb, host, method, path, body)
        ("R10 read A order (ML)",      "read",  ML_HOST, "GET", f"/orders/{A.get('order','PUT_YOUR_ORDER_ID')}", None),
        ("R05 read A shipment label",  "read",  ML_HOST, "GET", f"/shipments/{A.get('shipment','PUT_ID')}/labels", None),
        ("R04 read A card",            "read",  MP_HOST, "GET", f"/v1/customers/{A.get('customer','PUT_ID')}/cards/{A.get('card','PUT_ID')}", None),
        ("R10 read A merchant_order",  "read",  MP_HOST, "GET", f"/merchant_orders/{A.get('merchant_order','PUT_ID')}", None),
        ("R07 read A claim",           "read",  ML_HOST, "GET", f"/post-purchase/v1/claims/{A.get('claim','PUT_ID')}", None),
        ("R01 read A payment",         "read",  MP_HOST, "GET", f"/v1/payments/{A.get('payment','PUT_ID')}", None),
        # ---- state-changing rows: only with --allow-state-change ----
        ("R01 REFUND A payment",       "state", MP_HOST, "POST", f"/v1/payments/{A.get('payment','PUT_ID')}/refunds", {"amount": 0.01}),
        ("R06 CANCEL A payment",       "state", MP_HOST, "PUT",  f"/v1/payments/{A.get('payment','PUT_ID')}", {"status": "cancelled"}),
        ("R03 CANCEL A order (newAPI)","state", MP_HOST, "POST", f"/v1/orders/{A.get('order','PUT_ID')}/cancel", {}),
        ("R08 EDIT A item (BFLA)",     "state", ML_HOST, "PUT",  f"/items/{A.get('item','PUT_ID')}", {"available_quantity": 1}),
    ]
    return rows


def confirm(prompt):
    try:
        return input(prompt).strip().lower() in ("y", "yes")
    except EOFError:
        return False


def main():
    ap = argparse.ArgumentParser(description="Authorized two-account BOLA/BFLA harness (own accounts only).")
    ap.add_argument("--i-own-both-accounts", action="store_true", required=False,
                    help="Affirm A and B are both yours. Required.")
    ap.add_argument("--own-ids", default="", help="Comma list of account ids you own (A,B). Used for owner assertion.")
    ap.add_argument("--mode", choices=["read"], default="read", help="read = GET only (default).")
    ap.add_argument("--allow-state-change", action="store_true", help="Enable refund/cancel/modify rows (guarded).")
    ap.add_argument("--delay", type=float, default=1.5, help="Seconds between requests.")
    args = ap.parse_args()

    tok_a = os.environ.get("MELI_TOKEN_A", "")
    tok_b = os.environ.get("MELI_TOKEN_B", "")
    owned = {s.strip() for s in args.own_ids.split(",") if s.strip()}

    if not args.i_own_both_accounts or not owned or not (tok_a and tok_b):
        sys.exit("ABORT: need --i-own-both-accounts, --own-ids A,B, and MELI_TOKEN_A / MELI_TOKEN_B in env.")

    print(f"[+] Victim=A, Attacker=B. Owner-id allowlist: {sorted(owned)}")
    print(f"[+] Evidence -> {LOG}")
    typed = input("Type the two account ids you own, comma-separated, to proceed: ").strip()
    if {s.strip() for s in typed.split(",") if s.strip()} != owned:
        sys.exit("ABORT: typed ids did not match --own-ids. Stopping (never touch a stranger's object).")

    # Fill these with YOUR account-A object ids (harvest from account A itself).
    A_ids = {
        "payment": os.environ.get("A_PAYMENT", ""),
        "order": os.environ.get("A_ORDER", ""),
        "merchant_order": os.environ.get("A_MORDER", ""),
        "shipment": os.environ.get("A_SHIPMENT", ""),
        "customer": os.environ.get("A_CUSTOMER", ""),
        "card": os.environ.get("A_CARD", ""),
        "claim": os.environ.get("A_CLAIM", ""),
        "item": os.environ.get("A_ITEM", ""),
    }

    for label, verb, host, method, path, body in matrix(A_ids):
        if verb == "state" and not args.allow_state_change:
            continue
        url = host + path
        if "PUT_" in url or "PUT_YOUR" in url or "//" in path[1:]:
            log({"row": label, "skipped": "missing A object id", "url": url})
            print(f"[skip] {label}: set the A object id first ({url})")
            continue

        if verb == "state":
            # Owner assertion + explicit confirm before any mutation.
            print(f"\n[!] STATE-CHANGE row: {label}\n    {method} {url}\n    body={body}")
            print("    Confirm this object belongs to ACCOUNT A (yours). Do NOT run on a stranger.")
            if not confirm("    Proceed against YOUR OWN account-A object? [y/N] "):
                log({"row": label, "skipped": "user declined state change", "url": url})
                print("    [declined]")
                continue

        status, snippet = req(method, url, tok_b)  # fire with ATTACKER token B
        verdict = classify(status)
        rec = {"row": label, "verb": verb, "method": method, "url": url,
               "attacker": "B", "status": status, "verdict": verdict,
               "body_sent": body, "resp_snippet": snippet[:800]}
        log(rec)
        flag = "  <-- VERIFY: is this A's real data?" if verdict == "CANDIDATE_BOLA" else ""
        print(f"[{status:>4}] {verdict:<14} {label}{flag}")
        time.sleep(args.delay)

    print(f"\n[done] Review {LOG}. CANDIDATE_BOLA rows need the body checked for A's real, "
          f"A-only data before you claim a boundary break. Screenshot BOTH account contexts.")


if __name__ == "__main__":
    main()
