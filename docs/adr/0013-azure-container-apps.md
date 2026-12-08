# 0013. Azure Container Apps, managed PostgreSQL, Key Vault, Bicep and OIDC deploys

- Status: Proposed
- Date: 2026-12-08
- Decider: Unmesh Pawar

## Context

The demo must be deployed, cheap when idle, and free of long-lived secrets. Nothing paid is created
without the owner's approval of a cost estimate.

## Decision

Deploy the containers to Azure Container Apps (scale to zero), use Azure Database for PostgreSQL
Flexible Server with pgvector, Key Vault for secrets with managed identities, Bicep for
infrastructure, and GitHub Actions with OIDC federated credentials for deployment.

## Consequences

- No cloud credentials stored in GitHub; infrastructure is reviewable code.
- Cold starts after scale-to-zero; acceptable for a demo.

## Alternatives considered

- **AKS:** too much to operate for a demo.
- **App Service:** workable, but less natural for several cooperating containers.
