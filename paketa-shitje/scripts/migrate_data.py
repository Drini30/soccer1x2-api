#!/usr/bin/env python3
"""
Copy the site's data from the seller's Supabase project to the buyer's.

Run it ONCE, after db/schema.sql has been executed in the buyer's project.
It never deletes anything and can be re-run safely: rows are upserted on
their primary key, so a second run only fills what is missing.

    export SOURCE_SUPABASE_URL=https://seller-ref.supabase.co
    export SOURCE_SERVICE_KEY=...        # seller's service_role key
    export TARGET_SUPABASE_URL=https://buyer-ref.supabase.co
    export TARGET_SERVICE_KEY=...        # buyer's service_role key

    python3 scripts/migrate_data.py --dry-run            # counts only, writes nothing
    python3 scripts/migrate_data.py                      # site data, no personal data
    python3 scripts/migrate_data.py --include-personal   # also users, orders, logs

Afterwards run db/after_migration.sql in the buyer's SQL editor, so new rows
do not collide with the copied ids.

What is copied by default is the product itself: the calibrated model
parameters, team ratings, the XGBoost training history, the settled archive,
the provably-fair hash history and the prediction log.

Personal data (user accounts, payment orders, activity, users' saved tickets,
B2B customer keys) is copied ONLY with --include-personal. Moving customers'
personal data to a new owner is a legal matter: do it only if your privacy
policy allows it or the users were told, and agree it in the sale contract.

Tables whose name starts with "fin_" are refused outright: they belong to a
separate personal-finance module that is not part of this product.

Requires only `requests`.
"""
import argparse
import hashlib
import os
import sys
import time

import requests

# (table, primary-key column for ordering/upsert)
SITE_TABLES = [
    ("model_config", "celes"),            # self-calibrated parameters: copy first
    ("team_dna_cache", "team_id"),
    ("historik_trajnimi", "match_id"),    # XGBoost training rows (largest table)
    ("arkiv_rezultatesh", "match_id"),    # settled track record
    ("provably_fair", "id"),
    ("predictions", "id"),
    ("training_results", "fixture_id"),
    ("kuota_historik", "id"),
    ("skedina_historik", "id"),
    ("vip_combo_historik", "id"),
]
PERSONAL_TABLES = [
    ("users", "email"),
    ("porosite", "order_id"),
    ("aktiviteti", "id"),
    ("skedina_ime", "id"),
    ("skedina_gjenero", "id"),
    ("skedina_vip", "id"),
    ("api_keys", "celes"),
]
# skedina_cache is not copied: it is a disposable cache, rebuilt on first request.

PAGE = 1000
BATCH = 500


def _env(name):
    v = os.environ.get(name, "").strip().rstrip("/")
    if not v:
        sys.exit(f"Missing environment variable {name}")
    return v


def _headers(key, extra=None):
    h = {"apikey": key, "Authorization": f"Bearer {key}", "Content-Type": "application/json"}
    if extra:
        h.update(extra)
    return h


def _target_columns(url, key):
    """Column names per table, from the target project's OpenAPI description."""
    r = requests.get(f"{url}/rest/v1/", headers=_headers(key), timeout=30)
    r.raise_for_status()
    defs = r.json().get("definitions", {})
    return {t: set((d.get("properties") or {}).keys()) for t, d in defs.items()}


def _count(url, key, table):
    r = requests.get(f"{url}/rest/v1/{table}?select=*&limit=1",
                     headers=_headers(key, {"Prefer": "count=exact", "Range": "0-0"}), timeout=60)
    if r.status_code >= 400:
        return None
    rng = r.headers.get("Content-Range", "*/0")
    try:
        return int(rng.split("/")[-1])
    except ValueError:
        return None


