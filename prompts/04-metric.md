# Task prompt: Immunefi - Metric (lower priority)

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
Immunefi program "Metric": https://immunefi.com/bug-bounty/metric/information/

CODE UNDER REVIEW
About 7.85k nSLOC Solidity across the pool, periphery and oracle repositories linked from the scope page (pool-contracts, periphery-contracts and the oracle repo under github.com/Metricxyz, confirm names on the scope page). Focus ONLY on code changed after the last audit. Earlier notes found periphery commits dated 2026-11-12 (#68 adds nonReentrant to addLiquidity, #69 changes ladder-side resolution) and one logic change in the pool core since the last audit (per the repo README). Establish whether the deployed bytecode includes those changes and, if it does not, what that means (UNVERIFIED in my notes).

ALREADY AUDITED / KNOWN (read first, do not re-report)
Five audit reports (Zellic original and September re-audit, three Sherlock reports) plus a Sherlock public contest on 5,862 nSLOC that drew 3,307 submitted issues, plus the Known_issues repository. The program treats audit reports and contest results as known issues. A Medium has already been paid to another researcher. Expect heavy overlap: before writing any PoC, search all audit and contest material for the same root cause.

PROGRAM RULES AS OBSERVED ON 2026-12-09 (re-verify on the live page)
- Critical $50k-$500k, High $10k-$50k (High reportedly capped at 20% of funds, with a floor at the tier minimum). Paid in USDC, no KYC listed, Primacy of Impact, a runnable PoC is required, submission fee $50, and "novice" whitehat accounts are reportedly blocked.
- TVL was about $30.6M on 2026-12-09. Recompute the maximum realistic loss for each finding.

TOOLING
Foundry, fork at a pinned block on the chain named on the scope page. The human supplies the RPC URL.

SPECIFIC ANGLES WORTH TESTING
Differences between audited and current periphery code; re-entrancy and ordering around addLiquidity and settlement; ladder-side resolution logic; oracle input handling and staleness; rounding and accounting in liquidity add/remove; permissionless functions that change pool state.

TIME BOX
24-30 hours, restricted to code changed after the last audit. Do this only if the earlier targets are exhausted or blocked.

WORKFLOW (stop early if the surface is exhausted)
0. Re-check the program page: scope, severity table, known issues, submission count, any changes since this brief. Record the date and block/slot you use.
1. Read prior audit reports and known issues. Write down the vulnerability classes they already cover.
2. Map the code: assets and where value sits, actors and trust assumptions, every external call, every state change that moves value, every place a price, rate, share count or signature is trusted.
3. Write at least 15 attack hypotheses ranked by (impact x plausibility). Derive them from the actual code. Where they apply, cover: accounting and rounding, share inflation / first-depositor effects, ordering and re-entrancy, access control, input and signature validation (replay, domain separation, staleness), integration assumptions about external tokens and vaults, upgrade or storage assumptions, and permissionless griefing. Discard any that need a malicious privileged role if the program assumes privileged roles are honest.
4. Test hypotheses cheapest-first. Keep a log of each hypothesis with: tested or not, result, one-line reason it failed. Failed hypotheses are valuable output.
5. For any hypothesis that works, minimise the PoC, compute the USD impact precisely, and check it against the severity thresholds and the exclusion list. If it falls below High, say so plainly and do not upgrade it.
6. Deliver the report.

OUTPUT (write to a file named findings-metric.md)
- Verdict first: "Valid High/Critical found" / "Only lower severity found" / "No finding within scope and time".
- Per finding: title, affected file and function, root cause, attacker steps, PoC test file path and the exact command to run it, impact in USD vs threshold, why it is not a known issue, suggested fix.
- Coverage section: files and functions reviewed, hypotheses tested and why each failed, areas NOT reviewed.
- UNVERIFIED section: everything you could not confirm.
