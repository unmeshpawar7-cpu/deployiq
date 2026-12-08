# Architecture

Status: **Draft for review** · Sprint 1. Decisions behind each choice are in [the ADRs](adr).

The one rule that shapes everything: **AI proposes; only the core API executes, after a person
approves.**

## System context (C4 level 1)

```mermaid
flowchart TB
    requester([Requester<br/>employee])
    operator([Operator<br/>approves fixes])
    admin([Tenant admin<br/>connectors, policies])
    auditor([Auditor<br/>reads the audit log])

    deployiq[[DeployIQ<br/>investigates requests, proposes fixes,<br/>executes only approved actions]]

    idp[Identity provider<br/>dotnet user-jwts locally, Entra ID on Azure]
    llm[LLM providers<br/>OpenAI, Anthropic]
    dms[Customer document system]
    tickets[Customer ticketing system]

    requester -->|reports problems, follows cases| deployiq
    operator -->|reviews evidence, approves or rejects| deployiq
    admin -->|configures| deployiq
    auditor -->|verifies| deployiq
    deployiq -->|validates tokens| idp
    deployiq -->|prompts, structured outputs| llm
    deployiq -->|reads; writes only with approval| dms
    deployiq -->|reads; comments only with approval| tickets
```

## Containers (C4 level 2)

```mermaid
flowchart LR
    subgraph browser[Browser]
        web[React dashboard<br/>TypeScript, Vite]
    end

    subgraph platform[DeployIQ]
        core[Core API<br/>ASP.NET Core 8<br/>cases, approvals, audit,<br/>workflow runner]
        ai[AI service<br/>Python FastAPI<br/>agents, retrieval, evals]
        mcpdocs[MCP server: documents]
        mcptix[MCP server: tickets]
        pg[(PostgreSQL + pgvector<br/>schemas core, rag, ai)]
        redis[(Redis<br/>rate limits, idempotency)]
    end

    subgraph customer[Demo customer estate]
        dms[Document system API<br/>ASP.NET Core + SQL Server]
        tix[Ticket API]
    end

    llm[LLM providers]
    otel[OpenTelemetry<br/>Aspire Dashboard / Azure Monitor]

    web -->|HTTPS, JWT| core
    core -->|start investigation| ai
    ai -->|findings, proposals| core
    ai -->|read tools| mcpdocs
    ai -->|read tools| mcptix
    core -->|write tools + approval token| mcpdocs
    core -->|write tools + approval token| mcptix
    mcpdocs --> dms
    mcptix --> tix
    ai --> llm
    core --> pg
    ai --> pg
    core --> redis
    core -.-> otel
    ai -.-> otel
```

Trust boundaries: the browser; the platform's internal network (AI service and MCP servers accept
only service identities); the customer estate; and external model providers.

## The approval path

```mermaid
sequenceDiagram
    autonumber
    actor Op as Operator
    participant Core as Core API
    participant AI as AI service
    participant MCP as MCP server (documents)
    participant DMS as Document system

    AI->>Core: findings + proposal (tool, arguments, risk, evidence)
    Core->>Core: store proposal, status AwaitingApproval, audit event
    Op->>Core: POST /proposals/{id}/decision (approve, If-Match)
    Core->>Core: record approval, enqueue execution (idempotency key)
    Core->>Core: mint approval token (proposal id, SHA-256 of arguments, jti, 5 min expiry)
    Core->>MCP: documents.restore(arguments, approval_token)
    MCP->>MCP: verify signature, arguments hash, expiry, jti unused
    MCP->>DMS: restore document
    DMS-->>MCP: ok
    MCP-->>Core: result
    Core->>Core: record execution result, audit event, case Resolved
```

If the agent calls a write tool directly, step 8 never happens: it has no token, so the MCP server
refuses the call and the refusal is audited.

## Service responsibilities

| Component | Owns | Never does |
| --- | --- | --- |
| Core API | Tenants, users, roles, cases, proposals, approvals, executions, audit, metrics API | Call a model |
| AI service | Triage, retrieval, investigation, proposals, evaluation, token and cost records | Hold write credentials, change a record in a customer system |
| MCP servers | A typed tool interface to each customer system; token verification for writes | Decide anything |
| PostgreSQL | All DeployIQ state; tenant isolation through forced row-level security | Trust the application to filter tenants on its own |

## Request budget per case

Each investigation has caps, set per tenant: model calls, tool calls, total tokens and wall-clock
time. Hitting any cap ends the run in `NeedsPerson` with what was checked so far.
