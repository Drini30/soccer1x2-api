-- ============================================================================
-- SOCCER1X2 PRO — database schema (Supabase / PostgreSQL 15+)
-- ============================================================================
-- Run this ONCE in a new Supabase project: SQL Editor -> paste -> Run.
-- It is idempotent: running it again changes nothing.
--
-- Every table and column below is one the backend (soccer_api.py) reads or
-- writes. PostgREST rejects a write that names a column the table does not
-- have, so a missing column here would make that feature fail silently.
--
-- Security model: the browser never talks to the database. Only the backend
-- does, with the service_role key, which bypasses Row Level Security. RLS is
-- therefore enabled on every table with NO policies, so the public anon key
-- can read and write nothing.
--
-- Column names are Albanian (the original author's language). See GLOSSARY in
-- ARCHITECTURE.md. "isVip" is camelCase on purpose and must stay quoted.
-- ============================================================================

-- ── Predictions: one row per fixture, written on every generation run ──────
CREATE TABLE IF NOT EXISTS predictions (
    id                       bigint PRIMARY KEY,          -- API-Football fixture id
    liga_id                  bigint,
    sezoni                   integer,
    ekipi_1_id               bigint,
    ekipi_2_id               bigint,
    ekipi_1                  text,
    ekipi_2                  text,
    ndeshja                  text,                         -- "Home vs Away"
    liga_emri                text,
    data                     date,
    ora                      text,
    ora_sakte                text,
    koha_utc                 text,
    statusi                  text,                         -- NS, 1H, FT, PST, ...
    minuta                   integer,
    rezultati                text,                         -- final score "2 - 1"
    koef_1                   text,
    koef_x                   text,
    koef_2                   text,
    koef_plote               text,
    odds_reale               jsonb,
    analiza_custom           jsonb,
    besueshmeria             double precision,             -- confidence
    rezultati_sakt           text,                         -- published exact score "2-1" (frozen on first write)
    koef_rez_sakt            text,
    parashikimi_origjinal_ai text,
    dist_gola                jsonb,                        -- score -> simulated count (of 50,000)
    tregjet                  jsonb,                        -- market probabilities
    best_bet                 jsonb,
    training_data            jsonb,                        -- full calculation snapshot
    is_premium               boolean DEFAULT false,
    is_bllof                 boolean DEFAULT false,
    is_value                 boolean,
    krijuar                  timestamptz DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_predictions_data ON predictions (data);
CREATE INDEX IF NOT EXISTS idx_predictions_statusi ON predictions (statusi);

-- ── Settled archive: written once per finished match, never updated ────────
CREATE TABLE IF NOT EXISTS arkiv_rezultatesh (
    id              bigserial PRIMARY KEY,
    match_id        text UNIQUE NOT NULL,
    ndeshja         text,
    ekipi_1         text,
    ekipi_2         text,
    liga            text,
    data            date,
    ora             text,
    koef_1          double precision,
    koef_x          double precision,
    koef_2          double precision,
    odds_reale      jsonb,
    parashikimi     text,
    prob_1          double precision,
    prob_x          double precision,
    prob_2          double precision,
    best_bet        jsonb,
    rezultati_ht    text,
    rezultati_ft    text,
    parashikimi_ht  text,
    besueshmeria    double precision,
    goditi_1x2      boolean,
    goditi_skor     boolean,
    goditi_ht       boolean,
    is_value        boolean,
    is_premium      boolean,
    training_data   jsonb,
    dist_gola       jsonb,
    tregjet_full    jsonb,
    krijuar         timestamptz DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_arkiv_data ON arkiv_rezultatesh (data);

-- ── Provably-fair hashes for premium picks ──────────────────────────────────
CREATE TABLE IF NOT EXISTS provably_fair (
    id              bigserial PRIMARY KEY,
    ndeshja         text NOT NULL,
    liga_emri       text,
    data            date NOT NULL,
    ora             text,
    parashikimi     text,
    server_seed     text,
    hash_publik     text,
    statusi         text,                                  -- kycur (locked) / zbuluar (revealed)
    ekipi_1_id      bigint,
    ekipi_2_id      bigint,
    match_id        text,
    rezultati_real  text,
    zbuluar_me      timestamptz,
    krijuar         timestamptz DEFAULT now(),
    UNIQUE (ndeshja, data)
);

-- ── Self-calibrating model parameters (read through _konf, hourly cache) ────
CREATE TABLE IF NOT EXISTS model_config (
    celes        text PRIMARY KEY,
    vlera        double precision NOT NULL,
    mostra       integer,
    perditesuar  timestamptz DEFAULT now()
);

-- ── Day payload cache (survives restarts) ───────────────────────────────────
CREATE TABLE IF NOT EXISTS skedina_cache (
    data         text PRIMARY KEY,
    payload      jsonb,
    perditesuar  timestamptz DEFAULT now()
);

-- ── Team strength cache ─────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS team_dna_cache (
    team_id             bigint PRIMARY KEY,
    team_name           text,
    elo_rating          double precision,
    historical_power    double precision,
    win_rate            double precision,
    avg_goals_scored    double precision,
    avg_goals_conceded  double precision,
    clutch_factor       double precision,
    volatility_index    double precision,
    draw_affinity       double precision,
    consistency_score   double precision,
    last_updated        timestamptz
);

-- ── Odds snapshots before kickoff ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS kuota_historik (
    id              bigserial PRIMARY KEY,
    fixture_id      bigint NOT NULL,
    marre_ne        timestamptz NOT NULL DEFAULT now(),
    koha_ndeshjes   timestamptz,
    minuta_para     integer,
    marre_minute    timestamptz,
    bookmaker       smallint,
    liga_emri       text,
    ndeshja         text,
    k1              numeric,
    kx              numeric,
    k2              numeric,
    ou25_over       numeric,
    ou25_under      numeric,
    gg              numeric,
    ng              numeric,
    ah_line         numeric,
    ah_home         numeric,
    ah_away         numeric
);
CREATE INDEX IF NOT EXISTS idx_kuota_hist_fixture ON kuota_historik (fixture_id, marre_ne);
CREATE INDEX IF NOT EXISTS idx_kuota_hist_koha ON kuota_historik (koha_ndeshjes);
CREATE UNIQUE INDEX IF NOT EXISTS idx_kuota_hist_unik ON kuota_historik (fixture_id, bookmaker, marre_minute);

-- ── Graded prediction log (one row per fixture) ─────────────────────────────
CREATE TABLE IF NOT EXISTS training_results (
    fixture_id      bigint PRIMARY KEY,
    ndeshja         text,
    liga            text,
    data            date,
    pred_gola_home  integer,
    pred_gola_away  integer,
    pred_rezultat   text,
    pred_1x2        text,
    pred_ou25       text,
    real_gola_home  integer,
    real_gola_away  integer,
    real_rezultat   text,
    real_1x2        text,
    real_ou25       text,
    hit_rezultat    boolean,
    hit_1x2         boolean,
    hit_ou25        boolean
);

-- ── XGBoost training rows (historical CSV import + settled predictions) ────
CREATE TABLE IF NOT EXISTS historik_trajnimi (
    match_id                 text PRIMARY KEY,
    burimi                   text,                         -- csv / live
    data_ndeshjes            date,
    liga                     text,
    sezoni                   integer,
    tipi_ndeshjes            integer,
    home_team                text,
    away_team                text,
    home_team_id             bigint,
    away_team_id             bigint,
    home_forma_pts           double precision,
    away_forma_pts           double precision,
    home_avg_scored          double precision,
    away_avg_scored          double precision,
    home_avg_conceded        double precision,
    away_avg_conceded        double precision,
    home_avg_scored_home     double precision,
    home_avg_conceded_home   double precision,
    away_avg_scored_away     double precision,
    away_avg_conceded_away   double precision,
    home_avg_yellow          double precision,
    away_avg_yellow          double precision,
    home_avg_red             double precision,
    away_avg_red             double precision,
    home_attack_strength     double precision,
    away_attack_strength     double precision,
    home_defense_strength    double precision,
    away_defense_strength    double precision,
    home_volatility          double precision,
    away_volatility          double precision,
    home_rest_days           double precision,
    away_rest_days           double precision,
    home_avg_shots           double precision,
    away_avg_shots           double precision,
    home_avg_sot             double precision,
    away_avg_sot             double precision,
    home_avg_sot_against     double precision,
    away_avg_sot_against     double precision,
    home_avg_corners         double precision,
    away_avg_corners         double precision,
    h2h_avg_gola             double precision,
    h2h_home_wins            double precision,
    h2h_draws                double precision,
    h2h_away_wins            double precision,
    ah_line                  double precision,
    ah_home_odd              double precision,
    ah_away_odd              double precision,
    ou25_over                double precision,
    ou25_under               double precision,
    odd_home                 double precision,
    odd_draw                 double precision,
    odd_away                 double precision,
    gola_home                integer,
    gola_away                integer,
    rezultati_1x2            text,
    gola_home_ht             integer,
    gola_away_ht             integer
);
CREATE INDEX IF NOT EXISTS idx_historik_data ON historik_trajnimi (data_ndeshjes);

-- ── Site users (email/password or Google sign-in) ───────────────────────────
CREATE TABLE IF NOT EXISTS users (
    id                   bigserial PRIMARY KEY,
    email                text UNIQUE NOT NULL,
    emri                 text,
    mbiemri              text,
    password             text,                             -- salted hash, never plain text
    krijuar              timestamptz DEFAULT now(),
    last_login           timestamptz,
    "isVip"              boolean DEFAULT false,
    vip_skadon_me        text,                             -- VIP expiry (ISO date-time)
    auto_rinovim         boolean DEFAULT false,
    blerjet              jsonb DEFAULT '[]'::jsonb,        -- purchases
    portofoli            double precision DEFAULT 0,       -- credit balance
    ditore_unlock_date   text,
    generate_fundit      text,
    vipcombo_fundit      text,
    gen_historik         text,                             -- JSON string
    reset_token          text,
    reset_expires        text
);

-- ── Payment orders (Whop and NOWPayments) ───────────────────────────────────
CREATE TABLE IF NOT EXISTS porosite (
    order_id   text PRIMARY KEY,
    email      text,
    tipi       text,
    amount     double precision,
    koef       text,
    match_id   text,
    ndeshja    text,
    rezultati  text,
    status     text,
    krijuar    timestamptz DEFAULT now(),
    paguar     timestamptz
);
CREATE INDEX IF NOT EXISTS idx_porosite_email ON porosite (email);

-- ── User activity log ───────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS aktiviteti (
    id       bigserial PRIMARY KEY,
    email    text,
    veprimi  text,
    detaje   jsonb,
    krijuar  timestamptz DEFAULT now()
);

-- ── B2B API keys ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS api_keys (
    id               bigserial PRIMARY KEY,
    celes            text UNIQUE NOT NULL,
    aktiv            boolean DEFAULT true,
    plan             text,
    limit_ditor      integer,
    perdorime_sot    integer DEFAULT 0,
    perdorime_total  integer DEFAULT 0,
    data_perdorimit  text,
    emri             text,
    email            text,
    krijuar          timestamptz DEFAULT now()
);

-- ── Daily combo ("skedina") history ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS skedina_historik (
    id          bigserial PRIMARY KEY,
    data        date,
    pikat       jsonb,
    koef_total  double precision,
    statusi     text,
    krijuar     timestamptz DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_skedina_historik_data ON skedina_historik (data);

CREATE TABLE IF NOT EXISTS skedina_ime (
    id          bigserial PRIMARY KEY,
    email       text,
    tipi        text,
    permbajtja  jsonb,
    nenshkrim   text,
    statusi     text,
    fituesi     boolean,
    data        date DEFAULT current_date,
    krijuar     timestamptz DEFAULT now()
);

CREATE TABLE IF NOT EXISTS vip_combo_historik (
    id        bigserial PRIMARY KEY,
    data      date,
    nr        integer,
    rez       jsonb,
    ndeshjet  jsonb,
    statusi   text,
    fituesi   boolean,
    krijuar   timestamptz DEFAULT now()
);

-- One row per leg of a generated combo, for later grading.
CREATE TABLE IF NOT EXISTS skedina_gjenero (
    id                bigserial PRIMARY KEY,
    skedina_id        text,
    user_email        text,
    pozicioni_leg     integer,
    total_legs        integer,
    match_id          text,
    ndeshja           text,
    liga              text,
    pozicioni_global  integer,
    total_global      integer,
    pozicioni_liga    integer,
    total_liga        integer,
    tregu             text,
    parashikimi       text,
    koeficienti       double precision,
    besueshmeria      double precision,
    krijuar           timestamptz DEFAULT now()
);

CREATE TABLE IF NOT EXISTS skedina_vip (
    id                bigserial PRIMARY KEY,
    skedina_id        text,
    user_email        text,
    pozicioni_leg     integer,
    total_legs        integer,
    match_id          text,
    ndeshja           text,
    liga              text,
    pozicioni_global  integer,
    total_global      integer,
    pozicioni_liga    integer,
    total_liga        integer,
    tregu             text,
    parashikimi       text,
    koeficienti       double precision,
    besueshmeria      double precision,
    krijuar           timestamptz DEFAULT now()
);

-- ── Lock everything down: backend uses service_role, which bypasses RLS ─────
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
