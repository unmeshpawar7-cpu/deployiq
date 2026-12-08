# 0005. PostgreSQL job table with leases, plus a transactional outbox

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

Investigations and approved actions run in the background. An approved action must run exactly
once even if a worker crashes, and its state must change in the same transaction as the case.

## Decision

Use a `core.action_executions` table as a leased job queue (owner, lease expiry, attempts) with a
unique idempotency key, and a `core.outbox` table written in the same transaction as state changes.
Workers claim jobs with `FOR UPDATE SKIP LOCKED` and a lease; expired leases are reclaimed.

## Consequences

- Durable, transactional and observable with plain SQL; no broker to operate for v1.
- Throughput is bounded by the database; fine for the demo's scale.

## Alternatives considered

- **Azure Service Bus now:** the right choice at scale. A later ADR records the switch point
  (sustained queue depth or throughput the database cannot serve).
- **In-memory channels:** lose work on restart.
