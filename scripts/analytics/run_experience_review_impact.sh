#!/usr/bin/env bash
# Runs the Experience Review BigQuery impact report against the GA4 export.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
SQL_FILE="${REPO_ROOT}/docs/analytics/experience_review_impact.sql"
PROJECT_ID="${BQ_PROJECT_ID:-openvine-co}"

if ! command -v bq >/dev/null 2>&1; then
  echo "error: bq CLI not found on PATH" >&2
  exit 1
fi

# Each script result has a separate bq row limit. Include the version-level
# latency breakdown, which can exceed the default of 100 rows.
bq query --project_id="${PROJECT_ID}" --use_legacy_sql=false --max_rows=10000 \
  --format=pretty < "${SQL_FILE}"
