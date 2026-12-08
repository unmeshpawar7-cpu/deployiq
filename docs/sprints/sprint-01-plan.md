# Sprint 1 plan: requirements, architecture, threat model, database design

- Dates: 9 to 22 Dec 2026 (two weeks, about 12 to 15 hours a week)
- Goal: decide what Sprint 2 builds against, and start a commit history that is clearly the owner's.

## Objectives

1. Turn the plan into the repository's own documents, so every decision can be defended aloud.
2. Fix the contracts Sprint 2 builds against: database schema, OpenAPI, threat model.
3. Have empty projects that build and test in CI from the first commit.

## Tasks

| # | Task | Estimate | State |
| --- | --- | --- | --- |
| 1 | Public repo, MIT licence, README with a "How this is built" note | 1 h | Drafted |
| 2 | Product requirements ([prd.md](../prd.md)) | 2 h | Drafted, needs owner review |
| 3 | User stories with Gherkin acceptance criteria ([user-stories.md](../user-stories.md)) | 2 h | Drafted, needs owner review |
| 4 | Thirteen ADRs ([adr](../adr)) | 5 h | Drafted as Proposed; owner accepts or changes each |
| 5 | C4 context and container diagrams ([architecture.md](../architecture.md)) | 2 h | Drafted |
| 6 | Threat model: data flows, trust boundaries, STRIDE, top risks ([threat-model.md](../threat-model.md)) | 3 h | Drafted, needs owner review |
| 7 | ERD and `core` schema DDL with forced row-level security ([database.md](../database.md), [core-schema.sql](../../db/core-schema.sql)) | 3 h | Drafted; checks pass in CI |
| 8 | OpenAPI 3.1 draft for Sprint 2 endpoints, linted in CI ([openapi.yaml](../../api/openapi.yaml)) | 3 h | Drafted; lint passes in CI |
| 9 | Empty .NET, Python and React projects that build | 3 h | Done; all three build and test in CI |
| 10 | CI for all projects, Dependabot, branch protection, push protection | 1 h | CI, Dependabot and push protection done; the `main` protection rule waits on the owner's GitHub sudo confirmation |
| 11 | Seed-data specification ([seed-data.md](../seed-data.md)) | 2 h | Drafted |
| 12 | Milestones and issues for Sprints 1 and 2 | 1 h | Done: 8 milestones, issues #5 to #15 |
| 13 | Five-minute architecture walkthrough (recorded by the owner) and completion report | 1 h | Pending, due 22 Dec |

## Acceptance criteria

- [ ] Every Sprint 2 endpoint is in the OpenAPI draft with request, response and error schemas, and the lint passes.
- [ ] Each ADR names at least one rejected option and one consequence, and is Accepted or revised by the owner.
- [ ] The threat model covers every trust boundary in the container diagram.
- [ ] `.env` is ignored, `.env.example` holds placeholder names only, and push protection is on.
- [ ] CI is green on `main`, and every commit is authored from the owner's account.
- [ ] The owner can explain the architecture and the approval-token design in five minutes without notes.

## Testing plan

No feature code yet, so the tests prove the plumbing: one passing test per project so each runner
works in CI; the OpenAPI lint on every push, with custom rules for problem-details errors and
idempotency keys; and two SQL checks that row-level security is forced on every tenant table and
that one tenant cannot read or write another's rows. Those checks stay for the life of the project.

## Risks

- Over-design: decide only what Sprint 2 needs; mark the rest as open in the ADRs.
- Training runs until 24 Dec: tasks are small so the sprint can bend.
- Late disagreement: challenge any ADR now, before code depends on it.

## Security considerations

The repository is public from the first commit, so no secret ever enters it. Seed data is
fictional. Nothing from any employer, client or real person goes into the repository.
