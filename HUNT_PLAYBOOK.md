# Critical/High Bug Hunt — Master Playbook

A repeatable method for finding a Critical or High severity, Immunefi-payable
vulnerability in a mature, previously-audited smart contract codebase inside a
24–48 hour window. Target-agnostic; current default target and its state are
in **Part 4**.

Constraints this plan is built for: High reward floor ≥ $5,000, no KYC
required, researcher level not gated (or you clear the gate), payout path open
to you.

---

## Part 0 — The honest premise

No method makes a Critical/High *findable on demand*. Every program with a
real audit history has had its obvious bugs removed. What you can control is
**where the ratio of (code that exists) to (code that has been adversarially
reviewed) is worst** — and then spend your hours only on that gap, not on the
whole protocol.

This is why target selection already did most of the work: the right target
is not "under-audited" in general, it's **recently changed in a way that
post-dates its last full review.** The plan below is how to exploit that gap
efficiently once you have one.

Corollary: if Phase 1 (below) finds no real diff — the "new" code is already
covered by a known-issues entry, already rejected in public out-of-scope
notes, or the audit you thought was stale actually covers current HEAD — **stop
and switch targets.** Don't spend hour 3–40 proving that to yourself the hard
way. This is the single most common way solo hunters burn a weekend.

---

## Part 1 — Vulnerability classes that survive audits

Audits are time-boxed, file-scoped, and pattern-based. They are *systematically*
weak against these classes — hunt for these first, not for generic bugs:

1. **Cross-boundary invariant breaks.** Two components are each individually
   correct per their own audit, but no one checked the invariant that holds
   *across* the seam when they interact — especially when one side is new and
   one side is old. (This is the Yearn pattern: a new epoch-weight mechanism
   replacing an old one; the governance layer consuming it wasn't re-verified
   against the new mechanism's edge cases.)
2. **State-machine drift at async/queue boundaries.** Deposit→pending→claim
   flows, partial fills, redemption queues, epoch rollovers. Look at what
   happens on: double-claim, claim-during-pending-update, claim after a
   parameter change mid-flight, zero-amount edge, last-depositor-exits edge.
3. **Oracle/price freshness mismatches between adapters** that share a
   nominal interface but have different staleness/decimals/rounding
   assumptions baked in by different authors at different times.
4. **Access-control regressions from signature changes.** A function gets an
   overload or an extra parameter to support a new feature; the *old*
   authorization check doesn't necessarily cover the *new* entrypoint's
   semantics. (This is the Gearbox DegenNFT pattern from the earlier screen.)
5. **Admin/parameter-change interactions with user invariants.** Retroactive
   fee changes, cap changes, bound changes applied to *existing* positions
   instead of only new ones. Audits usually check the setter's bounds, not
   what the setter does to state that already exists.
6. **Audit-scope boundary bugs.** Every audit PDF lists exact files in scope.
   The glue code *between* those files — routers, factories, adapters that
   call two audited contracts — is the single most under-reviewed category
   in any mature protocol. Diff "files named in the latest audit" against
   "files actually in the current PR/commit" to find it mechanically.
7. **Known-issue bypass.** Read every published known-issue's *stated
   mitigation or precondition* — not just its headline. Then ask: does a new
   code path (one added after the known-issue was written) violate that
   precondition? Immunefi explicitly pays a bypass of a documented fix as a
   **new, eligible finding** — this is the highest-expected-value move in
   this entire playbook on a mature target, because it starts from a vetted
   root cause instead of a blind search.
8. **Decimal/unit mismatches across chains.** Same contract deployed on two
   chains with different token decimals or oracle precision; logic ported
   without re-deriving the constant.
9. **New external call inside an old reentrancy boundary.** The codebase has
   guards; a *new* adapter/strategy introduces an external call the guard's
   scope wasn't written to anticipate.
10. **Zero-value / zero-address / first-interaction edges** in whatever
    subsystem was most recently touched — these are cheap to check and
    disproportionately missed in rushed re-audits of "just a small change."

Do not hunt for generic reentrancy, generic overflow, or generic missing
access-control in *old, stable* code. If it were there, it would have been
found in the 3rd or 4th audit pass already. Spend zero hours there.

---

## Part 2 — The process, with a clock

Budget assumes a 44-hour working window inside your 48 hours (leave slack for
sleep/food and a final buffer). Adjust proportionally for 24h.

### Phase 1 — Lock the diff, not the protocol (Hour 0–2)
**Goal:** produce a short, named list of exactly what code is "new" relative
to the last thing a third party reviewed.
- Pin the commit the last audit covered. Pin current HEAD (or the deployed
  commit if different — deployed state is what matters for a PoC).
- `git diff <audited-commit>..<current/deployed-commit> -- <in-scope paths>`
  Read every hunk. Not every file — every hunk.
- Cross-reference against the program's published known-issues and
  out-of-scope lists. Anything already named there is dead; discard it from
  consideration entirely (don't just avoid submitting it — don't spend hours
  re-deriving it).
- **GO/NO-GO:** If the diff is empty, trivial (docs, comments, gas-only), or
  entirely covered by known-issues — **abort to backup target now.** Don't
  rationalize a smaller diff into a bigger effort.

### Phase 2 — Build the invariant model for the changed surface only (Hour 2–5)
- For each changed contract/function, write down in plain language: what must
  always be true (conservation of value, monotonicity of a counter, one-way
  state transitions, who can call what and when).
- Do this from the code, not from docs — docs describe intent, code is what
  executes. Where they disagree, that disagreement is itself a lead.
- Explicitly list every external call the new code makes and what it assumes
  about the callee's behavior (does it trust the return value? the absence of
  reentrancy? atomicity?).

