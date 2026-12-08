# 0002. One PostgreSQL database with pgvector

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

DeployIQ needs relational data (cases, approvals, audit), vector search (document chunks),
full-text search (exact identifiers such as `KE-K214-GA-0007`) and strict tenant isolation.

## Decision

Use one PostgreSQL database with the `pgvector` extension and three schemas: `core` (owned and
migrated by the .NET API with EF Core), and `rag` and `ai` (owned and migrated by the Python service
with Alembic). Every tenant table has `tenant_id NOT NULL` and **forced** row-level security.

## Consequences

- Vectors, full-text and relational filters run in one SQL query, so tenant and permission filters
  apply before ranking.
- Row-level security gives isolation in the database itself, not only in application code.
- One engine to back up, secure and operate; available managed on Azure.
- At very large vector volumes a dedicated vector store may outperform it; the switch point is to be
  measured, not assumed.

## Alternatives considered

- **SQL Server for the core plus a separate vector database:** two stores to keep consistent, and
  no row-level security in the vector store.
- **A dedicated vector database only:** weak for relational and transactional data.
