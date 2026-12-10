-- Experience Review Impact Report (BigQuery GA4 export)
--
-- Measures app-version adoption, retention, Day-0 onboarding funnel,
-- auth-method conversion, feed/surface latency, and supporter checkout
-- outcomes from `openvine-co.analytics_505815521.events_*`.
--
-- Usage:
--   bq query --project_id=openvine-co --use_legacy_sql=false < docs/analytics/experience_review_impact.sql
-- Or via helper script:
--   bash scripts/analytics/run_experience_review_impact.sh

DECLARE lookback_days INT64 DEFAULT 28;
DECLARE end_date DATE DEFAULT CURRENT_DATE();
DECLARE start_date DATE DEFAULT DATE_SUB(end_date, INTERVAL lookback_days DAY);
DECLARE start_suffix STRING DEFAULT FORMAT_DATE('%Y%m%d', start_date);
DECLARE end_suffix STRING DEFAULT FORMAT_DATE('%Y%m%d', end_date);

-- 1. App version adoption over the last 14 days (new installs and active users)
SELECT
  '1_version_adoption_14d' AS section,
  platform,
  app_info.version AS app_version,
  MIN(PARSE_DATE('%Y%m%d', REPLACE(_TABLE_SUFFIX, 'intraday_', ''))) AS first_seen,
  MAX(PARSE_DATE('%Y%m%d', REPLACE(_TABLE_SUFFIX, 'intraday_', ''))) AS last_seen,
  COUNT(DISTINCT IF(event_name = 'first_open', user_pseudo_id, NULL)) AS new_installs_14d,
  COUNT(DISTINCT user_pseudo_id) AS active_users_14d
FROM `openvine-co.analytics_505815521.events_*`
WHERE REPLACE(_TABLE_SUFFIX, 'intraday_', '') >= FORMAT_DATE('%Y%m%d', DATE_SUB(end_date, INTERVAL 14 DAY))
  AND platform IN ('IOS', 'ANDROID')
GROUP BY 2, 3
HAVING active_users_14d >= 10 OR new_installs_14d >= 5
ORDER BY 2, 6 DESC, 7 DESC;

-- 2. Weekly install cohorts: Day-0 sign-in rate and D1/D3/D7/D14 retention
WITH ev AS (
  SELECT
    user_pseudo_id,
    platform,
    app_info.version AS app_version,
    PARSE_DATE('%Y%m%d', REPLACE(_TABLE_SUFFIX, 'intraday_', '')) AS d,
    event_name,
    user_id
  FROM `openvine-co.analytics_505815521.events_*`
  WHERE REPLACE(_TABLE_SUFFIX, 'intraday_', '') BETWEEN start_suffix AND end_suffix
    AND platform IN ('IOS', 'ANDROID')
),
cohort AS (
  SELECT
    user_pseudo_id,
    ANY_VALUE(platform) AS platform,
    MIN(d) AS cohort_date
  FROM ev
  WHERE event_name = 'first_open'
  GROUP BY 1
),
signed_in AS (
  SELECT DISTINCT user_pseudo_id, d
  FROM ev
  WHERE user_id IS NOT NULL AND user_id != ''
),
active AS (
  SELECT DISTINCT user_pseudo_id, d FROM ev
),
joined AS (
  SELECT
    DATE_TRUNC(c.cohort_date, WEEK(MONDAY)) AS cohort_week,
    c.platform,
    c.user_pseudo_id,
    c.cohort_date,
    DATE_DIFF(a.d, c.cohort_date, DAY) AS day_n,
    IF(s.user_pseudo_id IS NOT NULL, 1, 0) AS signed_in_d0
  FROM cohort c
  JOIN active a USING (user_pseudo_id)
  LEFT JOIN signed_in s ON c.user_pseudo_id = s.user_pseudo_id AND s.d = c.cohort_date
)
SELECT
  '2_weekly_retention' AS section,
  cohort_week,
  platform,
  COUNT(DISTINCT IF(day_n = 0, user_pseudo_id, NULL)) AS installs,
  ROUND(100 * COUNT(DISTINCT IF(day_n = 0 AND signed_in_d0 = 1, user_pseudo_id, NULL))
        / NULLIF(COUNT(DISTINCT IF(day_n = 0, user_pseudo_id, NULL)), 0), 1) AS d0_user_id_pct,
  ROUND(100 * COUNT(DISTINCT IF(day_n = 1, user_pseudo_id, NULL))
        / NULLIF(COUNT(DISTINCT IF(day_n = 0 AND cohort_date <= DATE_SUB(end_date, INTERVAL 1 DAY), user_pseudo_id, NULL)), 0), 1) AS d1_pct,
  ROUND(100 * COUNT(DISTINCT IF(day_n = 3, user_pseudo_id, NULL))
        / NULLIF(COUNT(DISTINCT IF(day_n = 0 AND cohort_date <= DATE_SUB(end_date, INTERVAL 3 DAY), user_pseudo_id, NULL)), 0), 1) AS d3_pct,
  ROUND(100 * COUNT(DISTINCT IF(day_n = 7, user_pseudo_id, NULL))
        / NULLIF(COUNT(DISTINCT IF(day_n = 0 AND cohort_date <= DATE_SUB(end_date, INTERVAL 7 DAY), user_pseudo_id, NULL)), 0), 1) AS d7_pct,
  ROUND(100 * COUNT(DISTINCT IF(day_n = 14, user_pseudo_id, NULL))
        / NULLIF(COUNT(DISTINCT IF(day_n = 0 AND cohort_date <= DATE_SUB(end_date, INTERVAL 14 DAY), user_pseudo_id, NULL)), 0), 1) AS d14_pct