def _hash_plaintext(pw):
    """Same scheme the backend uses (_hash_fjalekalimi). Legacy rows may still
    hold a plaintext password; it is hashed here so it never reaches the new
    owner in clear. The user logs in exactly as before."""
    salt = os.urandom(16)
    it = 200000
    dk = hashlib.pbkdf2_hmac("sha256", pw.encode("utf-8"), salt, it)
    return f"pbkdf2${it}${salt.hex()}${dk.hex()}"


def copy_table(src, skey, dst, dkey, table, pk, cols_target, dry_run):
    if table.startswith("fin_"):
        sys.exit(f"Refusing to copy {table}: personal-finance tables are not part of the product.")
    n_src = _count(src, skey, table)
    if n_src is None:
        print(f"  {table:22s} not found in source, skipped")
        return 0, 0
    if dry_run:
        print(f"  {table:22s} {n_src:>8} rows in source")
        return n_src, 0
    allowed = cols_target.get(table)
    if not allowed:
        print(f"  {table:22s} MISSING in target: run db/schema.sql first")
        return n_src, 0
    dropped, written, offset = set(), 0, 0
    while True:
        r = requests.get(f"{src}/rest/v1/{table}?select=*&order={pk}.asc&limit={PAGE}&offset={offset}",
                         headers=_headers(skey), timeout=120)
        if r.status_code >= 400:
            print(f"  {table:22s} read failed ({r.status_code}): {r.text[:200]} — skipped")
            return n_src, written
        rows = r.json()
        if not rows:
            break
        clean = []
        for row in rows:
            dropped |= set(row) - allowed
            row = {k: v for k, v in row.items() if k in allowed}
            if table == "users" and row.get("password") and not str(row["password"]).startswith("pbkdf2$"):
                row["password"] = _hash_plaintext(str(row["password"]))
            clean.append(row)
        for i in range(0, len(clean), BATCH):
            part = clean[i:i + BATCH]
            for attempt in range(4):
                w = requests.post(f"{dst}/rest/v1/{table}?on_conflict={pk}",
                                  headers=_headers(dkey, {"Prefer": "resolution=merge-duplicates,return=minimal"}),
                                  json=part, timeout=120)
                if w.status_code < 300:
                    written += len(part)
                    break
                if attempt == 3:
                    sys.exit(f"  {table}: write failed ({w.status_code}) {w.text[:300]}")
                time.sleep(2 ** attempt)
        offset += len(rows)
        print(f"  {table:22s} {written:>8}/{n_src}", end="\r")
    n_dst = _count(dst, dkey, table)
    note = f"  (source columns not in target, dropped: {sorted(dropped)})" if dropped else ""
    print(f"  {table:22s} {written:>8} written, target now has {n_dst}{note}")
    return n_src, written


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dry-run", action="store_true", help="count rows, write nothing")
    ap.add_argument("--include-personal", action="store_true",
                    help="also copy users, orders, activity, saved tickets and B2B keys")
    ap.add_argument("--only", nargs="*", help="copy only these tables")
    a = ap.parse_args()

    src, skey = _env("SOURCE_SUPABASE_URL"), _env("SOURCE_SERVICE_KEY")
    if a.dry_run:          # counting needs only the source project
        dst, dkey = None, None
    else:
        dst, dkey = _env("TARGET_SUPABASE_URL"), _env("TARGET_SERVICE_KEY")
        if src == dst:
            sys.exit("Source and target are the same project.")

    tables = SITE_TABLES + (PERSONAL_TABLES if a.include_personal else [])
    if a.only:
        tables = [(t, pk) for t, pk in SITE_TABLES + PERSONAL_TABLES if t in set(a.only)]
    cols = {} if a.dry_run else _target_columns(dst, dkey)

    print(("DRY RUN — " if a.dry_run else "") + f"{len(tables)} tables")
    for t, pk in tables:
        copy_table(src, skey, dst, dkey, t, pk, cols, a.dry_run)
    if not a.dry_run:
        print("\nDone. Now run db/after_migration.sql in the target project's SQL editor.")


if __name__ == "__main__":
    main()
