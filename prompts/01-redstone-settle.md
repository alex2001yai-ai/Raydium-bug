# Task prompt: HackenProof - RedStone Settle (primary target)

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
HackenProof program "RedStone Settle Smart Contracts, API, Webapp": https://hackenproof.com/programs/redstone-settle-smart-contracts-api-webapp
Review the SMART CONTRACTS ONLY (not the web app and not the API).

CODE UNDER REVIEW
Repository: https://github.com/redstone-finance/redstone-public-contracts
Pinned commit: f06cfcc33bc2b8ff023d31c8e7e6f93aaa046e24
Directory: packages/redstone-oev/snap
Five Solidity files (SettleNativeAtomicProvider, SnapMidas, SnapOpenEden, RedeemingSnap, storage), about 640 non-comment lines.

ALREADY AUDITED / KNOWN (read first, do not re-report)
- Nethermind NM-1102 (2026-11-03) and NM-1163 (2026-11-20), in packages/redstone-oev/audits
- Known issues REDS-1 to REDS-7 (SNAP_KNOWN_ISSUES.md in the repo)

PROGRAM RULES AS OBSERVED ON 2026-12-09 (re-verify on the live page)
- High = theft of more than 25% of funds held AND at least $5,000 (reward $5k-$10k). Critical = more than 50% AND at least $10,000 (reward $10k-$50k). Freezing counts only as Medium.
- Privileged roles are assumed honest. Owner "correction" functions never count.
- PoC must run on a mainnet fork. Reports without a runnable PoC are not accepted.
- Fee for submission $5, lost if the report is closed Informative.

FUNDS AT RISK
At block 26,594,817 SnapMidas held about 17,477.84 Morpho-vault shares (roughly $18.3k) and SnapOpenEden held 0. Re-read the live balances with read-only calls before you spend time. If 25% of what is held cannot reach $5,000, say that explicitly, because it caps what a High can be.
SnapMidas 0xdEEF55CD91aDb852fC6F7eb50a2411696Fd292Fe (vault shares token 0x8c106EEDAd96553e64287A5A6839c3Cc78afA3D0)
SnapOpenEden 0x4e8e43608e0a07BC8335f768a02571314F76a734

TOOLING
Foundry. Fork Ethereum mainnet with forge test --fork-url $ETH_RPC_URL --fork-block-number <pinned>. The human supplies ETH_RPC_URL.

SPECIFIC ANGLES WORTH TESTING
Redeem and settle paths that move vault shares; price/rate or signed-data handling in SettleNativeAtomicProvider; share-to-asset conversion and rounding in the Morpho-vault interaction; anything permissionless that changes balances; re-entrancy through token or vault callbacks; state left inconsistent between the Snap contracts. Check each against REDS-1..7 before investing time.

TIME BOX
12-16 hours of work. The surface is five files, so you may finish earlier.

WORKFLOW (stop early if the surface is exhausted)
0. Re-check the program page: scope, severity table, known issues, submission count, any changes since this brief. Record the date and block/slot you use.
1. Read prior audit reports and known issues. Write down the vulnerability classes they already cover.
2. Map the code: assets and where value sits, actors and trust assumptions, every external call, every state change that moves value, every place a price, rate, share count or signature is trusted.
3. Write at least 15 attack hypotheses ranked by (impact x plausibility). Derive them from the actual code. Where they apply, cover: accounting and rounding, share inflation / first-depositor effects, ordering and re-entrancy, access control, input and signature validation (replay, domain separation, staleness), integration assumptions about external tokens and vaults, upgrade or storage assumptions, and permissionless griefing. Discard any that need a malicious privileged role if the program assumes privileged roles are honest.
4. Test hypotheses cheapest-first. Keep a log of each hypothesis with: tested or not, result, one-line reason it failed. Failed hypotheses are valuable output.
5. For any hypothesis that works, minimise the PoC, compute the USD impact precisely, and check it against the severity thresholds and the exclusion list. If it falls below High, say so plainly and do not upgrade it.
6. Deliver the report.

OUTPUT (write to a file named findings-redstone-settle.md)
- Verdict first: "Valid High/Critical found" / "Only lower severity found" / "No finding within scope and time".
- Per finding: title, affected file and function, root cause, attacker steps, PoC test file path and the exact command to run it, impact in USD vs threshold, why it is not a known issue, suggested fix.
- Coverage section: files and functions reviewed, hypotheses tested and why each failed, areas NOT reviewed.
- UNVERIFIED section: everything you could not confirm.
