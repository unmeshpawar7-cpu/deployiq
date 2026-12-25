# Database design

Status: **Draft for review** · Sprint 1. The `core` schema DDL is in
[`db/core-schema.sql`](../db/core-schema.sql) and is applied in CI on every push, together with
two checks: [`rls-forced.sql`](../db/checks/rls-forced.sql) (row-level security enabled and forced
on every tenant table) and [`rls-isolation.sql`](../db/checks/rls-isolation.sql) (a tenant sees
only its own rows; no tenant set sees nothing; cross-tenant inserts are refused).

One PostgreSQL database, three schemas ([ADR 0002](adr/0002-postgresql-with-pgvector.md)):

| Schema | Owner and migrations | Holds |
| --- | --- | --- |
| `core` | Core API, EF Core (from Sprint 2) | Tenants, users, cases, proposals, approvals, executions, outbox, connectors, audit |
| `rag` | AI service, Alembic (Sprint 3) | Documents, chunks with embeddings and full-text vectors, ingestion jobs |
| `ai` | AI service, Alembic (Sprints 4 and 6) | Agent runs and steps with tokens and cost, evaluation results |

## Entity relationships

```mermaid
erDiagram
    TENANTS ||--o{ MEMBERSHIPS : has
    USERS ||--o{ MEMBERSHIPS : holds
    TENANTS ||--o{ CASES : owns
    USERS ||--o{ CASES : requests
    CASES ||--o{ CASE_EVENTS : records
    CASES ||--o{ ACTION_PROPOSALS : receives
    ACTION_PROPOSALS ||--o{ APPROVALS : decided_by
    ACTION_PROPOSALS ||--o| ACTION_EXECUTIONS : runs_as
    TENANTS ||--o{ APPROVAL_POLICIES : sets
    TENANTS ||--o{ CONNECTORS : configures
    TENANTS ||--o{ AUDIT_EVENTS : logs
    TENANTS ||--o{ DOCUMENTS : stores
    DOCUMENTS ||--o{ CHUNKS : splits_into
    CASES ||--o{ AGENT_RUNS : investigated_by
    AGENT_RUNS ||--o{ AGENT_STEPS : contains
    AGENT_RUNS ||--o{ ACTION_PROPOSALS : proposes

    CASES {
        uuid id PK
        uuid tenant_id FK
        uuid requester_id FK
        text title
        text description
        text status
        text priority
        int row_version
    }
    ACTION_PROPOSALS {
        uuid id PK
        uuid tenant_id FK
        uuid case_id FK
        text tool_name
        jsonb arguments
        text arguments_hash
        text risk_level
        text status
    }
    ACTION_EXECUTIONS {
        uuid id PK
        uuid proposal_id FK
        text idempotency_key UK
        text status
        int attempts
        timestamptz lease_expires_at
    }
    AUDIT_EVENTS {
        bigint id PK
        uuid tenant_id FK
        text action
        text entity_id
        text prev_hash
        text hash
    }
    CHUNKS {
        uuid id PK
        uuid tenant_id FK
        uuid document_id FK
        text heading_path
        text content
        vector embedding
        tsvector tsv
        text embedding_model
    }
    DOCUMENTS {
        uuid id PK
        uuid tenant_id FK
        text title
        text sha256
        text_array acl_roles
    }
    AGENT_STEPS {
        uuid id PK
        uuid run_id FK
        int ordinal
        text agent
        text kind
        int input_tokens
        int output_tokens
        numeric cost_usd
    }
```

## Tenant isolation, in four layers

1. Each transaction runs `set_config('app.tenant_id', <tenant from the token>, true)`. The `true`
   makes it transaction-local, so a pooled connection never carries one tenant into another request.
2. Every tenant table has row-level security **enabled and forced**, with a policy on `tenant_id`.
   The runtime role `deployiq_app` owns nothing and has `NOBYPASSRLS`. With no tenant set,
   `core.current_tenant()` is NULL and every policy matches nothing: it fails closed.
3. EF Core global query filters (and SQLAlchemy filters in the AI service) add the same condition
   in code.
4. Integration tests call every endpoint with a second tenant's ids and expect 404 (Sprint 2).

## Users and memberships

`core.users` is shared across tenants, so it has no `tenant_id`
([ADR 0002](adr/0002-postgresql-with-pgvector.md)). `deployiq_app` can read only users who are
members of the current tenant, and cannot write to `core.users` or `core.memberships`.

Tenants, users and memberships are created by `deployiq_setup`, a role the API never uses. In
development, [`db/seed/dev-users.sql`](../db/seed/dev-users.sql) runs as that role. A tenant admin
flow is not designed yet.

## Audit log integrity

`core.audit_events` is append-only for the application (INSERT and SELECT only). Each event stores
`hash = SHA-256(prev_hash || canonical_json(event))`, chained per tenant. `GET /api/v1/audit/verify`
recomputes the chain and reports the first broken link.

## Retrieval tables (Sprint 3)

- `rag.chunks.embedding` uses a fixed dimension set by the chosen embedding model; `embedding_model`
  is stored per chunk so a model change is a planned re-embed, not a silent mismatch.
- Indexes: HNSW on `embedding` (cosine), GIN on `tsv`, B-tree on (`tenant_id`, `document_id`).
- Every retrieval query filters `tenant_id` and `acl_roles && :caller_roles` before ranking
  ([ADR 0009](adr/0009-hybrid-retrieval-with-acl-prefilter.md)).
