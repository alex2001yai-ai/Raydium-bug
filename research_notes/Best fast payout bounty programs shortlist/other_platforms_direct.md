# Fast-payout High/Critical bounty targets outside Immunefi, HackenProof and audit contests (other platforms and direct programs), as of 2026-12-09

Scope of this note: bounty programs hosted on platforms other than Immunefi, HackenProof, Sherlock/CodeHawks/Cantina contests, plus self-hosted (direct) protocol and foundation programs. Prior notes (not repeated here): Code4rena closed, Hats hosted ops defunct, Cantina needs KYC and has no live timed contests, Immunefi 21-28 day SLA, HackenProof RedStone Settle as the prior best. All observations are dated 2026-12-09 unless stated. Claims I could not confirm are marked UNVERIFIED. Firecrawl was out of credits, so Parallel_Search, Tavily and fetch tools were used.

Criteria applied: (1) program's own table pays >= $5,000 minimum for High or Critical; (2) payable to an Uzbekistan resident; (3) short submission-to-payment time; (4) a Critical/High is realistically findable in about 48 hours.

Headline: no program outside the already-covered platforms passes all four criteria with documented evidence. The nearest candidates trade one criterion against another (details in Key Question 5).

---

## Key Question 1: Other bounty platforms (Intigriti, HackerOne, Bugcrowd, YesWeHack, BugRap, Remedy, AuditOne, Mantis, Vigil)

### Takeaway
The live crypto/smart-contract supply outside Immunefi and HackenProof is thin: Intigriti and YesWeHack have essentially no qualifying programs, HackerOne's crypto programs are mostly exchange/Web2 or paused, and the only platform programs with a High/Critical floor >= $5k and documented fast validation are a few Bugcrowd programs (OpenSea's Solana/contract targets, Fireblocks MPC) and Mantis (Inverse Finance). Every Web2 platform confirms bank/PayPal/crypto payouts but none names Uzbekistan as supported or unsupported.