### Phase 3 — Hypothesis generation, ranked (Hour 5–7)
- Produce 3–6 named hypotheses of the form: "If [actor] does [action] during
  [state], then [invariant] breaks, causing [fund impact]."
- Rank by (a) plausibility given Phase 2, (b) size of fund impact if true —
  you need to clear the severity floor, so a hypothesis that tops out at a
  $200 griefing isn't worth testing first even if it's easy.
- Write these down. This list is your commitment device against sunk-cost
  drift later.

### Phase 4 — Known-issue bypass pass (parallel to Phase 3, Hour 5–9)
- For every known issue and every rejected out-of-scope claim on the
  program's page, re-read the *mitigation/precondition*, not the headline.
- Ask: has any code changed since that entry was written that could violate
  the precondition? This is a targeted, mechanical check — fast to do, and
  if it hits, it's close to the strongest submission you can make (vetted
  root cause + you found the bypass).

### Phase 5 — Disprove fast (Hour 7–16)
- Attack your own top hypothesis first, not the easiest one. Write the
  smallest possible test (Foundry/Hardhat fork test, or language-appropriate
  equivalent) that would prove or kill it in under an hour.
- **Kill criterion:** if a hypothesis requires three or more "and this also
  has to be true" conditions stacked, it is probably wrong. Real bugs in
  mature code are usually one sharp insight, not a chain of assumptions.
- Move to the next-ranked hypothesis the moment one is dead. Do not polish a
  disproven idea.
- **Decision gate at hour ~16:** you need a hypothesis that has *survived*
  active attempts to kill it, with a concrete state transition that breaks an
  invariant — not just "seems suspicious." If nothing has survived by here,
  this is your last natural point to switch targets within a 44-hour budget.
  Switching later rarely leaves enough runway to find, build, and write up a
  replacement.

### Phase 6 — Build the real PoC (Hour 16–28)
- Immunefi requires a **runnable exploit**, not steps, not pseudocode, not a
  modified-mock test. It must run against the actual deployed (or
  current-HEAD, if pre-deployment) contracts on a local fork.
- Test on a mainnet/testnet **fork only** — never against live mainnet or
  public testnet. This is a permanent-ban-level violation, not a style note.
- Optimize attack parameters once the core exploit works: find the
  configuration that maximizes provable funds-at-risk. This is directly tied
  to your payout, and a bigger, cleaner number also makes the report easier
  for the project to confirm quickly.
- Keep the PoC self-contained: someone who has never seen your hypothesis
  should be able to run it and watch the impact happen, with no missing
  steps.

### Phase 7 — Severity math and scope re-check (Hour 28–32)
- Recompute funds-at-risk under the program's actual formula (10% of funds
  affected, floors, caps — re-read the live rewards page, don't rely on
  memory from target selection).
- Re-verify: is the exact contract/address you exploited *currently* listed
  in scope? Scope changes; re-check right before writing, not just at Hour 0.
- Re-check known-issues and out-of-scope lists one more time — if the project
  updated them mid-hunt (common on active programs), you want to know before
  you submit, not after.

### Phase 8 — Write the report (Hour 32–40)
Use Immunefi's structure exactly — deviating costs you review time, which
costs you SLA clock:
- **Title:** vulnerability class + function + impact in one line.
- **Brief:** one paragraph, what and so-what.
- **Details:** full technical explanation, code snippets, no hand-waving.
- **Impact:** the specific impact from the program's in-scope list, with your
  funds-at-risk calculation shown, not asserted.
- **Risk breakdown:** use Immunefi's severity classification system
  explicitly (not CVSS).
- **Recommendation:** a concrete fix. This is not optional padding — it
  demonstrates you understand the root cause, which measurably affects
  whether triage trusts the report on first read.
- **PoC:** the runnable code from Phase 6, with exact run instructions.

### Phase 9 — Submit and manage the clock (Hour 40–44)
- Submit through the Immunefi dashboard only — never by email, never
  directly to the team. Off-platform contact invalidates the negotiation.
- Note the escalation timestamp. SLA clock (acknowledgement, decision,
  payment) starts there, not at your submission time.
