-- ============================================================================
-- Row Level Security: lock every site table to the backend only.
-- Already included at the end of schema.sql. Run this separately only if the
-- tables were created another way (e.g. from the seller's exact schema export).
-- ============================================================================
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'predictions','arkiv_rezultatesh','provably_fair','model_config','skedina_cache',
    'team_dna_cache','kuota_historik','training_results','historik_trajnimi','users',
    'porosite','aktiviteti','api_keys','skedina_historik','skedina_ime',
    'vip_combo_historik','skedina_gjenero','skedina_vip']
  LOOP
    EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', t);
  END LOOP;
END $$;
