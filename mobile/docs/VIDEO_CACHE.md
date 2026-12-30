# Video caches

Status: Current
Validated against: `mobile/lib/services/openvine_media_cache.dart`,
`mobile/packages/media_cache/lib/src/media_cache_manager.dart`,
`mobile/packages/infinite_video_feed/lib/src/widgets/infinite_video_feed.dart`,
`mobile/packages/infinite_video_feed/lib/src/services/disk_prefetcher.dart`,
`mobile/packages/infinite_video_feed/lib/src/models/feed_first_frame_metric.dart`,
`mobile/packages/divine_video_player/android/src/main/kotlin/com/divinevideo/divine_video_player/VideoCache.kt`,
`mobile/packages/divine_video_player/darwin/divine_video_player/Sources/divine_video_player/CachingAssetLoader.swift`,
`mobile/packages/divine_video_player/darwin/divine_video_player/Sources/divine_video_player/DivineVideoPlayerInstance.swift`,
`mobile/lib/widgets/video_feed_item/feed_videos.dart`,
`mobile/lib/extensions/video_event_extensions.dart`,
`mobile/lib/services/bandwidth_tracker_service.dart`,
`mobile/lib/services/storage_management_service.dart`,
`mobile/lib/services/watermark_download_service.dart`,
`mobile/lib/observability/feed_playback_performance.dart`,
`mobile/lib/services/performance_monitoring_service.dart`,
`mobile/lib/services/media_cache_budget.dart`,
`mobile/lib/services/media_cache_budget_service.dart`, and
`mobile/lib/startup/app_bootstrap.dart` on 2026-12-30.

Two caches can hold video bytes on disk. They serve different paths and only
one of them is meant to hold a given video. (On iOS and macOS a player also
keeps a temporary copy of a looping clip while it plays; see below.)

| Cache | Owner | Where | Budget | Holds |
|---|---|---|---|---|
| Media cache | Dart, `openVineMediaCache` (`media_cache`) | `<temp>/openvine_video_cache` | Sized to the disk, 64 MB–2 GB (`automaticMediaCacheBudget`), or a fixed size set in Settings → Storage | Whole files the feed prefetched ahead of the viewer, plus files other features fetch through it: sound requests and the watermark download (both keyed by the video id, so they can turn into feed hits), clip import, subtitle timeline thumbnails, and grid prefetch where the feed is unsupported |
| Player cache | Android only, ExoPlayer `SimpleCache` (`VideoCache.kt`) | `<cacheDir>/divine_video_cache` | Sized to the disk at launch, 32–500 MB (`startupPlayerCacheBudgetBytes`, `configureCache()`) | Byte ranges ExoPlayer streamed from an HTTP(S) URL, from the feed and from any other surface that plays `VideoClip.network`, such as video comments and challenges |

The media cache trims to its byte budget at startup, every 25 downloads, and
as soon as it crosses the budget, at most once a minute. It also trims at once
when automatic sizing lowers that budget (`MediaCacheBudgetService`).

Settings → Storage counts both and "Free up space" empties both
(`StorageManagementService`, categories `video` and `player`).

## Which cache serves a feed video

`InfiniteVideoFeed._initController` asks the media cache first. On a hit the
player opens `VideoClip.file(cachedFile.path)`; on a miss it opens
`VideoClip.network(url)` and ExoPlayer streams it, filling the player cache as
it goes. The next video, `index + 1`, already has a live player of its own
(`keepNextAlive`, on by default), which opens it the same way. The disk
prefetcher downloads `index + 2 … index + prefetchCount` (8 by default) into the
media cache sequentially, one HTTP download at a time. So a miss happens on
entry and when the viewer moves faster than that queue drains.

The video on screen gets the connection first, then the next one, then the
prefetcher:

- The next video's player opens a cached file at once. One that has to stream
  starts after the current video's source has opened. If the viewer swiped onto
  the current video while it was still opening, it starts after that video's
  first frame or 3 s.
- The prefetcher starts once the current video shows its first frame, and the
  next one too if its player streams. It waits at most 3 s for each, for the
  current video from when its source has opened. If the viewer swiped onto that
  video while it was still opening, the wait for it can take 6 s.
- The prefetcher skips a video that a live player already streams. If it is in
  the middle of downloading the next video when that video's player opens, the
  player waits for the file: up to 350 ms if less than 384 KB had arrived when
  the wait began, otherwise up to 1 s, or up to 3 s when the viewer stays about
  that long on each video or has swiped at most once. After a fast swipe it does
  not wait. If the file is not there in time, or the viewer swipes onto the
  video first, the player streams it and the download is cancelled.
