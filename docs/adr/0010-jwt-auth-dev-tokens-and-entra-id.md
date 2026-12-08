# 0010. JWT bearer auth: dev tokens locally, Entra ID on Azure

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

Every request needs a user, a tenant and roles. The project should not store passwords.

## Decision

The core API validates JWT bearer tokens (issuer, audience, lifetime, signature). Locally, tokens
come from `dotnet user-jwts` with tenant and role claims. On Azure (Sprint 7), sign-in uses
Microsoft Entra ID (OIDC). The tenant is always taken from the token, never from a request body.
Internal calls between services use service identities, not user tokens.

## Consequences

- No password storage or reset flows to secure.
- Claims mapping differs between environments and needs tests.

## Alternatives considered

- **ASP.NET Core Identity with local passwords:** more attack surface to own for a demo.
