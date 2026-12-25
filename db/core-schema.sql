-- DeployIQ core schema, Sprint 1 draft.
-- Owned by the core API. From Sprint 2 this becomes the first EF Core migration; until then it is
-- the reviewed design, applied in CI to prove that row-level security is forced on every tenant table.
--
-- Roles:
--   deployiq_owner  owns the tables and runs migrations
--   deployiq_app    runtime role used by the API: no ownership, no BYPASSRLS
--   deployiq_setup  creates tenants, users and memberships; never used by the API
-- Every transaction sets the tenant with:  SELECT set_config('app.tenant_id', '<uuid>', true);
-- (the "true" makes it local to the transaction, so pooled connections never carry it over).

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'deployiq_owner') THEN
        CREATE ROLE deployiq_owner NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'deployiq_app') THEN
        CREATE ROLE deployiq_app NOLOGIN NOBYPASSRLS;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'deployiq_setup') THEN
        CREATE ROLE deployiq_setup NOLOGIN NOBYPASSRLS;
    END IF;
END
$$;

CREATE SCHEMA IF NOT EXISTS core AUTHORIZATION deployiq_owner;
SET search_path = core;
SET ROLE deployiq_owner;

-- The current tenant, or NULL when none is set. NULL matches no row, so a missing setting fails closed.
CREATE FUNCTION core.current_tenant() RETURNS uuid
    LANGUAGE sql STABLE
    AS $$ SELECT NULLIF(current_setting('app.tenant_id', true), '')::uuid $$;

CREATE TABLE core.tenants (
    id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    slug                 text NOT NULL UNIQUE,
    name                 text NOT NULL,
    status               text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'suspended')),
    monthly_token_budget bigint NOT NULL DEFAULT 2000000 CHECK (monthly_token_budget >= 0),
    created_at           timestamptz NOT NULL DEFAULT now()
);

-- People come from the identity provider and may belong to several tenants.
CREATE TABLE core.users (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    external_subject text NOT NULL UNIQUE,
    email            text NOT NULL,
    display_name     text NOT NULL,
    created_at       timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE core.memberships (
    tenant_id  uuid NOT NULL REFERENCES core.tenants (id),
    user_id    uuid NOT NULL REFERENCES core.users (id),
    role       text NOT NULL CHECK (role IN ('Requester', 'Operator', 'TenantAdmin', 'Auditor')),
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, user_id, role)
);

CREATE TABLE core.cases (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id    uuid NOT NULL REFERENCES core.tenants (id),
    requester_id uuid NOT NULL REFERENCES core.users (id),
    title        text NOT NULL CHECK (length(title) BETWEEN 1 AND 200),
    description  text NOT NULL CHECK (length(description) BETWEEN 1 AND 4000),
    category     text,
    status       text NOT NULL DEFAULT 'Received' CHECK (status IN (
                     'Received', 'Triaging', 'Investigating', 'AwaitingApproval',
                     'Executing', 'Resolved', 'Rejected', 'NeedsPerson')),
    priority     text NOT NULL DEFAULT 'Normal' CHECK (priority IN ('Low', 'Normal', 'High')),
    row_version  integer NOT NULL DEFAULT 1,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_cases_tenant_status_created ON core.cases (tenant_id, status, created_at DESC);
CREATE INDEX ix_cases_tenant_requester ON core.cases (tenant_id, requester_id);

CREATE TABLE core.case_events (
    id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tenant_id  uuid NOT NULL REFERENCES core.tenants (id),
    case_id    uuid NOT NULL REFERENCES core.cases (id),
    kind       text NOT NULL,
    payload    jsonb NOT NULL DEFAULT '{}'::jsonb,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_case_events_case_created ON core.case_events (case_id, created_at);

CREATE TABLE core.idempotency_keys (
    tenant_id     uuid NOT NULL REFERENCES core.tenants (id),
    key           text NOT NULL CHECK (length(key) BETWEEN 1 AND 128),
    request_hash  text NOT NULL,
    response_code integer,
    response_body jsonb,
    created_at    timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, key)
);

CREATE TABLE core.action_proposals (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id      uuid NOT NULL REFERENCES core.tenants (id),
    case_id        uuid NOT NULL REFERENCES core.cases (id),
    agent_run_id   uuid NOT NULL,
    tool_name      text NOT NULL,
    arguments      jsonb NOT NULL,
    arguments_hash text NOT NULL,
    risk_level     text NOT NULL CHECK (risk_level IN ('Low', 'Medium', 'High')),
    rationale      text NOT NULL,
    evidence       jsonb NOT NULL DEFAULT '[]'::jsonb,
    status         text NOT NULL DEFAULT 'Pending' CHECK (status IN (
                       'Pending', 'Approved', 'Rejected', 'Executed', 'Failed', 'Expired')),
    row_version    integer NOT NULL DEFAULT 1,
    created_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_proposals_tenant_status ON core.action_proposals (tenant_id, status);

CREATE TABLE core.approvals (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id   uuid NOT NULL REFERENCES core.tenants (id),
    proposal_id uuid NOT NULL REFERENCES core.action_proposals (id),
    approver_id uuid NOT NULL REFERENCES core.users (id),
    decision    text NOT NULL CHECK (decision IN ('Approved', 'Rejected')),
    comment     text NOT NULL CHECK (length(comment) BETWEEN 1 AND 1000),
    decided_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (proposal_id, approver_id)
);

CREATE TABLE core.approval_policies (
    tenant_id          uuid NOT NULL REFERENCES core.tenants (id),
    tool_name          text NOT NULL,
    required_role      text NOT NULL DEFAULT 'Operator' CHECK (required_role IN ('Operator', 'TenantAdmin')),
    approvals_required integer NOT NULL DEFAULT 1 CHECK (approvals_required BETWEEN 1 AND 3),
    PRIMARY KEY (tenant_id, tool_name)
);

CREATE TABLE core.action_executions (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id        uuid NOT NULL REFERENCES core.tenants (id),
    proposal_id      uuid NOT NULL REFERENCES core.action_proposals (id),
    idempotency_key  text NOT NULL,
    status           text NOT NULL DEFAULT 'Queued' CHECK (status IN (
                         'Queued', 'Running', 'Succeeded', 'Failed', 'DeadLettered')),
    attempts         integer NOT NULL DEFAULT 0,
    lease_owner      text,
    lease_expires_at timestamptz,
    result           jsonb,
    created_at       timestamptz NOT NULL DEFAULT now(),
    updated_at       timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, idempotency_key)
);
CREATE INDEX ix_executions_claim ON core.action_executions (status, lease_expires_at);

CREATE TABLE core.outbox (
    id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tenant_id    uuid NOT NULL REFERENCES core.tenants (id),
    type         text NOT NULL,
    payload      jsonb NOT NULL,
    created_at   timestamptz NOT NULL DEFAULT now(),
    processed_at timestamptz
);
CREATE INDEX ix_outbox_unprocessed ON core.outbox (id) WHERE processed_at IS NULL;

CREATE TABLE core.connectors (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id  uuid NOT NULL REFERENCES core.tenants (id),
    kind       text NOT NULL CHECK (kind IN ('documents', 'tickets')),
    mcp_url    text NOT NULL,
    secret_ref text NOT NULL,  -- name of a Key Vault secret, never the secret itself
    enabled    boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, kind)
);

