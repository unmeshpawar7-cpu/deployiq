# 0003. SQL Server only inside the simulated customer document system

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

Forward-deployed work usually means integrating with systems a customer already runs, often .NET
on SQL Server. DeployIQ's own store is PostgreSQL ([0002](0002-postgresql-with-pgvector.md)).

## Decision

The demo "customer" document management system (Sprint 4) is a small ASP.NET Core API on SQL
Server, reached only through its MCP server. DeployIQ never reads its database directly.

## Consequences

- Shows a realistic integration with a legacy-style estate through a defined interface.
- Adds one container to the local environment; it is optional in CI unless integration tests need it.

## Alternatives considered

- **Seed the document system in PostgreSQL:** simpler, but hides the integration the project is
  meant to demonstrate.
- **Use SQL Server as DeployIQ's main store:** loses the single-engine benefits of 0002.
