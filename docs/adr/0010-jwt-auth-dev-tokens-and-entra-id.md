# 0010. JWT bearer auth: dev tokens locally, Entra ID on Azure

- Status: Accepted
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

Every request needs a user, a tenant and roles. The project should not store passwords.

## Decision

The core API validates JWT bearer tokens (issuer, audience, lifetime, signature). Locally, tokens
come from `dotnet user-jwts` with a tenant claim. On Azure (Sprint 7), sign-in uses
Microsoft Entra ID (OIDC). The tenant is always taken from the token, never from a request body.
Internal calls between services use service identities, not user tokens.

- **One tenant per token.** A user who belongs to several tenants needs a new token to switch.
- **Roles come from `core.memberships`**, read for the token's user and tenant on each request. Role
  claims in a token are ignored.
- **Dev tokens work only in Development.** The `dotnet user-jwts` issuer is not trusted in any other
  environment.

## Consequences

- No password storage or reset flows to secure.
- Claims mapping differs between environments and needs tests. Entra ID's own tenant ID is not a
  DeployIQ tenant ID, so Sprint 7 must map one to the other.
- Removing a role takes effect on the next request, at the cost of a membership lookup per request.

## Alternatives considered

- **ASP.NET Core Identity with local passwords:** more attack surface to own for a demo.
- **Roles from token claims:** no lookup, but a removed role keeps working until the token expires.
