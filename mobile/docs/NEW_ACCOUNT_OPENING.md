# New account Home experiment

People in Classics warmup normally start with the curated archive. Test whether
a mixed opening helps them find something worth coming back for. Only an
automatic Home start at index zero qualifies. Explicit choices, forced routes,
protected accounts and accounts awaiting clearance keep their usual experience.
A warmup record is evidence of enrollment on this device. It cannot establish
the exact registration time or that this is someone's first session.

The second byte of the account key assigns 12 of 256 buckets to mixed Home
at the default 5% setting. The first byte still determines the independent
Funnelcake experiment. Set MIXED_OPENING_PERCENT to zero at build time to
restore the normal default. This setting never overrides a saved source.

Mixed Home uses the existing For You request. It reorders up to 30 already
filtered items for the first ten positions, with opportunities at four and
nine for recent low-view uploads. At position nine prefer clips with at
least ten views and two live reactions for a second opportunity. Position
four prefers other fresh clips. Neither count proves independent support. Unfilled positions retain ordinary results.
A recent upload can qualify without a category. This is a proxy for early
exposure, including first posts, and cannot identify a creator's first upload.
Do not interpret the two positions as guaranteed impressions. If the server
returns no eligible uploads, the client cannot supply any. A skip or replay
can change later picks while the current and next clips stay in place.

## Collection and rollout

Before shipping collection, verify the dedicated production writer on every
replica and verify a consented test batch was actually stored. A disabled
endpoint acknowledges and discards events. Native Android and iOS builds with
DEFAULT_ENV set to PRODUCTION enable the pipeline unless PRODUCT_ANALYTICS_ENABLED
is explicitly false. The production queue requires a saved affirmative usage
analytics preference and current confirmation that the account is not a
protected minor. The opening can be served with the existing initialized
usage preference even when the device has no explicit choice on file. Only
the opted-in subset is measurable. Turning off product collection does not
disable the existing public view publisher or change its consent rule.

Leave CONSUMPTION_ANALYTICS_ENABLED off. The [consumption release gates](CONSUMPTION_ANALYTICS_ROLLOUT.md)
still apply to follow actions and deliberate feed depth. No swipe telemetry
or diagnostic canary data is needed.

## Readout

1. Deduplicate product events by event ID. For each nonempty signed analytics
   subject and identity key version, use its earliest new_account_opening
   experiment exposure. Compare mixed with classics by assigned subject.
   Count repeat exposures separately. Investigate crossed assignments,
   ingestion failures, consent coverage and release mix before interpreting lift.
2. Include subjects with no plays. For the assignment session, count distinct
   feed playback sessions after assignment, combining watch increments for the
   same playback session. Report the fraction reaching a completed clip and
   the fraction reaching ten distinct clips. These measure playback depth.
   They cannot establish a deliberate swipe or a follow.
3. For D1 and D7 count subjects with any subsequent playback on the respective
   UTC calendar day after assignment. Divide by subjects whose entire return
   day is observable, allowing for delayed delivery. Report sample sizes and
   uncertainty. This measures return to playback after enrollment in the test.
4. Compare first-frame latency, playback errors, quick exits, repeat rate and
   reports. Inspect server topic recovery and slot fills separately. Keep a
   control cohort and leave the broader server allocation unchanged until
   delivery and return rates support expanding it. Roll back each switch
   independently if its guardrails regress.