FROM joined
GROUP BY 2, 3
ORDER BY 2, 3;

-- 3. Install-version retention & Day-0 onboarding funnel (last 28 days)
WITH ev AS (
  SELECT
    user_pseudo_id,
    platform,
    app_info.version AS app_version,
    PARSE_DATE('%Y%m%d', REPLACE(_TABLE_SUFFIX, 'intraday_', '')) AS d,
    event_name,
    user_id,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'firebase_screen') AS screen
  FROM `openvine-co.analytics_505815521.events_*`
  WHERE REPLACE(_TABLE_SUFFIX, 'intraday_', '') BETWEEN start_suffix AND end_suffix
    AND platform IN ('IOS', 'ANDROID')
),
cohort AS (
  SELECT
    user_pseudo_id,
    ANY_VALUE(platform) AS platform,
    ARRAY_AGG(app_version ORDER BY d ASC LIMIT 1)[OFFSET(0)] AS install_version,
    MIN(d) AS c0
  FROM ev
  WHERE event_name = 'first_open'
  GROUP BY 1
),
day0 AS (
  SELECT
    c.user_pseudo_id,
    c.platform,
    c.install_version,
    c.c0,
    MAX(IF(e.event_name = 'screen_view' AND e.screen = 'welcome', 1, 0)) AS saw_welcome,
    MAX(IF(e.event_name = 'screen_view' AND e.screen = 'create_account', 1, 0)) AS saw_create,
    MAX(IF(e.event_name = 'screen_view' AND e.screen = 'verify_email', 1, 0)) AS saw_verify,
    MAX(IF(e.event_name = 'screen_view' AND e.screen IN ('home_feed', 'explore', 'pooled_video_feed'), 1, 0)) AS saw_any_feed_screen,
    MAX(IF(e.event_name = 'feed_first_content_visible', 1, 0)) AS saw_feed_visible,
    MAX(IF(e.event_name = 'publish_succeeded', 1, 0)) AS published_d0
  FROM cohort c
  JOIN ev e ON c.user_pseudo_id = e.user_pseudo_id AND e.d = c.c0
  GROUP BY 1, 2, 3, 4
),
ret AS (
  SELECT
    c.user_pseudo_id,
    MAX(IF(DATE_DIFF(e.d, c.c0, DAY) = 1, 1, 0)) AS ret_d1,
    MAX(IF(DATE_DIFF(e.d, c.c0, DAY) = 7, 1, 0)) AS ret_d7
  FROM cohort c
  JOIN ev e USING (user_pseudo_id)
  GROUP BY 1
)
SELECT
  '3_onboarding_by_version' AS section,
  d0.platform,
  d0.install_version,
  COUNT(*) AS installs,
  ROUND(100 * AVG(d0.saw_welcome), 1) AS welcome_pct,
  ROUND(100 * AVG(d0.saw_create), 1) AS create_acct_pct,
  ROUND(100 * AVG(d0.saw_verify), 1) AS verify_email_pct,
  ROUND(100 * AVG(d0.saw_any_feed_screen), 1) AS any_feed_screen_pct,
  ROUND(100 * AVG(d0.saw_feed_visible), 1) AS feed_visible_pct,
  ROUND(100 * AVG(d0.published_d0), 1) AS published_d0_pct,
  ROUND(100 * COUNTIF(d0.c0 <= DATE_SUB(end_date, INTERVAL 1 DAY) AND r.ret_d1 = 1)
        / NULLIF(COUNTIF(d0.c0 <= DATE_SUB(end_date, INTERVAL 1 DAY)), 0), 1) AS d1_pct,
  ROUND(100 * COUNTIF(d0.c0 <= DATE_SUB(end_date, INTERVAL 7 DAY) AND r.ret_d7 = 1)
        / NULLIF(COUNTIF(d0.c0 <= DATE_SUB(end_date, INTERVAL 7 DAY)), 0), 1) AS d7_pct
