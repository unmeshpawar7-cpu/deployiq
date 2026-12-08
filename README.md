# DeployIQ

**Enterprise AI operations platform.** An employee describes a business problem in plain language.
AI agents investigate it across the company's documents and connected systems, propose a fix with
evidence, and wait. A person approves or rejects, and only then does the platform make the change,
exactly once, with every step audited.

[![CI](https://github.com/unmeshpawar7-cpu/deployiq/actions/workflows/ci.yml/badge.svg)](https://github.com/unmeshpawar7-cpu/deployiq/actions/workflows/ci.yml)
![Status](https://img.shields.io/badge/status-Sprint%201%20of%208%3A%20design-orange)
![.NET 8](https://img.shields.io/badge/.NET-8-512BD4)
![Python 3.12](https://img.shields.io/badge/Python-3.12-3776AB)
![React](https://img.shields.io/badge/React-TypeScript-61DAFB)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-pgvector-4169E1)
![MCP](https://img.shields.io/badge/tools-MCP-black)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

<p align="center">
  <img src="docs/images/architecture.svg" alt="DeployIQ architecture: AI proposes; only the core API executes, after a person approves" width="760">
</p>

[The problem](#the-business-problem) · [Solution](#the-solution) · [Architecture](#architecture) ·
[Stack](#technology-stack) · [Roadmap](#planned-features-and-when-they-land) ·
[Security](#security-principles) · [Run it](#run-what-exists-today) ·
[How this is built](#how-this-is-built) · [Docs](docs/README.md)

> **Status: Sprint 1 of 8 (design), 9 to 22 Dec 2026.** This repository holds the requirements,
> architecture, threat model, database and API design, and empty projects that build and test in
> CI. No feature is implemented yet. Each sprint's plan and completion report live in
> [`docs/sprints`](docs/sprints).

## The business problem

A request like *"the approved drawing for project K-214 is missing"* means checking the document
system, its version history, the retention policy and related tickets, usually by hand across
three or four tools. Generic AI assistants can answer questions, but enterprises cannot let them
change records: they ignore permissions, show no evidence and leave no audit trail.

## The solution

DeployIQ splits the work so that the AI can investigate freely and act never:

1. A **triage agent** classifies the request and extracts entities (document number, project).
2. A **knowledge agent** retrieves cited passages from the tenant's policies, filtered by what the
   requester may see.
3. An **investigation agent** reads connected systems through **read-only MCP tools**.
4. The AI service returns **findings and proposed actions** with evidence and a risk level.
5. An **Operator approves or rejects**. Only the **core API** executes approved actions, using a
   single-use approval token bound to the action's arguments.
6. Every case event, model call, tool call and decision lands in a **hash-chained audit log**.

The full walk-through is in [docs/prd.md](docs/prd.md#reference-scenario-the-missing-document).

## Architecture

The same picture as a live diagram (GitHub renders Mermaid):

```mermaid
flowchart LR
    user([Requester / Operator / Auditor]) -->|HTTPS + JWT| web[React dashboard]
    web --> core[Core API<br/>ASP.NET Core 8<br/>the only writer]
    core -->|investigate| ai[AI service<br/>Python FastAPI<br/>proposes, never executes]
    ai -->|findings + proposals| core
    ai -->|read tools| mcp[MCP servers<br/>documents, tickets]
    core -->|write tools + approval token| mcp
    mcp --> sys[(Demo customer systems<br/>SQL Server document system)]
    ai --> llm[LLM providers<br/>OpenAI, Anthropic, fake]
    core --> pg[(PostgreSQL + pgvector<br/>row-level security)]
    ai --> pg
    core --> redis[(Redis<br/>rate limits)]
```

Details: [architecture](docs/architecture.md) · [decisions (ADRs)](docs/adr) ·
[threat model](docs/threat-model.md) · [database](docs/database.md) · [API](api/openapi.yaml)

## Technology stack

| Layer | Choice | Why (ADR) |
| --- | --- | --- |
| Core API | ASP.NET Core 8, EF Core | Typed case, approval and workflow state; the only component with write credentials ([0001](docs/adr/0001-split-core-api-and-ai-service.md)) |
| AI service | Python 3.12, FastAPI, Pydantic | Agents, retrieval and evaluation in one place ([0001](docs/adr/0001-split-core-api-and-ai-service.md)) |
| Data | PostgreSQL + pgvector | Relational, vector and full-text search in one engine; row-level security ([0002](docs/adr/0002-postgresql-with-pgvector.md)) |
| Tools | Model Context Protocol servers | One standard interface; writes gated by approval tokens ([0007](docs/adr/0007-mcp-for-tool-integration.md)) |
| Frontend | React + TypeScript (Vite) | Case dashboard, approval queue, audit view ([0011](docs/adr/0011-react-typescript-frontend.md)) |
| Observability | OpenTelemetry | One trace across .NET, Python, MCP and the model call ([0012](docs/adr/0012-opentelemetry.md)) |
| Hosting | Azure Container Apps, Key Vault, Bicep, GitHub Actions | Scale-to-zero demo, no long-lived secrets ([0013](docs/adr/0013-azure-container-apps.md)) |

## Planned features and when they land

| Feature | Sprint |
| --- | --- |
| Tenants, users, roles, row-level security, case API, walking skeleton | 2 |
| Document ingestion, hybrid retrieval with citations, LLM provider abstraction | 3 |
| Triage, knowledge and investigation agents; MCP servers; demo customer systems | 4 |
| Approval policies and queue, exactly-once execution, hash-chained audit log | 5 |
| OpenTelemetry, cost and latency metrics, evaluation suite in CI, rate limits | 6 |
| Azure deployment, Entra ID sign-in, CI/CD with OIDC | 7 |
| Documentation, demo environment, demo video, final review | 8 |

## Security principles

- **The AI never holds a write capability.** Agents get read tools only; write tools accept a
  single-use approval token that only the core API can mint after a person approves.
- **Tenant isolation is enforced in the database** (forced row-level security) and again in code,
  and tested on every endpoint.
- **Permissions apply before retrieval ranks anything**, so restricted text never reaches a prompt.
- **No secrets in the repository.** `.env` is ignored; `.env.example` holds names only; push
  protection and Dependabot are on.
- **Fictional data only.** Nothing from any employer, client or real person is used.

See [SECURITY.md](SECURITY.md) and the [threat model](docs/threat-model.md).

## Repository layout

```text
api/                 OpenAPI 3.1 contract and lint rules
db/                  core schema DDL with row-level security, and CI checks
docs/                PRD, user stories, architecture, ADRs, threat model, database, seed data, sprints
src/core-api/        ASP.NET Core 8 solution (Domain, Application, Infrastructure, Api, tests)
src/ai-service/      Python FastAPI service
src/web/             React + TypeScript dashboard
.github/             CI workflow, Dependabot, pull request template
```

## Run what exists today

```bash
# Core API (.NET 8 SDK)
dotnet test src/core-api/DeployIQ.sln
dotnet run --project src/core-api/DeployIQ.Api      # GET http://localhost:5080/health/live

# Database schema and row-level security checks (PostgreSQL 16)
psql -v ON_ERROR_STOP=1 -f db/core-schema.sql
psql -v ON_ERROR_STOP=1 -f db/checks/rls-forced.sql -f db/checks/rls-isolation.sql

# AI service (Python 3.12+)
cd src/ai-service && pip install -e ".[dev]" && pytest

# Web (Node 22+)
cd src/web && npm ci && npm test && npm run dev
```

## How this is built

I use Claude (Anthropic's AI assistant) as a pair programmer. In Sprint 1, Claude drafted the
design documents, the ADRs and the empty projects from my requirements and committed them to this
repository through the GitHub web editor. Those first commits carry no `Co-Authored-By` trailer,
and many of their messages were filled in by GitHub's commit-message suggestions, so this note is
the record of how they were made. I am reviewing that work in Sprint 1
([#5](https://github.com/unmeshpawar7-cpu/deployiq/issues/5),
[#6](https://github.com/unmeshpawar7-cpu/deployiq/issues/6)); each ADR stays *Proposed* until I
have accepted or changed it.

From here on, every change reaches `main` through a pull request that must pass CI, and commits
Claude helps write carry a `Co-Authored-By` trailer. Each sprint report states what was
generated, what I changed and what I wrote by hand.

## License

[MIT](LICENSE) © 2026 Unmesh Pawar
