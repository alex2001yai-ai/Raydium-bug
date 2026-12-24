# Execution Failure Patterns in Holiday-Themed and Viral Browser Games (2014-2026)

Research status: partial. Source access was constrained. The Firecrawl scrape tool returned "insufficient credits" partway through, so page reads fell back to WebFetch and Parallel search excerpts. Roughly 16 tool calls were used. Several sources are excerpts that were not read in full. Where a date or detail could not be confirmed from the text retrieved, it is marked **unverified**.

Scope note: the search pool produced very few documented holiday-season browser-game launches that failed with a written postmortem. Most holiday-related items found are platform outages or non-browser games. These are labelled as such. The "holiday-specific" flag below is therefore sparse and should not be read as a complete census.

Labels used:
- **[HOLIDAY]** = the failure happened during a Christmas, New Year, Halloween or similar seasonal window, per the source.
- **[BROWSER]** = the affected product is a browser game or web app.
- **[SELF-REPORT]** = the developer wrote the account. Treat it as one side of the story.
- **[SECONDARY]** = a third-party blog or news piece, not a primary developer or platform statement.

---

## Which execution failures recur most often in viral or seasonal browser games and sites?

### Takeaway
The failures that repeat across the sources are (1) browser-side storage that is lost, evicted or never restored, (2) traffic spikes that exhaust a small server (CPU credits, DB memory, connection caps), (3) deploy and hosting configuration errors that break only the production build, and (4) leaderboard or server-side validation that rejects honest scores. Holiday status is not a distinct failure type. It mostly raises the traffic peak and the time-to-fix, because developers are offline.

### Cited Findings

