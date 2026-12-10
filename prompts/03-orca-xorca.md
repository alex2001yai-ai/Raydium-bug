# Task prompt: Immunefi - Orca xORCA (alternate, Solana/Rust)

Paste everything below the line into the AI agent. The agent needs a fresh workspace with git, a toolchain for the target (Foundry, or Rust/Solana tooling) and a read-only RPC URL.

---

ROLE
You are a smart-contract security researcher doing an AUTHORIZED bug-bounty review of a public program. The program owner invites this research and publishes its scope and rules. Your job: find a valid High or Critical vulnerability in the in-scope code, or conclude, with evidence, that none exists within the time box. A well-documented "no finding" is an acceptable result. Inflated or unproven findings are not.

RULES OF ENGAGEMENT (non-negotiable)
1. Scope. Work only on the in-scope assets named in the program page. Fetch the live program page first and quote the scope, severity table, known-issues and out-of-scope text you rely on. If the page disagrees with this brief, the page wins; say so.
2. Read-only on live networks. Use a public RPC for reads only (eth_call, getAccount, logs). Never send a transaction to a live network, never use real keys or funds, never interact with a live deployment in a state-changing way.
3. Proof happens locally. Every exploit is demonstrated only on a local fork or local test validator at a pinned block/slot.
4. Code review only. Do not scan, probe or load-test the target's website, API, servers or infrastructure, and do not contact or social-engineer anyone.
5. Known issues first. Read every published audit report and the known-issues list before hunting. Do not report anything already listed there or any variant the program excludes.
6. Evidence standard. A finding exists only if you have (a) a passing automated test that reproduces it on the fork, (b) the exact attacker steps, (c) the impact computed in USD against the program's own severity definition and thresholds. Anything less is a "lead", labelled as such.
7. No padding, no guessing. Do not claim a High/Critical you cannot prove. Mark anything you could not verify as UNVERIFIED.
8. You do not submit anything. Stop and hand the write-up to the human, who reviews it and decides whether to submit.

TARGET
Immunefi program "Orca", xORCA asset only: https://immunefi.com/bug-bounty/orca/information/
The Whirlpools program (about 42.5k nSLOC, heavily used) is NOT a target for this task.

CODE UNDER REVIEW
The public xORCA program source linked from the program's scope page (about 1.57k nSLOC Rust per earlier measurement). Added to scope on 2026-01-08. Confirm that the deployed program matches the audited and public source (compare on-chain program data hash with a build of the source if feasible; if not feasible, mark UNVERIFIED).

ALREADY AUDITED / KNOWN (read first, do not re-report)
One Sec3 report dated 2025-09-24 with 9 findings (including H-01 vault inflation, marked resolved). Read it fully, then check that each fix is actually complete and that variants are not left open.

PROGRAM RULES AS OBSERVED ON 2026-12-09 (re-verify on the live page)
- High is a fixed $50k. The Critical table says "up to $500k" with no table minimum (prose elsewhere suggests $100k and a possible 10% of damage cap). Quote the exact wording.
- Primacy of Rules: only the listed assets and addresses count. A code-level proof of concept is mandatory. Submission fee $25 in Immunefi credits.
- Payouts are made by the Orca team; part may be in ORCA tokens and vested. Note this in the report.

TOOLING
Rust. Build local tests with LiteSVM, solana-program-test or Bankrun, loading account state fetched read-only from a public Solana RPC at a pinned slot. Do not send transactions to any cluster except a local test validator.

SPECIFIC ANGLES WORTH TESTING
Exchange-rate and share maths (inflation or donation attacks, rounding direction, zero-supply edge cases); stake and unstake and withdrawal-state transitions; account validation (owner, signer, PDA seeds, program id checks, token program checks including token-2022 behaviours); CPI into other programs and what they can change; arithmetic overflow and precision loss; anything permissionless that changes the exchange rate; whether prior fixes can be bypassed.

TIME BOX
24-30 hours of work. Use this one instead of Onyx only if you are stronger in Rust/Solana than in Solidity.

WORKFLOW (stop early if the surface is exhausted)
0. Re-check the program page: scope, severity table, known issues, submission count, any changes since this brief. Record the date and block/slot you use.
1. Read prior audit reports and known issues. Write down the vulnerability classes they already cover.
2. Map the code: assets and where value sits, actors and trust assumptions, every external call, every state change that moves value, every place a price, rate, share count or signature is trusted.
3. Write at least 15 attack hypotheses ranked by (impact x plausibility). Derive them from the actual code. Where they apply, cover: accounting and rounding, share inflation / first-depositor effects, ordering and re-entrancy, access control, input and signature validation (replay, domain separation, staleness), integration assumptions about external tokens and vaults, upgrade or storage assumptions, and permissionless griefing. Discard any that need a malicious privileged role if the program assumes privileged roles are honest.
4. Test hypotheses cheapest-first. Keep a log of each hypothesis with: tested or not, result, one-line reason it failed. Failed hypotheses are valuable output.
5. For any hypothesis that works, minimise the PoC, compute the USD impact precisely, and check it against the severity thresholds and the exclusion list. If it falls below High, say so plainly and do not upgrade it.
6. Deliver the report.

OUTPUT (write to a file named findings-orca-xorca.md)
- Verdict first: "Valid High/Critical found" / "Only lower severity found" / "No finding within scope and time".
- Per finding: title, affected file and function, root cause, attacker steps, PoC test file path and the exact command to run it, impact in USD vs threshold, why it is not a known issue, suggested fix.
- Coverage section: files and functions reviewed, hypotheses tested and why each failed, areas NOT reviewed.
- UNVERIFIED section: everything you could not confirm.
