# Handover — what transfers and in which order

Fields marked **[SELLER: …]** are filled in by the seller before listing.

## What the buyer receives

| asset | how it transfers | notes |
|---|---|---|
| **Domain** `soccer1x2pro.com` | registrar transfer (auth/EPP code) or account-to-account push | **last step**, after escrow holds the payment |
| **Website and backend code** | this folder, as a new repository or a zip | clean copy: no git history, no unrelated modules |
| **Trained models** | included (`model_gola_*.json`) | work as delivered |
| **Database** | the seller runs `scripts/migrate_data.py` into the buyer's Supabase project | calibrated parameters, training history, settled archive, provably-fair history, prediction log |
| **Site images and icons** | included in `frontend/` | **[SELLER: confirm the Netlify assets were added]** |
| **Official email** `support@soccer1x2pro.com` | **[SELLER: provider, e.g. Zoho / Google Workspace / forwarding]** — transfer the mailbox account, or the buyer creates the mailbox with their own provider and updates the MX records | MX records move with the domain |
| **Telegram channel** `t.me/soccer1X2pro` | Telegram's built-in channel ownership transfer | needs two-step verification on both accounts |
| **Social media** | **[SELLER: list each platform and handle]** | page/business accounts: add the buyer as admin, then the seller leaves; login-based accounts: change the login email and phone to the buyer's, the buyer resets password and two-factor |
| **Whop store** (VIP plan) | **[SELLER: transfer of the Whop company, or the buyer opens a new store]** | a new store means a new `SITE_CONFIG.WHOP_URL` and `WHOP_PLAN_VIP` |
| **API marketplace listings** | **[SELLER: RapidAPI / Zyla, if any]** | transfer or relist |
| **Users / customers** | only if agreed in the contract — see "Personal data" | `scripts/migrate_data.py --include-personal` |

## What the buyer opens in their own name

API-Football, Supabase, Render, Netlify, cron-job.org, Google Cloud (OAuth
client for "Sign in with Google"), Formspree, Resend, NOWPayments, and
optionally Gemini. Step-by-step in `README.md`. None of the seller's keys are
handed over; the seller's keys are rotated after the sale.

## Order of operations

1. Buyer pays into **escrow** (Escrow.com or the marketplace's own).
2. Seller delivers this package. Buyer opens the accounts and runs
   `db/schema.sql`.
3. Buyer creates a **temporary** service key in the new Supabase project and
   gives it to the seller. Seller runs `scripts/migrate_data.py`; buyer runs
   `db/after_migration.sql` and rotates that key. The seller never shares
   their own database key.
4. Buyer deploys backend and website on their accounts and tests them on the
   temporary addresses (`*.onrender.com`, `*.netlify.app`); for that test,
   `SITE_CONFIG.API_URL` can point at the onrender address.
5. Seller transfers email, Telegram, social accounts and Whop.
6. Seller transfers the **domain**. Buyer sets the DNS records (README §5)
   and switches `SITE_CONFIG.API_URL` back to `https://api.soccer1x2pro.com`.
7. Buyer confirms in escrow; funds are released.
8. Seller stops their own scheduled jobs and rotates or deletes their keys.

## Personal data

The `users`, `porosite` (orders), `aktiviteti` (activity) and saved-ticket
tables contain customers' personal data. Transferring them to a new owner is
governed by data-protection law (GDPR for EU users) and by the site's privacy
policy. The default migration leaves them out. Copy them only if both parties
agree it in writing and the users are informed as the law requires. When they
are copied, any legacy plain-text password is hashed on the way, so the buyer
never receives one in clear; users keep logging in as before.

## Account transfer rules

Some platforms restrict selling or transferring personal accounts, while
brand pages and channels are normally transferable through admin roles.
Check each platform's current terms before the transfer.
