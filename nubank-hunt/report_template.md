# Report template — Nubank Brasil (Bugcrowd)

Use this structure. Fill every section. Keep personal data out (redact CPF, phone, email, card numbers, tokens).

**Title:** <Vulnerability class> in <affected feature/endpoint> allows <impact in one line>

**Handle:** bc-<handle>
**Date/time of testing (UTC):**
**Affected asset:** (exact host from the in-scope list, e.g. `prod-*.nubank.com.br` or the Android app build)
**Severity claimed:** (program band, with a one-line reason)
**Vulnerability class:** (e.g. BOLA/IDOR, auth bypass, SSRF, exposed secret)

## Summary
Two to four sentences: what is wrong, where, and what an attacker gains.

## Preconditions
- Accounts used (both owned by the tester; describe them without personal data)
- Anything else needed (device, app version, region)

## Steps to reproduce
Numbered, exact, copy-pasteable. Include the header `X-Correlation-Id: bc-<handle>` in every request shown.

1.
2.
3.

## Request and response evidence
Paste the raw request and the relevant part of the response. Redact personal data.

```
<raw request>
```

```
<relevant response excerpt>
```

## Attacker scenario
Realistic, not hypothetical. Who the attacker is, what they need, what they do, what they get. Avoid nation-state or insider assumptions.

## Impact
What data or actions are exposed, for how many customers in principle, and the limits of the issue (what it does NOT allow).

## Remediation
Specific, actionable fix (e.g. "check that the authenticated user owns the object ID before returning it in `GET /x/{id}`"). Not generic advice.

## Verification log
- Reproduced on: (date/time, first run)
- Reproduced on: (date/time, second run, clean session)
- Evidence folder: `nubank-hunt/evidence/<hypothesis-id>/`
