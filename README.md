# Raydium CPMM — Security Audit (deployed program)

Independent High-severity vulnerability hunt against the **deployed** Raydium constant-product AMM
`CPMMoo8L3F4NbTegBCKVNunggL7H1ZpdTHKxQB5qKP1C` (Solana mainnet-beta).

## Result in one line
**0 confirmed High** in the deployed program · **1 Medium** (oracle TWAP donation-backdating — real,
cheap, unprivileged, but the CPMM never consumes its own oracle, so no direct CPMM-fund loss) · 4
Low/Informational. The prior report's "High" oracle claim is **reclassified to Medium**; the "zero-leg
deposit" and "transfer-hook" candidates are **not deployed vulnerabilities**. A second, historical-pattern
-driven hunt (round-trip-swap fee-rounding arbitrage, a full re-read of every admin-gated and
newest/least-reviewed instruction) found nothing further — see `FINDINGS_LEDGER.md` R-04 for what was
tested and why none of it changes the result.

## Documents
- **`AUDIT_REPORT.md`** — full report (executive summary, findings, rejected candidates, coverage, next steps).
- **`FINDINGS_LEDGER.md`** — structured ledger (one row per candidate with root cause, exploit path, status).
- **`evidence/deployment_verification.txt`** — on-chain hash, upgrade authority, OtterSec status, and the
  source-correspondence fingerprint.
- **`reproducers/`** — runnable evidence.

## Deployed-version correspondence (summary)
Deployed logic = `raydium-io/raydium-cp-swap` master HEAD **`3d69122`** (high confidence, via the ELF's
embedded instruction set / source paths; `feat/transfer-hook` ruled out by marker absence). Byte-exact
reproduction **not** achieved (OtterSec `is_verified=false`; no matching toolchain here). Program is
**upgradeable**.

## Reproduce

**1. Oracle backdating (primary finding), against the real program source:**
```bash
git clone https://github.com/raydium-io/raydium-cp-swap
cd raydium-cp-swap && git checkout 3d69122
# paste reproducers/oracle_backdating_oracle_rs_test.rs into the `observation_test` module
#   in programs/cp-swap/src/states/oracle.rs, then:
cargo test --lib audit_oracle_donation_is_backdated_over_idle_gap -- --nocapture
```
Standalone (no clone needed):
```bash
rustc -O reproducers/oracle_backdating.rs -o /tmp/obd && /tmp/obd
```

**2. Deployed-program verification (read-only mainnet RPC):**
```bash
python3 reproducers/verify_deployment_elf.py     # dumps ELF, prints sha256, upgrade authority, deploy slot
python3 reproducers/recheck_deploy_slot.py       # re-confirms slot + hash stability
```

**3. Curve/fee math invariants (existing suite):**
```bash
cd raydium-cp-swap && cargo test --lib        # 21/21 pass incl. value-non-decrease proptests
```

**4. Independent 90k-case curve/fee/LP fuzzer (renewed hunt):**
```bash
# in the same 3d69122 clone:
cp reproducers/curve_fuzz.rs programs/cp-swap/src/curve/audit_fuzz.rs
printf '\n#[cfg(test)]\nmod audit_fuzz;\n' >> programs/cp-swap/src/curve/mod.rs
cargo test --lib audit_fuzz -- --nocapture
# 6/6 pass: 3 single-swap value-safety invariants (both swap dirs, both creator-fee modes, full fee
# range) + 2 round-trip-swap fee-rounding-arbitrage invariants (100k cases, incl. dust amounts where
# fees round to zero) + a #[should_panic] case pinning the F-05 boundary panic (output >= reserve).
```

## Safety
All work is read-only against public chain data and local tests. No live pools were touched, no funds moved.
