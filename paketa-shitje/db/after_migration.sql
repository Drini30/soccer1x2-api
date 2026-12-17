-- ============================================================================
-- Run ONCE in the buyer's project, right after scripts/migrate_data.py.
-- ============================================================================
-- The migration copies rows together with their ids. Postgres sequences do
-- not know that, so the next insert would reuse id 1 and fail. This moves
-- every id sequence past the highest copied id.
DO $$
DECLARE r record; mx bigint;
BEGIN
  FOR r IN
    SELECT c.relname AS tabela, a.attname AS kolona,
           pg_get_serial_sequence(format('%I', c.relname), a.attname) AS seq
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace AND n.nspname = 'public'
    JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
    WHERE c.relkind = 'r'
      AND pg_get_serial_sequence(format('%I', c.relname), a.attname) IS NOT NULL
  LOOP
    EXECUTE format('SELECT max(%I) FROM %I', r.kolona, r.tabela) INTO mx;
    IF mx IS NOT NULL THEN
      PERFORM setval(r.seq, mx, true);
      RAISE NOTICE '% . %  ->  %', r.tabela, r.kolona, mx;
    END IF;
  END LOOP;
END $$;
