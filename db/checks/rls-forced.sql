-- Fails (raises) if any table in schema core that carries tenant_id, or core.tenants or core.users,
-- lacks row-level security that is both enabled and forced, or has no policy.
DO $$
DECLARE
    offenders text;
BEGIN
    SELECT string_agg(c.relname, ', ' ORDER BY c.relname)
    INTO offenders
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'core'
      AND c.relkind = 'r'
      AND (c.relname IN ('tenants', 'users')
           OR EXISTS (SELECT 1 FROM pg_attribute a
                      WHERE a.attrelid = c.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped))
      AND (NOT c.relrowsecurity
           OR NOT c.relforcerowsecurity
           OR NOT EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = c.oid));

    IF offenders IS NOT NULL THEN
        RAISE EXCEPTION 'Row-level security is not enabled and forced on: %', offenders;
    END IF;

    IF EXISTS (SELECT 1 FROM pg_roles
               WHERE rolname IN ('deployiq_app', 'deployiq_setup') AND rolbypassrls) THEN
        RAISE EXCEPTION 'deployiq_app and deployiq_setup must not have BYPASSRLS';
    END IF;

    RAISE NOTICE 'RLS check passed';
END
$$;
