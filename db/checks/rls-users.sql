-- Behavioural check for core.users and core.memberships (ADR 0002, ADR 0010): the runtime role reads
-- only people in the current tenant and cannot write to either table. The transaction is rolled back.
BEGIN;

INSERT INTO core.tenants (id, slug, name) VALUES
    ('11111111-1111-1111-1111-111111111111', 'kestrel', 'Kestrel Engineering'),
    ('22222222-2222-2222-2222-222222222222', 'harbor', 'Harbor Facilities');
INSERT INTO core.users (id, external_subject, email, display_name) VALUES
    ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'dev|requester-k', 'priya@kestrel.example', 'Priya (fictional)'),
    ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'dev|requester-h', 'sam@harbor.example', 'Sam (fictional)');
INSERT INTO core.memberships (tenant_id, user_id, role) VALUES
    ('11111111-1111-1111-1111-111111111111', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Requester'),
    ('22222222-2222-2222-2222-222222222222', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'Requester');

SET LOCAL ROLE deployiq_app;

DO $$
DECLARE
    seen text;
    stmt text;
BEGIN
    PERFORM set_config('app.tenant_id', '', true);
    SELECT string_agg(email, ', ' ORDER BY email) INTO seen FROM core.users;
    IF seen IS NOT NULL THEN RAISE EXCEPTION 'No tenant set should see no users, saw %', seen; END IF;

    PERFORM set_config('app.tenant_id', '11111111-1111-1111-1111-111111111111', true);
    SELECT string_agg(email, ', ' ORDER BY email) INTO seen FROM core.users;
    IF seen IS DISTINCT FROM 'priya@kestrel.example' THEN
        RAISE EXCEPTION 'Kestrel should see only its own user, saw %', seen;
    END IF;

    SELECT string_agg(user_id::text, ', ') INTO seen FROM core.memberships;
    IF seen IS DISTINCT FROM 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa' THEN
        RAISE EXCEPTION 'Kestrel should see only its own membership, saw %', seen;
    END IF;

    -- Each write targets Kestrel's own rows or tenant, so tenant_isolation alone would allow the
    -- membership writes: the missing grants must reject them.
    FOREACH stmt IN ARRAY ARRAY[
        $q$INSERT INTO core.users (external_subject, email, display_name) VALUES ('dev|x', 'x@kestrel.example', 'X')$q$,
        $q$UPDATE core.users SET email = 'changed@kestrel.example'$q$,
        $q$DELETE FROM core.users$q$,
        $q$INSERT INTO core.memberships (tenant_id, user_id, role) VALUES ('11111111-1111-1111-1111-111111111111', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'Requester')$q$,
        $q$UPDATE core.memberships SET role = 'TenantAdmin'$q$,
        $q$DELETE FROM core.memberships$q$
    ]
    LOOP
        BEGIN
            EXECUTE stmt;
            RAISE EXCEPTION 'The app role was allowed to run: %', stmt;
        EXCEPTION WHEN insufficient_privilege THEN
            NULL;  -- expected
        END;
    END LOOP;

    RAISE NOTICE 'User and membership check passed';
END
$$;

ROLLBACK;
