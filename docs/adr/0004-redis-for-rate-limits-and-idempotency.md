# 0004. Redis for rate limits and an idempotency fast path (from Sprint 6)

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

Per-tenant and per-user rate limits need a counter shared across API instances. Idempotent POSTs
benefit from a fast lookup, but correctness must not depend on a cache.

## Decision

Introduce Redis in Sprint 6 for distributed rate-limit counters and as a fast path for idempotency
keys. The source of truth for idempotency stays a unique index in PostgreSQL
(`unique (tenant_id, idempotency_key)`), so a cache miss or race can never create a duplicate.

## Consequences

- Rate limits hold across instances; idempotent retries are cheap.
- One more service to run; until Sprint 6, rate limiting is in-process and single-instance.

## Alternatives considered

- **Redis as the job queue:** not durable enough for approved actions; see [0005](0005-postgres-job-table-and-outbox.md).
- **No Redis:** acceptable on one instance, not on Azure Container Apps with scale-out.
