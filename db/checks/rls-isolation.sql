-- Behavioural check: as the runtime role, a tenant sees only its own rows, and no tenant set
-- means no rows at all. Runs inside a transaction that is rolled back.
BEGIN;

INSERT INTO core.tenants (id, slug, name) VALUES
    ('11111111-1111-1111-1111-111111111111', 'kestrel', 'Kestrel Engineering'),
    ('22222222-2222-2222-2222-222222222222', 'harbor', 'Harbor Facilities');
INSERT INTO core.users (id, external_subject, email, display_name) VALUES
    ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'dev|requester-k', 'priya@kestrel.example', 'Priya (fictional)'),
    ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'dev|requester-h', 'sam@harbor.example', 'Sam (fictional)');

SET LOCAL ROLE deployiq_app;

SELECT set_config('app.tenant_id', '11111111-1111-1111-1111-111111111111', true);
INSERT INTO core.cases (tenant_id, requester_id, title, description)
VALUES ('11111111-1111-1111-1111-111111111111', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
        'Missing drawing', 'KE-K214-GA-0007 is missing');

SELECT set_config('app.tenant_id', '22222222-2222-2222-2222-222222222222', true);
INSERT INTO core.cases (tenant_id, requester_id, title, description)
VALUES ('22222222-2222-2222-2222-222222222222', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
        'Missing manual', 'HF-PUMP-MAN-0012 is missing');

DO $$
DECLARE
    n integer;
BEGIN
    PERFORM set_config('app.tenant_id', '11111111-1111-1111-1111-111111111111', true);
    SELECT count(*) INTO n FROM core.cases;
    IF n <> 1 THEN RAISE EXCEPTION 'Kestrel should see 1 case, saw %', n; END IF;

    PERFORM set_config('app.tenant_id', '', true);
    SELECT count(*) INTO n FROM core.cases;
    IF n <> 0 THEN RAISE EXCEPTION 'No tenant set should see 0 cases, saw %', n; END IF;

    PERFORM set_config('app.tenant_id', '11111111-1111-1111-1111-111111111111', true);
    BEGIN
        INSERT INTO core.cases (tenant_id, requester_id, title, description)
        VALUES ('22222222-2222-2222-2222-222222222222', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'x', 'x');
        RAISE EXCEPTION 'Cross-tenant insert was allowed';
    EXCEPTION WHEN insufficient_privilege THEN
        NULL;  -- expected: the WITH CHECK policy rejected it
    END;

    -- Control: the role may update its own row, so the rejection below comes from the policy,
    -- not from a missing UPDATE grant or a row it cannot see.
    UPDATE core.cases SET priority = 'High' WHERE title = 'Missing drawing';
    GET DIAGNOSTICS n = ROW_COUNT;
    IF n <> 1 THEN RAISE EXCEPTION 'Kestrel should update its own case, updated %', n; END IF;

    BEGIN
        UPDATE core.cases SET tenant_id = '22222222-2222-2222-2222-222222222222'
        WHERE title = 'Missing drawing';
        RAISE EXCEPTION 'Moving a case to another tenant was allowed';
    EXCEPTION WHEN insufficient_privilege THEN
        NULL;  -- expected: the WITH CHECK policy rejected the new tenant_id
    END;

    RAISE NOTICE 'RLS isolation check passed';
END
$$;

ROLLBACK;
