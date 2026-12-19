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
bq query --project_id=openvine-co --use_legacy_sql=false --max_rows=10000 < docs/analytics/experience_review_impact.sql
```

## What each section measures

1. **`1_version_adoption_14d`**: New installs and active users over the last 14
   days by `platform` and `app_info.version`. Check this first — changes merged
   to `main` cannot move aggregate metrics until public store builds replace the
   incumbent version.
2. **`2_weekly_retention`**: Weekly install cohorts (`D1`, `D3`, `D7`, `D14`)
   and Day-0 authenticated share (`user_id` populated, which includes anonymous
   accounts), censoring cohorts that
   are not yet old enough to reach each return day.
3. **`3_onboarding_by_version`**: Shows the share of installs that reached each Day-0 milestone (opening the welcome, create-account or verify-email screen, a recorded feed route screen, visible feed content, or publishing) and D1/D7 retention by install version. Each milestone has the full install cohort as its denominator. The report includes versions with at least 20 installs in the 28-day window.
4. **`4_auth_methods_14d`**: Starts and reported outcomes by auth method and flow. Email registration and social sign-in can report a verification pause and a later session result within the same attempt.
5. **`5_feed_latency_10d`**: Daily `feed_load_complete` p50/p95 (`total_load_time_ms`) by platform, app version, feed, and load reason (`appStart`, `sourceSwitch`, `refresh` or `pagination`), so a version that pages more does not look faster or slower. Home and Explore feed labels stay separate, including `classic` and `classics`, and `forYou` and `for_you`. Each row needs at least 50 loads.
6. **`6_supporter_funnel_14d`**: `supporter_subscribe_tapped` vs `succeeded`,
   `cancelled`, `offer_changed`, and `failed`, plus restore taps, completions and failures, by
   platform and app version.

7. **`7_social_sign_in_failures_14d`**: Counts failure events by platform,
   app version, provider, stage and reason. Older clients appear as
   `unclassified`. A rejected mailbox code appears here even if the person
   enters the right code later. It does not add a failure to the auth funnel.

## Reading it carefully

The report uses complete daily export tables and ends five UTC dates before today. GA4 can still add late events to a day's table for three days after that day ends, and the property's calendar runs behind UTC. Day 0 and return days follow the calendar dates of the GA4 export.

- **Wait for store rollout + cohort maturity**: Compare versions once the new
  store release accounts for >50% of new installs and has at least 7 full days
  for D7 retention.
- **Traffic spikes confound retention**: Campaign or press spikes often lower
  D1/D7 percentages temporarily even when the app did not regress; check daily
  install counts alongside retention.
- **Scope limits**: This report reads the existing GA4/Firebase BigQuery export
  only. First-party product consumption/engagement events remain under their
  existing release gates in `divine-context/analytics/human-decisions.yaml`.
