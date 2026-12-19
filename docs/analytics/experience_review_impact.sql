-- Experience Review Impact Report (BigQuery GA4 export)
--
-- Measures app-version adoption, retention, Day-0 milestone reach, auth
-- attempt outcomes, feed load latency, and supporter checkout and restore
-- outcomes from `openvine-co.analytics_505815521.events_*`.
--
-- Usage:
--   bq query --project_id=openvine-co --use_legacy_sql=false --max_rows=10000 < docs/analytics/experience_review_impact.sql
-- Or via helper script:
--   bash scripts/analytics/run_experience_review_impact.sh

-- Leave the daily GA4 export its three-day late-arrival window, plus a day
-- because the property's calendar runs behind UTC.
DECLARE end_date DATE DEFAULT DATE_SUB(CURRENT_DATE('UTC'), INTERVAL 5 DAY);
DECLARE start_date DATE DEFAULT DATE_SUB(end_date, INTERVAL 27 DAY);

-- BEGIN GA4 SOURCE
CREATE TEMP TABLE report_events AS
SELECT
  PARSE_DATE('%Y%m%d', _TABLE_SUFFIX) AS d,
  user_pseudo_id,
  user_id,
  platform,
  app_info.version AS app_version,
  event_name,
  event_params
FROM `openvine-co.analytics_505815521.events_*`
WHERE _TABLE_SUFFIX BETWEEN FORMAT_DATE('%Y%m%d', start_date)
                        AND FORMAT_DATE('%Y%m%d', end_date)
  AND REGEXP_CONTAINS(_TABLE_SUFFIX, r'^\d{8}$')
  AND platform IN ('IOS', 'ANDROID');
-- END GA4 SOURCE

-- 1. App version adoption over the last 14 days (new installs and active users)
SELECT
  '1_version_adoption_14d' AS section,
  platform,
  app_version,
  MIN(d) AS first_seen,
  MAX(d) AS last_seen,
  COUNT(DISTINCT IF(event_name = 'first_open', user_pseudo_id, NULL)) AS new_installs_14d,
  COUNT(DISTINCT user_pseudo_id) AS active_users_14d
FROM report_events
WHERE d >= DATE_SUB(end_date, INTERVAL 13 DAY)
GROUP BY 2, 3
HAVING active_users_14d >= 10 OR new_installs_14d >= 5
ORDER BY 2, 6 DESC, 7 DESC;

-- 2. Weekly install cohorts: Day-0 signed-in share (any identity, anonymous
-- accounts included) and D1/D3/D7/D14 retention
WITH cohort AS (
  SELECT
    user_pseudo_id,
    platform,
    MIN(d) AS cohort_date
  FROM report_events
  WHERE event_name = 'first_open'
  GROUP BY 1, 2
),
signed_in AS (
  SELECT DISTINCT user_pseudo_id, platform, d
  FROM report_events
  WHERE user_id IS NOT NULL AND user_id != ''
),
active AS (
  SELECT DISTINCT user_pseudo_id, platform, d FROM report_events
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
  JOIN active a USING (user_pseudo_id, platform)
  LEFT JOIN signed_in s ON c.user_pseudo_id = s.user_pseudo_id AND s.platform = c.platform AND s.d = c.cohort_date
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

-- 3. Install-version retention and Day-0 milestone reach (last 28 days)
WITH ev AS (
  SELECT
    user_pseudo_id,
    platform,
    app_version,
    d,
    event_name,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'firebase_screen') AS screen
  FROM report_events
),
cohort AS (
  SELECT
    user_pseudo_id,
    platform,
    MIN_BY(COALESCE(app_version, '(unknown)'), d) AS install_version,
    MIN(d) AS c0
  FROM report_events
  WHERE event_name = 'first_open'
  GROUP BY 1, 2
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
  JOIN ev e ON c.user_pseudo_id = e.user_pseudo_id AND e.platform = c.platform AND e.d = c.c0
  GROUP BY 1, 2, 3, 4
),
ret AS (
  SELECT
    c.user_pseudo_id,
    c.platform,
    MAX(IF(DATE_DIFF(e.d, c.c0, DAY) = 1, 1, 0)) AS ret_d1,
    MAX(IF(DATE_DIFF(e.d, c.c0, DAY) = 7, 1, 0)) AS ret_d7
  FROM cohort c
  JOIN ev e USING (user_pseudo_id, platform)
  GROUP BY 1, 2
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
JOIN ret r USING (user_pseudo_id, platform)
GROUP BY 2, 3
HAVING installs >= 20
ORDER BY 2, 4 DESC;

-- 4. Auth attempt starts and outcomes (after auth_method_* builds roll out)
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
FROM report_events
WHERE d >= DATE_SUB(end_date, INTERVAL 13 DAY)
  AND event_name IN ('auth_method_started', 'auth_method_completed')
GROUP BY 2, 3, 4
ORDER BY 2, 5 DESC;

-- 5. Daily feed load latency (p50 / p95) over the last 10 days
SELECT
  '5_feed_latency_10d' AS section,
  d,
  platform,
  app_version,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'feed_type') AS feed_type,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'load_reason') AS load_reason,
  COUNT(*) AS loads,
  APPROX_QUANTILES((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'total_load_time_ms'), 100)[OFFSET(50)] AS p50_ms,
  APPROX_QUANTILES((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'total_load_time_ms'), 100)[OFFSET(95)] AS p95_ms