- Swiping onto a video that is neither cached nor showing a frame cancels the
  running prefetch.
- After two swipes less than 450 ms apart, no player opens an off-screen video
  from the network and no new prefetch run starts until 220 ms have passed
  without another. A run that is already ahead of the viewer goes on while the
  videos swiped onto are cached or show a frame. If the last swipe skipped a
  video that was still loading from the network, the prefetcher stays off until
  the next slower swipe.

The player cache therefore only adds value on the **miss** path, and on a
scroll back to a video that was a miss the first time — the prefetcher only
looks forward, so the media cache fetches such a video only once the viewer
is between two and `prefetchCount` places behind it again.

## Which quality is cached

On Android and iOS the feed picks the MP4 of a Divine video by the measured
download speed, for the player and the prefetcher separately. The speed is the
average of the last ten completed prefetch downloads of at least 64 KB since
the app started, and counts as 3 Mbps before there are any
(`BandwidthTrackerService`).

| Average speed | A player that streams | The prefetcher |
|---|---|---|
| Below 2 Mbps | 480p | 480p |
| 2 to 4 Mbps | 720p | 480p on a phone, 720p on a tablet (shortest side of 600 dp or more) |
| 4 Mbps and more | 720p | 720p |

So a phone prefetches in 480p until its downloads average 4 Mbps. The media
cache stores a video under its event id, not under its quality: a prefetched
480p file is what the feed plays, also once the connection is faster. A format
chosen in Developer Options replaces both columns, but the prefetcher cannot
download HLS: with an HLS format it caches the event's own file or the original
upload instead, and the feed then plays that file. With one of the B2 or Bunny
flags below on, the measured speed plays no part.

## B2 and Bunny delivery

With `FeatureFlag.b2PlaybackCanary` on, a video served from the B2 original is
cached nowhere: the feed skips the media-cache lookup and the prefetch for it,
and the player cache bypasses its host.

Bunny delivery works the same way. A video that is routed to
`media-bunny.divine.video` plays from neither the media cache nor the player
cache, and its fallback URLs carry a `Cache-Control: no-store` header, so the
player cache skips those too. The two flags differ in what they keep out of the
prefetch: with `FeatureFlag.bunnyPlayback` (Android and iOS) the server picks
the videos as they open, so the feed prefetches none that could be picked; with
`FeatureFlag.bunnyPlaybackCanary` only the paths in the build's
`BUNNY_PLAYBACK_PATHS` are affected.

## What bypasses the player cache

`CacheBypassDataSource` routes a request around `SimpleCache` when any of these
holds:

- it is not `http`/`https` — a `file://` URI, the bare path a `VideoClip.file`
  arrives as, `content://`, `asset://`. The bytes are already on the device.
  Before #8029 every media-cache hit went through the write-through cache and
  ExoPlayer stored a second copy of the file, invisible to Settings → Storage
  and outside its "Clear cache".
- the app gave it request headers other than `X-Playback-Load-Id`, the id the
  feed adds to correlate a load's requests. The `Icy-MetaData` and `If-Range`
  headers that Media3 adds itself do not count. In practice they are the
  viewer-auth headers of age-gated content and the `Cache-Control: no-store` of
  a Bunny fallback; the player decides on the presence of headers rather than on how
  the origin marks the response, so those bytes are never persisted.
- it goes to a B2 or Bunny playback host (`media-b2.divine.video`,
  `media-b2-cdn.divine.video` or `media-bunny.divine.video`), so every open
  checks the endpoint's policy instead of replaying an earlier copy.

## iOS and macOS

There is no player cache. AVFoundation loads media through its own stack and
does not consult `URLCache`, so `configureCache()` is a no-op on Apple
platforms. One path does put video on disk for a while: a single streamed clip
that loops whole (the feed's case — one clip, `trimToCommonTrackEnd`, no
`.m3u8` extension) loads through the plugin's `CachingAssetLoader`. When the
file is at most 16 MB the loader downloads it once into a temporary
`divine-loop-<uuid>.mp4` so its audio can be decoded without a second fetch; a
larger file, or one with no length, is fetched range by range instead, and so
is a clip from `media-bunny.divine.video` or with a `Cache-Control: no-store`
header. Bytes that AVFoundation wants from further ahead, more than 128 KB past
what has arrived, come through separate Range requests and are not kept.
A feed player that has not started to play downloads only what AVFoundation
asks for, and the rest of the file once it does. The loader sends the clip's
request headers itself, so a viewer-authenticated clip is written there too. The
file is deleted when the player moves to other clips, stops or is disposed, so
no player reads it again. One left behind by an app that was killed is deleted
when the next run starts.

