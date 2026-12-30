# Network performance monitoring

What the Firebase console's **Network Requests** tab covers, what it deliberately
does not, and how to keep it that way. Issue: #7122.

Feed-load timing that includes relay WebSocket milestones is reported
separately through custom traces. See
[Feed-load performance traces](FEED_LOAD_TRACES.md) before interpreting those
durations or their `event_count` metric.

## Why anything had to be built

Firebase Performance auto-instruments network traffic by swizzling the *native*
HTTP stacks. Requests the app issues from Dart never touch those, so they were
invisible: the export had **zero** `NETWORK_REQUEST` events on Android, and on
iOS 24,843 events of which essentially all were Apple and Google SDK telemetry
(`app-analytics-services.com`, `app-ads-services.com`,
`firebase-settings.crashlytics.com`, …). The only Divine host present was
`media.divine.video` with 414 events — native video-player traffic, not
anything Dart sent. Relay latency, feed query latency, CDN behaviour and upload
transport were all absent from a tab that looked like it covered them.

`HttpMetric` is the API that fixes this, and it has to be driven explicitly.

## How it works

One decorator at the client boundary, not per call site:

| Piece | File |
|---|---|
| `PerformanceHttpClient` — `http.BaseClient` that opens one metric per request | `lib/observability/network/performance_http_client.dart` |
| `HttpMetricRecorder` / `HttpMetricSpan` — backend-agnostic port | `lib/observability/network/http_metric_recorder.dart` |
| `FirebaseHttpMetricRecorder` — the Firebase implementation | `lib/observability/network/firebase_http_metric_recorder.dart` |
| `httpMetricUrlPattern` / `isInstrumentedHost` — reported-URL policy | `lib/observability/network/http_url_pattern.dart` |
| `ZoneBoundHttpClient` — connects and closes the wrapped client in one error zone | `lib/observability/network/zone_bound_http_client.dart` |
| `instrumentedHttpClientFactoryProvider` — the wiring entry point | `lib/providers/service_providers.dart` |

Each request reports method, URL pattern, response code, request and response
payload sizes, and response content type. The span covers the whole transfer:
it ends when the response body completes, fails, or its subscription is
cancelled — not at time-to-first-byte.

