# 0002. One PostgreSQL database with pgvector

- Status: Accepted
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

DeployIQ needs relational data (cases, approvals, audit), vector search (document chunks),
full-text search (exact identifiers such as `KE-K214-GA-0007`) and strict tenant isolation.

## Decision

Use one PostgreSQL database with the `pgvector` extension and three schemas: `core` (owned and
migrated by the .NET API with EF Core), and `rag` and `ai` (owned and migrated by the Python service
with Alembic). Every tenant table has `tenant_id NOT NULL` and **forced** row-level security.

`core.users` is shared across tenants, so it has no `tenant_id`. The app role may read only users who
are members of the current tenant, and may not update or delete users directly.

## Consequences

- Vectors, full-text and relational filters run in one SQL query. With an HNSW index, pgvector
  normally applies filters after the index scan, so a filtered search can return too few results.
  Sprint 3 must test this. Row-level security still hides other tenants' rows.
- Row-level security gives isolation in the database itself, not only in application code.
- `core.users` needs its own policy and grants, and its own check in CI, because the checks for
  `tenant_id` tables do not cover it.
- One engine to back up, secure and operate; available managed on Azure.
- At very large vector volumes a dedicated vector store may outperform it; the switch point is to be
  measured, not assumed.

## Alternatives considered

- **SQL Server for the core plus a separate vector database:** two stores to keep consistent, and
  no row-level security in the vector store.
- **A dedicated vector database only:** weak for relational and transactional data.