- If escalation or acknowledgement is overdue, use the dashboard's request-
  help / mediation path — don't let it sit silently.

---

## Part 3 — Red flags: stop and reconsider

- Your hypothesis needs an admin/privileged actor to misbehave. Most programs
  explicitly exclude this (trusted-role assumption) unless the role exceeds
  its *own* stated limits.
- Your hypothesis only works if you also control a flash-loan-sized position
  with real capital risk to yourself — check the program's "Attack
  Investment Amount" standard before investing hours; many downgrade or
  reject attacks requiring unrealistic capital.
- The impact you'd report is "unfair" or "suboptimal," not "funds lost or
  frozen." Programs routinely exclude pure fairness/design complaints.
- You've spent more than ~6 hours on one hypothesis with no state-transition
  proof, only suspicion. Kill it.
- You find yourself re-deriving something that's already in the known-issues
  or out-of-scope list under different words. Stop immediately — it will be
  closed as duplicate regardless of how you phrase it.
- The "bug" only manifests with mocked contracts or a hand-modified version
  of the code. Immunefi explicitly rejects PoCs built this way.

---

## Part 4 — Current default target: Yearn stYFI / YBC / governance

Selected for: fresh in-scope code (stYFI/YBC added 2026-07-01), a documented
High that was *replaced* rather than patched (commit `0f0f779`, since the May
2026 audit found a High in the YBC voting-weight ramp), a *named, specific*
follow-up Medium in the August 2026 governance audit whose current fixed/open
status is **not yet confirmed**, High floor $5k–$20k, no KYC, no researcher-
level gate.

### Immediate next actions (do these before Phase 1 above)
1. **Attach the Yearn governance/stYFI repo** and pin three commits:
   - `26001f97757e092fb65979665679b49f713c45da` — YBC audit commit (May 2026)
   - `a22c0ac31a55d2336c01cbbff63c46398cf31902` — governance audit start
   - `9395d5e6fffdfe21fda32af94d32fca1a4f7840b` — governance audit final
   - `0f0f779` — the replacement commit (short hash from developer response;
     resolve to full hash on attach)
2. **Confirm current status of the August 2026 governance Medium** (late YBC
   votes escaping decay when they direct pooled weight). Check: is it fixed
   in a commit after `9395d5e`? If fixed, is the fix itself diffable for a
   bypass (Part 1, item 7)?
3. **Confirm stYFI/YBC contracts are in Yearn's actual in-scope table**, not
   just present in the repo — Yearn's bounty page scopes by an explicit
   helper-contract address list, not "everything in the repo."
4. **Check how much value the stYFI/YBC contracts actually hold.** This
   determines whether a confirmed bug clears Critical ($20k+ at risk) or only
   High/Medium — decides where to aim the PoC's optimized parameters.
5. Only once 2–4 are answered, run Phase 1 of this playbook for real: diff
   `26001f9`/`a22c0ac` → current deployed commit, read every hunk in the
   stYFI/YBC/governance paths.

### Backup target: Lido Lend
If Yearn's gap turns out to be closed (Medium already fixed, no bypass
found, or scope doesn't actually include stYFI/YBC): Lido Lend, Solidity,
launched 2026-11-27, three audits on record. Caveat already flagged: its
High tier only applies at ≥$250k at risk; below that it drops to Medium. Re-
run Phase 1–2 of this playbook against its three audit reports before
committing hours.

### Rejected this cycle (do not revisit without new evidence)
- **Enzyme Blue** — 10-year-old protocol, continuous-audit model (26
  ChainSecurity reports since 2021), every recently-added subsystem already
  has published known-issues or publicly rejected claims against it. Fast
  payout median, bad discovery odds.
- **Sky, GMX** — heavily and recently audited by multiple firms; GMX also
  blocks novice-level researchers.
- **Raydium CLMM/CPMM** — already spent a week here with no Medium found;
  Sec3-reviewed; no new evidence changes that.
- **Origin, Obyte, Olympus** — fail the $5k High floor or have no real High
  tier at all.

---

## Part 5 — Immunefi mechanics, reference

- **SLA (from escalation, not submission):** Critical ack 48h, High ack 96h;
  decision High/Critical ≤14 days, Low/Medium ≤7 days; payment High/Critical
  ≤14 days, Low/Medium ≤7 days. These are ceilings, not medians — use each
  program's *measured* median (its directory page) for realistic expectations,
  not this table.
- **Jurisdiction:** payouts barred only for OFAC/UNSC-sanctioned-country
  residents. Uzbekistan is not on that list. KYC, where required, is between
  you and the project, not Immunefi.
- **Rate limit:** max 5 report submissions per 48h window platform-wide.
- **Never:** test on mainnet or public testnet, submit via email, negotiate
  off-dashboard, disclose publicly before fix+payment, submit AI-generated/
  scanner output without your own verified impact analysis.
