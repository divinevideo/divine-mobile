# Session returns by install version

Run this read-only BigQuery report from the repository root with an authorized account.

```sh
bq query --project_id=openvine-co --use_legacy_sql=false --max_rows=10000 < docs/analytics/session_returns.sql
python3 scripts/analytics/check_session_returns.py
```

The second command replaces the export with synthetic events and runs the same
aggregation and assertions. The first command reads 56 daily export dates ending
five UTC dates ago to allow late arrivals. Check daily table coverage before
interpreting results. The report stops if any day has no qualifying events.

Each row covers one export date, platform and version at first open. Include
only production App Store and Google Play first opens, counting the earliest
one per platform and app instance in the window. Reinstalls with a new instance
count separately. An instance is not an account. The report makes no identity
joins across installations, accounts or platforms. Background notifications
alone cannot qualify as a return. A session after an upgrade still counts
against the original install version. This differs from the any-event metric in
[Experience Review Impact](experience_review_impact.md).

- D1, D7 and D30 require a session start on that exact export calendar date
  after first open. Week returns require at least one such session on days 1–7.
  Both week and D7 rates use the D7 denominator.
- A publisher recorded a successful publish in the first 24 elapsed hours,
  including the first instant and excluding hour 24. Leave two subsequent
  export dates for this measure to cover daylight-saving changes.
- Zero eligible installs produce a null rate. Pool counts across rows by
  dividing total returns by total eligible installs, never averaging rates.
  Keep low-volume cells internal and report only sufficiently large groups.

## Experiment interpretation

This baseline cannot identify a feature effect. For an approved experiment,
predefine eligibility, outcome and observation dates. Compare by original,
stable randomized assignment within platform, including people who skipped the
prompt or never tapped a notification. Confirm equal observation windows,
measurement permission and missing-data coverage in each arm. Report absolute
differences and uncertainty. If such assignment and measurement are unavailable,
use this only to describe cohorts. No new analytics collection is required.
