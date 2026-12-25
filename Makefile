# Common tasks. Each target matches a CI job.
.PHONY: test test-core test-ai test-web lint-api check-db seed-dev

test: test-core test-ai test-web lint-api

test-core:
	dotnet test src/core-api/DeployIQ.sln

test-ai:
	cd src/ai-service && ruff check . && ruff format --check . && pytest

test-web:
	cd src/web && npm run lint && npm test && npm run build

lint-api:
	npx --yes @stoplight/spectral-cli@6 lint api/openapi.yaml --ruleset api/.spectral.yaml --fail-severity warn

# Needs an empty PostgreSQL 16 database in the PG* environment variables.
check-db:
	psql -v ON_ERROR_STOP=1 -q -f db/core-schema.sql
	psql -v ON_ERROR_STOP=1 -q -f db/checks/rls-forced.sql
	psql -v ON_ERROR_STOP=1 -q -f db/checks/rls-isolation.sql
	psql -v ON_ERROR_STOP=1 -q -f db/checks/rls-users.sql

# Adds the fictional tenants and users from docs/seed-data.md. Safe to run again.
seed-dev:
	psql -v ON_ERROR_STOP=1 -q -f db/seed/dev-users.sql
