Different target, different bug class — not another web-report escaping test. I am an authorized researcher on CrowdStrike's HackerOne program (handle: prof_may). `play.google.com/store/apps/details?id=com.crowdstrike.falconmobile` is in scope (Critical ceiling, only 3 resolved reports — far less hunted than anything else tried today). No CrowdStrike account needed — only a Google account to pull the real APK from the Play Store (not a third-party mirror, to guarantee it's the authentic current build).

## Step 1 — get the real APK
Install `com.crowdstrike.falconmobile` from the Play Store onto a real device or emulator (any free Google account), then pull the installed APK (`adb shell pm path com.crowdstrike.falconmobile` → `adb pull <path>`). Don't use a third-party APK mirror — we want the actual current build, not a possibly-stale copy.

## Step 2 — decompile
Use `jadx` (Java/Kotlin source) and `apktool` (resources/manifest) on the APK. Both are free, standard tools.

## Step 3 — check these, in priority order, report raw for each
1. **AndroidManifest.xml exported components:** list every `<activity>`, `<service>`, `<receiver>`, `<provider>` with `android:exported="true"` (or implicitly exported via an intent-filter with no `android:exported` set, pre-Android-12 behavior) that has **no permission attribute** guarding it. Any other app on the same device can invoke these with no privilege — that's the main real attack surface on Android apps. Report every match, not just ones that look interesting.
2. **WebView + deep link handling:** find every `WebView` instance and every registered deep link / App Link (`intent-filter` with `<data android:scheme=...>`). Specifically check: does any Activity load a URL into a WebView where that URL comes from an Intent extra / deep link parameter an external app or a tapped link could control? Does any WebView have a JavaScript bridge (`addJavascriptInterface`) exposed alongside unrestricted URL loading? That combination (attacker-controlled URL + JS bridge) is the highest-value finding on this list if it exists.
3. **Hardcoded secrets:** grep decompiled source and `res/values/strings.xml` for API keys, tokens, internal URLs, or credentials. Report exact strings found and where.
4. **Cleartext traffic / network security config:** check `android:usesCleartextTraffic` and `res/xml/network_security_config.xml` (if present) for whether plaintext HTTP is allowed anywhere, and to which domains.
5. **Local storage:** any `SharedPreferences` or files written with world-readable/writable mode, or sensitive data (tokens, credentials) stored without encryption.

## Report raw, no severity assigned
For each of the 5 checks: what was found (or "nothing found," explicitly, don't skip a check because it came back empty), with the exact manifest snippet / file path / grep match as evidence. We decide severity together once the real findings are in — an exported component or WebView+JS-bridge combo would be the most promising if either pans out, but don't pre-assume which one will hit.
