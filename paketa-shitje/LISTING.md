# Marketplace listing — SOCCER1X2 PRO

Ready to paste into Flippa (or similar). Replace every **[SELLER: …]** before
publishing, and refresh the track-record numbers with `db/track_record.sql`.
Do not add claims that are not measured: buyers verify them in due diligence.

---

## Title
SOCCER1X2 PRO — football prediction site with its own model, provably-fair picks and a public track record

## Short description (one line)
Turnkey football prediction website: exact scores, 1X2, over/under and BTTS from a calibrated xG + Monte Carlo engine, with domain, code, models, data and brand accounts.

## Description

**What it is.** soccer1x2pro.com publishes daily football predictions in five
languages (English, Albanian, Italian, German, French). Every fixture gets an
exact score, 1X2 and double chance, over/under 1.5–3.5, both teams to score,
half-time/full-time and a single calibrated best bet. Premium exact-score
picks are sold individually or through a VIP plan, and each one is locked
with a public SHA-256 commitment before kickoff and revealed after it, so the
record cannot be edited after the fact.

**How the predictions are made.** A proprietary pipeline: expected goals from
four blended sources (betting market, form, league baseline, team rating)
mixed with two trained XGBoost models, corrected for fatigue and team
profile, normalised by a daily self-calibration on settled matches, then
50,000 Monte Carlo simulations per fixture with a Dixon-Coles low-score
correction. Every parameter and the measurement behind it is documented.

**Measured performance** (pooled over the whole archive, all covered leagues):

| metric | result |
|---|---|
| exact score, top pick | 10.9% |
| exact score, within the model's top three | 29.6% |
| match outcome (1X2) direction | 52.5% |
| calibration (promised vs delivered exact-score rate) | 0.953 over 1,017 matches |

*Measured September 2026.* **[SELLER: replace with the current TOTAL row of `db/track_record.sql` and its date.]**

**Included in the sale**
- Domain `soccer1x2pro.com`
- Complete website and backend source code, ready to deploy (Render + Netlify + Supabase), with a step-by-step setup guide
- The four trained XGBoost models and the retraining scripts
- Database: settled archive, provably-fair history, calibrated parameters, and the XGBoost training history (ten seasons, 16 leagues) **[SELLER: confirm the row counts with `scripts/migrate_data.py --dry-run`]**
- Official email `support@soccer1x2pro.com`
- Telegram channel and social media accounts: **[SELLER: list]**
- Paid B2B API (`/v1/predictions`, key management, RapidAPI/Zyla-ready)
- Payments already integrated: Whop (cards, VIP subscription) and NOWPayments (crypto)
- Full technical documentation of the model

**What the new owner needs**: their own accounts at API-Football (paid plan),
Render, Supabase and Netlify; the rest is optional. Running costs:
**[SELLER: monthly total of API-Football + Render + Supabase + others]**.
Setup takes a few hours, no code changes.

**Traffic and revenue**: **[SELLER: monthly visitors, registered users,
paying customers, revenue for the last 3–6 months — with screenshots from
Whop / NOWPayments / Analytics]**

**Reason for sale**: **[SELLER]**

**Honest limits**
- Statistical estimates, not betting advice; no outcome is guaranteed.
- Football is high-variance: a 12% probability fails 88% of the time.
- Predictions depend on API-Football data; the new owner must keep a plan active.
- Code and database use Albanian identifiers; a glossary is included.
