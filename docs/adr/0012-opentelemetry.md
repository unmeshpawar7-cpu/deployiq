# 0012. OpenTelemetry for traces and metrics

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

An investigation crosses the browser, the core API, the AI service, MCP servers and a model
provider. Cost, latency and failures must be visible per tenant.

## Decision

Instrument both services with OpenTelemetry SDKs and propagate W3C trace context on every internal
call. Locally, export to the Aspire Dashboard container; on Azure, to Azure Monitor. Product-facing
cost and token figures are also stored in `ai.agent_runs` and `ai.agent_steps`, because telemetry
retention is not a product feature. No document text or personal data goes into spans.

## Consequences

- One trace shows where an investigation spent its time and money.
- Instrumentation adds code in both stacks.

## Alternatives considered

- **Logs only:** cannot show cross-service timing.
- **A vendor SDK:** ties the project to one backend.