FROM day0 d0
JOIN ret r USING (user_pseudo_id)
GROUP BY 2, 3
HAVING installs >= 20
ORDER BY 2, 4 DESC;

-- 4. Auth method conversion (populated once auth_method_* builds roll out)
SELECT
  '4_auth_methods_14d' AS section,
  platform,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'method') AS method,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'flow') AS flow,
  COUNTIF(event_name = 'auth_method_started') AS started,
  COUNTIF(event_name = 'auth_method_completed' AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'outcome') = 'success') AS succeeded,
  COUNTIF(event_name = 'auth_method_completed' AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'outcome') = 'verification_required') AS verification_req,
  COUNTIF(event_name = 'auth_method_completed' AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'outcome') = 'cancelled') AS cancelled,
  COUNTIF(event_name = 'auth_method_completed' AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'outcome') = 'failure') AS failed,
  COUNTIF(event_name = 'auth_method_completed' AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'newly_registered') = 1) AS new_accounts
FROM `openvine-co.analytics_505815521.events_*`
WHERE REPLACE(_TABLE_SUFFIX, 'intraday_', '') >= FORMAT_DATE('%Y%m%d', DATE_SUB(end_date, INTERVAL 14 DAY))
  AND event_name IN ('auth_method_started', 'auth_method_completed')
  AND platform IN ('IOS', 'ANDROID')
GROUP BY 2, 3, 4
ORDER BY 2, 5 DESC;

-- 5. Daily feed load latency (p50 / p95) over the last 10 days
SELECT
  '5_feed_latency_10d' AS section,
  PARSE_DATE('%Y%m%d', REPLACE(_TABLE_SUFFIX, 'intraday_', '')) AS d,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'feed_type') AS feed_type,
  COUNT(*) AS loads,
  APPROX_QUANTILES((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'total_load_time_ms'), 100)[OFFSET(50)] AS p50_ms,
  APPROX_QUANTILES((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'total_load_time_ms'), 100)[OFFSET(95)] AS p95_ms
FROM `openvine-co.analytics_505815521.events_*`
WHERE REPLACE(_TABLE_SUFFIX, 'intraday_', '') >= FORMAT_DATE('%Y%m%d', DATE_SUB(end_date, INTERVAL 10 DAY))
  AND event_name = 'feed_load_complete'
  AND platform IN ('IOS', 'ANDROID')
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'feed_type') IN ('classic', 'forYou', 'following', 'new_vines', 'popular', 'latest', 'profile')
GROUP BY 2, 3
HAVING loads >= 50
ORDER BY 3, 2;

-- 6. Supporter checkout funnel over the last 14 days
SELECT
  '6_supporter_funnel_14d' AS section,
  platform,
  app_info.version AS app_version,
  COUNTIF(event_name = 'supporter_subscribe_tapped') AS tapped,
  COUNTIF(event_name = 'supporter_subscribe_succeeded') AS succeeded,
  COUNTIF(event_name = 'supporter_subscribe_cancelled') AS cancelled,
  COUNTIF(event_name = 'supporter_subscribe_failed') AS failed,
  COUNTIF(event_name = 'supporter_restore_tapped') AS restore_tapped,
  COUNTIF(event_name = 'supporter_restore_completed') AS restore_completed
FROM `openvine-co.analytics_505815521.events_*`
WHERE REPLACE(_TABLE_SUFFIX, 'intraday_', '') >= FORMAT_DATE('%Y%m%d', DATE_SUB(end_date, INTERVAL 14 DAY))
  AND event_name LIKE 'supporter_%'
  AND platform IN ('IOS', 'ANDROID')
GROUP BY 2, 3
ORDER BY 2, 4 DESC;
