# Investigating idle memory and native playback

The RSS sampler requests a versioned, process-wide Apple snapshot from
`divine_video_player`. It samples every 60 seconds in the foreground, at
foreground startup, on entry to or return from the background, and after OS
memory-pressure notifications. Transient inactive transitions do not trigger a
sample.

Only iOS and macOS answer the request. Android has no `getDiagnostics` handler,
so `mem_native`, `mem_footprint_mb` and `mem_footprint_sampled_peak_mb`
report `unavailable` and the after-dispose detector stays idle. On Android,
`mem_rss_mb` and `mem_peak_mb` are the gauges to read.

## Measurements

- `mem_footprint_mb`: current `TASK_VM_INFO.phys_footprint`. Compare this with
  Activity Monitor's physical footprint, not with Dart heap usage.
- `mem_footprint_sampled_peak_mb`: maximum **sampled** footprint since this
  observer started. It can miss between-sample spikes; it is not an OS peak.
- Existing `mem_rss_mb` and `mem_peak_mb`: resident memory and OS RSS high-water
  mark. Footprint includes compressed memory that RSS does not.
- `mem_native`: JSON containing status, platform (`ios`, `ios_on_mac`, `macos`),
  native app state, registered players, weakly tracked live instances, owned
  AVQueuePlayers, playing players, attached textures, pending clip loads,
  disposed instances still owning players, and cumulative texture frames.
  Counts cover all engines, not just the Dart isolate. They measure ownership,
  not every retained AVFoundation allocation. Platform-view frames are excluded.
  While the viewer swipes, the feed can keep one emptied player for the next
  video. It counts as a registered, live instance with its own AVQueuePlayer,
  and is released when the feed is hidden or closed, so it is not a leak.
  `mem_native` also carries `graphicsFootprintBytes` and `mediaFootprintBytes`,
  the parts of the footprint the OS charges to GPU and media memory, and
  `memoryLimitRemainingBytes`, how much the process may still allocate before
  the OS kills it. Each is `-1` when the OS does not say, and missing from
  binaries that predate it.
- `mem_lifecycle`: Flutter state, foreground gate, time in that state, observer
  age, trigger, memory-pressure count, and frame delta/sample interval when
  comparable. Observer age is not OS process uptime and resets when the root
  app is recreated. Native `inactive` is not synonymous with hidden.

`Memory native:` local logs pair these with Dart RSS, controller, image-cache,
and ingestion gauges. The old `vc_native` key is the **Dart-side** controller
count. Compare it with independent native counts, but do not assume equality
across multiple engines. Lifecycle breadcrumbs are immediate. The sampler
discards readings that straddle a lifecycle transition. A subsequent foreground
tick or memory-pressure notification provides a fresh reading. Frame deltas
indicate work between observations, which can span changes in visibility.

## Crashlytics behavior and limits

Four new fixed keys limit consumption of the reporter's key budget. Aggregate scalars
are allow-listed; account IDs, media URLs, labels, raw exceptions, and exported
logs never enter these fields. Failed/unsupported/timed-out readings overwrite
current gauges with `unavailable` and retain the historical sampled peak.
Unchanged values skip the Crashlytics write after the backend accepts them.
Changes to lifecycle age or sample interval alone appear in local logs, so a
report can carry the earlier snapshot's ages. Waiting times out after two
seconds, but no more native reads start
until the original request settles. There are no new periodic timers or sample
queues.

`PlaybackResourceInvariantException`, reason
`native_player_resources_after_dispose`, is recorded at most once per observer
lifetime, after at least two observations spanning 30 seconds show disposed
instances owning AVQueuePlayers with no pending clip loads. A healthy,
unavailable, or loading sample resets the grace period. Keys are written before
the non-fatal. Its stack identifies the detector, not the allocation site.

High memory alone is not reported as a leak. Crashlytics is not a continuous
memory dashboard: keys/breadcrumbs attach to reports, and OS memory kills may
not produce one. Use local logs and Instruments too. Existing crash-reporting
collection policy is unchanged.

Renders are the exception: `InterruptedRenderMonitor` keeps a marker on disk
while a render runs and, on iOS and macOS, samples the same native footprint,
its graphics and media parts, and the remaining memory limit every 250 ms. A
render the process did not live to finish is reported on the next launch as an
`InterruptedRenderException`, with the footprint trend where one was sampled, so
a memory kill during an export does leave a report.

Such a report also says what the render was for (`purpose`), how many seconds of
each clip it read (`segmentSeconds`, at most ten entries), and how long the
longest clip on the timeline of the draft saved or loaded last was after
trimming (`longest` in `lastDraft`, without the clips laid over the timeline).
The length matters because the timeline thumbnails of a long clip are decoded
beside the render.

In `segmentSeconds`, `all` means that the clip has no end of its own: the render
read it to the end of its file, unless the whole render was cut
(`trimmed=true`). `none` means that the render was built from layers;
`compositionClips` then counts the clips.

## Reproduce and diagnose

1. Use a native build containing this change. A Dart-only patch cannot add Apple
   gauges to an older binary; it reports `unavailable`. Reproduce on the same
   runtime: iOS-on-Mac and native macOS are not interchangeable.
2. Record app/build/OS versions. After a fresh launch, browse a fixed number of
   videos, then leave the window visible but unfocused, hide it, and minimize
   it as separate cases. Note transition times and wait several sampling
   intervals while it is visible. Use Instruments to observe CPU and memory
   while it is hidden.
3. Export logs and compare footprint, RSS, native counts, pending loads, OS and
   Flutter state, foreground gate, and frame deltas. A plateau differs from
   growth after repeated identical browse/hide cycles.
4. If footprint grows while Dart/image gauges stay flat, use Instruments
   Allocations and VM Tracker to distinguish heap growth from IOSurface/decoder
   buffers. Compare memory graphs before/after the same action. For a disposal
   invariant, inspect clip-load completion versus native disposal.
5. Validate a behavioral fix with the same sequence and regression tests. One
   footprint measurement or CPU sample cannot establish the memory's owner.

## Verification

From `mobile/`, run the memory telemetry/pressure and app lifecycle tests.
From `mobile/packages/divine_video_player`, run `flutter test --coverage`.
From the repository root on macOS, with `FLUTTER_ROOT` set and
`flutter precache --ios --macos` complete:

```sh
bash mobile/packages/divine_video_player/darwin/test_diagnostics.sh
```

The package's Apple CI job executes weak-lifetime/ownership/footprint tests and
typechecks the complete plugin for macOS and the iOS simulator. Instruments
captures on the affected runtime remain necessary to attribute memory growth.

References: [Apple memory analysis](https://developer.apple.com/documentation/xcode/analyzing-the-memory-usage-of-your-metal-app)
and [Crashlytics reporting limits](https://firebase.google.com/docs/crashlytics/flutter/customize-crash-reports).