**Save or progress loss (most frequent category in the sources)**
- Panzer Island WEB devlog, dated 2026-09-12 (page header; URL reads 2029 but publish date is 2026-09-13): player reports of "progress lost, new game started." Cause analysis: web saves in IndexedDB can be evicted by the browser (Safari ITP, iframe embedding, storage pressure). The game's backup-restore path only ran if the primary save existed but failed validation. If the primary was absent, the backup was never checked, and the game silently started a new save. [Panzer Island WEB devlog](https://rhedak.itch.io/panzer-island-web/devlog/1662306/cloud-saves-and-more-2029-09-13) [SELF-REPORT]
- Funkin GitHub issue #2287, opened 2024-05-06: web build erases all save data on reload, "over 50% of the time." Developer comment says resolved in v0.4.0 (2024-06-07). [Funkin #2287](https://github.com/FunkinCrew/Funkin/issues/2287)
- Funkin GitHub issue #3679, dated 2024-10-12: running an older build (0.5.0) after 0.5.2 wiped the save file for the newer build too. This is a version-mismatch save-format problem. [Funkin #3679](https://github.com/FunkinCrew/Funkin/issues/3679)
- The Pixel Ark (TapTap post, 2024-02-07): an update was followed by removal from the Google Play store and a rename, which players believed was due to a legal dispute. Player data was reported unrecoverable because there was no developer contact path. Developer account is not verified; this is player-side. [The Pixel Ark TapTap](https://www.taptap.io/post/6977080) [SECONDARY, player report]
- Marble Blast Web changelog, v2.6.0 (year not shown in the excerpt, **unverified**): the host datacenter "experienced a catastrophic failure resulting in the loss of all data," and all leaderboards were wiped. Developer had no backups of that data. [Marble Blast version history](https://github.com/Vanilagy/MarbleBlast/blob/master/version_history.md) [SELF-REPORT]
- Mobile browser storage: an IF forum thread (last reply 2025-04-25) reports that localStorage clears on mobile browsers delete saved games. The thread gives no specific browser or cause. Weak evidence. [IF forum thread](https://intfiction.org/t/local-storage-clears-on-mobile-browsers-deleting-saved-games/74647/7)

**Browser-specific crashes and engine/runtime bugs**
- Generals Zero Hour web port postmortem, dated 2026-07-07: tab crashed ("Aw, Snap") at skirmish start on Chrome stable. Root cause was attributed to a V8 GC evacuation bug in Chrome 149 stable. The game's trace logging amplified it by retaining 100-200 MB of console strings. The author notes that a build which "worked yesterday" still crashed about 1 launch in 4 on the affected machine. [TheodoryLabs postmortem](https://github.com/TheodoryLabs/command-and-conquer-generals-zero-hour-web/blob/main/docs/web-port/POSTMORTEM-2026-07-07-gc-crash.md) [SELF-REPORT]
- Ruffle issue #14274 (opened 2023-12-02): Flash-emulated Bubble Shooter softlocks when submitting a score to a local leaderboard. The issue page shows a later close date, which is an oddity in the excerpt, so the close date is **unverified**. [Ruffle #14274](https://github.com/ruffle-rs/ruffle/issues/14274) [SECONDARY]
- Florensia (GameHypes, 2022-11-10): the game's browser issue, which blocked Steam players, was fixed by dropping Internet Explorer for a Chromium-based browser. The post says Christmas decorations were activated in the same patch. The browser fault was not seasonal. [GameHypes Florensia patch](https://gamehypes.com/news/patch-browser-issue-fixed) [SELF-REPORT]

**Hosting, deploy and build-configuration breakage**
- Dracon Games, dated 2026-08-01 (updated 2026-08-23): three browser games (Junk Runner, Hellhunter, Neonbreak) on an OVH bucket got stuck in a reload loop, about 390-451 reloads in six seconds, with no console errors. Root cause was relative base paths set to "./" in a SvelteKit build. Fix required four code and config changes. The post gives no outage start or end time. [Dracon postmortem](https://dracon.uk/blog/three-games-one-bug) [SELF-REPORT]

**Traffic overload and server capacity**
- Wplace (blog dated 2025-08-13): users grew from about 100k to about 1,000,000 in under a week. Servers hit limits, causing timeouts, broken resources and 500 errors. Reported uptime was about 90%. This is the most concrete recent viral-overload record found. [Wplace live down](https://wplacepixel.art/blog/wplace-live-down/) [SELF-REPORT, secondary-level detail]
- Innersloth, Among Us server post (dated 2018-12-22): a YouTube spike around 2018-12-14 was partly caused by a server bug that counted failed packets as connections. Above about 200 players, AWS burstable CPU credits were exhausted and CPU was capped at 10%, disconnecting players. The sole programmer spent 12-hour days over 12/14-12/18. Switching to AWS unlimited mode fixed most of it, at a higher cost. [Innersloth server issues](https://www.innersloth.com/server-issues-and-a-new-update) [SELF-REPORT] (Among Us is not a browser game.) **[HOLIDAY]** (mid-December window)
- Bombdog Studios, State of the Game #182 (dated 2015-07-22): a redirect change caused the site to go down. The database then ran out of memory and crashed. The fix was a 4 GB swap file on the SSD as a stopgap. [Bombdog SOTG #182](https://bombdogstudios.com/blog/state-of-the-game-182-how-i-ddosed-myself) [SELF-REPORT]
- Guns of Icarus Online postmortem, dated 2014-05-30 (GDC): at release, hosting facilities were disrupted by a storm, causing server overloads and disconnections. Steam auth and voice services were also unstable. [GDC Guns of Icarus Part IV](https://www.gamedeveloper.com/business/guns-of-icarus-online-post-mortem-part-iv-through-the-storm) [SELF-REPORT]
- Convoy Tycoon (dev.to, dated 2026-12-10): a browser-plus-server game at about 1.2M deliveries/day on one 2 vCPU host. Listed failures include an internet-exposed deploy panel (breached within about a minute), a database that filled the disk, a 30-second command timeout failing a weekly settlement 213 times in 30 hours, and an unindexed query costing 170-400 ms per truck. [Convoy Tycoon dev.to](https://dev.to/fatihkurtl/what-broke-when-my-browser-trucking-game-hit-12m-deliveries-a-day-on-a-2-vcpu-server-55pj) [SELF-REPORT] (Dates are not given per incident.)
- RavenIdle Season 0 (games.gg, **date unverified**): servers buckled when player counts exceeded a backend built for about 10,000 concurrent players. The team pulled the launch. [games.gg RavenIdle](https://games.gg/ravenidle/) [SECONDARY]

**Leaderboard and score-validation failures**
- Sushi Stack (Koshin Studio, dated 2026-11-07): a browser game's server re-check drifted from the client after a September 10 change. Honest runs were rejected with "Your record did not add up." The developer says they could not count the affected players because the server had no rejection counter. [Koshin Studio notes](https://koshinstudio.com/en/notes/rank-verify-mismatch) [SELF-REPORT]
- Marble Blast Web: "Fixed local scores vanishing on reload" (changelog 2.6.1, year **unverified**). [Marble Blast version history](https://github.com/Vanilagy/MarbleBlast/blob/master/version_history.md)

**Undocumented or weakly documented in this pass**
- Softlocks from unclear progression rules were not found in a sourced write-up in this session.
- Copyright or naming trouble: the only excerpt found was The Pixel Ark (see save loss above), which is player-reported.
- Abandoned content and anti-cheat abuse: not found with a sourced postmortem in this session.

### Inferences
- Save loss is the most-reported class of failure for browser games. It is also the hardest to diagnose from the player side, because the storage is in the browser and is evicted by the browser (Panzer Island analysis). A fix often requires a cloud or server copy, not a patch to the game.
- Traffic failures cluster around a small number of causes: a cap on CPU or burst credit, a database running out of memory, or a single unindexed query. Several of these are cheap to fix once diagnosed (add an index, add swap, change a hosting tier), even though diagnosis took days in the Innersloth and Convoy Tycoon cases.
- Build-path and base-URL errors (Dracon) and deploy-panel exposure (Convoy Tycoon) produce total outages but are one-line or config-level fixes.

### Gaps
- No sourced postmortem of a holiday-season browser-game launch that failed was verified in this pass. The Innersloth case is holiday-timed but is not a browser game.
- Dates for several incidents (Bombdog, Guns of Icarus, RavenIdle, Marble Blast year) and the Ruffle close date need checking against the original pages.
- Full text of Wplace, Dracon and Convoy Tycoon was read via WebFetch summarization, not by reading the pages directly. Quotes were paraphrased. Verify before quoting.

---

## Which failures were documented in holiday-season launches specifically?

### Takeaway
Four holiday-window incidents with sourced text were found (2018, 2019, 2024 or 2025, and 2025 again). None is a browser game. The Among Us and Arc Raiders cases show the same pattern: a traffic spike coinciding with a holiday, a small team or limited capacity, and slow diagnosis.

### Cited Findings
- Among Us server crisis, 2018-12-14 to 2018-12-18, reported in a post dated 2018-12-22. CPU credit exhaustion on AWS burstable instances; the developer worked 12-hour days. [Innersloth](https://www.innersloth.com/server-issues-and-a-new-update) [SELF-REPORT] **[HOLIDAY]** (not browser)
- Smith and Winston (GameHypes, 2019-12-26): a Boxing Day patch was pushed after a bug report. The bug was in an end-of-level portal handler that deleted the world and then tried to delete parts of it again, crashing the game. Not a browser game. [GameHypes Boxing Day](https://gamehypes.com/news/boxing-day-bug-smashing-bonanza) [SECONDARY] **[HOLIDAY]** (not browser)
- Arc Raiders Christmas 2025 outage (Edvigo, dated 2025-12-25): authentication failures and matchmaking timeouts during a peak of about 479,500 concurrent players in 24 hours, on a third-party live-status site. Not a browser game, and the cause is not confirmed by the developer in this source. [Edvigo](https://edvigo.com/games/arc-raiders-holiday-outage-disrupts-millions) [SECONDARY] **[HOLIDAY]** (not browser)
- Steam Christmas outage and DDoS: a creator blog (Lenovo) describes a coordinated DDoS hitting Steam, PlayStation, Xbox and Riot on Christmas. The Yahoo headline reports Steam confirmed an attack on Christmas. The year is **unverified** from the excerpts; likely 2024. Platform outage, not a browser game. [Lenovo creator post](https://www.lenovo.com/creator/writing/post/christmas-chaos-steam-down-a-1-8b-jackpot-and-bethesda-s-vague-news-UxcwqHLhy6PY8zY) [SECONDARY] **[HOLIDAY]** (not browser)

### Inferences
- Holiday peaks expose capacity limits (CPU credits, auth services) that do not show up on normal days.
- Developers are often offline or on reduced staffing, which lengthens outages.

### Gaps
- No sourced holiday-season browser game launch postmortem was found. More targeted searches (Itch.io Christmas jam postmortems, Reddit r/WebGames or r/incremental_games holiday event threads, Game Developer archive) are needed.

---

## Which failures are cheap to fix and which are structural?

### Takeaway
Cheap, single-developer, days-to-weeks fixes: save-restore gate logic, a missing index, swap or hosting-tier changes, a base-path build flag, closing an exposed deploy panel, timeouts and batching. Structural, redesign-level problems: any save model that relies only on browser storage without a server copy, leaderboards that trust the client with no server replay or rejection telemetry, and single-server architectures with no capacity plan for peaks.

### Cheap (inferred from the examples above; not independently costed)
- Save-restore gate that ignores backup when primary is missing (Panzer Island). Fix is a one-line condition, once found.
- Stale save-format or version-mismatch loads (Funkin #3679). Fix is a version-gate and migration check.
- Missing DB index (Convoy Tycoon: 170-400 ms to 0.6-2 ms). Fix is one index.
- Relative base path in a SvelteKit build (Dracon). Fix is a config flag plus route changes; four changes were needed in that case, so "cheap" is relative.
- Trace logging left on in a release build (TheodoryLabs). Removing it reduced GC pressure per the postmortem.
- CPU burst credit exhaustion (Innersloth). Fix is a tier change; cost rises.

### Structural (redesign-level or long-term)
- Save persistence that lives only in browser storage with no server or cloud copy (Panzer Island concluded a cloud save is the only real defense). This is a design decision, not a bug.
- Client-authoritative leaderboards and anti-cheat (Sushi Stack). Re-check logic drifted from the game's rules after changes; the fix requires shared rule code and telemetry.
- Single-host architecture with no capacity headroom (Wplace, Convoy Tycoon, Guns of Icarus). Scaling needs a re-architecture or a managed platform.
- Chrome or browser-engine bugs (Generals web port). The fix is partly outside the developer's control and depends on the browser vendor's release.

### Inferences
- A failed idea with a strong core mechanic is most likely revivable if its failures are in the cheap group (save gating, indexing, base paths, tier changes). Ideas whose failures are in the structural group (no server, client-trusted scores) need a new backend design before relaunch.

### Gaps
- No cost or time estimates are documented in the sources. "Cheap" and "structural" are inferred from the postmortems, which report the fix but not its engineering time, except where stated (e.g., Innersloth 12-hour days over five days; Convoy Tycoon described as a solo project).

---

## Source list (all URLs above, with dates)
- Panzer Island WEB devlog, 2026-09-12/13: https://rhedak.itch.io/panzer-island-web/devlog/1662306/cloud-saves-and-more-2029-09-13
- Funkin #2287, 2024-05-06: https://github.com/FunkinCrew/Funkin/issues/2287
- Funkin #3679, 2024-10-12: https://github.com/FunkinCrew/Funkin/issues/3679
- The Pixel Ark, 2024-02-07: https://www.taptap.io/post/6977080
- Marble Blast version history (2.6.0, year unverified): https://github.com/Vanilagy/MarbleBlast/blob/master/version_history.md
- IF forum localStorage thread, 2025-04-25: https://intfiction.org/t/local-storage-clears-on-mobile-browsers-deleting-saved-games/74647/7
- Generals web port postmortem, 2026-07-07: https://github.com/TheodoryLabs/command-and-conquer-generals-zero-hour-web/blob/main/docs/web-port/POSTMORTEM-2026-07-07-gc-crash.md
- Ruffle #14274, opened 2023-12-02: https://github.com/ruffle-rs/ruffle/issues/14274
- Florensia patch, 2022-11-10: https://gamehypes.com/news/patch-browser-issue-fixed
- Dracon Games postmortem, 2026-08-01 (updated 2026-08-23): https://dracon.uk/blog/three-games-one-bug
- Wplace outage, 2025-08-13: https://wplacepixel.art/blog/wplace-live-down/
- Innersloth server post, 2018-12-22: https://www.innersloth.com/server-issues-and-a-new-update
- Bombdog SOTG #182, 2015-07-22: https://bombdogstudios.com/blog/state-of-the-game-182-how-i-ddosed-myself
- Guns of Icarus Part IV, 2014-05-30: https://www.gamedeveloper.com/business/guns-of-icarus-online-post-mortem-part-iv-through-the-storm
- Convoy Tycoon dev.to, 2026-12-10: https://dev.to/fatihkurtl/what-broke-when-my-browser-trucking-game-hit-12m-deliveries-a-day-on-a-2-vcpu-server-55pj
- RavenIdle, undated: https://games.gg/ravenidle/
- Sushi Stack notes, 2026-11-07: https://koshinstudio.com/en/notes/rank-verify-mismatch
- Smith and Winston Boxing Day, 2019-12-26: https://gamehypes.com/news/boxing-day-bug-smashing-bonanza
- Arc Raiders holiday outage, 2025-12-25: https://edvigo.com/games/arc-raiders-holiday-outage-disrupts-millions
- Steam Christmas attack (year unverified): https://www.lenovo.com/creator/writing/post/christmas-chaos-steam-down-a-1-8b-jackpot-and-bethesda-s-vague-news-UxcwqHLhy6PY8zY
- Agar.io Wikipedia history (checked for outage data; none documented there): https://en.wikipedia.org/wiki/Agar.io
