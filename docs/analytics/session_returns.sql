-- Store installation cohorts. See session_returns.md for definitions and caveats.
DECLARE cutoff DATE DEFAULT DATE_SUB(CURRENT_DATE('UTC'), INTERVAL 5 DAY);
DECLARE first_day DATE DEFAULT DATE_SUB(cutoff, INTERVAL 55 DAY);

-- BEGIN GA4 SOURCE
CREATE TEMP TABLE events AS
SELECT user_pseudo_id AS uid, platform, app_info.version AS version,
  PARSE_DATE('%Y%m%d', _TABLE_SUFFIX) AS day, event_name,
  TIMESTAMP_MICROS(event_timestamp) AS ts,
  (platform = 'IOS' AND app_info.install_source = 'iTunes') OR
  (platform = 'ANDROID' AND app_info.install_source = 'com.android.vending') AS store_install
FROM `openvine-co.analytics_505815521.events_*`
WHERE _TABLE_SUFFIX BETWEEN FORMAT_DATE('%Y%m%d', first_day) AND FORMAT_DATE('%Y%m%d', cutoff)
  AND REGEXP_CONTAINS(_TABLE_SUFFIX, r'^\d{8}$')
  AND app_info.id = 'co.openvine.app'
  AND platform IN ('IOS', 'ANDROID')
  AND NULLIF(user_pseudo_id, '') IS NOT NULL
  AND event_name IN ('first_open', 'session_start', 'publish_succeeded');
ASSERT (SELECT COUNT(DISTINCT day) FROM events) = DATE_DIFF(cutoff, first_day, DAY) + 1
  AS 'Missing daily export activity. Check source coverage before measuring returns.';
-- END GA4 SOURCE

-- Observe returns across upgrades. Keep the original version and platform.
CREATE TEMP TABLE report AS
WITH installs AS (
  SELECT uid, platform, version, day AS cohort_date, ts AS opened
  FROM events
  WHERE event_name = 'first_open' AND store_install
  QUALIFY ROW_NUMBER() OVER (PARTITION BY platform, uid ORDER BY ts, version) = 1
),
activity AS (
  SELECT i.uid, i.platform, i.version, i.cohort_date,
    DATE_DIFF(cutoff, i.cohort_date, DAY) AS age,
    IF(e.event_name = 'session_start', DATE_DIFF(e.day, i.cohort_date, DAY), NULL) AS session_day,
    e.event_name = 'publish_succeeded' AND e.ts < TIMESTAMP_ADD(i.opened, INTERVAL 24 HOUR) AS published
  FROM installs i
  LEFT JOIN events e ON i.platform = e.platform AND i.uid = e.uid
    AND e.ts >= i.opened AND e.event_name != 'first_open'
    AND e.day <= DATE_ADD(i.cohort_date, INTERVAL 30 DAY)
),
per_install AS (
  SELECT uid, platform, version, cohort_date, age,
    LOGICAL_OR(session_day = 1) AS d1,
    LOGICAL_OR(session_day = 7) AS d7,
    LOGICAL_OR(session_day = 30) AS d30,
    LOGICAL_OR(session_day BETWEEN 1 AND 7) AS first_week,
    LOGICAL_OR(published) AS publisher
  FROM activity
  GROUP BY uid, platform, version, cohort_date, age
),
counts AS (
  SELECT cohort_date, platform, version, COUNT(*) AS installs,
    COUNTIF(age >= 1) AS d1_eligible, COUNTIF(age >= 1 AND d1) AS d1_returns,
    COUNTIF(age >= 7) AS d7_eligible, COUNTIF(age >= 7 AND d7) AS d7_returns,
    COUNTIF(age >= 30) AS d30_eligible, COUNTIF(age >= 30 AND d30) AS d30_returns,
    COUNTIF(age >= 7 AND first_week) AS week_returns,
    COUNTIF(age >= 2) AS publish_eligible, COUNTIF(age >= 2 AND publisher) AS publishers_24h
  FROM per_install
  GROUP BY cohort_date, platform, version
)
SELECT *,
  ROUND(100 * SAFE_DIVIDE(d1_returns, d1_eligible), 2) AS d1_pct,
  ROUND(100 * SAFE_DIVIDE(d7_returns, d7_eligible), 2) AS d7_pct,
  ROUND(100 * SAFE_DIVIDE(d30_returns, d30_eligible), 2) AS d30_pct,
  ROUND(100 * SAFE_DIVIDE(week_returns, d7_eligible), 2) AS week_pct,
  ROUND(100 * SAFE_DIVIDE(publishers_24h, publish_eligible), 2) AS publish_pct
FROM counts;

SELECT * FROM report ORDER BY cohort_date, platform, version;
