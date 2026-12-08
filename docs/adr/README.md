# Architecture decision records

Each record has a status. **Proposed** means drafted and awaiting the owner's review;
**Accepted** means reviewed and in force; **Superseded** links to its replacement.

| ADR | Decision | Status |
| --- | --- | --- |
| [0001](0001-split-core-api-and-ai-service.md) | Split the core API (.NET) from the AI service (Python) | Proposed |
| [0002](0002-postgresql-with-pgvector.md) | One PostgreSQL database with pgvector | Proposed |
| [0003](0003-sql-server-only-in-demo-customer-system.md) | SQL Server only inside the simulated customer system | Proposed |
| [0004](0004-redis-for-rate-limits-and-idempotency.md) | Redis for rate limits and an idempotency fast path | Proposed |
| [0005](0005-postgres-job-table-and-outbox.md) | PostgreSQL job table with leases, plus an outbox | Proposed |
| [0006](0006-explicit-agent-state-machine.md) | An explicit state machine for agent orchestration | Proposed |
| [0007](0007-mcp-for-tool-integration.md) | MCP servers, with approval-token-gated writes | Proposed |
| [0008](0008-llm-provider-abstraction.md) | An LLM provider interface with a deterministic fake | Proposed |
| [0009](0009-hybrid-retrieval-with-acl-prefilter.md) | Hybrid retrieval, filtered before ranking | Proposed |
| [0010](0010-jwt-auth-dev-tokens-and-entra-id.md) | JWT bearer auth: dev tokens locally, Entra ID on Azure | Proposed |
| [0011](0011-react-typescript-frontend.md) | React + TypeScript dashboard with a generated client | Proposed |
| [0012](0012-opentelemetry.md) | OpenTelemetry for traces and metrics | Proposed |
| [0013](0013-azure-container-apps.md) | Azure Container Apps, managed PostgreSQL, Key Vault | Proposed |

New records copy the structure of 0001: context, decision, consequences, alternatives considered.