### Cited Findings
- Intigriti: only about 1 crypto-tagged program, capped at $5k max, fiat-only payouts. [bugbounty.fyi Intigriti](https://bugbounty.fyi/platforms/intigriti), [bountyhunte.rs Intigriti](https://bountyhunte.rs/platforms/intigriti) (observed 2026-12-09). Intigriti pays by wire, PayPal, Payoneer (UPI for India only), and notes Payoneer "can take more than a week". [Intigriti payout methods](https://kb.intigriti.com/en/articles/3379502-payout-methods). Once in "Processing", 1-3 working days inside Belgium and 3-5 working days international. [Intigriti payout lifecycle](https://kb.intigriti.com/en/articles/3379564-payout-lifecycle). A payout enters "Error" until ID verification is complete. [Intigriti payouts](http://kb.intigriti.com/en/articles/13653510-payouts)
- YesWeHack: 0 smart-contract programs observed. [bugbounty.fyi YesWeHack](https://bugbounty.fyi/platforms/yeswehack) (2026-12-09), [bugbounty.fyi platforms](https://bugbounty.fyi/platforms)
- HackerOne: about 5 crypto-tagged programs, mostly Web2/exchange. [bountyhunte.rs HackerOne](https://bountyhunte.rs/platforms/hackerone). Coinbase's web3 scope moved to Cantina [HackerOne Coinbase updates, 29 Jul 2026](https://hackerone.com/coinbase/updates), [Cantina Coinbase onchain](https://cantina.xyz/bounties/55316f42-3c5e-4746-9bd0-0f18dcbc344b). Stellar moved Immunefi to HackerOne and is currently paused [HackerOne Stellar](https://hackerone.com/stellar); Cosmos moved HackerOne to Immunefi [HackerOne Cosmos](https://hackerone.com/cosmos).
- HackerOne payout mechanics: ID verification (Veriff), a payment method and a tax form are required; methods are PayPal (1-2 days), BTC/USDC wallet (1-2 days, $15 minimum) and bank transfer via Currencycloud (1-10 days, Swift or local); payments are not processed on the first or last day of the month. [HackerOne payment preferences](https://docs.hackerone.com/en/articles/8395720-payment-preferences). HackerOne's own FAQ says about 7-10 days after award. [HackerOne payment FAQs](https://docs.hackerone.com/en/articles/8399426-payment-faqs)
- Bugcrowd: about 4 crypto-tagged programs. [bountyhunte.rs Bugcrowd](https://bountyhunte.rs/platforms/bugcrowd). Payment by bank transfer and PayPal (Bitcoin for select programs); tax form required. [Bugcrowd payment methods FAQ](https://docs.bugcrowd.com/researchers/payments/frequently-asked-questions-payment-methods), [Bugcrowd setting up payment methods](https://docs.bugcrowd.com/researchers/payments/setting-up-payment-methods/). Bugcrowd's FAQ says an accepted reward is paid "the following Wednesday" if rewarded before 12:00am PT Wednesday (page dated 2022). [Bugcrowd hacker FAQ](https://www.bugcrowd.com/hackers/faqs)
- Bugcrowd OpenSea program: P1 $50,000, P2 $10,000, P3 $3,000 (web) / $500 (Seadrop, Fee Collector), P4 $250; "OpenSea Solana Marketplace Program" is an in-scope target (OpenSea's fork of the Tensor marketplace program) with P1 $50,000 / P2 $10,000 / P3 $3,000 / P4 $250; Seadrop and Fee Collector contracts P1 $50k / P2 $10k; Seaport deployment P1 $3,000,000 / P2 $100,000 / P3 $25,000. Program page shows 75% of submissions accepted or rejected within 5 days (last 3 months), 204 vulnerabilities rewarded, average payout $1,998.61. [Bugcrowd OpenSea](https://bugcrowd.com/engagements/opensea) (fetched 2026-12-09; page metadata date 2025-01-27, so the three-month stats are a cached snapshot of unknown exact date).
- Bugcrowd Fireblocks MPC: P1 $50k-$150k, P2 $15k-$50k, P3 $3k-$15k, P4 $200-$3k; target is Fireblocks' C++ MPC implementation; 75% of submissions validated within 3 days, 24 vulnerabilities rewarded, average payout $1,236.36, scope rating 1 of 4. [Bugcrowd Fireblocks MPC](https://bugcrowd.com/engagements/fireblocks-mbb-og2) (fetched 2026-12-09, page dated 2026-02-19)
- Bugcrowd BNB Smart Chain program exists. [Bugcrowd smartchain](https://bugcrowd.com/engagements/smartchain-mbb-og) (UNVERIFIED reward table, not re-checked this session). Electroneum ETN-SC on Bugcrowd: P1 $5k-$12k with a validation tail of about 16 days and low average payout (observed earlier this session, source page not re-fetched; UNVERIFIED in this write-up).
- Mantis (Inverse Finance's self-serve platform, "bug bounties without the middleman"): Inverse Finance program, Critical $15,000-$100,000 (10% of funds at risk, min 15k, max 100k), High $5,000 flat, Medium $2,000, Low $300, paid in DOLA on Ethereum, coded PoC required, scope list 99 items, Ethereum mainnet, audits by Code4rena (Dec 2022), Nomoi (May 2023), yAudit (Jan 2024), Sherlock private (Oct 2025) and Sherlock contest (Nov 2025), table updated 2026-11-23. [Mantis Inverse Finance](https://mantis.inverse.finance/bounties/inversefinance/inverse-finance)
- Mantis Monolith Stablecoin Factory: Critical $5,000-$20,000, High $3,000, Medium $1,000, Low $250-$500, paid in DOLA; scope list 21 items; seven audits (Electisec/yAudit Jun 2025, ChainSecurity Oct 2025 and Mar-Apr 2026, Sherlock public contest Dec 2025, Sherlock AI, Nemesis AI, Zellic v12 AI, Apr 2026); includes the new CoinDAO governance layer; table updated 2026-11-18. [Mantis Monolith](https://mantis.inverse.finance/bounties/inversefinance/monolith-stablecoin-factory)
- Mantis also lists Flex and Stake DAO bounties; Stake DAO's table is "up to" style. [Mantis Stake DAO](https://mantis.inverse.finance/bounties/stakedao/stake-dao), [Mantis Flex](https://mantis.inverse.finance/bounties/flex/flex), [Stake DAO docs](https://docs.stakedao.org/bug-bounty). Mantis API reference: [Mantis API](https://mantis.inverse.finance/docs/api). No SLA or KYC text was found on any Mantis page I fetched.
- BugRap hosts Morph Network, MerlinChain and Safeheron programs. [BugRap Morph](https://bugrap.io/bounties/Morph%20Network), [BugRap Merlin](https://bugrap.io/bounties/MerlinChain), [BugRap Safeheron](https://bugrap.io/bounties/Safeheron), [BugRap about](https://bugrap.io/about). Reward tables and payout speed were not confirmed in this session (UNVERIFIED).
- Remedy (Hexens) hosts PancakeSwap, Polygon and Celo (C Labs) programs. [Remedy PancakeSwap](https://r.xyz/bug-bounty/programs/pancakeswap), [Remedy Polygon](https://r.xyz/bug-bounty/programs/polygon), [Remedy Celo](https://r.xyz/bug-bounty/programs/clabs-celo), [BBRadar Remedy](https://bbradar.io/platforms/remedy). Reward floors and SLAs not confirmed (UNVERIFIED).
- AuditOne's Calyx and Aurora programs pay in AURORA tokens locked for 1 year linearly (fails the speed and cash-value test). [AuditOne Calyx](https://www.auditone.io/bug-bounty/calyx), [AuditOne Aurora](https://www.auditone.io/bug-bounty/aurora)
- Vigil (Solana bounty platform) exists; no live program with a $5k floor was identified. [Vigil](https://www.vigilbounties.com/)
- Uzbekistan payability on Web2 platforms: HackerOne's page lists bank transfer, PayPal and BTC/USDC wallet but names no unsupported countries except that the bank must not be on an OFAC list [HackerOne payment preferences](https://docs.hackerone.com/en/articles/8395720-payment-preferences). Bugcrowd and Intigriti pages likewise do not name Uzbekistan (see links above).

### Inferences
- Crypto USDC (HackerOne) or bank wire is the realistic cash-out route for an Uzbekistan resident on Web2 platforms; PayPal availability for Uzbekistan is not something these pages confirm, so do not rely on it.
- Bugcrowd's published "75% validated within N days" metric plus a weekly Wednesday pay run is the best documented speed evidence in this whole set, but it measures validation, not the time until the vendor finishes triage on a P1/P2 smart-contract report, and it is a program-wide figure dominated by Web2 reports.
- Mantis programs are the only ones in this group where the same team that wrote the code pays directly with no KYC text visible, which probably means fast payment, but no document I found commits to a time.

### Gaps
- Uzbekistan-specific payout support for HackerOne, Bugcrowd and Intigriti was not found in any official page (UNVERIFIED either way). Check the payment-method setup screen before choosing a Bugcrowd/HackerOne target.
- BugRap, Remedy and Vigil reward tables, SLAs and KYC rules were not extracted. BNB Smart Chain and ETN-SC tables not re-verified.
- Whether the OpenSea Solana marketplace program is still live and unchanged, and its in-scope source repository and size, were not confirmed beyond the Bugcrowd target entry.

---

## Key Question 2: Direct / self-hosted protocol and foundation programs

### Takeaway
Most big-name protocol programs (Uniswap, Morpho, Pendle, Euler, Coinbase, Reserve, Polymarket, dYdX, Robinhood, Ondo Perps) sit on Cantina, which the prior notes already exclude for KYC and deposits, so the true self-hosted set is small: Ethereum Foundation (fast and identity-gated but "up to" caps only), Wormhole (new, deposit-gated), Firedancer (high bar, KYC after acceptance), TON (fee-gated, "up to" style), Tether, Frax and Agave. None combines a $5k floor with a documented sub-week payout.

### Cited Findings
- Ethereum Foundation: severity caps are Low up to $2,000, Medium up to $10,000, High up to $50,000, Critical up to $1,000,000 (no floor stated); rewards paid in ETH or DAI "after the submission has been validated, usually a few days later"; proof of identity (real name, PGP-encrypted to the EF legal team) and an ETH address required; response "allow up to a week" because of AI-generated submissions; sanctions language names North Korea and Iran as examples and does not name Uzbekistan; PoC required; submission via bbp-form.ethereum.org; no end date. [ethereum.org bug bounty](https://ethereum.org/en/bug-bounty/) (fetched 2026-12-09; page last updated 2026-05-20). Scope: consensus/execution specs, ten major EL/CL clients (Besu, Erigon, Geth, Nethermind, Reth, Lighthouse, Lodestar, Nimbus, Teku, Prysm), Solidity/Vyper compilers, deposit contract, C-KZG-4844 and Go-ETH-KZG. [ethereum.org bug bounty](https://ethereum.org/en/bug-bounty/)
- Glamsterdam multiplier: a Glamsterdam report eligible for the full standard cap could reach $2M at 2x; Sepolia activated 6 Oct 2026; the 1.5x window opens at Hoodi (15 Dec 2026, 19:12:24 UTC) and runs until one week before mainnet. [Guardian Security, 6 Dec 2026](https://guardian.security/blog/highest-paying-web3-bug-bounty-programs), [Ethereum blog Hoodi reschedule](https://blog.ethereum.org/2026/12/01/glamsterdam-hoodi-reschedule), [stake.fish Glamsterdam mainnet 26 Jan tentative](https://blog.stake.fish/news/news-glamsterdam-mainnet-january-26-tentative/), [Ethereum blog Glamsterdam testnets](https://blog.ethereum.org/2026/09/17/glamsterdam-testnet-announcement). Headline features: ePBS, block-level access lists, EIP-8037 gas repricing.
- Wormhole (self-hosted since 1 Dec 2026, Immunefi closed to new submissions): Critical $50,000-$500,000, High $10,000-$50,000, Medium $2,000-$10,000, Low up to $2,000 in USDC; every report needs a W token deposit (page lists 5,000 W, terms tie amount to claimed severity, plus about 0.003 SOL rent); deposit returned within 30 business days if no forfeiture or rejected without review (blog/solanahub) while other sources describe it as non-refundable in most cases; critical needs working PoC; AI tools allowed if disclosed and verified; testing on mainnet and guardian infrastructure prohibited. [Wormhole blog](https://wormhole.com/blog/introducing-the-wormhole-bug-bounty-program), [bounty.wormhole.com](https://bounty.wormhole.com/), [SolanaHub](https://solanahub.de/en/news/wormhole-bug-bounty-eigene-plattform), [CryptoBriefing](https://cryptobriefing.com/wormhole-launches-bug-bounty-platform-w-deposit), [Wisevoter](https://wisevoter.com/world/2026/12/01/wormhole-launches-bug-bounty-platform-token-deposit), [Crypto Impact Hub](https://cryptoimpacthub.com/wormhole-ditches-immunefi-house-bug-bounty-platform-requires-w-token). Payment timing "up to 30-90 days" and "identity checks" were seen in earlier reading this session; the terms page is JS-rendered and could not be re-read (UNVERIFIED).
- Firedancer (self-hosted since 2026, off Immunefi): terms version effective 2026-11-24. Critical $50k-$100k, High $10k-$50k, Medium $5k-$10k, Low $1k-$5k; response within 96 hours via GitHub Security Advisory after a non-refundable 1 SOL burn per submission; KYC mandatory before payout for everyone regardless of amount (legal name, DOB, government photo ID, W-8BEN/W-9, Solana payout wallet), screened against OFAC and watchlists, "residents of a sanctioned jurisdiction" ineligible, 30 days after acceptance to complete KYC; payout in USDC to the submitted Solana wallet. Scope: reachable code in the `firedancer` binary on the specified tag with Alpenglow consensus only; protocol-level Solana bugs go to Agave; PoC must be an end-to-end local-network reproduction (not a unit test); known-issue definition includes any public PR, issue, comment or branch. [Firedancer terms](https://bounty.firedancer.io/terms) (fetched 2026-12-09), [Firedancer submission page](https://bounty.firedancer.io/), [Solana Compass on Firedancer platform and 3x Alpenglow multiplier](https://solanacompass.com/news/firedancer-bug-bounty-platform-goes-live-with-3x-rewards-for-alpenglow-findings-after-jumps-1m-audit-contest). Alpenglow repo: [anza-xyz/alpenglow](https://github.com/anza-xyz/alpenglow).
- Agave (Anza): bounty rewards paid as 12-month locked SOL (observed earlier this session). [Agave security policy](https://github.com/anza-xyz/agave/security/policy) (UNVERIFIED exact wording, not re-read).
- TON: GitHub-hosted bounty with a 10 Gram fee per submission and "up to" style tiers. [ton-blockchain/bug-bounty](https://github.com/ton-blockchain/bug-bounty)
- Frax Finance: self-run bounty, $10M headline. [Frax docs bug bounty](https://docs.frax.com/protocol/security/bugbounty). Tether: two pages disagree on the smart-contract table (tether.to vs tether.io); an indicative $10M cap. [tether.to](http://tether.to/en/bug-bounty), [tether.io](https://tether.io/bug-bounty); [Guardian Security](https://guardian.security/blog/highest-paying-web3-bug-bounty-programs). Reward floors for both not extracted (UNVERIFIED).
- Spark moved from self-hosted to Immunefi. [Immunefi SparkLend](https://immunefi.com/bug-bounty/sparklend/information/), [Spark docs](https://docs.spark.finance/dev/security/bug-bounty-program). LayerZero V1 bounty on Immunefi ends 15 Dec 2026. [Guardian Security](https://guardian.security/blog/highest-paying-web3-bug-bounty-programs)
- Cantina-hosted examples seen (excluded by prior notes, listed for completeness): Uniswap $15.5M, Reserve, Polymarket, Coinbase, Morpho, Pendle, Ondo Perps, Euler, Robinhood, dYdX. [Cantina opportunities](https://cantina.xyz/opportunities/bounties). Cantina's Exactly program (self-triaged, started 12 Nov 2026): Critical max $25,000, High max $10,000, $50 deposit, KYC required to join, 112 findings already submitted (heavy competition). [Cantina Exactly](https://cantina.xyz/bounties/276fd65d-f84d-4be3-8e2a-88f1dc1cd959) (observed 2026-12-05)
- Optimism's program is on Immunefi. [Immunefi Optimism](https://immunefi.com/bug-bounty/optimism/information/)
- Percolator live-market bounty on Solana (toly): prize set is about $4,206.90 USDC total, far below the $5k floor, and already hunted heavily. [Solizardking/percolator-bounties](https://github.com/Solizardking/percolator-bounties)

### Inferences
- EF is the only direct program with explicit "usually a few days after validation" payment language, but "up to" caps mean no contractual floor for High, so criterion 1 is not strictly met. Its clients are large, heavily fuzzed code with elite competition, so criterion 4 is weak for a 48-hour sprint, although the Glamsterdam window (ePBS, BALs, gas repricing in fresh client code) is the thinnest-reviewed area.
- Wormhole and Firedancer each launched or re-launched in the last two weeks and pay well, but both stack barriers (deposit or burn, PoC rules, KYC, slow or unstated payment), which cuts competition but also lowers the odds of fast cash.
- No one directly hosted program found documents a time-to-payment under a week with a $5k floor.

### Gaps
- Wormhole terms text on jurisdiction, identity checks and payment timing (JS-rendered). Whether Wormhole's W deposit is refundable (sources conflict). Current W price and therefore the deposit's dollar cost.
- Firedancer payout timing after KYC is not stated; only the 96-hour first response and the 30-day KYC window.
- Safe, Chainlink, Compound, Balancer, Curve, Ethena, Arbitrum, Aave, Sky, Starknet and Sui direct-vs-platform hosting and tables were only partly checked; the ones I could place are on Immunefi, Cantina or Sherlock (Aave's Sherlock bounty live since 18 May 2026 per [Guardian Security Sherlock](https://guardian.security/blog/sherlock-bug-bounty-explained)) and are out of scope here.

---

## Key Question 3: Non-EVM ecosystems (Move, Cairo, Solana Rust/Anchor, TON, CosmWasm, Sway, Soroban, Near)

### Takeaway
Non-EVM programs that clear a $5k floor are almost all validator/client or chain-core bounties (Firedancer, EF clients, OpenSea's Solana program on Bugcrowd) rather than fresh application contracts; Sui, Aptos, Starknet and Stellar either point to Immunefi/HackenProof, use "up to" tables, or are paused.

### Cited Findings
- Sui: bounty page names Immunefi while the GitHub SECURITY.md names HackenProof (conflict). [Sui bounty page](https://www.sui.io/bug-bounty-program), [MystenLabs SECURITY.md](https://github.com/MystenLabs/sui/blob/main/SECURITY.md)
- Aptos on HackenProof with "up to" tables; Starknet blockchain on HackenProof. [HackenProof Aptos](https://hackenproof.com/programs/aptos-network), [HackenProof Starknet](https://hackenproof.com/programs/starknet-blockchain-slash-dlt) (HackenProof is excluded by the brief).
- Stellar: moved Immunefi to HackerOne, currently paused, full KYC plus W-8BEN, XLM payout. [HackerOne Stellar](https://hackerone.com/stellar)
- Cosmos: now on Immunefi. [HackerOne Cosmos](https://hackerone.com/cosmos)
- TON: GitHub program with 10 Gram fee. [ton-blockchain/bug-bounty](https://github.com/ton-blockchain/bug-bounty)
- Solana: Firedancer (C validator, see KQ2) and Agave (locked SOL). [Firedancer terms](https://bounty.firedancer.io/terms), [Agave security policy](https://github.com/anza-xyz/agave/security/policy)
- OpenSea Solana Marketplace Program (Tensor fork) on Bugcrowd, P2 $10k, see KQ1. [Bugcrowd OpenSea](https://bugcrowd.com/engagements/opensea)
- Hinkal (zk shielded pool, Solidity plus circuits) on HackenProof: Critical $5k-$10k but High only $100-$500, listed since 3 Sep 2026, first response 3d, triage 3d, reward 3d. [bugbounty.fyi Hinkal](https://bugbounty.fyi/programs/hinkal-bug-bounty) (HackenProof, excluded by the brief and High fails the floor).
- Marinade and Anchor program bounties were searched but no program with a published $5k High/Critical floor and fresh code was confirmed (UNVERIFIED).

### Inferences
- For a 48-hour Rust/Anchor-style hunt, the OpenSea Solana marketplace program is the smallest-looking non-EVM target with a documented P2 $10k floor, but it is a Tensor fork (public audit history of the upstream code) and sits inside a program where 204 vulnerabilities have already been rewarded, mostly Web2.
- Move, Cairo, CosmWasm, Sway, Soroban and Near programs with a clear High/Critical floor of $5k and new code were not found outside Immunefi/HackenProof.

### Gaps
- Near, Fuel/Sway, Soroban-native app bounties, CosmWasm app bounties were not individually searched to the program-page level.
- Sui's actual current host (Immunefi vs HackenProof) is unresolved.

---

## Key Question 4: Newly launched / unaudited protocols announcing bounties in December 2026

### Takeaway
December 2026's new launches are dominated by a platform move (Wormhole self-hosted 1 Dec) and large existing-protocol pools; I did not find a clearly new, unaudited protocol with a $5k-floor bounty and thin competition outside Immunefi and HackenProof.

### Cited Findings
- Wormhole standalone program launched 1 Dec 2026. [Wormhole blog](https://wormhole.com/blog/introducing-the-wormhole-bug-bounty-program)
- December 2026 roundups list LayerZero ($3.5M, Immunefi), Lista ($1M, Immunefi), Base Everest audit competition ($250k, Immunefi, PoC + KYC) and Folks Finance (ends 31 Dec 2026), all on Immunefi or contests. [Bittime December 2026 list](https://www.bittime.com/en/blog/cara-dapat-uang-dari-bug-bounty-daftar-event-web3-desember-2026), [bountyhunte.rs newest bounties](https://bountyhunte.rs/newest-bug-bounties)
- Zama launched a bug bounty on Immunefi (up to $250k). [Gate Zama](https://www.gate.com/en-us/news/detail/zama-launches-bug-bounty-program-on-immunefi-with-up-to-250k-in-rewards-17952707)
- Sherlock bounties are migrating to a new Sherlock platform (3 Dec 2026 notice). [Sherlock bug bounty 350](https://audits.sherlock.xyz/bug-bounties/350)
- Cantina bounties added in 2026 (Ondo Perps 2 Jun, Robinhood 8 Sep, Exactly 12 Nov) are KYC and deposit gated. [Cantina opportunities](https://cantina.xyz/opportunities/bounties), [Cantina Exactly](https://cantina.xyz/bounties/276fd65d-f84d-4be3-8e2a-88f1dc1cd959)
- BlazePhoenix bounty pays in BZPX in three installments 30/75/120 days after token launch (fails speed). [BlazePhoenix](https://blazephoenix.xyz/bounty). Sommelier (Somm) bounty page exists. [somm.finance](https://somm.finance/bug-bounty)
- General context on what a Critical pays and where to start: [DEV dappinghq](https://dev.to/dappinghq/web3-bug-bounties-what-a-critical-bug-pays-and-where-to-start-hunting-3hi1)

### Inferences
- The Mantis platform (Inverse Finance, Flex, Stake DAO) is the most visible new self-serve host with real tables, and its Monolith CoinDAO governance layer is newer code than the 2025 audits cover (the March-April 2026 ChainSecurity re-audit and three AI audits came after), but it has been audited seven times.

### Gaps
- X/Twitter-only announcements and private-invite programs could not be searched with the available tools.
- Whether any December launch lacks an audit was not established beyond the items above.

---

## Key Question 5: Ranked top candidates (scope, size, audits, severity table, payout-time evidence, channel, biggest risk)

### Takeaway
Best overall fit outside the excluded platforms is a trade-off, not a clean pass. If speed evidence and a hard $5k floor matter most, the Bugcrowd OpenSea Solana/contracts targets lead; if payout-in-days language matters most, EF; if small new code with a direct no-KYC payer matters most, Mantis Monolith or Inverse. HackenProof RedStone Settle from the prior note remains competitive with all of these.

### Cited Findings
Ranking by the four criteria (documentation only; each entry's source is in KQ1-KQ3):

| Rank | Program (platform) | Severity table (own) | Payout-time evidence | Scope / size / audit history | Channel | Single biggest risk |
|---|---|---|---|---|---|---|
| 1 | OpenSea Solana Marketplace Program, Seadrop, Fee Collector (Bugcrowd) | P1 $50k, P2 $10k, P3 $500-$3,000, P4 $250 | 75% validated within 5 days (3-month window), weekly Wednesday pay run (2022 FAQ) | Tensor-marketplace fork (Solana), Seadrop and fee collector contracts; exact LOC not measured; upstream audited | Bugcrowd submission form | Uzbekistan payout and ID check on Bugcrowd unverified; average payout only about $2k means most reports are low severity |
| 2 | Ethereum Foundation bug bounty (direct) | Low up to $2k, Med up to $10k, High up to $50k, Crit up to $1M (no floor) | "usually a few days" after validation; response up to a week | 10 clients, specs, compilers, deposit contract, KZG libs; Glamsterdam multiplier window | bbp-form.ethereum.org; PGP identity docs | No contractual $5k floor and elite competition; fails criteria 1 and 4 in strict terms |
| 3 | Inverse Finance (Mantis) | Crit $15k-$100k, High $5k flat | Direct pay in DOLA; no SLA published | 99 scope items on Ethereum; five audits including Sherlock contest Nov 2025 | Mantis submit form | Large scope, audited, no time-to-pay commitment |
| 4 | Monolith Stablecoin Factory (Mantis) | Crit $5k-$20k, High $3k (fails), Med $1k | Direct pay in DOLA; no SLA published | 21 scope items; seven audits incl. 3 AI; CoinDAO layer is the newest code | Mantis submit form | Heavily audited, High below floor, coded PoC required |
| 5 | Fireblocks MPC (Bugcrowd) | P1 $50k-$150k, P2 $15k-$50k, P3 $3k-$15k | 75% validated within 3 days | Fireblocks' C++ MPC library; scope rating 1/4 (narrow) | Bugcrowd | Cryptography, not smart contracts; average payout only $1.2k; Uzbekistan unverified |
| 6 | Wormhole (direct) | Crit $50k-$500k, High $10k-$50k | None firm; payment up to 30-90 days (UNVERIFIED) | Bridge contracts across chains; heavily reviewed historically | bounty.wormhole.com | W deposit, identity checks, slow payout |
| 7 | Firedancer (direct) | Crit $50k-$100k, High $10k-$50k, Med $5k-$10k | 96h first response; payout time after KYC not stated | C validator, Alpenglow-only, very large C codebase | bounty.firedancer.io + GHSA | End-to-end local-network PoC rule and KYC gate; not realistic in 48h |
| 8 | Electroneum ETN-SC (Bugcrowd) | P1 $5k-$12k (UNVERIFIED) | ~16-day validation tail (UNVERIFIED) | Geth-fork chain | Bugcrowd | Slow validation, low average payout |

Excluded (do not meet the $5k floor, payout form, or are out-of-scope platforms):
- Intigriti and YesWeHack crypto programs: no qualifying High/Critical floor and no smart-contract programs. [bugbounty.fyi Intigriti](https://bugbounty.fyi/platforms/intigriti), [bugbounty.fyi YesWeHack](https://bugbounty.fyi/platforms/yeswehack)
- Stellar (paused, XLM, full KYC), Stake DAO, TON, EF-style "up to" tables fail criterion 1 strictly. [HackerOne Stellar](https://hackerone.com/stellar), [ton-blockchain/bug-bounty](https://github.com/ton-blockchain/bug-bounty)
- AuditOne Aurora/Calyx (locked AURORA), BlazePhoenix (BZPX installments), Agave (locked SOL): fail speed and cash value. [AuditOne Calyx](https://www.auditone.io/bug-bounty/calyx), [BlazePhoenix](https://blazephoenix.xyz/bounty)
- Percolator (total prize pot $4.2k): below floor. [percolator-bounties](https://github.com/Solizardking/percolator-bounties)
- Exactly (Cantina, KYC, 112 findings, High max $10k with no floor shown): Cantina excluded by prior notes. [Cantina Exactly](https://cantina.xyz/bounties/276fd65d-f84d-4be3-8e2a-88f1dc1cd959)

### Inferences
- No platform outside the already-covered ones documents a sub-week SLA for Critical/High smart-contract reports. The best documented numbers are Bugcrowd's program-level validation medians (3-5 days) and EF's "usually a few days" language.
- Rank 1 is "best of an imperfect set": it is chosen because it is the only entry with a hard $5k floor, a documented validation window of days, and a compact Solana-program scope. It should be weighed against the prior note's HackenProof RedStone Settle (Critical $10k-$50k, High $5k-$10k, few submissions) which the prior research already rated first.
- A hunter who cannot confirm Bugcrowd Uzbekistan payout before starting should prefer Mantis Inverse Finance (direct DOLA payment) at the cost of a larger, already-audited scope.

### Gaps
- Exact lines of code for every target were not measured.
- Time-to-payment for any specific high-severity smart-contract report on Bugcrowd, Mantis or EF was not found; all evidence is program-level or marketing language.
- Uzbekistan payability is inferred from the absence of Uzbekistan in sanctions lists and platform boilerplate, not from an explicit statement by any platform.
