# Threat model

Status: **Draft for review** · Sprint 1 first pass · Method: STRIDE per trust boundary.
Revisit at the end of every sprint and whenever a component or data flow changes.

## Assets

| Asset | Why it matters |
| --- | --- |
| Tenant documents and chunks | May hold confidential business content; must never cross tenants or roles |
| Write capability on customer systems | Restoring, reclassifying or commenting changes real records |
| Approval decisions and audit log | The evidence of who allowed what |
| Approval-token signing key | Whoever holds it can authorize writes |
| Model provider API keys | Cost and data exposure |
| Personal data in requests | Names and emails in free text |

## Data flows and trust boundaries

```mermaid
flowchart LR
    subgraph TB1[Boundary 1: Internet]
        user([User browser])
    end
    subgraph TB2[Boundary 2: DeployIQ public edge]
        core[Core API]
    end
    subgraph TB3[Boundary 3: DeployIQ internal network]
        ai[AI service]
        mcp[MCP servers]
        pg[(PostgreSQL)]
        redis[(Redis)]
        kv[[Key Vault]]
    end
    subgraph TB4[Boundary 4: Customer estate]
        dms[Document system]
        tix[Ticket API]
    end
    subgraph TB5[Boundary 5: External model providers]
        llm[LLM APIs]
    end

    user -- "1 JWT over HTTPS" --> core
    core -- "2 service identity" --> ai
    ai -- "3 read tool calls" --> mcp
    core -- "4 write tool calls + approval token" --> mcp
    mcp -- "5 connector credentials" --> dms
    mcp --> tix
    ai -- "6 prompts (redacted)" --> llm
    core -- "7 SET LOCAL tenant" --> pg
    ai --> pg
    core --> redis
    core -- "8 signing key via managed identity" --> kv
```

## STRIDE

| Category | Threat | Where | Mitigation | Sprint |
| --- | --- | --- | --- | --- |
| Spoofing | Forged tenant or role claims | Flow 1 | Validate issuer, audience, lifetime and signature; take the tenant only from the token | 2 |
| Spoofing | A process impersonates the core API to an MCP write tool | Flow 4 | Write tools accept only tokens signed with the Key Vault key; internal endpoints accept only service identities | 5, 7 |
| Tampering | An audit event is edited | PostgreSQL | Hash chain over events; the app role has INSERT and SELECT only; `/audit/verify` | 5, 6 |
| Tampering | A proposal's arguments change after approval | Flow 4 | Token bound to the SHA-256 of canonical arguments; MCP server recomputes it | 5 |
| Repudiation | An Operator denies approving | Core API | Approval stores identity, time, comment, ETag and trace id | 5 |
| Information disclosure | Another tenant's rows returned | Flow 7 | Forced row-level security, `SET LOCAL` per transaction, app-level filters, isolation tests on every endpoint | 2 |
| Information disclosure | Restricted document text reaches a prompt | Flows 3, 6 | Role filter in the retrieval query before ranking; tests with a role that must see nothing | 3 |
| Information disclosure | Personal data in logs, traces or prompts | All | Redaction before logging and prompting; no document text in spans | 3, 6 |
| Denial of service | Runaway agent loop or token burn | Flows 3, 6 | Caps on steps, tool calls, tokens and wall-clock per case; tenant budgets | 4, 6 |
| Denial of service | Oversized or malicious uploads | Flow 1 | Size and type limits, content sniffing, ingestion in the background | 3 |
| Elevation of privilege | Prompt injection makes an agent call a write tool | Flows 3, 4 | Agents receive read tools only; writes need a token the agent cannot obtain; retrieved text marked as data in prompts; injection cases in the eval set | 4, 6 |
| Elevation of privilege | A requester approves their own case | Core API | Approver must hold Operator and must not be the requester | 5 |

## Top five risks

| # | Risk | Likelihood | Impact | Owner | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | Prompt injection leads to an unapproved write | Medium | High | Unmesh | Designed out ([ADR 0007](adr/0007-mcp-for-tool-integration.md)); to be tested in Sprint 4 |
| 2 | Cross-tenant data leak through a missed filter | Medium | High | Unmesh | Forced RLS checked in CI from Sprint 1; endpoint tests in Sprint 2 |
| 3 | Restricted text retrieved for the wrong role | Medium | High | Unmesh | ACL prefilter ([ADR 0009](adr/0009-hybrid-retrieval-with-acl-prefilter.md)); tests in Sprint 3 |
| 4 | Signing key or provider key leaks | Low | High | Unmesh | Key Vault and managed identity; push protection on; no keys in `.env.example` |
| 5 | Model cost spikes | Medium | Medium | Unmesh | Per-case caps and tenant budgets in Sprint 6 |
