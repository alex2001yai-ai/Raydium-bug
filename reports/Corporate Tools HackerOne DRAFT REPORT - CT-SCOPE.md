# HackerOne Report Draft — CT-SCOPE
# Submit through: hackerone.com/corporatetools (NOT by email)

**STATUS: DRAFT — review before submitting**

---

## Title

Undocumented Internet-Facing Infrastructure Discovered via Certificate Transparency — Testlab Fleet, Staging Instances, and Internal Tooling Hostnames Across All Five Brand Domains

## Weakness

CWE-200 (Exposure of Sensitive Information to an Unauthorized Actor) — specifically, information disclosure through certificate transparency logs revealing internal infrastructure naming conventions, staging environments, and development tooling that is not referenced in the program's published scope table.

## Severity

Low to Medium (assessor's judgment — no data was accessed, no authentication was bypassed; the finding is the exposed *surface* itself, not exploitation of it).

## Affected Assets

All five brand domains in scope:
- `corporatetools.com` (~703 unique hostnames in CT logs)
- `epik.com` (~169 unique hostnames)
- `northwestregisteredagent.com` (18 unique hostnames)
- `registeredagentsinc.com` (12 unique hostnames)
- `onlineaccount.net` (checked but smaller footprint)

## Summary

Certificate transparency logs (queried via `crt.sh`) reveal a significantly larger internet-facing footprint than the program's published scope table suggests. The discovered infrastructure includes:

**High-interest findings (corporatetools.com):**
- A complete GitLab deployment: `gitlab.corporatetools.com`, `gitlab-kas`, `gitlab-minio`, `gitlab-pages`, `gitlab-registry` (production + staging variants)
- Kafka messaging clusters: `kafka-*`, `core-kafka-*`, including `core-kafka-bootstrap-external.corporatetools.com` (ELB literally named "core-production-kafkabs-ext")
- Metabase BI instance: `metabase.corporatetools.com` (ELB named "metabase-production")
- HashiCorp Vault: `vault-ops.corporatetools.com` and staging twin (ELB names embed `k8s-kubesecr-vaultact`)
- Admin panels: `admin.corporatetools.com`, `administration.corporatetools.com`
- IAM and 2FA: `iam.corporatetools.com`, `2fa-enroll.corporatetools.com`
- Monitoring/SIEM: Wazuh (`wazuh.corporatetools.com`), Matomo analytics, Netdata
- Password manager: `syspass.corporatetools.com`
- Internal LLM servers: `llm2.corporatetools.com`, `llm4.corporatetools.com`
- Customer service tools: `csredesk`, `csrwdesk`
- A ~10-host ephemeral testlab fleet (`*.testlab.corporatetools.com`) with self-signed certificates

**High-interest findings (epik.com):**
- Dell iDRAC hardware management: `idrac.epik.com` (resolves to non-routable 255.255.255.254 — properly isolated, noted as a positive finding)
- Redirect service: `redir.epik.com` (resolves to live IP 209.196.144.25 within Epik's own SPF range — not further tested)
- Notable non-resolving hostnames with historical certificates: `whmcs.epik.com`, `solr.epik.com`, `kyc.epik.com`/`kyc-api.epik.com`, `btc.epik.com`/`apibtcpay.epik.com`, `zabbix.epik.com`

**Other brand domains:**
- `affiliate.login.northwestregisteredagent.com` — live (Google Cloud IP 34.107.210.21, different provider than the AWS-heavy main infra), returns 200, appears to be a third-party affiliate SaaS platform (Everflow-style)
- `id.staging.registeredagentsinc.com` — staging identity service
- `quickpay.registeredagentsinc.com` — payment-related hostname

## What I checked (and what I didn't)

**Checked (plain DNS + single unauthenticated GET to root path only):**
- `metabase.corporatetools.com` — connection reset mid-TLS (IP-allowlisted, properly isolated)
- `gitlab.staging.corporatetools.com` — same connection-reset pattern
- `admin.corporatetools.com` — clean 403 `{"error":"access Denied"}` (properly gated)
- `2fa-enroll.corporatetools.com` — CloudFront-level block before reaching origin
- `vault-ops.*` — connection reset mid-TLS (properly isolated)
- `core-kafka-bootstrap-external` — HTTPS/443 failed (expected: Kafka uses non-HTTP protocol)
- Multiple testlab hosts — self-signed certificate wall, not bypassed

**NOT checked (deliberately):**
- No authentication bypass attempted anywhere
- No certificate warnings clicked through
- No non-HTTPS ports probed
- No credentials tested
- The remaining ~650 corporatetools.com hostnames not individually resolved (a wholesale sweep was judged outside proportional research)

## What is good here (positive findings)

Your team's isolation practices are strong where I could check:
- Internal-only hosts (`registry.staging`, `admin.staging`, `git.donk`, etc.) resolve to the non-routable sentinel `255.255.255.254` from outside — good split-horizon DNS practice
- Vault, GitLab, and Metabase all reset connections mid-TLS handshake — network-level IP-allowlisting, not application-level gating
- `admin.corporatetools.com` returns a clean 403, not a login page
- `idrac.epik.com` uses the same sentinel-IP pattern — hardware management properly isolated

## Impact

The primary value of this report is the **surface inventory** itself, not an exploited vulnerability:
1. Certificate transparency names expose internal naming conventions (environment tiers, tool choices, team-member-named hosts) to any researcher who queries crt.sh
2. Several high-value services (Kafka, Vault, GitLab, Metabase, internal LLMs) are named in public certificate logs even when properly isolated — confirming the technology stack
3. The testlab fleet's self-signed certificates suggest development/QA infrastructure that may rotate in and out of internet-facing status

## Recommendations

1. Consider wildcard certificates for internal/staging infrastructure to reduce hostname enumeration surface in CT logs
2. Review whether `redir.epik.com` (the one live, uninvestigated Epik host I found) needs to be internet-facing
3. The testlab fleet hostnames hint at ephemeral test environments — per the program's own rules, these qualify as "ephemeral/dev subdomains" with a 1-week Evidence Bundle window

## References

- Certificate transparency data sourced from `crt.sh` (public, passive query — no interaction with Corporate Tools infrastructure)
- DNS resolution via standard public resolvers
- Full research notes: maintained locally by researcher, available on request

---

*Tested by HackerOne researcher `prof_may`. All checks were passive (DNS lookups and single unauthenticated HTTP requests to root paths). No accounts were created, no authentication was bypassed, no data was accessed, and no protection controls were circumvented.*