FROM report_events
WHERE d >= DATE_SUB(end_date, INTERVAL 9 DAY)
  AND event_name = 'feed_load_complete'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'feed_type') IN (
    'classic', 'forYou', 'classics', 'for_you', 'following',
    'new_vines', 'new_creators', 'popular', 'latest', 'profile'
  )
GROUP BY 2, 3, 4, 5, 6
HAVING loads >= 50
ORDER BY 5, 6, 3, 2, 4;

-- 6. Supporter checkout funnel over the last 14 days
SELECT
  '6_supporter_funnel_14d' AS section,
  platform,
  app_version,
  COUNTIF(event_name = 'supporter_subscribe_tapped') AS tapped,
  COUNTIF(event_name = 'supporter_subscribe_succeeded') AS succeeded,
  COUNTIF(event_name = 'supporter_subscribe_cancelled') AS cancelled,
  COUNTIF(event_name = 'supporter_subscribe_offer_changed') AS offer_changed,
  COUNTIF(event_name = 'supporter_subscribe_failed') AS failed,
  COUNTIF(event_name = 'supporter_restore_tapped') AS restore_tapped,
  COUNTIF(event_name = 'supporter_restore_completed') AS restore_completed,
  COUNTIF(event_name = 'supporter_restore_failed') AS restore_failed
FROM report_events
WHERE d >= DATE_SUB(end_date, INTERVAL 13 DAY)
  AND event_name IN (
    'supporter_subscribe_tapped', 'supporter_subscribe_succeeded',
    'supporter_subscribe_cancelled', 'supporter_subscribe_offer_changed',
    'supporter_subscribe_failed',
    'supporter_restore_tapped', 'supporter_restore_completed',
    'supporter_restore_failed'
  )
GROUP BY 2, 3
ORDER BY 2, 4 DESC;

-- 7. Social sign-in failures by boundary and app version (last 14 days).
SELECT
  '7_social_sign_in_failures_14d' AS section,
  platform,
  app_version,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'method') AS method,
  COALESCE(
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'failure_stage'),
    'unclassified'
  ) AS failure_stage,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'failure_reason') AS failure_reason,
  COUNT(*) AS failures
FROM report_events
WHERE d >= DATE_SUB(end_date, INTERVAL 13 DAY)
  AND event_name = 'auth_method_completed'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'flow') = 'social'
  AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'outcome') IN ('failure', 'verification_rejected')
GROUP BY 2, 3, 4, 5, 6
ORDER BY 2, 3, 4, 7 DESC, 5, 6;
