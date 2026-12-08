# Security policy

DeployIQ is a portfolio project under active development and is not yet deployed for real users.

## Reporting a vulnerability

Please use GitHub's private vulnerability reporting on this repository (Security tab → Report a
vulnerability) rather than opening a public issue. I aim to reply within 7 days.

## What is in scope

The code and configuration in this repository: the core API, the AI service, the MCP servers, the
database schema and the CI workflows. The design-level threat model is in
[docs/threat-model.md](docs/threat-model.md).

## Practices

- No secrets in the repository. Secret scanning with push protection, Dependabot alerts and
  Dependabot version updates are on. Branch protection on `main` requires a pull request that
  passes all five CI checks and blocks force pushes and deletion; the owner can override it in an
  emergency.
- Only fictional seed data is used.
- AI agents hold no write capability; writes require a single-use approval token
  ([ADR 0007](docs/adr/0007-mcp-for-tool-integration.md)).
