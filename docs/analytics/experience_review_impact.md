# Experience Review Impact Report

Read-only BigQuery report measuring whether onboarding, feed-responsiveness,
and supporter checkout changes move user-facing metrics once mobile releases
reach public App Store and Google Play users.

## Run the report

```sh
bash scripts/analytics/run_experience_review_impact.sh
```

Or run the SQL script directly:

```sh
bq query --project_id=openvine-co --use_legacy_sql=false < docs/analytics/experience_review_impact.sql
```

## What each section measures

1. **`1_version_adoption_14d`**: New installs and active users over the last 14
   days by `platform` and `app_info.version`. Check this first — changes merged
   to `main` cannot move aggregate metrics until public store builds replace the
   incumbent version.
2. **`2_weekly_retention`**: Weekly install cohorts (`D1`, `D3`, `D7`, `D14`)
   and Day-0 authenticated share (`user_id` populated), censoring cohorts that
   are not yet old enough to reach each return day.
3. **`3_onboarding_by_version`**: Compares `welcome -> create_account ->
   verify_email -> any_feed_screen -> feed_first_content_visible ->
   published_d0` plus `D1`/`D7` retention by `install_version` (only versions
   with >= 20 installs in the 28-day window).
4. **`4_auth_methods_14d`**: Conversion by auth method (`google`, `apple`,
   `email`, `anonymous`, `nostr_amber`, `nostr_nip07`, `nostr_bunker`,
   `nostr_key`) using `auth_method_started` and `auth_method_completed`.
5. **`5_feed_latency_10d`**: Daily `feed_load_complete` p50/p95 (`total_load_time_ms`)
   across `classic`, `forYou`, `following`, `new_vines`, `popular`, `latest`,
   and `profile` to separate backend latency shifts from client changes.
6. **`6_supporter_funnel_14d`**: `supporter_subscribe_tapped` vs `succeeded`,
   `cancelled`, and `failed` by platform and app version.

## Reading it carefully

- **Wait for store rollout + cohort maturity**: Compare versions once the new
  store release accounts for >50% of new installs and has at least 7 full days
  for D7 retention.
- **Traffic spikes confound retention**: Campaign or press spikes often lower
  D1/D7 percentages temporarily even when the app did not regress; check daily
  install counts alongside retention.
- **Scope limits**: This report reads the existing GA4/Firebase BigQuery export
  only. First-party product consumption/engagement events remain under their
  existing release gates in `divine-context/analytics/human-decisions.yaml`.
