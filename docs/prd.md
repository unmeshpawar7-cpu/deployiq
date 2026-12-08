# DeployIQ product requirements

Status: **Draft for review** · Owner: Unmesh Pawar · Sprint 1 · Last updated 2026-12-08

DeployIQ is for operations teams whose requests need evidence from several systems before anyone
can act. Version 1 handles one request type well, end to end, rather than many types shallowly.

## Problem

A request like "the approved drawing for project K-214 is missing" means checking the document
system, its version history, the retention policy and related tickets, usually by hand across three
or four tools. Generic AI assistants can answer questions but cannot be trusted to change records:
they ignore permissions, show no evidence and leave no audit trail.

## Users and roles

| Role | Needs | Can do |
| --- | --- | --- |
| Requester (employee) | Report a problem in plain language and follow its status | Create cases; see own cases |
| Operator (operations analyst) | See the investigation and evidence; decide on fixes | See all tenant cases; approve or reject actions |
| Tenant admin | Connect systems, set approval policies, manage users | Configure connectors, policies and roles |
| Auditor | Prove who did what, when and why | Read and export the audit log |

## Demo data

Two fictional tenants, **Kestrel Engineering** and **Harbor Facilities**, each with seeded
documents, tickets and policies, so tenant isolation can be shown live. No real, customer or
employer data. See [seed-data.md](seed-data.md).

## Reference scenario: the missing document

A Kestrel Engineering employee reports that the approved general-arrangement drawing
`KE-K214-GA-0007` has vanished from project K-214. The planted root cause: a retention job archived
it because its retention class was set to a draft class.

1. **Understand the request.** The core API stores the case, writes an audit event, queues an
   investigation and returns 202 Accepted. The triage agent classifies it as "missing document" and
   extracts the document number, project and urgency.
2. **Search the knowledge base.** The knowledge agent runs hybrid retrieval over the tenant's
   policies, filtered by the requester's roles, and returns the retention policy and archive
   procedure with citations.
3. **Retrieve document information.** The investigation agent calls read-only MCP tools:
   `documents.search`, `documents.get_metadata`, `documents.get_history`.
4. **Check connected systems.** It calls `tickets.search` and reads the document history, which
   shows the retention job archived it.
5. **Identify the problem.** Finding: wrong retention class. Evidence: the history entry, the
   metadata and the cited policy clause.
6. **Recommend a fix.** Two proposed actions, restore the document and correct its retention
   class, each with risk level, rationale and evidence. The AI service stops here.
7. **Request approval.** Tenant policy requires an Operator for both. The case moves to
   `AwaitingApproval`.
8. **Execute.** The core API mints a single-use approval token bound to each action's arguments,
   calls the MCP write tools, and uses an idempotency key so a retry never runs an action twice.
9. **Audit.** Case events, model calls (tokens, cost), tool calls, the decision and the result go
   to the hash-chained audit log.
10. **Show the result.** The dashboard shows the case resolved with timeline, evidence, approver,
    duration and cost.

Branches that matter as much as the happy path: no evidence → `NeedsPerson` with a list of what was
checked; rejection → case closed with the reason, nothing executed; tool timeout → retry within a
time budget, then `NeedsPerson`.

## Functional requirements

| ID | Requirement | Priority | Sprint |
| --- | --- | --- | --- |
| FR-1 | Tenants, users and roles; every request is scoped to exactly one tenant | Must | 2 |
| FR-2 | A requester submits a case in natural language through the dashboard or API | Must | 2 |
| FR-3 | Ingest PDF, DOCX and Markdown documents per tenant, each with a role-based access list | Must | 3 |
| FR-4 | Answer from retrieved, cited passages; say so when evidence is missing | Must | 3 |
| FR-5 | LLM provider chosen by configuration, with a deterministic fake for tests and offline demos | Must | 3 |
| FR-6 | A triage agent classifies the case and extracts entities | Must | 4 |
| FR-7 | An investigation agent calls read-only MCP tools on connected systems | Must | 4 |
| FR-8 | Agents return findings with evidence, and proposed actions with a risk level | Must | 4 |
| FR-9 | A per-tenant approval policy per action type; sensitive actions wait for an Operator | Must | 5 |
| FR-10 | Approved actions run exactly once, with retries and a recorded outcome | Must | 5 |
| FR-11 | Append-only, tamper-evident audit log of case events, AI calls, tool calls and decisions | Must | 5 |
| FR-12 | Dashboard: cases, investigation timeline, approval queue, audit view | Must | 2 to 5 |
| FR-13 | Per-tenant metrics: latency, tokens, cost, failures, approval rate | Must | 6 |
| FR-14 | Retrieval and agent evaluation suite that runs in CI | Must | 6 |
| FR-15 | Tenant admins register connectors by URL and secret reference | Should | 4 |
| FR-16 | Export a case's audit trail as JSON or CSV | Could | 8 |

## Non-functional requirements

- Tenant isolation enforced twice: PostgreSQL forced row-level security and application filters,
  tested on every endpoint.
- OWASP API Security Top 10 as the checklist; the STRIDE [threat model](threat-model.md) kept current.
- A case is accepted in under 300 ms (202 Accepted); the investigation runs in the background.
- Every external call has a timeout. A model or tool failure moves the case to `NeedsPerson`, never
  to a silent failure.
- Each case has caps on model calls, tool calls and tokens; each tenant has a token budget.
- Prompts, logs and traces redact personal data; secrets live only in Key Vault or environment
  variables.
- One trace ID follows a request from the browser to the model call and back.
- The whole system runs offline with Docker Compose and the fake provider.

## Success targets

Targets to be measured from Sprint 3 onward. None of these is a result yet.

| Measure | Target |
| --- | --- |
| Seeded scenario variants resolved with the correct root cause | 8 of 10 or better |
| Retrieval Recall@5 on the labelled question set | 0.8 or better |
| Rows from another tenant returned in isolation tests | 0 |
| Write actions executed without an approval record | 0 |
| Investigation time, p95, hosted model | under 60 s |
| Cost per investigated case | measured and shown; budget set in Sprint 6 |

## Out of scope for v1

Real customer data, multiple identity providers, billing, fine-tuning, voice, mobile apps, and any
action that runs without approval.

## Open questions

- Which hosted LLM provider to use from Sprint 3 (OpenAI, Anthropic or Azure OpenAI), on whose key
  and with what monthly cap.
- Whether an Azure subscription with credit is available for Sprint 7.
- Whether the earlier Support Ticket Triage project folds into DeployIQ (recommended).
