# CrowdStrike — test-tenant request (for CS-APEX / SGNL)

Purpose: ask CrowdStrike's triage/security team to provision a Falcon SGNL test tenant (ideally two) so the cross-tenant authorization bug class can be tested properly. Mirrors the approach that worked with Hostinger's security team.

Channel: send through the program's preferred route — a message on the CrowdStrike HackerOne program, or their security contact if the program lists one. Keep it short and professional.

Handle: prof_may

---

## Draft message

Subject: Bug Bounty — request for Falcon SGNL test tenant(s) to test cross-tenant authorization

Hello,

I'm a researcher on your HackerOne program (handle: prof_may). I'd like to test the Falcon SGNL APIs (`sgnlapis.cloud`, in scope) for object-level authorization issues — specifically whether a token scoped to one tenant/integration can reference another tenant's object IDs (secrets, tenant metadata, effective-permissions, directory queries) via the documented Config and Access API endpoints.

This bug class (BOLA / IDOR) can only be demonstrated conclusively with two independent, isolated tenants — my own, plus a second one whose object IDs I supply — so that any cross-scope access is unambiguous and no real customer data is ever touched.

Could you either:
1. Provision a test Falcon SGNL tenant for me (two separate tenants would let me demonstrate cross-tenant access cleanly), or
2. Tell me how your team prefers cross-tenant authorization claims to be evidenced on this asset, if self-provisioned test tenants aren't available?

I'll test only within the tenant(s) you provision, follow program terms, and include full request/response evidence (secrets redacted in the public report, raw evidence through your private channel). Happy to coordinate timing.

Thank you,
prof_may

---

## Notes for you (not part of the message)
- If they grant ONE tenant only: a BOLA test still needs a second object set. Ask whether they can seed a second tenant's benign object IDs, or provide a second scoped credential. Don't fabricate or touch a real third-party tenant ID.
- If they decline: CS-APEX is not testable by us; fall back to the hybrid-analysis test (self-serve) and the acquired-infra recon.
- Keep this request factual and non-presumptive — you're asking for test access, not claiming a bug exists yet.