CREATE TABLE core.audit_events (
    id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tenant_id      uuid NOT NULL REFERENCES core.tenants (id),
    occurred_at    timestamptz NOT NULL DEFAULT now(),
    actor_type     text NOT NULL CHECK (actor_type IN ('user', 'service', 'agent', 'system')),
    actor_id       text NOT NULL,
    action         text NOT NULL,
    entity_type    text NOT NULL,
    entity_id      text NOT NULL,
    correlation_id text NOT NULL,
    data           jsonb NOT NULL DEFAULT '{}'::jsonb,  -- redacted before insert
    prev_hash      text NOT NULL,
    hash           text NOT NULL
);
CREATE INDEX ix_audit_tenant_entity ON core.audit_events (tenant_id, entity_type, entity_id);
CREATE INDEX ix_audit_tenant_time ON core.audit_events (tenant_id, occurred_at);

-- Row-level security: enabled AND forced on every table that carries tenant data.
-- FORCE matters: without it the table owner bypasses every policy.
ALTER TABLE core.tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.tenants FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON core.tenants
    USING (id = core.current_tenant()) WITH CHECK (id = core.current_tenant());

DO $$
DECLARE
    t text;
BEGIN
    FOR t IN
        SELECT c.relname
        FROM pg_class c
        JOIN pg_namespace n ON n.oid = c.relnamespace
        JOIN pg_attribute a ON a.attrelid = c.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped
        WHERE n.nspname = 'core' AND c.relkind = 'r'
    LOOP
        EXECUTE format('ALTER TABLE core.%I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('ALTER TABLE core.%I FORCE ROW LEVEL SECURITY', t);
        EXECUTE format(
            'CREATE POLICY tenant_isolation ON core.%I USING (tenant_id = core.current_tenant()) '
            'WITH CHECK (tenant_id = core.current_tenant())', t);
    END LOOP;
END
$$;

-- core.users is shared across tenants, so it has no tenant_id and needs its own rules (ADR 0002):
-- a user is visible only through a membership in the current tenant.
ALTER TABLE core.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.users FORCE ROW LEVEL SECURITY;
CREATE POLICY member_read ON core.users FOR SELECT
    USING (EXISTS (SELECT 1 FROM core.memberships m
                   WHERE m.user_id = users.id AND m.tenant_id = core.current_tenant()));
CREATE POLICY setup_read ON core.users FOR SELECT TO deployiq_setup USING (true);
CREATE POLICY setup_insert ON core.users FOR INSERT TO deployiq_setup WITH CHECK (true);

RESET ROLE;

-- Runtime grants. The audit log is append-only for the application.
GRANT USAGE ON SCHEMA core TO deployiq_app;
GRANT EXECUTE ON FUNCTION core.current_tenant() TO deployiq_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA core TO deployiq_app;
REVOKE UPDATE, DELETE ON core.audit_events FROM deployiq_app;
-- Roles come from memberships (ADR 0010), so write access here would allow role escalation.
REVOKE INSERT, UPDATE, DELETE ON core.users, core.memberships FROM deployiq_app;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA core TO deployiq_app;

-- Setup grants: enough to add tenants, users and memberships, and nothing else.
GRANT USAGE ON SCHEMA core TO deployiq_setup;
GRANT EXECUTE ON FUNCTION core.current_tenant() TO deployiq_setup;
GRANT SELECT, INSERT ON core.tenants, core.users, core.memberships TO deployiq_setup;
