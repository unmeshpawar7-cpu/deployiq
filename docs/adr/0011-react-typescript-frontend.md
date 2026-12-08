# 0011. React + TypeScript dashboard with a generated API client

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

Users need a case list, case form, investigation timeline, approval queue, audit view and metrics.

## Decision

Build a React + TypeScript single-page app with Vite. Generate the API client from
`api/openapi.yaml` so the contract stays typed end to end. Test with Vitest and Testing Library.

## Consequences

- The OpenAPI file becomes the single contract for the browser; CI fails on breaking changes.
- One more build to maintain.

## Alternatives considered

- **Razor pages in the core API:** fewer moving parts, but a weaker fit for an interactive dashboard.
