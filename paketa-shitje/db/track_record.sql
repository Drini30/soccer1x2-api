-- ============================================================================
-- Track record from the settled archive — one row per month plus a total.
-- Run in the SQL editor. Every number comes from arkiv_rezultatesh, which is
-- written once per finished match and never edited afterwards.
-- ============================================================================
WITH a AS (
  SELECT to_char(date_trunc('month', data::date), 'YYYY-MM') AS muaji,
         goditi_skor, goditi_1x2
  FROM arkiv_rezultatesh
  WHERE goditi_skor IS NOT NULL
),
m AS (
  SELECT muaji,
         count(*)                                         AS matches,
         count(*) FILTER (WHERE goditi_skor)              AS exact_score_hits,
         count(*) FILTER (WHERE goditi_1x2)               AS outcome_hits,
         count(*) FILTER (WHERE goditi_1x2 IS NOT NULL)   AS outcome_graded
  FROM a
  GROUP BY ROLLUP (muaji)
)
SELECT COALESCE(muaji, 'TOTAL')                              AS month,
       matches,
       exact_score_hits,
       round(100.0 * exact_score_hits / NULLIF(matches, 0), 1)         AS exact_score_pct,
       round(100.0 * outcome_hits / NULLIF(outcome_graded, 0), 1)      AS outcome_1x2_pct
FROM m
ORDER BY (muaji IS NULL), muaji;
