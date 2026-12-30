# Feed-load performance traces

Status: Current
Validated against: `mobile/lib/services/video_event_service.dart`,
`mobile/lib/services/feed_load_trace.dart`, and
`mobile/lib/services/performance_monitoring_service.dart` on 2026-12-30.

The `feed_load_*` custom traces measure how long a newly created feed load
takes to reach its first terminal milestone. They cover the cache lookup and
the relay subscription as one operation. They do not measure only relay
latency, and they do not necessarily measure time until a video is visible.

For end-to-end cache, first-visible, and fresh-result phases, use
[FEED_INTERACTIVE_LATENCY.md](FEED_INTERACTIVE_LATENCY.md).

Use this reference when interpreting these traces in Firebase Performance.
The implementation lives in
[`VideoEventService`](../lib/services/video_event_service.dart), while
[`FeedLoadTrace`](../lib/services/feed_load_trace.dart) owns the first-wins
completion behavior.

Only **distributed release** builds report them. `PerformanceMonitoringService`
gates on `kReleaseMode` in Dart, debug/profile builds are additionally
deactivated natively, and since #7302 a release build must also carry the
Shorebird engine (`shorebird release`) or a Zapstore installer — so a local
run, `flutter run --release` included, produces no samples at all and that is
not a bug. Within those builds, nobody who has switched off **Share usage
data** sends any (#11398). Opting one run back in takes every half of the recipe in
[Network performance monitoring](NETWORK_PERFORMANCE_MONITORING.md#verifying-a-change) —
any one alone leaves collection off.

One sampling gap is worth knowing about, because it is silent.
`startOperationTrace` hands back a no-op handle until
`PerformanceMonitoringService.initialize()` completes, and a load that starts
before that reports nothing at all rather than reporting a failure. #7118
closed the common case by registering the service in the **critical** startup
phase, ahead of the loads that mount during later phases. It is registered
`optional: true` though, so an initialization that fails or runs slowly still
removes cold-start samples without leaving a trace of its own.

## Trace names

`VideoEventService` starts `feed_subscription_setup` for each subscription
attempt. Each new load that gets past setup starts another trace named
`feed_load_${subscriptionType.name}`, one for each `SubscriptionType` value:

- `feed_load_homeFeed`
- `feed_load_discovery`
- `feed_load_profile`
- `feed_load_hashtag`

`feed_load_homeFeed` has no samples today, and that is not a fault:
`VideosRepository` loads the home feed, and nothing opens it through this
service (#8688).

`feed_load_discovery` has almost none either. The Explore feed it measured is
gone (#8984), so only **Retry Connection** on the relay diagnostics screen
still opens that feed.

Video search does not go through this service either. `VideosRepository` owns
it, so there is no `feed_load_search` trace.

Each load owns its own trace handle, even when concurrent loads have the same
trace name. Reusing an identical subscription does not start another
`feed_load_*` trace; it records only a `duplicate` setup outcome. A refresh
does: it ends the open subscription and starts a new load.

### The `feed_load_*` glob is shared with Analytics

Firebase **Analytics** already emits three events matching the same glob, from
`mobile/packages/analytics`: `feed_load_complete` and `feed_load_more` from
`FeedPerformanceTracker`, and `feed_load_error` from `ErrorAnalyticsTracker`.
They are a separate dataset in a separate product area, keyed on `feed_type`
and carrying their own parameters — `total_load_time_ms`, `total_videos`,
`first_batch_count` — rather than `completion` and `event_count`.

Filtering Performance traces on `completion` excludes all three, which is what
you want. The trap is reading across the two datasets: `feed_load_complete`
reports `total_videos`, the count its caller passes as the videos displayed,
which is not the quantity [`event_count`](#what-event_count-counts) measures
below.

## Which loads produce a sample

### Subscription attempts before cache lookup

`feed_subscription_setup` measures each call to `subscribeToVideoFeed` through
the decision to start a load. Group by `feed_type` and `attempt` (explicit or
retry). An explicit call can come from a background refresh. Count attempts
separately from loads. A retry is another attempt.

| Setup outcome | Meaning |
| --- | --- |
| `not_ready` | The client was uninitialized at either readiness check. |
| `relay_unavailable` | No relay was reachable, including offline attempts. |
| `duplicate` | Existing or pending work could serve the request. |
| `setup_error` | Setup failed before a load started. |
| `disposed` | Service disposal interrupted setup. |
| `load_started` | Setup reached the existing cache lookup boundary. |

Only the last outcome normally produces a `feed_load_*` sample. During an
outage, compare the share of `relay_unavailable` attempts with load volume.
A drop in volume alone cannot distinguish an outage from fewer attempts.

### Not every sample is a load someone was waiting for

`subscribeToVideoFeed` is also the app's re-subscribe entry point, so several
callers with no user in front of them start traces under the same names:

- `resetAndResubscribeAll()` when the relay set changes, from the relay
  providers and the relay-settings cubit. For the profile feed that is one trace
  per open profile.
- `FeedRetryScheduler.retryAfterReconnect`, once relays reconnect.
- `FeedRetryScheduler`, which re-issues a failed subscribe up to
  `maxAttempts` (3) times at `retryDelay` (10 seconds) apart.
- `FeedRetryScheduler.retryAfterRefusal`, after every relay refused the feed
  (a `CLOSED` answer, recorded as `error`). It asks again after 2 seconds, then
  after pauses that double up to a minute, until the relays accept the feed or
  its page closes. Nothing closes the discovery feed, so its retries end only
  once the relays accept it. Once a retry has stayed open for a minute, the next
  refusal starts over at 2 seconds.

Each retry forces past duplicate-subscription detection and starts its own
trace. A timeout or a refusal asks again only for the hashtag or profile it
happened to; after a lost connection there is one trace per open hashtag or
profile that no relay has answered. So one user-visible failed load can leave
several samples behind. Treat a `feed_load_*` percentile as latency of *a
subscribe*, not as time a person spent waiting — the background traffic is in
there too, and it is the traffic most likely to be slow.

## Completion values

Each `feed_load_*` trace records `completion` and `event_count`. The
first completion call wins; all later completion calls are no-ops.

| `completion` | What the duration ends at | Winning `event_count` |
| --- | --- | ---: |
| `cache` | A nonempty cache result has been processed and listeners have been notified | Number of events returned by the cache query |
| `first_relay_event` | The first raw relay event other than a deletion reaches the stream listener | `1` |
| `eose_empty` | EOSE arrives before any relay event other than a deletion reaches the listener | `0` |
| `timeout` | The 30-second fuse fires with no EOSE and no event other than a deletion | `0` |
| `error` | The relay stream errors before another completion wins | `0` |
| `done` | The relay stream closes before another completion wins | `0` |
| `cancelled` | The load is unsubscribed or replaced before another completion wins | `0` |
| `disposed` | The service is torn down while the load is still pending | `0` |
| `setup_error` | Creating the relay subscription throws before another completion wins | `0` |
| `eose` | EOSE arrives after one or more relay events other than deletions | Not currently observable as the winning value |

The `eose` call site remains in the implementation, but the first relay event
other than a deletion completes the same trace as `first_relay_event`. By the
time EOSE can report a positive relay count, that earlier completion has already
won. An EOSE with no listener-delivered events other than deletions reports
`eose_empty` instead.

A profile load asks for the author's Kind 5 deletions before their videos,
because Divine's relay answers the filters of one request in order (#12309). A
deletion therefore completes no trace, adds nothing to `event_count` and does
not stop the 30-second fuse: it says nothing about whether the videos are
coming.

`timeout` counts a load that has no other result when its 30-second fuse fires,
also a hashtag's or a profile's while another one is open on top of it
(`HashtagService.subscribeToHashtagVideos` and
`VideoEventService.subscribeToUserVideos` pass `replace: false`, so several can
be live at once). A load that showed cached videos has already reported
`cache`, and one that was left or replaced reports `cancelled`, so `timeout` is
still a floor on 30-second stalls.

## Durations are not interchangeable

The trace starts immediately before the cache lookup. This has two important
consequences:

- `cache` measures the cache lookup plus synchronous cache processing through
  listener notification.
- Relay outcomes include the cache lookup and relay subscription setup before
  the named relay milestone.

Two optional metrics on `feed_subscription_setup` measure waits outside the
historical `feed_load_*` durations. `cancel_ms` measures teardown of the
subscription being replaced. `filter_ms` measures sorted filter construction,
including the relay capability probe. An absent metric means the step was
skipped. Disposal records elapsed time through teardown. Inspect these
distributions separately. Adding percentiles from different traces does
not give an end-to-end percentile.

A warm-cache load normally completes as `cache`; later relay milestones for
that load do not replace it. Samples such as `first_relay_event` and
`eose_empty` are therefore biased toward loads without a nonempty cache result.

Do not interpret a percentile across every `completion` value as one latency
measure. Filter to a single completion value first. In particular, `cache` and
`first_relay_event` describe different work and are not directly comparable.

Treat `cancelled` and `disposed` as abandonment outcomes. Treat `error`,
`done`, and `setup_error` as unsuccessful terminal outcomes. Count all five;
none of them belongs in successful-load latency percentiles.

Their *durations* split, though. `cancelled`, `error`, `done` and `setup_error`
are reported where the load ends, so the duration is the load's own and is
worth reading. `disposed` is reported by `dispose()` sweeping whatever is still
pending, and its provider is `keepAlive`, so that fires at container
teardown — the duration is "from this load's start until the app tore down",
bounded by session length rather than by anything about the load. Chart
`disposed` as a count, never as a latency.

## Separating cache work from relay waiting

The existing `feed_load_*` traces now carry consecutive phase metrics. Their
start, first-wins completion, and `event_count` semantics are unchanged.

| Metric | Work measured |
| --- | --- |
| `cache_read_ms` | Trace start through the cached-event read returning, including database availability, query, and row-to-event conversion |
| `cache_ingest_ms` | Processing returned events and notifying listeners, or advancing to relay setup when the cache is empty |
| `relay_wait_ms` | Relay subscription setup through the first terminal milestone, only when cache completion has not already won |

`terminal_phase` names the metric active when the load ended. Cancellation,
disposal, timeout, and errors record the unfinished phase's elapsed time too.
Missing metrics mean a phase was never reached, not zero duration. Work after
completion cannot add metrics to a stopped trace.

In Firebase Performance, select the build and a single `completion` first.
For a slow `cache` sample, compare `cache_read_ms` with `cache_ingest_ms`. For a
slow `first_relay_event` or `eose_empty` sample, also inspect `relay_wait_ms`.
Inspect abandonment counts separately; their partial phases are not successful
load latencies. Relay waiting includes client setup, transport, server work,
and delivery back to Dart; it is not a server query timer.

## Watch-history initialization and feed waits

For You and other repository paths that order videos by freshness wait for
`SeenVideosService` through `SeenVideoLookup`. Two additional Performance traces
separate initializing history from the wait experienced by a feed caller.

### `seen_videos_initialize`

One trace per actual initialization attempt. Concurrent callers share that
attempt, and already-initialized calls do not emit another initialization trace.

| Metric | Work measured |
| --- | --- |
| `preferences_ms` | Obtaining SharedPreferences |
| `preferences_decode_ms` | Reading and decoding saved metrics or legacy IDs and building their in-memory maps |
| `legacy_migration_ms` | Saving the legacy ID list as metrics and removing the old key, when needed |
| `database_read_ms` | Total time awaiting batches of stored seen rows, including database opening, queueing, query execution, and row materialization |
| `database_merge_ms` | Total time merging batches into the in-memory history and yielding between them |
| `database_migration_ms` | Copying preference metrics into the database and recording the migration marker, when needed |
| `migration_marker_ms` | Writing only the migration marker when database rows already exist |

`database_rows`, `seen_count`, `metrics_count`, and `preferences_json_chars`
provide size context without recording IDs or history contents. The last metric
counts string code units, not UTF-8 bytes. Background pruning is unawaited and
excluded from the phase breakdown.

Filter `storage` to `database` or `preferences`. `completion=success` means the
restore completed without a caught error; `partial` means the existing fallback
continued after a decode/read/migration failure; `error` means initialization
did not finish normally. `failed_phase` classifies caught failures without
including exception text. Partial restore still preserves the service's existing
ready/fallback behavior; this instrumentation does not change recovery policy.

### `feed_wait_seen_history`

One trace for each caller that reaches freshness ordering before history is
initialized. `wait_ms` measures that caller's wait, which may overlap the
initialization trace and other callers' waits. Do not add those durations.
When `page_rows` is present, it counts database matches for that page.
The caller waits for the page lookup and bounded preferences together. It can
finish while later batches of history are still loading. A failed page query
falls back to full initialization, as do callers without a database or page IDs.
Already-ready callers emit no wait trace, so these samples cannot establish the
percentage of all feed loads that waited. `initialization_state` is `not_started`
or `in_progress`; `completion` is `ready` or `not_ready` on return. A partial
restore can still be ready: consult the initialization trace for restore errors.

If wait times are high, compare initialization's database-read, decode, merge,
and migration metrics within the same build and device cohort. A large
`database_read_ms` identifies the database boundary, but cannot distinguish SQL
execution from opening or queueing without an on-device database profile.
A large decode/merge phase points toward processing local history. These traces
do not carry a per-feed correlation ID and do not time the recommendation HTTP
request; use the existing HTTP metrics and first-visible/fresh-result Analytics
events for those boundaries.

All phase durations use a monotonic stopwatch and include elapsed async waits;
they are neither CPU-time nor foreground-only measurements. The existing
distributed-release collection gate and Firebase sampling still apply. No
native reporting future is awaited by history initialization or feed completion.
No new account identifiers, video IDs, request URLs, or history contents are
included in these traces.

## What `event_count` counts

`event_count` is not the number of videos a person saw.

For `cache`, it is the number of events returned by the local cache query. The
events are then passed through normal ingestion, which can reject duplicates,
blocked content, hidden content, and other events that should not enter the
feed. The count can therefore be greater than the number added to the feed.

For relay processing, the counter increments as soon as each raw event other
than a deletion reaches the stream listener, before the remaining kind checks,
duplicate detection, block filtering, content filtering, or parsing. In current
first-wins behavior, the only successful relay value that retains a nonzero
count is `first_relay_event`, which reports `1`.

Do not use `event_count` as an impression, rendered-video, accepted-video, or
unique-video metric.

## Contract tests

The behavior is pinned in:

- [`feed_load_trace_test.dart`](../test/services/feed_load_trace_test.dart) for
  first-wins completion and metric assignment.
- [`video_event_service_startup_contract_test.dart`](../test/services/video_event_service_startup_contract_test.dart)
  for the completion paths and lifecycle cleanup.