Nothing is recorded until `PerformanceMonitoringService.initialize()` has
succeeded, nor while the person has **Share usage data** switched off
(`isEnabled`, #11398). It is sampled per request rather than captured,
because clients are built with the provider graph before startup finishes and
the switch can change mid-session.

### Instrumenting a new client

Use the factory instead of `http.Client()`:

```dart
final httpClient = ref.watch(instrumentedHttpClientFactoryProvider)();
ref.onDispose(httpClient.close);
return SomeApiClient(baseUrl: ..., httpClient: httpClient);
```

It is a factory, not a shared client, so each call site keeps owning and
closing its own client — one consumer's `close()` cannot cancel another's
in-flight requests. The client connects and closes in the error zone it was
created in, so a request may start in one zone, such as a router redirect, and
the close may run in another. Injecting a client often flips the callee from
owner to borrower, so check whether its own `dispose()` still closes anything;
if not, close it from the provider as above.

## What is instrumented

Everything below routes through `instrumentedHttpClientFactoryProvider`.

| Traffic | Host | Wired in |
|---|---|---|
| Funnelcake REST API — feeds, search, profiles, notifications, video stats | `api.divine.video` | `curation_providers.dart` |
| Event publish (REST-first kind 34236) | relay HTTP origin | `video_providers.dart` |
| Product analytics ingest | `api.divine.video` | `social_providers.dart` |
| Username claim / release / check | `names.divine.video` | `repository_providers.dart` |
| Keycast OAuth (login/register/token/poll/reset) | `login.divine.video` | `auth_providers.dart` |
| Relay-manager (minor-account review) | `api-relay-*.divine.video` | `upload_media_providers.dart` |
| Apps-directory listing + audit | `apps.divine.video` | `nostr_apps_providers.dart` |
| NIP-39 identity verification | `verifier.divine.video` | `auth_providers.dart` |
| CAWG identity verification | `verifyer.divine.video` | `auth_providers.dart` |
| Crossposting (settings, manual crossposts) | `crossposter.divine.video` | `upload_media_providers.dart`, `crossposting_providers.dart` |
| Supporter worker | `supporters.divine.video` (compiled default, `--dart-define` override) | `supporter_providers.dart` |
| Subtitle / VTT fetch | `media.divine.video` | `subtitle_providers.dart` |
| Moderation check-result (playback UX) | `moderation-api.divine.video` | `video_moderation_status_service.dart` |
| NIP-11 relay capability probe | relay HTTP origin | `relay_providers.dart` |

## What is deliberately not instrumented

| Traffic | Why not |
|---|---|
| **Relay WebSockets** — every Nostr subscription and publish over `wss://` | Not HTTP requests; `HttpMetric` cannot express them, so where they are measured at all it is as custom traces rather than network requests. Feed subscribes are covered by the `feed_load_*` traces ([Feed-load performance traces](FEED_LOAD_TRACES.md)) and publishes by `video_publish`. Relay latency on its own — separated from the cache lookup and subscription setup those spans also cover — is still not measured. |
| **Blossom uploads** (`media.divine.video`) | Goes through Dio in chunks, or for small videos and servers without resumable sessions through the OS background transport (URLSession / Android foreground service), which Firebase *does* auto-instrument natively. Upload timing is already reported as custom traces via `BlossomPerformanceMonitor`, which measures the whole chunked/resumable operation rather than fragmenting it into per-chunk events. |
| **Video and image byte traffic** — `media_cache`, `divine_video_player`, `cached_network_image` | High volume (one or more events per feed item) for little diagnostic value beyond the native `media.divine.video` events already reported. Download throughput is what matters here and `BandwidthTrackerService` already tracks it. |
| **Third-party hosts** — GitHub releases, Zendesk, the geo-blocker worker on `workers.dev`, NIP-05 resolution, remote avatar SVGs, user-configured relays and Blossom servers | Not ours to measure, and Firebase drops URL patterns past a per-app cap — spending it on hosts we cannot act on is a straight loss. Enforced at runtime by `isInstrumentedHost`, so wrapping a client that *may* be pointed at a third-party host stays safe. |
| **`nostr_sdk` Dio uploaders** (nostr.build, void.cat, …) | Third-party media hosts on a legacy path the app does not use. |

If any of these becomes worth measuring, the decision to add it belongs in this
file next to the reason it was left out.

## Google SDK traffic in the export

On iOS, Firebase Performance also instruments `NSURLSession` in-process, so
the export carries every request the Google SDKs make for themselves. Android
shows none of it — the Android SDK instruments OkHttp and `HttpURLConnection`,
which neither the Dart stack nor the Firebase SDKs use — so a host-by-host
comparison across platforms is not a finding. Read these rows as the cost of
the SDKs, sized here so nobody re-derives it (#7303). Baseline: 1.0.20 store
build, 2026-09-01 → 2026-09-07, 17,367 `_app_start` events.

| Host | Owner | Per app start | Bytes / week | What it is |
|---|---|---|---|---|
| `app-analytics-services.com/a`, `region1.app-analytics-services.com/a` | `GoogleAppMeasurement` | 3.5 | ~74 MB **up** | Analytics event upload — the data `screen_view`, `surface_load` and the creator funnel arrive through. |
| `app-analytics-services.com/config/app/*`, `/sdk-exp` | `GoogleAppMeasurement` | 1.4 | ~7 MB down | Analytics remote config and SDK experiments. |
| `firebase-settings.crashlytics.com`, `crashlyticsreports-pa.googleapis.com` | Crashlytics | 0.9 | ~11 MB down, ~55 MB up | Settings fetch per launch; reports (~66 KB each) only when there is something to send. |
| `firebaseinstallations.googleapis.com`, `device-provisioning.googleapis.com`, `fcmtoken.googleapis.com`, `firebaseremoteconfig.googleapis.com` | Installations / FCM / Remote Config | 1.4 | ~15 MB down | Installation identity, push token registration, remote config. |
| `muf.`, `odf.`, `odm.app-ads-services.com` | `GoogleAdsOnDeviceConversion` | 4.0 | **~223 MB down** | Google Ads on-device conversion measurement. Absent from builds after #7303 — see below. |

Attribution is by URL-format strings in the framework binaries, not by
inference: every `*.app-ads-services.com` template lives in
`GoogleAdsOnDeviceConversion.framework`, every `app-analytics-services.com`
template in `GoogleAppMeasurement.framework`.

Two shapes in the ads-measurement rows look like defects and are not:

- **`odf.app-ads-services.com/odf/config` answers `403` for ~16% of requests.**
  The rate is ~100% for devices in the EEA and the UK and ~0% elsewhere; the
  body is 20 bytes and the SDK does not retry into it (1.9 requests per app
  start there against 1.2 elsewhere). That is Google's regional gate on the
  feature, applied server-side after the device has already asked.
- **`muf/psm/groupids` and `odm/psm` download 8–18 KB per request.** Those are
  the private-set-membership tables the conversion match runs against on the
  device. They are the bulk of the 223 MB.

### Why the ads-measurement rows disappear after #7303

FlutterFire's default iOS product, `FirebaseAnalytics`, links
`GoogleAppMeasurementIdentitySupport` (IDFA) and `GoogleAdsOnDeviceConversion`
alongside the analytics SDK. Divine has no Google Ads account linked to its
analytics property, personalized advertising off and no ATT prompt
([iOS privacy manifests](IOS_PRIVACY_MANIFESTS.md), decision D1), and the
Android manifest already strips `AD_ID` and the AdServices permissions — so on
iOS the conversion SDK was measuring for nobody at ~4 requests and ~13 KB per
app start. The iOS build now links `FirebaseAnalyticsCore` instead, which
carries neither library. Three things hold that in place:

1. `firebase_analytics`'s `Package.swift` picks `FirebaseAnalyticsCore` when
   `FIREBASE_ANALYTICS_WITHOUT_ADID` is present in the environment while Xcode
   evaluates it. Presence is what counts, not the value. Every iOS workflow in
   `codemagic.yaml` sets it; a local store-candidate build needs it too:

   ```bash
   FIREBASE_ANALYTICS_WITHOUT_ADID=true flutter build ios --release
   ```

   Xcode caches the evaluated manifest in `build/ios/SourcePackages`, so
   flipping the variable on a machine that has already resolved packages
   needs `flutter clean` first — clearing the workspace's
   `xcshareddata/swiftpm` directory alone leaves the old product selection
   in place. Codemagic starts from an empty `build/` and wipes DerivedData
   and the workspace state before every build.
2. `scripts/check_ios_analytics_product.sh --app <Runner.app>` reads the
   built product and fails when any binary in it references
   `app-ads-services.com`, or when none references
   `app-analytics-services.com`. It runs after the Shorebird release archive
   and after the simulator build, because nothing else notices a resolution
   that silently fell back to the full product: the build is green either way
   and the difference only shows up in this export weeks later.
3. The switch is a native change. It ships with a store release, never as a
   Shorebird patch — Shorebird refuses the native diff, which is the right
   answer.

`Package.resolved` still pins `google-ads-on-device-conversion-ios-sdk`: SPM
resolves the `GoogleAppMeasurement` package's dependencies whichever product
is selected. Whether the library is *linked* is what the check above answers.
The macOS target keeps the full product — the plugin's macOS manifest has no
switch — and the conversion SDK is iOS-only, so nothing changes there.

**Verification on the next store release**: `app-ads-services.com` must not
appear in `NETWORK_REQUEST` for that build's `app_build_version`, while
`app-analytics-services.com/a` keeps its ~3.5 requests per app start.

```sql
SELECT REGEXP_EXTRACT(event_name, r'^(?:https?://)?([^/]+)') AS host, COUNT(*) AS n
FROM `openvine-co.firebase_performance.co_openvine_app_IOS`
WHERE event_type = 'NETWORK_REQUEST'
  AND app_display_version = '<release>' AND app_build_version = '<store build>'
  AND (event_name LIKE '%app-ads-services.com%' OR event_name LIKE '%app-analytics-services.com%')
GROUP BY 1 ORDER BY 2 DESC
```

## URL patterns

Firebase aggregates by URL and drops high-cardinality patterns, so an
identifier in a path would give one pattern per request and blow the cap.
`httpMetricUrlPattern` reports the route instead:

```
https://api.divine.video/api/users/<64-hex pubkey>/videos?limit=20
  -> https://api.divine.video/api/users/:id/videos
https://media.divine.video/<sha256>.mp4
  -> https://media.divine.video/:id.mp4
https://names.divine.video/api/username/by-pubkey/npub1…
  -> https://names.divine.video/api/username/by-pubkey/:npub
```

Collapsed automatically: long hex ids (pubkeys, event ids, sha256 hashes),
NIP-19 bech32 entities (reported as `:npub`, `:nevent`, … so the type stays
readable), UUIDs, all-digit segments, and opaque base64url-ish tokens. Query
strings, fragments and userinfo are dropped entirely.

**Placeholders are `:name`, not `{name}`.** Both SDKs parse the reported URL
before they will record it, and braces are excluded characters in RFC
2396/3986. Android's `FirebasePerfNetworkValidator` calls
`java.net.URI.create` on it and drops the metric at dispatch when that throws
("URL cannot be parsed"); iOS 16's `NSURL(string:)` returns nil and the plugin
fails the call with `invalid-url`. A braced pattern therefore reports nothing,
with no error surfaced to the app. A colon is a legal `pchar`. The character
set is pinned by `http_url_pattern_test.dart`.

Identifiers are replaced **whole**, never shortened. A truncated Nostr id is
still a Nostr id, and emitting one is banned repo-wide (AGENTS.md, "Nostr And
Async Rules") — aggregating by route pattern is the sanctioned answer.

**Free-text path segments need an explicit entry.** No generic rule can tell
`/api/username/check/alice` from a route word, so routes that interpolate a
username, slug or search term into the *path* are listed in
`_freeTextRoutePatterns` in `http_url_pattern.dart`. Add an entry when you add
such an endpoint. Query parameters need nothing.

## Verifying a change

Firebase surfaces network data in the console within ~12 hours, so the loop is
slow; check the cheap things first.

1. Unit level: `flutter test test/observability/network`.
2. Local stack: loopback hosts are instrumented on purpose, so a LOCAL run
   against `local_stack/` exercises the same path end to end. Nothing reaches
   the console from it by default, though — developer builds are deactivated
   natively and gated in Dart (#7123), so this step only proves the client
   builds a metric, not that Firebase accepted it. To take it all the way,
   opt that one run back in: undo the native deactivation for your platform
   (`android/app/src/debug/AndroidManifest.xml`, or
   `FIREBASE_PERFORMANCE_COLLECTION_DEACTIVATED=NO` in `ios/Flutter/Debug.xcconfig`)
   **and** flip `PerformanceMonitoringService.collectionEnabled` to `true`
   **and** `PerformanceMonitoringService.distributedBuildsOnly` to `false` —
   any one alone leaves collection off. The device's **Share usage data**
   switch (Privacy settings) must also be on; an unset preference counts as
   on (#11398). A `flutter run --release` needs only
   the last flip: release mode passes the first two gates, and the third is
   what keeps a local release build out (#7302) — the Shorebird engine that
   only `shorebird release` links, or a Zapstore installer, is what marks a
   build as distributed. Revert every flip before committing; a run that
   reports lands `http://localhost:<port>/…` patterns in the production
   project under a build number no store build uses — exactly the
   contamination that skewed #7123.
3. Console: **Performance → Network Requests**, filtered to `divine.video` /
   `dvines.org`. Confirm requests appear from **both** platforms and that each
   endpoint shows as one aggregated pattern with placeholders — a list of
   near-identical URLs differing by one segment means a missing rule.

## Feed time to first frame

Feed time to first frame (TTFF) is measured separately from Firebase network
requests. `InfiniteVideoFeed` starts a monotonic timer when a video becomes the
active page and stops it when `DivineVideoPlayerController.firstFrameRendered`
reports that the native player painted a frame. The resulting
`FeedFirstFrameMetric` carries the full Nostr event id, feed index, elapsed
time, and whether playback opened from the local media cache. It is published
through `FeedFirstFrameMetrics.events` and logged under the stable
`FeedFirstFrame` logger name.

The enforced performance protocol is:

- Android emulator running the production native player widget.
- Repository-owned MP4 fixtures served over HTTP at 625,000 bytes per second
  (5 Mbps), with byte-range support and caching disabled.
- Ten distinct feed activations cycling through the immutable fixtures.
- One sample per distinct active video, including the initially visible item.
- Nearest-rank p90 of the ten activation-to-first-frame durations.
- A 5,000 ms p90 ceiling.

This is a native decode measurement and therefore does not run in the Linux
service-test lane. The dedicated `perf-feed-ttff` Codemagic workflow uses the
fixed `linux_x2` Android runner for pull requests that touch feed playback,
player, cache, performance-test, or Codemagic configuration. Documentation-only
and unrelated application changes do not start it. The lane stays non-blocking
while #7504 tracks reconnecting the Codemagic GitHub webhook, and is owned by
the mobile playback team. Every run retains the JSONL timeline and fixture
server log plus emulator CPU, rendering, and codec diagnostics. Each sample
reports the controller-initialized, source-ready, playback-requested, and
first-frame boundaries; each HTTP request reports bytes, elapsed time, range,
and whether the player cancelled it. Assertion failures also print the
per-video table and p90. The harness has no account, backend, Docker, or secret
dependency.

Run the same protocol locally from `mobile/`:

```bash
python3 scripts/ci/serve_ttff_fixtures.py \
  --directory assets/seed_media/videos --rate 625000
adb reverse tcp:8765 tcp:8765
flutter test integration_test/perf/feed_ttff_test.dart -d "$(adb get-serialno)" \
  --dart-define=FEED_TTFF_BASE_URL=http://127.0.0.1:8765
```

Do not adjust the ceiling from a single run. Re-baseline only after at least 30
successful runs on the fixed runner, and document the old and new p50/p90 plus
the reason for the change in the pull request.

## User experience traces and reports

[UX performance monitoring](UX_PERFORMANCE_MONITORING.md) adds fixed operation
categories alongside these network metrics, deletion signing/polling outcomes,
and measured startup and playback custom metrics. It includes partition-bounded
BigQuery reports and explains which dashboard metrics represent real elapsed
time, export freshness, and rollout/alert configuration.
