# Task prompts, one per target

Each file is a standalone prompt. Give one file to one AI agent in its own workspace.

| File | Target | Platform | When to use |
|---|---|---|---|
| 01-redstone-settle.md | RedStone Settle | HackenProof | Primary. Five files, about 640 lines. Needs HackenProof reputation of at least 100 |
| 02-enzyme-onyx.md | Enzyme Onyx | Immunefi | Fallback. Solidity. Focus on the recently added SyncRedeemHandler |
| 03-orca-xorca.md | Orca xORCA | Immunefi | Alternate to Onyx if you prefer Rust/Solana |
| 04-metric.md | Metric | Immunefi | Lowest priority. Heavy audit and contest overlap |

Things the AI cannot do for you (human steps before and after):
1. HackenProof: check your score is 100 or more, start the KYC request, read the T&C excluded-country list yourself.
2. Immunefi: Human Passport score of 25 (or ZKPassport), buy credits, check your whitehat level, note the limit of one report per 24 hours for accounts with no paid report.
3. Re-read each program page the day you start, because scope, balances and rules move.
4. Review every finding yourself. Re-run the PoC, then submit only what you can defend. Never submit AI output unreviewed.

Sources and the reasoning behind the ranking: reports/Best fast payout bounty programs shortlist.md