A build before #8029 replaced `URLCache.shared` with a 500 MB cache whose
disk-path component was `divine_video_cache`, even though the player never
read it. On upgraded installs, Settings → Storage makes a best-effort check
for that component directly under the application cache directory and counts
it; "Free up space" empties it. Foundation chooses the final on-disk placement,
so this does not claim to find every legacy Apple cache without device
verification.

## Measuring the feed hit rate

When a feed video shows its first frame while it is still the current video,
`FeedFirstFrameMetric` records one sample with `loadedFromCache`. A video
swiped past before its first frame, or one that fails, records nothing there,
so that local rate leaves out the slowest starts.

In distributed release builds (store, TestFlight and Zapstore installs, not a
local `flutter run --release`), and only while **Share usage data** is on
(#11398), every activation goes to Firebase Performance as the
`video_first_frame` trace when it ends, played or not, with a `cache` attribute
(`hit` or `miss`), a `position` attribute (`initial` or `subsequent`), an
`outcome` (`played`, `abandoned` or `failed`) and, when it rendered, the time to
first frame in `ttff_ms` (`lib/observability/feed_playback_performance.dart`).
That is the place to read the field hit rate, over all outcomes or for `played`
alone. An activation that ended before its player opened a source counts as
`miss`.

What the prefetcher downloaded, and how much of it the viewer swiped past before
the first frame or had not reached yet, is a trace of its own,
`feed_disk_prefetch`; see
[User experience performance monitoring](UX_PERFORMANCE_MONITORING.md).

On a device, a debug build also prints each sample to the console: unless
`LOG_LEVEL` is set, debug builds turn on the `video` log category. The line
carries `cache=hit` or `cache=miss` but not the `FeedFirstFrame` logger name,
so filter on the cache field:

```bash
flutter run
adb logcat -c
adb logcat -v time | grep --line-buffered -E 'cache=(hit|miss)' > /tmp/feed.log
# scroll the fullscreen feed, then
grep -c 'cache=hit' /tmp/feed.log; grep -c 'cache=miss' /tmp/feed.log
```

## Decision: the player cache stays, on Android only

Measured on 2026-09-11 with a debug build of the #8029 branch on a Samsung
Galaxy (SM-S942B) over Wi-Fi, driving the "For You" feed forward with
`adb shell input swipe` and reading the per-index `Init player index N … from
cache|network` lines the feed logs:

| Run | Videos | Interval | From cache | From network | Player-cache growth |
|---|---|---|---|---|---|
| Warm caches | 40 | 2.5 s | 40 | 0 | 0 B |
| Warm caches | 60 | 1.0 s | 60 | 0 | 0 B |
| Warm caches | 60 | 0.5 s | 60 | 0 | 0 B |
| Both caches just cleared | 30 | 1.0 s | 30 | 0 | 0 B |

The only network plays were the three players the feed rebuilt when it was
re-entered right after "Clear cache" (the active video and its neighbours,
before the prefetcher's first download landed); ExoPlayer wrote 4.5 MB for
them. Over the 190 scroll activations the player cache did not grow at all,
while before the fix the same device had accumulated 315 MB in it against
17 MB in the media cache.

So in this run on Wi-Fi the prefetcher never fell behind the scroll, and the
miss path was confined to feed entry. The run predates the loading order above
and had no swipes less than 450 ms apart, which now hold new prefetch runs back.
What the player cache still buys is the feed entry — the first video plays as a
progressive stream and a second play of it comes from disk — plus the videos
reached by swiping faster than the prefetcher, and whatever the miss rate is on
a slow cellular link, which this run did not measure. It also saves a second
download on that path: the looping-audio decode of a remote, anonymous clip
waits until the player has buffered the whole clip and then reads it from the
player cache. The player cache is a bounded budget (at most 500 MB, smaller on a
filling disk) that Settings → Storage now counts and "Free up space" reclaims,
so it is kept rather than removed. Two things would reopen the question: a
cellular measurement showing the miss path is as rare there as on Wi-Fi, or a
prefetcher that also fetches the active index on entry, which would leave the
player cache little to add.
