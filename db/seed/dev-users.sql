-- Development seed: the fictional tenants, users and memberships from docs/seed-data.md.
-- Runs as deployiq_setup, not as the API's role, and is safe to run again. Never run it in production.
-- Run db/checks before seeding: the checks insert tenants with the same slugs.
BEGIN;
SET LOCAL ROLE deployiq_setup;

INSERT INTO core.users (id, external_subject, email, display_name) VALUES
    ('00000000-0000-4000-8000-000000000101', 'dev|priya', 'priya@kestrel.example', 'Priya N.'),
    ('00000000-0000-4000-8000-000000000102', 'dev|arjun', 'arjun@kestrel.example', 'Arjun M.'),
    ('00000000-0000-4000-8000-000000000103', 'dev|leela', 'leela@kestrel.example', 'Leela S.'),
    ('00000000-0000-4000-8000-000000000104', 'dev|omar', 'omar@kestrel.example', 'Omar K.'),
    ('00000000-0000-4000-8000-000000000201', 'dev|sam', 'sam@harbor.example', 'Sam T.'),
    ('00000000-0000-4000-8000-000000000202', 'dev|mei', 'mei@harbor.example', 'Mei L.')
ON CONFLICT (id) DO NOTHING;

-- Row-level security applies to this role too, so each tenant is set before its rows are added.
SELECT set_config('app.tenant_id', '00000000-0000-4000-8000-000000000001', true) \g /dev/null
INSERT INTO core.tenants (id, slug, name) VALUES
    ('00000000-0000-4000-8000-000000000001', 'kestrel', 'Kestrel Engineering')
ON CONFLICT (id) DO NOTHING;
INSERT INTO core.memberships (tenant_id, user_id, role) VALUES
    ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000101', 'Requester'),
    ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000102', 'Operator'),
    ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000103', 'TenantAdmin'),
    ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000104', 'Auditor')
ON CONFLICT DO NOTHING;

SELECT set_config('app.tenant_id', '00000000-0000-4000-8000-000000000002', true) \g /dev/null
INSERT INTO core.tenants (id, slug, name) VALUES
    ('00000000-0000-4000-8000-000000000002', 'harbor', 'Harbor Facilities')
ON CONFLICT (id) DO NOTHING;
INSERT INTO core.memberships (tenant_id, user_id, role) VALUES
    ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000201', 'Requester'),
    ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000202', 'Operator')
ON CONFLICT DO NOTHING;

COMMIT;
