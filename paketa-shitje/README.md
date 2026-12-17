# SOCCER1X2 PRO — setup guide

Football prediction website: exact scores, 1X2, over/under and BTTS from a
gradient-boosted expected-goals model and 50,000 Monte Carlo simulations per
fixture, with a provably-fair hash for every premium pick and a public,
settled archive.

This folder is the complete product. A new owner opens the accounts below,
pastes the keys, and the site runs. No code changes are needed.

| what | where it runs | folder |
|---|---|---|
| Website (one static page) | Netlify | `frontend/` |
| Backend API (FastAPI, Python 3.12) | Render | repository root |
| Database (PostgreSQL) | Supabase | `db/` |
| Football data and odds | API-Football (API-Sports) | — |
| Scheduled jobs | cron-job.org (free) | — |

See `ARCHITECTURE.md` for how it works, `HANDOVER.md` for what transfers with
the sale, and `docs/zinxhiri-i-llogaritjes.md` for every step of the model
(written in Albanian, the author's language).

---

## 1. Accounts to open

| service | what for | required |
|---|---|---|
| **API-Football** (api-football.com) | fixtures, odds, results, standings | yes, paid plan |
| **Supabase** | database | yes |
| **Render** | backend | yes, paid instance (the free one sleeps and misses scheduled runs) |
| **Netlify** | website | yes, free plan is enough |
| **cron-job.org** | calls the backend every 10 minutes | yes, free |
| **Google Cloud** | "Sign in with Google" | for Google sign-in |
| **Whop** | card payments, VIP plan | for card payments |
| **NOWPayments** | crypto payments | for crypto payments |
| **Resend** | password-reset and notification emails | for emails |
| **Formspree** | in-app "Contact support" form | for the contact form |
| **Telegram bot** (@BotFather) | automatic posts to the channel | for Telegram posts |
| **Google AI Studio** (Gemini) | AI-written match text | optional |

## 2. Database — Supabase

1. Create a project (region close to Render's, e.g. Frankfurt).
2. **SQL Editor** → paste `db/schema.sql` → **Run**. It creates the 18 tables
   and locks them with Row Level Security (only the backend can reach them).
3. If the seller is transferring the data, they run `scripts/migrate_data.py`
   with your project's URL and a temporary service key, then you run
   `db/after_migration.sql` once. Rotate that key afterwards
   (Project Settings → API → service_role → Generate new).
4. Copy **Project URL** and the **service_role** key: you need them in step 3.

Without migrated data the site still works: it generates today's matches on
its first run and builds its archive from there. The migrated data brings the
calibrated model parameters (`model_config`), the training history for
XGBoost and the public track record.

## 3. Backend — Render

1. Put this folder in your own Git repository (GitHub/GitLab):
   ```bash
   cd paketa-shitje
   git init && git add . && git commit -m "SOCCER1X2 PRO"
   git remote add origin <your-empty-repository-url> && git push -u origin main
   ```
2. Render → **New** → **Blueprint** → select the repository. `render.yaml`
   creates the web service and asks for each key. The values and where to get
   them are in `.env.example`. Secrets marked `generateValue` are created for
   you.
3. **Custom domain**: the service already declares `api.soccer1x2pro.com`.
   Render shows a CNAME target; add it at your DNS (step 5).
4. Deploy, then open `https://api.soccer1x2pro.com/api/ping` → `{"pong": true, ...}`.

## 4. Website — Netlify

1. Netlify → **Add new site** → **Import from Git** → same repository.
   `netlify.toml` publishes `frontend/`; there is no build step.
2. **Domain management** → add `soccer1x2pro.com` and `www.soccer1x2pro.com`.
3. Edit the single `SITE_CONFIG` block at the top of `frontend/index.html`
   if any value changes (backend URL, Google client ID, Whop page,
   Formspree form, Telegram channel). It is the only place they appear.

## 5. DNS (at the domain registrar)

| record | name | value |
|---|---|---|
| A / ALIAS | `@` | Netlify's load balancer (shown in Netlify) |
| CNAME | `www` | `<your-site>.netlify.app` |
| CNAME | `api` | the target Render shows for the custom domain |
| MX, TXT (SPF/DKIM) | `@` | keep the existing official mailbox records |
| TXT / CNAME | as Resend asks | only for sending email from `noreply@` |

## 6. Connect the services

| service | setting | value |
|---|---|---|
| Google Cloud | OAuth client → Authorised JavaScript origins | `https://soccer1x2pro.com`, `https://www.soccer1x2pro.com` |
| Whop | Webhook URL | `https://api.soccer1x2pro.com/api/whop/webhook` |
| NOWPayments | IPN callback URL | `https://api.soccer1x2pro.com/api/nowpayments/webhook` |
| Resend | domain | verify `soccer1x2pro.com` |
| Telegram | bot | add the bot as administrator of the channel |

Put the resulting IDs and secrets in Render's environment (names in
`.env.example`) and the two public ones (Google client ID, Whop page) in
`SITE_CONFIG`.

## 7. Scheduled jobs — cron-job.org

`B2B_ADMIN_SECRET` and `TELEGRAM_CRON_KEY` are in Render → Environment.

| URL | how often | what it does |
|---|---|---|
| `https://api.soccer1x2pro.com/api/cron/gjenero` | every 10 min | generates predictions (heavy part at most every 30 min), settles finished matches, archives, provably-fair reveal, daily self-calibration |
| `https://api.soccer1x2pro.com/api/cron/kuotat?secret=B2B_ADMIN_SECRET` | every 30 min | odds snapshots before kickoff |
| `https://api.soccer1x2pro.com/api/cron/update_elo_midnight` | daily 00:30 | team ratings from yesterday's results |
| `https://api.soccer1x2pro.com/api/cron/mbush_trajnimin?secret=B2B_ADMIN_SECRET` | daily | adds settled matches to the training table |
| `https://api.soccer1x2pro.com/api/telegram/dergo?key=TELEGRAM_CRON_KEY` | daily, morning | posts the day's picks to Telegram |

## 8. Check that everything works

- [ ] `https://api.soccer1x2pro.com/api/ping` answers `{"pong": true}`
- [ ] `https://api.soccer1x2pro.com/api/status` → in `sherbimet` (services) every value is `true`;
      `kalibrimi.burimi` is `model_config` when the seller's data was migrated
- [ ] `https://api.soccer1x2pro.com/docs` returns **404** (internal docs stay closed)
- [ ] `https://soccer1x2pro.com` shows today's matches (first generation can take a few minutes after the first cron call)
- [ ] register with email, and sign in with Google
- [ ] a test payment reaches the webhook (Whop / NOWPayments dashboards show the delivery)
- [ ] the contact form arrives in your Formspree inbox

## 9. Retraining the model (optional)

The four `model_gola_*.json` files are the trained XGBoost models and work as
delivered. To retrain on newer data: `python3 trajno_te_gjitha.py` (reads
`historik_trajnimi` through `SUPABASE_URL` and `SUPABASE_SERVICE_KEY`).
Historical league data can be re-imported with `importues_csv_v4.py`.
