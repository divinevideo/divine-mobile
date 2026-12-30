#!/usr/bin/env python3
"""Run the session returns SQL against synthetic events, with no production scan."""
from pathlib import Path
import subprocess

report = Path(__file__).resolve().parents[2] / "docs/analytics/session_returns.sql"
sql = report.read_text()
before, source = sql.split("-- BEGIN GA4 SOURCE")
_, after = source.split("-- END GA4 SOURCE")
before = before.replace("DATE_SUB(CURRENT_DATE('UTC'), INTERVAL 5 DAY)", "DATE '2026-12-01'")
# Same instance text on two platforms, duplicate first_open, store upgrade,
# a separate reinstall, non-store traffic, a first-day session that is not a
# return, and exact eligibility boundaries.
fixture = """
CREATE TEMP TABLE events AS
SELECT uid, platform, version, day, event_name,
  TIMESTAMP_ADD(TIMESTAMP(day), INTERVAL second_of_day SECOND) AS ts,
  store_install
FROM UNNEST([
  STRUCT('a' AS uid,'IOS' AS platform,'v1' AS version, DATE '2026-11-01' AS day,
    'first_open' AS event_name, 3600 AS second_of_day, TRUE AS store_install),
  ('a','IOS','v2','2026-11-02','first_open',0,TRUE),
  ('a','IOS','v2','2026-11-02','publish_succeeded',3599,TRUE),
  ('a','IOS','v2','2026-11-02','session_start',3600,TRUE),
  ('a','IOS','v2','2026-11-02','session_start',3700,TRUE),
  ('a','IOS','v2','2026-11-08','session_start',0,FALSE),
  ('a','IOS','v2','2026-12-01','session_start',0,TRUE),
  ('a','ANDROID','v1','2026-11-01','first_open',0,TRUE),
  ('a','ANDROID','v1','2026-11-01','session_start',0,TRUE),
  ('a','ANDROID','v1','2026-11-02','publish_succeeded',0,TRUE),
  ('b','IOS','v1','2026-11-01','first_open',0,TRUE),
  ('b','IOS','v1','2026-11-02','notification_receive',0,TRUE),
  ('b','IOS','v1','2026-11-04','session_start',0,TRUE),
  ('c','IOS','v1','2026-11-25','first_open',0,TRUE),
  ('d','IOS','v1','2026-12-01','first_open',0,TRUE),
  ('e','IOS','v1','2026-11-01','first_open',0,FALSE)
]);
"""
checks = """
ASSERT (SELECT SUM(installs) FROM report) = 5 AS 'deduplication and store filter';
ASSERT (SELECT COUNT(*) FROM report WHERE version = 'v2') = 0 AS 'upgrade';
ASSERT (SELECT installs=2 AND d1_returns=1 AND d7_returns=1 AND d30_returns=1
  AND week_returns=2 AND publishers_24h=1 AND d7_pct=50
  FROM report WHERE platform='IOS' AND cohort_date='2026-11-01')
  AS 'count each installation once, ignore background activity';
ASSERT (SELECT d1_returns=0 AND publishers_24h=0 AND week_returns=0
  FROM report WHERE platform='ANDROID') AS 'platform boundary and exclusive hour 24';
ASSERT (SELECT d1_eligible=1 AND d7_eligible=0 AND d7_pct IS NULL
  AND week_pct IS NULL AND d30_eligible=0
  FROM report WHERE cohort_date='2026-11-25') AS 'only six days old';
ASSERT (SELECT d1_eligible=0 AND d1_pct IS NULL AND publish_eligible=0
  AND publish_pct IS NULL FROM report WHERE cohort_date='2026-12-01')
  AS 'incomplete first day';
"""
subprocess.run(
    ["bq", "query", "--project_id=openvine-co", "--use_legacy_sql=false",
     "--maximum_bytes_billed=0", "--format=none"],
    input=before + fixture + after + checks, text=True, check=True,
)
print("PASS: session return fixtures")
