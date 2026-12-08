# 0001. Split the core API (.NET) from the AI service (Python)

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

DeployIQ has two kinds of work. One is a system of record: tenants, users, cases, approvals,
workflow execution and the audit log, where correctness, typing and transactions matter most. The
other is AI work: prompts, retrieval, agents and evaluation, where the useful libraries (MCP SDKs,
embedding and evaluation tooling) are strongest in Python. The main safety requirement is that AI
output can never change a record without a person's approval.

## Decision

Build two services:

- **Core API** in ASP.NET Core 8 owns all state changes, approvals, execution and audit. It is the
  only component that holds write credentials for connected systems.
- **AI service** in Python/FastAPI owns triage, retrieval, investigation and evaluation. It returns
  findings and *proposed* actions to the core API and holds no write credentials.

## Consequences

- The service boundary is also a security boundary: a successful prompt injection in the AI service
  can at worst produce a bad proposal, which a person still has to approve.
- Two languages, two test suites and two deployables to run; an internal API contract to version.
- Each service can scale and be deployed on its own.

## Alternatives considered

- **One Python service:** simpler to deploy, but loses .NET strengths for the transactional core
  and puts write credentials next to the prompts.
- **One .NET service with an AI library:** keeps one stack, but the evaluation and MCP tooling
  would be thinner, and the security boundary would be inside one process.
