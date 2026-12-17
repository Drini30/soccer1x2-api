# How SOCCER1X2 PRO works

## Components

```
            browser
               │  https://soccer1x2pro.com  (Netlify, frontend/index.html)
               ▼
   https://api.soccer1x2pro.com  (Render, soccer_api.py — FastAPI)
      │            │             │               │
      ▼            ▼             ▼               ▼
  Supabase    API-Football   Whop / NOWPayments  Resend, Telegram, Gemini
  (Postgres)  (fixtures,     (payments, via      (email, channel posts,
              odds, results)  webhooks)           match text)
      ▲
      │  every 10 min: cron-job.org → /api/cron/gjenero
```

The browser never talks to the database. The backend holds the only database
key (service_role); every table has Row Level Security on with no policies.

## The prediction pipeline (per fixture)

1. **Inputs**: 1X2 odds (de-margined), over/under and Asian-handicap odds,
   team form from the last league matches (home/away split), standings,
   injuries, team ratings.
2. **Expected goals** from four blended sources — market 50%, form 25%,
   league baseline 15%, rating 10% — then mixed with two XGBoost models
   (`model_gola_home.json`, `model_gola_away.json`).
3. **Modulators**: pull towards the market and ratings, team-profile
   multipliers, fatigue/congestion/injuries, and a total-goals correction
   towards form and the over/under market.
4. **Normalisation** (`XG_NORM`, self-calibrated from the archive) and a
   second blend of the total with the over/under market.
5. **Monte Carlo**: 50,000 simulated matches per fixture with over-dispersed
   Poisson goals, then a Dixon-Coles low-score correction.
6. **Score selection**: the five most likely scores, re-ranked by closeness to
   the expected total; when the market names a clear favourite, only that
   side's wins are kept.
7. **Outputs**: exact score with fair odds, 1X2 (blended 35% with the market),
   over/under, BTTS, half-time/full-time from an independent half-time
   simulation, a calibrated best bet and a confidence score.
8. **Premium picks**: up to 10 a day, the highest-probability exact scores;
   each gets a SHA-256 commitment (`provably_fair`) published before kickoff
   and revealed after it.

Every parameter, where it is set and the measurement behind it is documented
step by step in `docs/zinxhiri-i-llogaritjes.md` (Albanian).

### Self-calibration

Once a day `/api/cron/gjenero` refits the normalisation and probability
calibration from settled matches and writes them to `model_config`, with
guard rails. The backend reads `model_config` first, then environment
variables, then code defaults. Copying `model_config` therefore carries the
current calibration to a new owner.

## Where things live

| file | what it is |
|---|---|
| `soccer_api.py` | the whole backend: pipeline, API, payments, users, crons |
| `frontend/index.html` | the whole website, five languages; settings in `SITE_CONFIG` |
| `model_gola_*.json` | trained XGBoost models (full time and half time) |
| `trajno_te_gjitha.py` | retrains the models from `historik_trajnimi` |
| `importues_csv_v4.py` | imports historical league seasons into `historik_trajnimi` |
| `db/schema.sql` | every table the backend uses |
| `db/track_record.sql` | hit rates by month from the settled archive |
| `scripts/migrate_data.py` | copies data between two Supabase projects |

## Main API routes

| route | purpose |
|---|---|
| `GET /api/skedina?date=` | the day's matches and predictions (premium fields hidden without access) |
| `GET /api/arkiv` | settled archive for the history page |
| `GET /api/status` | build, active configuration, which services are connected |
| `GET /api/ping` | health check |
| `GET /api/cron/*` | scheduled jobs (see README) |
| `POST /api/whop/webhook`, `/api/nowpayments/webhook` | payment confirmations |
| `GET /v1/predictions`, `/v1/leagues`, `/v1/docs` | paid B2B API (keys in `api_keys`) |

## Glossary (Albanian names in code and database)

| Albanian | English |
|---|---|
| ndeshja | match |
| parashikimi | prediction |
| rezultati_sakt | exact score (published prediction) |
| rezultati, rezultati_ft | final result |
| koef / kuota | odds |
| liga, sezoni | league, season |
| ekipi_1 / ekipi_2 | home / away team |
| statusi | status |
| data, ora | date, time |
| besueshmeria | confidence |
| tregjet | markets |
| dist_gola | score distribution |
| arkiv_rezultatesh | settled-results archive |
| goditi_skor / goditi_1x2 | exact-score hit / outcome hit |
| skedina | ticket (combination of picks) |
| porosite | orders |
| portofoli | wallet (credit balance) |
| blerjet | purchases |
| perdoruesi | user |
| krijuar, perditesuar | created, updated |
| kalibro / kalibrimi | calibrate / calibration |
| gjenero | generate |
| fitues / fituesi | winner / won |
| pezull | pending |
| kycur / zbuluar | locked / revealed |
