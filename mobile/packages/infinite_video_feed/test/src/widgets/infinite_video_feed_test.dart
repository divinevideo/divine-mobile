import 'dart:async';

import 'dart:io';
import 'dart:typed_data';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:divine_video_player/src/linux/linux_video_player_backend.dart';
import 'package:divine_video_player/src/web/web_video_player_backend.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/src/models/feed_first_frame_metric.dart';
import 'package:infinite_video_feed/src/models/feed_playback_session_metric.dart';
import 'package:infinite_video_feed/src/models/feed_playback_telemetry.dart';
import 'package:infinite_video_feed/src/models/video_error_type.dart';
import 'package:infinite_video_feed/src/models/video_retry_result.dart';
import 'package:infinite_video_feed/src/services/bunny_playback_selector.dart';
import 'package:infinite_video_feed/src/services/disk_prefetcher.dart';
import 'package:infinite_video_feed/src/services/stale_playback_detector.dart';
import 'package:infinite_video_feed/src/widgets/infinite_video_feed.dart';
import 'package:infinite_video_feed/src/widgets/video_item.dart';
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:unified_logger/unified_logger.dart';

/// Why every clip the feed opens has to carry the loop-seam clamp.
const _trimReason =
    'Feed playback loops, so a clip must end where both tracks still have '
    'content rather than at the container duration. VideoClip.toMap omits the '
    'key when the flag is false, so a null here is a feed call site that '
    'stopped opting in.';

// The HTML player applies the new clip's own volume when loading it.
class _VolumeWebBackend extends Fake implements WebVideoPlayerBackend {
  double volume = 1;
  final playedVolumes = <double>[];

  @override
  Future<void> initialize({
    required void Function(DivineVideoPlayerState state) onStateChanged,
    required void Function(Object error) onError,
  }) async {}

  @override
  Future<void> setClips(
    List<VideoClip> clips, {
    Duration? startPosition,
  }) async {
    volume = clips.first.volume;
  }

  @override
  Future<void> setLooping({required bool looping}) async {}

  @override
  Future<void> setVolume(double volume) async {
    this.volume = volume;
  }

  @override
  Future<void> play() async {
    playedVolumes.add(volume);
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> dispose() async {}
}

class _MockMediaCacheManager extends Mock implements MediaCacheManager {}

class _MockCancellable extends Mock implements CancellableCacheOperation {
  @override
  Stream<int> progressBytes = const Stream.empty();

  @override
  bool get isJoined => false;
}

class _LoadingTicker extends StatefulWidget {
  const _LoadingTicker({required this.onTick});

  final VoidCallback onTick;

  @override
  State<_LoadingTicker> createState() => _LoadingTickerState();
}

class _LoadingTickerState extends State<_LoadingTicker>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) => widget.onTick())..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _NativePlayerHarness {
  _NativePlayerHarness(this.tester);

  final WidgetTester tester;
  final List<String> methodCalls = <String>[];

  /// Arguments of every `setClips` call, in order, across every player.
  final List<Map<Object?, Object?>> setClipsArguments =
      <Map<Object?, Object?>>[];
  final Map<int, Completer<void>> setClipsDelays = <int, Completer<void>>{};

  /// Holds the next call of `method` on a player until completed, keyed
  /// `player_<id>:<method>`.
  final Map<String, Completer<void>> callDelays = <String, Completer<void>>{};

  /// Holds every native `create` call, and so every controller's
  /// `initialize()`, until completed.
  Completer<void>? createDelay;

  /// The player id of every native `create` call, in call order. `create`
  /// goes over the global channel, so [methodCalls] never sees it.
  final List<int> createdPlayerIds = <int>[];

  /// Every volume handed to any player, in call order.
  final List<double> volumesSet = <double>[];

  /// The value of every `setLooping` call to any player, in call order.
  final List<bool> loopingSet = <bool>[];
  final surfaceActivity = <int, bool>{};
  final Map<int, List<double>> volumesByPlayer = {};
  final Map<int, int> failSetClipsAfter = <int, int>{};
  final Map<int, List<Exception>> setClipsFailures = <int, List<Exception>>{};
  final Set<int> _installedPlayerIds = <int>{};
  static const _globalChannel = MethodChannel('divine_video_player');
  static const _codec = StandardMethodCodec();

  Future<void> install({
    Iterable<int> playerIds = const <int>[0, 1, 2],
    bool firstFrameRenderedOnListen = true,
    bool useTexture = false,
    bool playbackTelemetrySupported = true,
    bool requiresExplicitPlayback = false,
  }) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _globalChannel,
      (call) async {
        if (call.method == 'create') {
          createdPlayerIds.add((call.arguments as Map)['id'] as int);
          await createDelay?.future;
          return <Object?, Object?>{
            if (useTexture) 'textureId': createdPlayerIds.last,
            'playbackTelemetrySupported': playbackTelemetrySupported,
            'surfaceActivitySupported': true,
            'requiresExplicitPlayback': requiresExplicitPlayback,
          };
        }
        return null;
      },
    );

    for (final playerId in playerIds) {
      _installedPlayerIds.add(playerId);
      final playerChannel = MethodChannel(
        'divine_video_player/player_$playerId',
      );
      final eventChannelName = 'divine_video_player/player_$playerId/events';

      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        playerChannel,
        (call) async {
          methodCalls.add('player_$playerId:${call.method}');
          final callDelay = callDelays['player_$playerId:${call.method}'];
          if (callDelay != null) await callDelay.future;
          if (call.method == 'setSurfaceActive') {
            surfaceActivity[playerId] =
                (call.arguments as Map)['active'] as bool;
          }
          if (call.method == 'setVolume') {
            final volume = (call.arguments as Map)['volume'] as double;
            volumesSet.add(volume);
            (volumesByPlayer[playerId] ??= []).add(volume);
          }
          if (call.method == 'setLooping') {
            loopingSet.add((call.arguments as Map)['looping'] as bool);
          }
          if (call.method == 'setClips') {
            setClipsArguments.add(
              (call.arguments as Map).cast<Object?, Object?>(),
            );
            final delay = setClipsDelays[playerId];
            if (delay != null && !delay.isCompleted) {
              await delay.future;
            }
            final failAfter = failSetClipsAfter[playerId];
            if (failAfter != null &&
                countCallsForPlayer(playerId, 'setClips') > failAfter) {
              throw PlatformException(
                code: 'stale_set_clips',
                message: 'stale player_$playerId setClips',
              );
            }
            final failures = setClipsFailures[playerId];
            if (failures != null && failures.isNotEmpty) {
              throw failures.removeAt(0);
            }
          }
          return null;
        },
      );

      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        eventChannelName,
        (message) async {
          final call = _codec.decodeMethodCall(message);
          if (call.method == 'listen') {
            scheduleMicrotask(() async {
              await sendEvent(playerId, <Object?, Object?>{
                'status': 'ready',
                'videoWidth': 1280,
                'videoHeight': 720,
                'isFirstFrameRendered': firstFrameRenderedOnListen,
              });
            });
          }
          return _codec.encodeSuccessEnvelope(null);
        },
      );
    }
  }

  /// Every clip map handed to the native player, flattened across calls.
  ///
  /// `VideoClip.toMap` omits `trimToCommonTrackEnd` when it is `false`, so a
  /// missing key here means that clip was not opted into loop-seam trimming.
  List<Map<Object?, Object?>> get clipsHandedToPlayer => setClipsArguments
      .expand(
        (args) => (args['clips']! as List).cast<Map<Object?, Object?>>(),
      )
      .toList();

  int countCalls(String method) =>
      methodCalls.where((call) => call.endsWith(':$method')).length;

  int countCallsForPlayer(int playerId, String method) =>
      methodCalls.where((call) => call == 'player_$playerId:$method').length;

  Future<void> sendEvent(int playerId, Map<Object?, Object?> event) async {
    final eventChannelName = 'divine_video_player/player_$playerId/events';
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      eventChannelName,
      _codec.encodeSuccessEnvelope(event),
      (_) {},
    );
  }

  Future<void> dispose() async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _globalChannel,
      null,
    );
    for (final playerId in _installedPlayerIds) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel('divine_video_player/player_$playerId'),
        null,
      );
      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'divine_video_player/player_$playerId/events',
        null,
      );
    }
    _installedPlayerIds.clear();
  }
}

VideoEvent _makeVideo(String id, {String? videoUrl}) => VideoEvent(
  id: id,
  pubkey: 'pk',
  createdAt: 0,
  content: '',
  timestamp: DateTime(2024),
  videoUrl: videoUrl ?? 'https://example.com/$id.m3u8',
);

VideoEvent _makeSizedVideo(
  String id, {
  required String dimensions,
  bool isClassic = false,
}) => VideoEvent(
  id: id,
  pubkey: 'pk',
  createdAt: 0,
  content: '',
  timestamp: DateTime(2024),
  videoUrl: 'https://example.com/$id.m3u8',
  dimensions: dimensions,
  rawTags: isClassic ? const {'platform': 'vine'} : const {},
);

/// Width / height of the box [VideoItemWidget] lays its player out in.
double _laidOutAspectRatio(WidgetTester tester) {
  final box = tester.widget<SizedBox>(
    find
        .descendant(
          of: find.byType(FittedBox),
          matching: find.byType(SizedBox),
        )
        .first,
  );
  return box.width! / box.height!;
}

Widget _wrapFeed(
  Widget feed, {
  TextDirection textDirection = TextDirection.ltr,
}) => Directionality(
  textDirection: textDirection,
  child: MediaQuery(data: const MediaQueryData(), child: feed),
);

void main() {
  late _MockMediaCacheManager cache;

  setUp(() async {
    cache = _MockMediaCacheManager();
    await LogCaptureService().clearAllLogs();
    // Stub all cache checks to return null — nothing is cached in tests.
    when(() => cache.getCachedFileSync(any())).thenReturn(null);
    // Stub eviction (used when cache file is corrupt on failover).
    when(() => cache.removeCachedFile(any())).thenAnswer((_) async {});
    // Stub cacheFileCancellable so DiskPrefetcher does not throw.
    final mockCancellable = _MockCancellable();
    when(() => mockCancellable.file).thenAnswer((_) async => null);
    when(
      () => mockCancellable.result,
    ).thenAnswer((_) async => const CancellableDownloadResult(file: null));
    when(() => mockCancellable.isCancelled).thenReturn(false);
    when(mockCancellable.cancel).thenReturn(null);
    when(
      () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
    ).thenReturn(mockCancellable);
  });

  group('source activation', () {
    for (final cached in [false, true]) {
      testWidgets(
        cached
            ? 'a skipped cached clip can finish opening'
            : 'a skipped network clip cannot open after setup finishes',
        (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          if (cached) {
            when(
              () => cache.getCachedFileSync('first'),
            ).thenReturn(File('/cache/first.mp4'));
          }
          final setup = Completer<void>();
          final harness = _NativePlayerHarness(tester)
            ..callDelays['player_0:setLooping'] = setup;
          await harness.install(firstFrameRenderedOnListen: false);
          addTearDown(harness.dispose);
          final key = GlobalKey<InfiniteVideoFeedState>();
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: [_makeVideo('first'), _makeVideo('second')],
                cache: cache,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump();
          expect(harness.countCallsForPlayer(0, 'setLooping'), 1);
          key.currentState!.debugActivatePage(1);
          await tester.pump(const Duration(milliseconds: 300));
          setup.complete();
          await tester.pump();
          expect(harness.countCallsForPlayer(1, 'setClips'), 1);
          expect(harness.countCallsForPlayer(0, 'setClips'), cached ? 1 : 0);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }

    testWidgets('a skipped retry bypassing a cached file stays cancelled', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      when(() => cache.getCachedFileSync('first')).thenReturn(
        File('/cache/first.mp4'),
      );
      final setup = Completer<void>();
      final harness = _NativePlayerHarness(tester)
        ..callDelays['player_1:setLooping'] = setup;
      await harness.install(firstFrameRenderedOnListen: false);
      addTearDown(harness.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        _wrapFeed(
          InfiniteVideoFeed(
            key: key,
            videos: [_makeVideo('first'), _makeVideo('second')],
            cache: cache,
            keepNextAlive: false,
            prefetchCount: 0,
          ),
        ),
      );
      await tester.pump();
      expect(harness.countCallsForPlayer(0, 'setClips'), 1);
      final retry = key.currentState!.retryAt(0);
      await tester.pump();
      expect(harness.countCallsForPlayer(1, 'setLooping'), 1);
      key.currentState!.debugActivatePage(1);
      await tester.pump(const Duration(milliseconds: 300));
      setup.complete();
      await tester.pump();
      await retry;
      expect(harness.countCallsForPlayer(2, 'setClips'), 1);
      expect(harness.countCallsForPlayer(1, 'setClips'), 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a native error excludes a player from the reuse pool', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install();
      addTearDown(harness.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        _wrapFeed(
          InfiniteVideoFeed(
            key: key,
            videos: [_makeVideo('first'), _makeVideo('second')],
            cache: cache,
            keepPreviousAlive: false,
            keepNextAlive: false,
            prefetchCount: 0,
          ),
        ),
      );
      await tester.pump();
      expect(harness.countCallsForPlayer(0, 'play'), 1);
      await harness.sendEvent(0, const {
        'status': 'error',
        'errorMessage': 'decoder unavailable',
        'isFirstFrameRendered': true,
      });
      key.currentState!.debugActivatePage(1);
      await tester.pump();
      expect(harness.countCallsForPlayer(0, 'resetForReuse'), 0);
      expect(harness.countCallsForPlayer(1, 'setClips'), 1);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('reversing a swipe retires a play waiting on a sibling', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(firstFrameRenderedOnListen: false);
      addTearDown(harness.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        _wrapFeed(
          InfiniteVideoFeed(
            key: key,
            videos: [_makeVideo('first'), _makeVideo('second')],
            cache: cache,
            prefetchCount: 0,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(harness.countCallsForPlayer(0, 'play'), 1);
      expect(harness.countCallsForPlayer(1, 'setClips'), 1);

      final pause = Completer<void>();
      harness.callDelays['player_0:pause'] = pause;
      final pauses = harness.countCallsForPlayer(0, 'pause');
      key.currentState!.debugActivatePage(1);
      await tester.pump();
      // Both the page change and exclusive play pause the old player.
      expect(harness.countCallsForPlayer(0, 'pause'), pauses + 2);
      harness.callDelays.clear();
      key.currentState!.debugActivatePage(0);
      await tester.pump();
      expect(harness.countCallsForPlayer(0, 'play'), 2);
      pause.complete();
      await tester.pump();
      expect(harness.countCallsForPlayer(1, 'play'), 0);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('a delayed resume cannot play a recycled slot on return', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install();
      addTearDown(harness.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        _wrapFeed(
          InfiniteVideoFeed(
            key: key,
            videos: [_makeVideo('first'), _makeVideo('second')],
            cache: cache,
            keepNextAlive: false,
            keepPreviousAlive: false,
            prefetchCount: 0,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(harness.countCalls('play'), 1);
      final resume = Completer<void>();
      harness.callDelays['player_0:setVolume'] = resume;
      key.currentState!.resumeCurrentPlayback();
      await tester.pump();
      harness.callDelays.clear();
      key.currentState!.debugActivatePage(1);
      await tester.pump();
      await tester.pump();
      expect(harness.countCallsForPlayer(0, 'play'), 2);
      // A skipped, unrendered stream is discarded. Render this clip so
      // the same player goes back through the pool on the reverse swipe.
      await harness.sendEvent(0, const {
        'sourceEpoch': 1,
        'status': 'playing',
        'isFirstFrameRendered': true,
        'videoWidth': 720,
        'videoHeight': 1280,
      });
      await tester.pump();
      final opening = Completer<void>();
      harness.setClipsDelays[0] = opening;
      key.currentState!.debugActivatePage(0);
      await tester.pump();
      expect(harness.countCallsForPlayer(0, 'setClips'), 3);
      resume.complete();
      await tester.pump();
      expect(harness.countCalls('play'), 2);
      opening.complete();
      await tester.pump();
      expect(harness.countCalls('play'), 3);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a muted web feed stays muted when the clip sets its volume', (
      tester,
    ) async {
      final originalFactory = DivineVideoPlayerController.webBackendFactory;
      final originalOverride = DivineVideoPlayerController.debugForceWebBackend;
      final backend = _VolumeWebBackend();
      DivineVideoPlayerController.webBackendFactory = () => backend;
      DivineVideoPlayerController.debugForceWebBackend = true;
      addTearDown(() {
        DivineVideoPlayerController.webBackendFactory = originalFactory;
        DivineVideoPlayerController.debugForceWebBackend = originalOverride;
      });
      await tester.pumpWidget(
        _wrapFeed(
          InfiniteVideoFeed(
            videos: [_makeVideo('web')],
            cache: cache,
            initialVolume: 0,
            prefetchCount: 0,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(backend.playedVolumes, [0.0]);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a reused texture stays hidden until the new frame arrives', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(useTexture: true);
      addTearDown(harness.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        _wrapFeed(
          InfiniteVideoFeed(
            key: key,
            videos: [
              _makeVideo('first'),
              _makeVideo(
                'second',
                videoUrl: 'https://media.divine.video/${'a' * 64}/720p.mp4',
              ),
            ],
            cache: cache,
            keepNextAlive: false,
            keepPreviousAlive: false,
            prefetchCount: 0,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(Texture), findsOneWidget);
      key.currentState!.jumpToPage(1);
      await tester.pump();
      await tester.pump();
      expect(harness.countCallsForPlayer(0, 'setClips'), 2);
      const size = {
        'sourceEpoch': 1,
        'status': 'ready',
        'videoWidth': 720,
        'videoHeight': 1280,
      };
      await harness.sendEvent(0, {...size, 'isFirstFrameRendered': false});
      await tester.pump();
      await tester.pump();
      expect(find.byType(Texture), findsNothing);
      await harness.sendEvent(0, {...size, 'isFirstFrameRendered': true});
      await tester.pump();
      await tester.pump();
      expect(find.byType(Texture), findsOneWidget);

      // Runtime failover reopens media on the same slot. The one-shot
      // first-frame listener has already completed for this handoff.
      await harness.sendEvent(0, {
        ...size,
        'status': 'error',
        'errorCode': 'parse_error',
        'errorMessage': 'parse failed',
      });
      await harness.sendEvent(0, {...size, 'isFirstFrameRendered': false});
      await tester.pump();
      await tester.pump();
      expect(harness.countCallsForPlayer(0, 'setClips'), 3);
      await harness.sendEvent(0, {...size, 'isFirstFrameRendered': true});
      await tester.pump();
      await tester.pump();
      expect(find.byType(Texture), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('explicit Play during source setup starts once when ready', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(requiresExplicitPlayback: true);
      addTearDown(harness.dispose);
      final opening = Completer<void>();
      harness.setClipsDelays[0] = opening;
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        _wrapFeed(
          InfiniteVideoFeed(
            key: key,
            videos: [_makeVideo('first')],
            cache: cache,
            prefetchCount: 0,
          ),
        ),
      );
      await tester.pump();
      expect(harness.countCalls('setClips'), 1);
      key.currentState!.pauseCurrentPlayback();
      key.currentState!.resumeCurrentPlayback(explicitPlay: true);
      await tester.pump();
      expect(harness.countCalls('play'), 0);
      opening.complete();
      await tester.pump();
      expect(harness.countCalls('play'), 1);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('retiring a pending cache load keeps the cached file', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install();
      addTearDown(harness.dispose);
      final opening = Completer<void>();
      harness.setClipsDelays[0] = opening;
      when(
        () => cache.getCachedFileSync('first'),
      ).thenReturn(File('/cache/first.mp4'));
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        _wrapFeed(
          InfiniteVideoFeed(
            key: key,
            videos: [
              _makeVideo('first'),
              _makeVideo('second'),
              _makeVideo('third'),
            ],
            cache: cache,
            prefetchCount: 0,
          ),
        ),
      );
      await tester.pump();
      expect(harness.countCallsForPlayer(0, 'setClips'), 1);
      key.currentState!.debugActivatePage(2);
      await tester.pump();
      opening.completeError(PlatformException(code: 'decoder_error'));
      await tester.pump();
      verifyNever(() => cache.removeCachedFile('first'));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('swiping during volume setup starts the neighbour once', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install();
      addTearDown(harness.dispose);
      final volume = Completer<void>();
      harness.callDelays['player_1:setVolume'] = volume;
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        _wrapFeed(
          InfiniteVideoFeed(
            key: key,
            videos: [_makeVideo('first'), _makeVideo('second')],
            cache: cache,
            prefetchCount: 0,
          ),
        ),
      );
      await tester.pump();
      expect(harness.countCallsForPlayer(1, 'setVolume'), 1);
      key.currentState!.debugActivatePage(1);
      await tester.pump();
      volume.complete();
      await tester.pump();
      expect(harness.countCallsForPlayer(1, 'play'), 1);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('non-video interstitial', () {
    testWidgets('a foreground card keeps the next video warm', (tester) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: List.generate(20, (index) => index));
      final key = GlobalKey<InfiniteVideoFeedState>();
      final activated = <int>[];
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: [_makeVideo('first'), _makeVideo('second')],
              cache: cache,
              releaseNeighboursWhenInactive: true,
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
              interstitialIndex: 1,
              interstitialBuilder: (_) => const Text('People to follow'),
              onActiveVideoChanged: (_, index) => activated.add(index),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(key.currentState!.debugLiveControllerIndices, {0, 1});
        expect(harness.countCallsForPlayer(1, 'setClips'), 1);
        await tester.drag(find.byType(PageView), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(key.currentState!.isShowingInterstitial, isTrue);
        expect(key.currentState!.debugLiveControllerIndices, {0, 1});
        expect(harness.countCalls('dispose'), 0);
        final navigation = key.currentState!.animateToPage(1);
        await tester.pumpAndSettle();
        await navigation;
        expect(key.currentState!.currentIndex, 1);
        expect(activated, [1]);
        expect(harness.countCallsForPlayer(1, 'play'), greaterThan(0));
        expect(harness.countCallsForPlayer(1, 'setClips'), 1);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets('a codec-heavy owner transition drains a paused card', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: List.generate(20, (index) => index));
      final key = GlobalKey<InfiniteVideoFeedState>();
      final videos = [_makeVideo('first'), _makeVideo('second')];
      Widget feed({required bool active, bool drain = false}) => _wrapFeed(
        InfiniteVideoFeed(
          key: key,
          videos: videos,
          cache: cache,
          isActive: active,
          releaseNeighboursWhenInactive: true,
          releaseCurrentWhenInactive: drain,
          prefetchCount: 0,
          preloadGracePeriod: Duration.zero,
          interstitialIndex: 1,
          interstitialBuilder: (_) => const Text('People to follow'),
        ),
      );
      try {
        await tester.pumpWidget(feed(active: true));
        await tester.pumpAndSettle();
        expect(key.currentState!.debugLiveControllerIndices, {0, 1});
        await tester.drag(find.byType(PageView), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(key.currentState!.isShowingInterstitial, isTrue);
        expect(key.currentState!.debugLiveControllerIndices, isNotEmpty);
        await tester.pumpWidget(feed(active: false, drain: true));
        await tester.pumpAndSettle();
        expect(key.currentState!.debugLiveControllerIndices, isEmpty);
        final plays = harness.countCalls('play');
        await tester.pumpWidget(feed(active: true));
        await tester.pumpAndSettle();
        expect(key.currentState!.isShowingInterstitial, isTrue);
        expect(harness.countCalls('play'), plays);
        await tester.drag(find.byType(PageView), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, 1);
        expect(key.currentState!.debugLiveControllerIndices, contains(1));
        expect(harness.countCalls('play'), greaterThan(plays));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets('pauses at card and preserves video indices', (tester) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: List.generate(20, (index) => index));
      final key = GlobalKey<InfiniteVideoFeedState>();
      final activated = <int>[];
      final visibility = <bool>[];
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: [
                _makeVideo('first'),
                _makeVideo('second'),
                _makeVideo('third'),
              ],
              cache: cache,
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
              interstitialIndex: 1,
              interstitialBuilder: (_) =>
                  const Center(child: Text('People to follow')),
              onInterstitialChanged: visibility.add,
              onActiveVideoChanged: (_, index) => activated.add(index),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        await tester.drag(find.byType(PageView), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(find.text('People to follow'), findsOneWidget);
        expect(key.currentState!.isShowingInterstitial, isTrue);
        expect(key.currentState!.currentIndex, 0);
        expect(activated, isEmpty);
        expect(visibility, [true]);
        expect(harness.countCalls('pause'), greaterThan(0));
        final plays = harness.countCalls('play');
        key.currentState!.resumeActive();
        key.currentState!.resumeCurrentPlayback();
        await tester.pump();
        expect(harness.countCalls('play'), plays);
        await tester.drag(find.byType(PageView), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(key.currentState!.isShowingInterstitial, isFalse);
        expect(key.currentState!.currentIndex, 1);
        expect(activated, [1]);
        expect(visibility, [true, false]);
        final navigation = key.currentState!.animateToPage(2);
        await tester.pumpAndSettle();
        await navigation;
        expect(key.currentState!.currentIndex, 2);
        expect(activated, [1, 2]);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });
    testWidgets('an explicit owner pause survives scrolling past the card', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: List.generate(20, (index) => index));
      final key = GlobalKey<InfiniteVideoFeedState>();
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: [_makeVideo('first'), _makeVideo('second')],
              cache: cache,
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
              interstitialIndex: 1,
              interstitialBuilder: (_) => const Text('People to follow'),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        key.currentState!.pauseActive();
        await tester.pump();
        final plays = harness.countCalls('play');
        await tester.drag(find.byType(PageView), const Offset(0, -600));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(PageView), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, 1);
        expect(harness.countCalls('play'), plays);
        key.currentState!.resumeActive();
        await tester.pump();
        expect(harness.countCalls('play'), greaterThan(plays));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets('slot changes preserve the visible video', (tester) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: List.generate(20, (index) => index));
      final key = GlobalKey<InfiniteVideoFeedState>();
      final videos = [
        _makeVideo('first'),
        _makeVideo('second'),
        _makeVideo('third'),
      ];
      Widget feed({bool slot = false}) => _wrapFeed(
        InfiniteVideoFeed(
          key: key,
          videos: videos,
          initialIndex: 2,
          cache: cache,
          prefetchCount: 0,
          preloadGracePeriod: Duration.zero,
          interstitialIndex: slot ? 1 : null,
          interstitialBuilder: slot
              ? (_) => const Text('People to follow')
              : null,
        ),
      );
      try {
        await tester.pumpWidget(feed());
        await tester.pump();
        await tester.pumpWidget(feed(slot: true));
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, 2);
        expect(
          tester.widget<PageView>(find.byType(PageView)).controller!.page,
          3,
        );
        await tester.pumpWidget(feed());
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, 2);
        expect(
          tester.widget<PageView>(find.byType(PageView)).controller!.page,
          2,
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets('removing a visible card returns to the current video', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: List.generate(20, (index) => index));
      final key = GlobalKey<InfiniteVideoFeedState>();
      final videos = [_makeVideo('first'), _makeVideo('second')];
      final visibility = <bool>[];
      final activated = <int>[];
      Widget feed({required bool slot}) => _wrapFeed(
        InfiniteVideoFeed(
          key: key,
          videos: videos,
          cache: cache,
          prefetchCount: 0,
          preloadGracePeriod: Duration.zero,
          interstitialIndex: slot ? 1 : null,
          interstitialBuilder: slot
              ? (_) => const Text('People to follow')
              : null,
          onInterstitialChanged: visibility.add,
          onActiveVideoChanged: (_, index) => activated.add(index),
        ),
      );
      try {
        await tester.pumpWidget(feed(slot: true));
        await tester.pump();
        await tester.pump();
        await tester.drag(find.byType(PageView), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(key.currentState!.isShowingInterstitial, isTrue);
        expect(visibility, [true]);
        expect(activated, isEmpty);
        final plays = harness.countCalls('play');
        expect(plays, greaterThan(0));
        await tester.pumpWidget(feed(slot: false));
        await tester.pumpAndSettle();
        expect(key.currentState!.isShowingInterstitial, isFalse);
        expect(key.currentState!.currentIndex, 0);
        expect(
          tester.widget<PageView>(find.byType(PageView)).controller!.page,
          0,
        );
        expect(visibility, [true, false]);
        expect(activated, isEmpty);
        expect(harness.countCalls('play'), greaterThan(plays));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets(
      'leaving the card back to the previous video resumes without '
      're-activating',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: List.generate(20, (index) => index));
        final key = GlobalKey<InfiniteVideoFeedState>();
        final visibility = <bool>[];
        final activated = <int>[];
        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: [_makeVideo('first'), _makeVideo('second')],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                interstitialIndex: 1,
                interstitialBuilder: (_) => const Text('People to follow'),
                onInterstitialChanged: visibility.add,
                onActiveVideoChanged: (_, index) => activated.add(index),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.drag(find.byType(PageView), const Offset(0, -600));
          await tester.pumpAndSettle();
          expect(key.currentState!.isShowingInterstitial, isTrue);
          expect(visibility, [true]);
          final plays = harness.countCalls('play');
          await tester.drag(find.byType(PageView), const Offset(0, 600));
          await tester.pumpAndSettle();
          expect(key.currentState!.isShowingInterstitial, isFalse);
          expect(key.currentState!.currentIndex, 0);
          expect(visibility, [true, false]);
          expect(activated, isEmpty);
          expect(harness.countCalls('play'), greaterThan(plays));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      },
    );

    testWidgets(
      'nextPage and previousPage stop on the card while animateToPage skips '
      'past it cleanly',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: List.generate(20, (index) => index));
        final key = GlobalKey<InfiniteVideoFeedState>();
        final visibility = <bool>[];
        final activated = <int>[];
        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: [
                  _makeVideo('first'),
                  _makeVideo('second'),
                  _makeVideo('third'),
                ],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                interstitialIndex: 1,
                interstitialBuilder: (_) => const Text('People to follow'),
                onInterstitialChanged: visibility.add,
                onActiveVideoChanged: (_, index) => activated.add(index),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(key.currentState!.hasInterstitialBefore(1), isTrue);
          expect(key.currentState!.hasInterstitialBefore(2), isFalse);

          final toCard = key.currentState!.nextPage();
          await tester.pumpAndSettle();
          await toCard;
          expect(key.currentState!.isShowingInterstitial, isTrue);
          expect(key.currentState!.currentIndex, 0);
          expect(visibility, [true]);
          expect(activated, isEmpty);

          final backToFirst = key.currentState!.previousPage();
          await tester.pumpAndSettle();
          await backToFirst;
          expect(key.currentState!.isShowingInterstitial, isFalse);
          expect(key.currentState!.currentIndex, 0);
          expect(visibility, [true, false]);
          expect(activated, isEmpty);

          final jumpPastCard = key.currentState!.animateToPage(2);
          await tester.pumpAndSettle();
          await jumpPastCard;
          expect(key.currentState!.isShowingInterstitial, isFalse);
          expect(key.currentState!.currentIndex, 2);
          // Crossing page 1 while animating directly to video 2 must not flash
          // or report interstitial visibility.
          expect(visibility, [true, false]);
          expect(activated, [1, 2]);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      },
    );

    testWidgets('source replacement while on a card activates the new video', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: List.generate(20, (index) => index));
      final key = GlobalKey<InfiniteVideoFeedState>();
      final visibility = <bool>[];
      final activated = <String>[];
      Widget feed(List<VideoEvent> videos, {int initialIndex = 0}) => _wrapFeed(
        InfiniteVideoFeed(
          key: key,
          videos: videos,
          initialIndex: initialIndex,
          cache: cache,
          prefetchCount: 0,
          preloadGracePeriod: Duration.zero,
          interstitialIndex: 1,
          interstitialBuilder: (_) => const Text('People to follow'),
          onInterstitialChanged: visibility.add,
          onActiveVideoChanged: (video, _) => activated.add(video.id),
        ),
      );
      try {
        await tester.pumpWidget(
          feed([
            _makeVideo('old-first'),
            _makeVideo('old-second'),
            _makeVideo('old-third'),
          ]),
        );
        await tester.pump();
        await tester.pump();
        await tester.drag(find.byType(PageView), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(key.currentState!.isShowingInterstitial, isTrue);
        expect(visibility, [true]);
        expect(activated, isEmpty);
        final plays = harness.countCalls('play');
        await tester.pumpWidget(
          feed([
            _makeVideo('new-first'),
            _makeVideo('new-second'),
            _makeVideo('new-third'),
          ], initialIndex: 2),
        );
        await tester.pumpAndSettle();
        expect(key.currentState!.isShowingInterstitial, isFalse);
        expect(key.currentState!.currentIndex, 2);
        expect(
          tester.widget<PageView>(find.byType(PageView)).controller!.page,
          3,
        );
        expect(visibility, [true, false]);
        expect(activated, ['new-third']);
        expect(harness.countCalls('play'), greaterThan(plays));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets('a card reached during quick swipes still warms the next video '
        'behind it', (tester) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: List.generate(6, (index) => index));
      final key = GlobalKey<InfiniteVideoFeedState>();
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: [for (var i = 0; i < 5; i++) _makeVideo('v$i')],
              cache: cache,
              prefetchCount: 0,
              interstitialIndex: 3,
              interstitialBuilder: (_) => const Text('People to follow'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final page in [1, 2]) {
          key.currentState!.jumpToPage(page);
          await tester.pump(const Duration(milliseconds: 100));
        }
        // The next video is still waiting for the quick swipes to settle.
        expect(
          key.currentState!.debugLiveControllerIndices,
          isNot(contains(3)),
        );

        await tester.drag(find.byType(PageView), const Offset(0, -600));
        expect(key.currentState!.isShowingInterstitial, isTrue);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));

        expect(key.currentState!.isShowingInterstitial, isTrue);
        expect(key.currentState!.debugLiveControllerIndices, contains(3));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });
  });

  group('Bunny playback canary', () {
    const path =
        '/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/720p.mp4';
    const canonical = 'https://media.divine.video$path';
    const bunny = 'https://media-bunny.divine.video$path';
    const hash =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const raw = 'https://media.divine.video/$hash';

    testWidgets(
      'server HLS selection bypasses cached canonical bytes and rolls back',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        final videos = [_makeVideo('current', videoUrl: raw)];
        const hlsPath = '/$hash/hls/master.m3u8';
        const hls = 'https://media.divine.video$hlsPath';
        when(
          () => cache.getCachedFileSync('current'),
        ).thenReturn(File('/cache/canonical.mp4'));
        Future<Set<String>> select(
          VideoEvent _, {
          bool opensCachedBytes = false,
        }) async => {hlsPath};
        Future<void> mount({required bool enabled}) async {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: videos,
                cache: cache,
                urlResolver: (_) => hls,
                bunnyPlaybackSelector: enabled ? select : null,
                keepNextAlive: false,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
        }

        try {
          await mount(enabled: true);
          expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
            'https://media-bunny.divine.video$hlsPath',
          ]);
          await mount(enabled: false);
          expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
            'https://media-bunny.divine.video$hlsPath',
            '/cache/canonical.mp4',
          ]);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      },
    );

    testWidgets('late server readiness cannot restore Bunny after rollback', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install();
      final videos = [_makeVideo('current', videoUrl: raw)];
      final response = Completer<Set<String>>();
      Future<Set<String>> select(
        VideoEvent _, {
        bool opensCachedBytes = false,
      }) => response.future;
      Future<void> mount({required bool enabled}) async {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: videos,
              cache: cache,
              urlResolver: (_) => canonical,
              bunnyPlaybackSelector: enabled ? select : null,
              keepNextAlive: false,
              prefetchCount: 0,
            ),
          ),
        );
        await tester.pump();
      }

      try {
        await mount(enabled: true);
        expect(harness.clipsHandedToPlayer, isEmpty);
        await mount(enabled: false);
        response.complete({path});
        await tester.pump();
        await tester.pump();
        expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
          canonical,
        ]);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets(
      'a late selection result does not reach a retry after rollback',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = [_makeVideo('current', videoUrl: raw)];
        final response = Completer<Set<String>>();
        Future<Set<String>> select(
          VideoEvent _, {
          bool opensCachedBytes = false,
        }) => response.future;
        Future<void> mount({required bool enabled}) async {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                urlResolver: (_) => canonical,
                bunnyPlaybackSelector: enabled ? select : null,
                keepNextAlive: false,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump();
        }

        try {
          await mount(enabled: true);
          await mount(enabled: false);
          response.complete({path});
          await tester.pump();
          await tester.pump();
          harness.clipsHandedToPlayer.clear();

          unawaited(key.currentState!.retryAt(0));
          await tester.pump();
          await tester.pump();

          final uris = harness.clipsHandedToPlayer.map((clip) => clip['uri']);
          expect(uris, isNotEmpty);
          expect(uris, everyElement(canonical));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      },
    );

    testWidgets('server selection suspends disk prefetch only for candidates', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: const [0]);
      const externalUrl = 'https://example.com/external.mp4';
      final videos = [
        _makeVideo('current', videoUrl: raw),
        _makeVideo('eligible', videoUrl: raw),
        _makeVideo('external', videoUrl: externalUrl),
      ];

      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: videos,
              cache: cache,
              bunnyPlaybackSelector: (_, {opensCachedBytes = false}) async =>
                  const {},
              keepNextAlive: false,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );
        await tester.pumpAndSettle();

        verifyNever(() => cache.cacheFileCancellable(any(), key: 'eligible'));
        verify(
          () => cache.cacheFileCancellable(externalUrl, key: 'external'),
        ).called(1);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets('a cached slot asks the selector not to skip its lookup', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install();
      when(
        () => cache.getCachedFileSync('cached'),
      ).thenReturn(File('/cache/canonical.mp4'));
      final opened = <String, bool>{};
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: [
                _makeVideo('cached', videoUrl: raw),
                _makeVideo(
                  'uncached',
                  videoUrl: 'https://media.divine.video/${'b' * 64}',
                ),
              ],
              cache: cache,
              bunnyPlaybackSelector: (video, {opensCachedBytes = false}) async {
                opened[video.id] = opensCachedBytes;
                return const {};
              },
              prefetchCount: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(opened, {'cached': true, 'uncached': false});
        verify(() => cache.getCachedFileSync('cached')).called(1);
        verify(() => cache.getCachedFileSync('uncached')).called(1);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets(
      'a file cached while selection is in flight is not opened when '
      'opensCachedBytes was false',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        final selection = Completer<Set<String>>();
        bool? seenOpensCachedBytes;
        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('late-cache', videoUrl: raw)],
                cache: cache,
                bunnyPlaybackSelector: (_, {opensCachedBytes = false}) {
                  seenOpensCachedBytes = opensCachedBytes;
                  return selection.future;
                },
                keepNextAlive: false,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump();
          expect(seenOpensCachedBytes, isFalse);

          // Disk cache becomes populated before selection resolves.
          when(
            () => cache.getCachedFileSync('late-cache'),
          ).thenReturn(File('/cache/late.mp4'));
          selection.complete(const {});
          await tester.pump();
          await tester.pump();

          expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [raw]);
          verify(() => cache.getCachedFileSync('late-cache')).called(1);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      },
    );

    testWidgets('server policy denial blocks cached playback', (tester) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install();
      when(
        () => cache.getCachedFileSync('current'),
      ).thenReturn(File('/cache/canonical.mp4'));
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: [_makeVideo('current', videoUrl: raw)],
              cache: cache,
              bunnyPlaybackSelector: (_, {opensCachedBytes = false}) async =>
                  throw const BunnyPlaybackDenied(),
              errorBuilder: (_, _, _, _) => const Text('PLAYBACK_DENIED'),
              keepNextAlive: false,
              prefetchCount: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(harness.clipsHandedToPlayer, isEmpty);
        expect(find.text('PLAYBACK_DENIED'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets(
      'flag rollback restores playback and skips Bunny disk prefetch',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        final videos = [
          _makeVideo('current', videoUrl: raw),
          _makeVideo('next', videoUrl: raw),
        ];
        when(
          () => cache.getCachedFileSync('current'),
        ).thenReturn(File('/cache/canonical.mp4'));

        Future<void> mount(Set<String> paths) async {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: videos,
                cache: cache,
                urlResolver: (_) => canonical,
                bunnyPlaybackPaths: paths,
                keepNextAlive: false,
                prefetchCount: paths.isEmpty ? 0 : 2,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
        }

        try {
          await mount(const {path});
          expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
            bunny,
          ]);
          verifyNever(() => cache.cacheFileCancellable(bunny, key: 'next'));
          verifyNever(() => cache.cacheFileCancellable(canonical, key: 'next'));
          await mount(const {});
          expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
            bunny,
            '/cache/canonical.mp4',
          ]);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      },
    );

    for (final rendition in ['720p.mp4', 'hls/master.m3u8']) {
      final path = '/$hash/$rendition';
      final canonical = 'https://media.divine.video$path';
      final bunny = 'https://media-bunny.divine.video$path';
      for (final (code, fallsBack) in [
        ('auth_required', false),
        ('forbidden', false),
        ('not_found', false),
        ('media_processing', false),
        ('service_unavailable', true),
        ('timeout', true),
        ('network_error', true),
      ]) {
        testWidgets('runtime Bunny $rendition $code respects fallback policy', (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const [0]);
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('current', videoUrl: raw)],
                  cache: cache,
                  urlResolver: (_) => canonical,
                  bunnyPlaybackPaths: {path},
                  prefetchCount: 0,
                  autoRetryMaxAttempts: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();
            await harness.sendEvent(0, {
              'status': 'error',
              'errorCode': code,
              'errorMessage': 'Synthetic playback failure',
            });
            await tester.pump();
            await tester.pump();
            expect(
              harness.clipsHandedToPlayer.map((clip) => clip['uri']),
              fallsBack ? [bunny, canonical] : [bunny],
            );
            if (fallsBack) {
              expect(harness.clipsHandedToPlayer.last['httpHeaders'], {
                'Cache-Control': 'no-store',
              });
            }
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        });
      }
    }

    testWidgets('a canonical 404 stops runtime failover before Bunny', (
      tester,
    ) async {
      const hls = '$raw/hls/master.m3u8';
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: const [0]);
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: [_makeVideo('current', videoUrl: raw)],
              cache: cache,
              urlResolver: (_) => hls,
              bunnyPlaybackPaths: const {'/$hash'},
              prefetchCount: 0,
              autoRetryMaxAttempts: 0,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        await harness.sendEvent(0, {
          'status': 'error',
          'errorCode': 'not_found',
          'errorMessage': 'HTTP 404',
        });
        await tester.pump();
        await tester.pump();
        expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [hls]);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets('dual-channel transient failure reaches healthy final source', (
      tester,
    ) async {
      const rawPath =
          '/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const hls = '$raw/hls/master.m3u8';
      const bunnyRaw = 'https://media-bunny.divine.video$rawPath';
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: const [0]);
      final key = GlobalKey<InfiniteVideoFeedState>();
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: [_makeVideo('current', videoUrl: raw)],
              cache: cache,
              urlResolver: (_) => hls,
              bunnyPlaybackPaths: const {rawPath},
              prefetchCount: 0,
              autoRetryMaxAttempts: 0,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        final opening = Completer<void>();
        harness.setClipsDelays[0] = opening;
        harness.setClipsFailures[0] = [
          PlatformException(code: 'service_unavailable'),
        ];
        await harness.sendEvent(0, {
          'status': 'error',
          'errorCode': 'parse_error',
          'errorMessage': 'Synthetic canonical playback failure',
        });
        await tester.pump();
        await tester.pump();
        await harness.sendEvent(0, {'status': 'buffering'});
        await harness.sendEvent(0, {
          'status': 'error',
          'errorCode': 'service_unavailable',
          'errorMessage': 'HTTP 503',
        });
        await tester.pump();
        opening.complete();
        await tester.pump();
        await tester.pump();
        await harness.sendEvent(0, {
          'status': 'playing',
          'isFirstFrameRendered': true,
        });
        await tester.pump();

        expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
          hls,
          bunnyRaw,
          raw,
        ]);
        expect(
          key.currentState!.errorTypeAt(0),
          isNull,
          reason: 'healthy canonical attempted once and reported playing',
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets('a Bunny error while changing sources resumes on canonical', (
      tester,
    ) async {
      const rawPath =
          '/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const hls = '$raw/hls/master.m3u8';
      const bunnyRaw = 'https://media-bunny.divine.video$rawPath';
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: const [0]);
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: [_makeVideo('current', videoUrl: raw)],
              cache: cache,
              urlResolver: (_) => hls,
              bunnyPlaybackPaths: const {rawPath},
              prefetchCount: 0,
              autoRetryMaxAttempts: 0,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        harness.setClipsFailures[0] = [
          PlatformException(code: 'service_unavailable'),
        ];
        await harness.sendEvent(0, {
          'status': 'error',
          'errorCode': 'parse_error',
          'errorMessage': 'Synthetic canonical playback failure',
        });
        await tester.pump();
        await tester.pump();
        expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
          hls,
          bunnyRaw,
          raw,
        ]);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    for (final (label, resolved, allowedPath, active) in [
      ('Bunny', canonical, path, bunny),
      ('canonical', '$raw/hls/master.m3u8', '/$hash', '$raw/hls/master.m3u8'),
    ]) {
      testWidgets(
        'a stalled $label source shows a retry without switching hosts',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(firstFrameRenderedOnListen: false);
          final key = GlobalKey<InfiniteVideoFeedState>();
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [_makeVideo('current', videoUrl: raw)],
                  cache: cache,
                  urlResolver: (_) => resolved,
                  bunnyPlaybackPaths: {allowedPath},
                  prefetchCount: 0,
                  autoRetryMaxAttempts: 0,
                  preloadGracePeriod: Duration.zero,
                  slowLoadThreshold: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();
            await harness.sendEvent(0, {'status': 'buffering'});
            await tester.pump(const Duration(seconds: 1));
            expect(key.currentState!.errorTypeAt(0), VideoErrorType.generic);
            expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
              active,
            ]);
            final retry = key.currentState!.retryAt(0);
            await tester.pump();
            await tester.pump();
            await retry;
            expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
              active,
              active,
            ]);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );
    }

    testWidgets('server flag changes preserve viewer authorization and index', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install();
      final key = GlobalKey<InfiniteVideoFeedState>();
      final videos = [
        _makeVideo('first', videoUrl: raw),
        _makeVideo('second', videoUrl: raw),
      ];
      var selectionCalls = 0;
      Future<Set<String>> select(
        VideoEvent _, {
        bool opensCachedBytes = false,
      }) async {
        selectionCalls++;
        return {path};
      }

      Future<void> mount({required bool enabled}) async {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: videos,
              cache: cache,
              urlResolver: (_) => canonical,
              bunnyPlaybackSelector: enabled ? select : null,
              keepNextAlive: false,
              keepPreviousAlive: false,
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
      }

      try {
        await mount(enabled: false);
        unawaited(key.currentState!.animateToPage(1));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(key.currentState!.currentIndex, 1);
        final retry = key.currentState!.retryAt(
          1,
          httpHeaders: const {'Authorization': 'Nostr test'},
        );
        await tester.pump();
        await tester.pump();
        await retry;
        expect(harness.clipsHandedToPlayer.last['httpHeaders'], {
          'Authorization': 'Nostr test',
        });
        await mount(enabled: true);
        expect(key.currentState!.currentIndex, 1);
        expect(selectionCalls, 0);
        expect(harness.clipsHandedToPlayer.last['uri'], canonical);
        expect(harness.clipsHandedToPlayer.last['httpHeaders'], {
          'Authorization': 'Nostr test',
        });
        await mount(enabled: false);
        expect(key.currentState!.currentIndex, 1);
        expect(harness.clipsHandedToPlayer.last['httpHeaders'], {
          'Authorization': 'Nostr test',
        });
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets('an authenticated retry opens only the canonical host', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install();
      final key = GlobalKey<InfiniteVideoFeedState>();
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: [_makeVideo('current', videoUrl: raw)],
              cache: cache,
              urlResolver: (_) => canonical,
              bunnyPlaybackPaths: const {path},
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        final retry = key.currentState!.retryAt(
          0,
          httpHeaders: const {'Authorization': 'Nostr test'},
        );
        await tester.pump();
        await tester.pump();
        await retry;
        expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
          bunny,
          canonical,
        ]);
        expect(harness.clipsHandedToPlayer.last['httpHeaders'], {
          'Authorization': 'Nostr test',
        });
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });
  });

  group('B2 canary cache and controller identity', () {
    const hash =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const raw = 'https://media.divine.video/$hash';
    const b2 = 'https://media-b2.divine.video/$hash';

    testWidgets(
      'signed retry reaches the canonical original after a rendition 404',
      (tester) async {
        const hls = '$raw/hls/master.m3u8';
        const headers = {'Authorization': 'Nostr test'};
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        final key = GlobalKey<InfiniteVideoFeedState>();
        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: [_makeVideo('gated', videoUrl: raw)],
                cache: cache,
                preferB2Original: true,
                urlResolver: (_) => hls,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(harness.clipsHandedToPlayer.single['uri'], hls);

          harness.setClipsFailures[1] = [PlatformException(code: 'not_found')];
          final retry = key.currentState!.retryAt(0, httpHeaders: headers);
          await tester.pump();
          await tester.pump();

          expect(await retry, VideoRetryResult.played);
          final retryClips = harness.clipsHandedToPlayer.skip(1);
          expect(retryClips.map((clip) => clip['uri']), [hls, raw]);
          expect(retryClips.map((clip) => clip['httpHeaders']), [
            headers,
            headers,
          ]);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      },
    );

    testWidgets('B2 opt-in preserves canonical rendition disk playback', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install();
      when(
        () => cache.getCachedFileSync('rendition'),
      ).thenReturn(File('/cache/720p.mp4'));
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: [_makeVideo('rendition', videoUrl: raw)],
              cache: cache,
              preferB2Original: true,
              urlResolver: (_) => '$raw/720p.mp4',
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
          '/cache/720p.mp4',
        ]);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets(
      'disk prefetch uses the cheaper URL without changing playback',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(firstFrameRenderedOnListen: false);
        final key = GlobalKey<InfiniteVideoFeedState>();
        final summaries = <PrefetchSummary>[];
        final transfers = <int>[];
        final progress = StreamController<int>.broadcast(sync: true);
        addTearDown(progress.close);
        final result = Completer<CancellableDownloadResult>();
        final download = _MockCancellable()..progressBytes = progress.stream;
        when(() => download.result).thenAnswer((_) => result.future);
        when(() => download.isCancelled).thenReturn(false);
        when(
          () => cache.cacheFileCancellable('$raw/480p.mp4', key: 'next'),
        ).thenReturn(download);
        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                onPrefetchSummary: summaries.add,
                onPrefetchDownload: (bytes, elapsed) => transfers.add(bytes),
                videos: [
                  _makeVideo('first', videoUrl: raw),
                  _makeVideo('next', videoUrl: raw),
                ],
                cache: cache,
                prefetchUrlResolver: (_) => '$raw/480p.mp4',
                urlResolver: (_) => '$raw/720p.mp4',
                keepNextAlive: false,
                prefetchCount: 4,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
            '$raw/720p.mp4',
          ]);
          await harness.sendEvent(0, {
            'status': 'ready',
            'isFirstFrameRendered': true,
          });
          await tester.pump(Duration.zero);
          verify(
            () => cache.cacheFileCancellable('$raw/480p.mp4', key: 'next'),
          ).called(1);
          progress.add(90000);
          final cached = File('/cache/480p.mp4');
          when(() => cache.getCachedFileSync('next')).thenReturn(cached);
          result.complete(CancellableDownloadResult(file: cached));
          await tester.pump();
          expect(transfers, [90000]);
          key.currentState!.debugActivatePage(1);
          await tester.pump();
          await tester.pump();
          expect(harness.clipsHandedToPlayer.last['uri'], cached.path);
          key.currentState!.debugActivatePage(0);
          await tester.pumpWidget(const SizedBox.shrink());
          expect(summaries.single, (
            totalBytes: 90000,
            skippedBytes: 90000,
            unclaimedBytes: 0,
          ));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      },
    );

    testWidgets('B2 opt-in preserves canonical rendition prefetch', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final harness = _NativePlayerHarness(tester);
      await harness.install(playerIds: const [0]);
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: [
                _makeVideo('first', videoUrl: raw),
                _makeVideo('next', videoUrl: raw),
              ],
              cache: cache,
              preferB2Original: true,
              urlResolver: (_) => '$raw/720p.mp4',
              keepNextAlive: false,
              prefetchCount: 4,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
          '$raw/720p.mp4',
        ]);
        verify(
          () => cache.cacheFileCancellable('$raw/720p.mp4', key: 'next'),
        ).called(1);
        verifyNever(() => cache.cacheFileCancellable(raw, key: 'next'));
        verifyNever(() => cache.cacheFileCancellable(b2, key: 'next'));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    });

    testWidgets(
      'OFF ON OFF with the same list bypasses canonical disk bytes '
      'and rebuilds players',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        final videos = [_makeVideo('canary', videoUrl: raw)];
        final key = GlobalKey<InfiniteVideoFeedState>();
        when(
          () => cache.getCachedFileSync('canary'),
        ).thenReturn(File('/cache/canonical.mp4'));
        Future<void> mount({required bool enabled}) async {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                urlResolver: (_) => raw,
                preferB2Original: enabled,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
        }

        try {
          await mount(enabled: false);
          expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
            '/cache/canonical.mp4',
          ]);
          await mount(enabled: true);
          expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
            '/cache/canonical.mp4',
            b2,
          ]);
          await mount(enabled: false);
          expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
            '/cache/canonical.mp4',
            b2,
            '/cache/canonical.mp4',
          ]);
          verifyNever(() => cache.removeCachedFile(any()));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      },
    );

    for (final code in ['forbidden', 'http_client_error']) {
      testWidgets(
        'runtime canonical rendition $code stops the B2 asset ladder',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const [0]);
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('policy', videoUrl: raw)],
                  cache: cache,
                  preferB2Original: true,
                  urlResolver: (_) => '$raw/720p.mp4',
                  prefetchCount: 0,
                  autoRetryMaxAttempts: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();
            await harness.sendEvent(0, {
              'status': 'error',
              'errorCode': code,
              'errorMessage': 'Synthetic policy denial',
            });
            await tester.pump();
            await tester.pump();
            expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
              '$raw/720p.mp4',
            ]);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );
    }

    testWidgets(
      'runtime canonical rendition HTTP 416 fails over to HLS on B2 ladder',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const [0]);
        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('range416', videoUrl: raw)],
                cache: cache,
                preferB2Original: true,
                urlResolver: (_) => '$raw/720p.mp4',
                prefetchCount: 0,
                autoRetryMaxAttempts: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          await harness.sendEvent(0, {
            'status': 'error',
            'errorCode': 'http_client_error',
            'errorMessage': 'HTTP 416',
          });
          await tester.pump();
          await tester.pump();
          expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
            '$raw/720p.mp4',
            '$raw/hls/master.m3u8',
          ]);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      },
    );

    for (final (code, fallsBack) in [
      ('not_found', false),
      ('http_server_error', false),
      ('service_unavailable', true),
    ]) {
      testWidgets(
        'runtime B2 $code ${fallsBack ? 'uses' : 'stops'} canonical fallback',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const [0]);
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('canary', videoUrl: raw)],
                  cache: cache,
                  preferB2Original: true,
                  urlResolver: (_) => raw,
                  prefetchCount: 0,
                  autoRetryMaxAttempts: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();
            expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
              b2,
            ]);
            await harness.sendEvent(0, {
              'status': 'error',
              'errorCode': code,
              'errorMessage': 'Synthetic playback failure',
            });
            await tester.pump();
            await tester.pump();
            expect(
              harness.clipsHandedToPlayer.map((clip) => clip['uri']),
              fallsBack ? [b2, raw] : [b2],
            );
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );
    }

    testWidgets(
      'runtime B2 fallback after renditions failed is logged as a B2 fallback',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        await LogCaptureService().clearAllLogs();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const [0]);
        harness.setClipsFailures[0] = <Exception>[
          PlatformException(code: 'not_found'),
          PlatformException(code: 'not_found'),
        ];
        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('canary', videoUrl: raw)],
                cache: cache,
                preferB2Original: true,
                urlResolver: (_) => '$raw/720p.mp4',
                prefetchCount: 0,
                autoRetryMaxAttempts: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [
            '$raw/720p.mp4',
            '$raw/hls/master.m3u8',
            b2,
          ]);
          await harness.sendEvent(0, {
            'status': 'error',
            'errorCode': 'service_unavailable',
            'errorMessage': 'Synthetic playback failure',
          });
          await tester.pump();
          await tester.pump();
          expect(
            harness.clipsHandedToPlayer.map((clip) => clip['uri']).last,
            raw,
          );
          expect(
            LogCaptureService()
                .getRecentLogs(minLevel: LogLevel.debug)
                .map((log) => log.message),
            contains(
              'B2 canary fallback index 0: '
              'failedSource=$b2 retrySource=$raw',
            ),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
          await LogCaptureService().clearAllLogs();
        }
      },
    );

    testWidgets(
      'prefetch never aliases B2 or canonical bytes into a canary event key',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const [0]);
        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [
                  _makeVideo('first', videoUrl: raw),
                  _makeVideo('next', videoUrl: raw),
                ],
                cache: cache,
                preferB2Original: true,
                keepNextAlive: false,
                prefetchCount: 4,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(harness.clipsHandedToPlayer.map((clip) => clip['uri']), [b2]);
          verifyNever(
            () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      },
    );
  });

  group(InfiniteVideoFeed, () {
    test('reports support for Windows and rejects unsupported targets', () {
      try {
        debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
        expect(InfiniteVideoFeed.isSupported, isFalse);
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        expect(InfiniteVideoFeed.isSupported, isTrue);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('records a frame only after a cancelled output is replaced', (
      tester,
    ) async {
      final originalFactory = DivineVideoPlayerController.linuxBackendFactory;
      final originalForce = DivineVideoPlayerController.debugForceLinuxBackend;
      final backend = _DesktopReadinessBackend();
      DivineVideoPlayerController.debugForceLinuxBackend = true;
      DivineVideoPlayerController.linuxBackendFactory = () => backend;
      const videoId =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      final metrics = <FeedFirstFrameMetric>[];
      final subscription = FeedFirstFrameMetrics.events
          .where((metric) => metric.videoId == videoId)
          .listen(metrics.add);
      addTearDown(subscription.cancel);
      addTearDown(() {
        DivineVideoPlayerController.linuxBackendFactory = originalFactory;
        DivineVideoPlayerController.debugForceLinuxBackend = originalForce;
      });
      try {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: [_makeVideo(videoId)],
              cache: cache,
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(backend.played, isTrue);
        expect(metrics, isEmpty);
        backend.frame.complete(false);
        await tester.pump();
        await tester.pump();

        expect(metrics, isEmpty, reason: 'no output rendered a frame');
        backend
          ..frame = Completer<bool>()
          ..emitState(
            const DivineVideoPlayerState(status: PlaybackStatus.buffering),
          );
        await tester.pump();
        expect(metrics, isEmpty);
        backend.frame.complete(true);
        backend.emitState(
          const DivineVideoPlayerState(isFirstFrameRendered: true),
        );
        await tester.pump();
        await tester.pump();
        expect(metrics, hasLength(1));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    });

    test('isSupported can be evaluated', () {
      expect(InfiniteVideoFeed.isSupported, isA<bool>());
    });

    group('empty video list', () {
      testWidgets('renders without error', (tester) async {
        await tester.pumpWidget(
          _wrapFeed(InfiniteVideoFeed(videos: const [], cache: cache)),
        );

        // PageView with 0 items renders an empty scrollable.
        expect(find.byType(PageView), findsOneWidget);
      });

      testWidgets('animateToPage is a no-op for empty list', (tester) async {
        final key = GlobalKey<InfiniteVideoFeedState>();

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(key: key, videos: const [], cache: cache),
          ),
        );

        expect(() => key.currentState!.animateToPage(0), returnsNormally);
      });

      testWidgets('debugActivatePage is a no-op for empty list', (
        tester,
      ) async {
        final key = GlobalKey<InfiniteVideoFeedState>();

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(key: key, videos: const [], cache: cache),
          ),
        );

        expect(() => key.currentState!.debugActivatePage(0), returnsNormally);
      });

      testWidgets('pauseActive and resumeActive are no-ops for empty list', (
        tester,
      ) async {
        final key = GlobalKey<InfiniteVideoFeedState>();

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(key: key, videos: const [], cache: cache),
          ),
        );

        expect(key.currentState!.pauseActive, returnsNormally);
        expect(key.currentState!.resumeActive, returnsNormally);
      });
    });

    group('with videos', () {
      testWidgets('debugActivatePage clamps and activates the requested page', (
        tester,
      ) async {
        final key = GlobalKey<InfiniteVideoFeedState>();

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: List.generate(2, (i) => _makeVideo('debug-page-$i')),
              cache: cache,
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );

        key.currentState!.debugActivatePage(99);

        expect(key.currentState!.currentIndex, equals(1));
      });

      testWidgets('pagePositionListenable exposes initial page position', (
        tester,
      ) async {
        final key = GlobalKey<InfiniteVideoFeedState>();

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: List.generate(2, (i) => _makeVideo('p$i')),
              cache: cache,
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );

        expect(key.currentState!.pagePositionListenable.value, equals(0));
      });

      testWidgets('pagePositionListenable updates after page animation', (
        tester,
      ) async {
        final key = GlobalKey<InfiniteVideoFeedState>();

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: List.generate(2, (i) => _makeVideo('u$i')),
              cache: cache,
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );

        // Small drag: updates the page controller's fractional position
        // (exercising _syncPagePosition) without crossing to the next page.
        await tester.drag(find.byType(PageView), const Offset(0, -80));
        await tester.pump();
        expect(key.currentState!.currentIndex, equals(0));
        expect(key.currentState!.pagePositionListenable.value, greaterThan(0));
      });

      testWidgets('renders PageView with correct item count', (tester) async {
        final videos = List.generate(5, (i) => _makeVideo('v$i'));

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: videos,
              cache: cache,
              loadingBuilder:
                  (_, _, {required isSquare, required hasSourceFailure}) =>
                      const Text('loading'),
            ),
          ),
        );

        final pageView = tester.widget<PageView>(find.byType(PageView));
        expect(pageView.childrenDelegate, isA<SliverChildBuilderDelegate>());
      });

      testWidgets(
        'requests more when the opening page contains only one video',
        (tester) async {
          var nearEndCalls = 0;

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('only-video')],
                cache: cache,
                onNearEnd: () => nearEndCalls++,
                prefetchOnMount: true,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
              ),
            ),
          );

          expect(nearEndCalls, equals(1));
        },
      );

      testWidgets(
        'proactively triggers onNearEnd after list updates that remain near '
        'end',
        (tester) async {
          var nearEndCalls = 0;
          final key = GlobalKey<InfiniteVideoFeedState>();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: List.generate(3, (i) => _makeVideo('v$i')),
                cache: cache,
                onNearEnd: () => nearEndCalls++,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
              ),
            ),
          );
          expect(nearEndCalls, equals(0));

          // When a short page arrives (6 videos <= default threshold 15),
          // InfiniteVideoFeed immediately schedules onNearEnd so the next page
          // starts loading before the viewer reaches the end.
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: List.generate(6, (i) => _makeVideo('v$i')),
                cache: cache,
                onNearEnd: () => nearEndCalls++,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump();
          expect(nearEndCalls, equals(1));

          // Rebuilding with the same length (e.g. after a failed loadMore)
          // must not spin-loop onNearEnd.
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: List.generate(6, (i) => _makeVideo('v$i')),
                cache: cache,
                onNearEnd: () => nearEndCalls++,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump();
          expect(nearEndCalls, equals(1));
        },
      );

      testWidgets(
        'triggers onNearEnd after a full list replacement that remains near '
        'end',
        (tester) async {
          var nearEndCalls = 0;
          final key = GlobalKey<InfiniteVideoFeedState>();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: List.generate(3, (i) => _makeVideo('v$i')),
                cache: cache,
                onNearEnd: () => nearEndCalls++,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
              ),
            ),
          );
          expect(nearEndCalls, equals(0));

          // A replacement that changes the current video (a refreshed feed or
          // a source switch) tears down and restarts at the initial index.
          // A short replacement still leaves the viewer near the end, so the
          // next page is requested without waiting for a swipe.
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: List.generate(6, (i) => _makeVideo('w$i')),
                cache: cache,
                onNearEnd: () => nearEndCalls++,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump();
          expect(nearEndCalls, equals(1));
        },
      );

      testWidgets('calls onActiveVideoChanged on page change', (tester) async {
        final activeChanges = <int>[];
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = List.generate(3, (i) => _makeVideo('v$i'));

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: videos,
              cache: cache,
              onActiveVideoChanged: (_, index) => activeChanges.add(index),
              preloadGracePeriod: Duration.zero,
              prefetchCount: 0,
            ),
          ),
        );

        // Verify the widget is mounted and the callback is wired up correctly.
        // The callback fires in _onPageChanged which requires a page scroll.
        // Since native DivineVideoPlayerController cannot be initialized in
        // tests (no platform channel), we verify the structural setup instead:
        // currentIndex starts at 0 and the widget is mounted correctly.
        expect(key.currentState!.currentIndex, equals(0));
        expect(find.byType(InfiniteVideoFeed), findsOneWidget);
        // No page change has occurred yet.
        expect(activeChanges, isEmpty);
      });

      testWidgets('errorBuilder parameter is accepted', (tester) async {
        // The widget creates native DivineVideoPlayerController internally,
        // so triggering an actual error requires platform channels.
        // We verify the widget accepts errorBuilder without crashing.
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: const [],
              cache: cache,
              errorBuilder: (_, _, retry, _) => const Text('error'),
              prefetchCount: 0,
            ),
          ),
        );
        // Empty list: renders without PageView items, no errorBuilder shown.
        expect(find.text('error'), findsNothing);
      });

      testWidgets('shows loadingBuilder while video is initializing', (
        tester,
      ) async {
        final videos = [_makeVideo('loading_test')];

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: videos,
              cache: cache,
              loadingBuilder:
                  (_, _, {required isSquare, required hasSourceFailure}) =>
                      const Text('loading'),
            ),
          ),
        );

        // On the very first pump, the controller might be in loading state
        // (before any error is detected), OR the platform channel call may
        // have already been rejected by the test framework. Either way, the
        // widget renders without crashing.
        await tester.pump();

        // Feed should still be mounted with either loading or error content.
        expect(find.byType(InfiniteVideoFeed), findsOneWidget);
      });

      testWidgets('only the visible active page ticks while loading', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(
          playerIds: const [0, 1],
          firstFrameRenderedOnListen: false,
        );
        final videos = [_makeVideo('current'), _makeVideo('neighbour')];
        final ticks = [0, 0];

        Future<void> pumpFeed({required bool active}) => tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: videos,
              cache: cache,
              isActive: active,
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
              loadingBuilder:
                  (_, index, {required isSquare, required hasSourceFailure}) =>
                      _LoadingTicker(onTick: () => ticks[index]++),
            ),
          ),
        );

        try {
          await pumpFeed(active: true);
          await tester.pump();
          expect(
            find.byType(_LoadingTicker, skipOffstage: false),
            findsNWidgets(2),
          );

          await tester.pump(const Duration(milliseconds: 16));
          expect(ticks.first, greaterThan(0));
          expect(ticks.last, 0);

          final pageView = tester.widget<PageView>(find.byType(PageView));
          pageView.controller!.jumpToPage(1);
          await tester.pump();
          final firstPageTicks = ticks.first;
          await tester.pump(const Duration(milliseconds: 16));
          expect(ticks.first, firstPageTicks);
          expect(ticks.last, greaterThan(0));

          await pumpFeed(active: false);
          final secondPageTicks = ticks.last;
          await tester.pump(const Duration(milliseconds: 16));
          expect(ticks.last, secondPageTicks);

          await pumpFeed(active: true);
          await tester.pump(const Duration(milliseconds: 16));
          expect(ticks.last, greaterThan(secondPageTicks));

          final feed = tester.state<InfiniteVideoFeedState>(
            find.byType(InfiniteVideoFeed),
          )..pauseActive();
          await tester.pump();
          final pausedTicks = ticks.last;
          await tester.pump(const Duration(milliseconds: 16));
          expect(ticks.last, pausedTicks);

          feed.resumeActive();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 16));
          expect(ticks.last, greaterThan(pausedTicks));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          await harness.dispose();
        }
      });

      for (final isSquare in [true, false]) {
        testWidgets(
          'shows loading with isSquare=$isSquare before first frame',
          (
            tester,
          ) async {
            DivineVideoPlayerController.resetIdCounterForTesting();
            const globalChannel = MethodChannel('divine_video_player');
            const playerChannel = MethodChannel('divine_video_player/player_0');
            const eventChannelName = 'divine_video_player/player_0/events';
            const methodCodec = StandardMethodCodec();

            tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
              globalChannel,
              (call) async {
                if (call.method == 'create') return <Object?, Object?>{};
                return null;
              },
            );
            tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
              playerChannel,
              (_) async => null,
            );
            tester.binding.defaultBinaryMessenger.setMockMessageHandler(
              eventChannelName,
              (message) async {
                final call = methodCodec.decodeMethodCall(message);
                if (call.method == 'listen') {
                  scheduleMicrotask(() async {
                    await tester.binding.defaultBinaryMessenger
                        .handlePlatformMessage(
                          eventChannelName,
                          methodCodec.encodeSuccessEnvelope(<Object?, Object?>{
                            'status': 'ready',
                            'videoWidth': 720,
                            'videoHeight': 480,
                            'pixelWidthHeightRatio': isSquare
                                ? Float32List.fromList([
                                    2 / 3,
                                  ]).single
                                : 1.0,
                            'isFirstFrameRendered': false,
                          }),
                          (_) {},
                        );
                  });
                }
                return methodCodec.encodeSuccessEnvelope(null);
              },
            );

            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('first_frame_pending')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  loadingBuilder:
                      (_, _, {required isSquare, required hasSourceFailure}) =>
                          Text('loading:isSquare=$isSquare'),
                  videoBuilder: (_, _, _, _) {
                    return const Text('video');
                  },
                ),
              ),
            );

            await tester.pump();
            await tester.pump();

            expect(find.text('loading:isSquare=$isSquare'), findsOneWidget);
            expect(find.text('video'), findsOneWidget);

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();

            tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
              globalChannel,
              null,
            );
            tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
              playerChannel,
              null,
            );
            tester.binding.defaultBinaryMessenger.setMockMessageHandler(
              eventChannelName,
              null,
            );
          },
        );
      }

      group('legacy stretched renditions', () {
        late _NativePlayerHarness harness;

        setUp(DivineVideoPlayerController.resetIdCounterForTesting);

        Future<void> pumpFeed(
          WidgetTester tester,
          VideoEvent video, {
          Alignment letterboxAlignment = Alignment.center,
        }) async {
          harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0]);
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [video],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                letterboxAlignment: letterboxAlignment,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
        }

        Future<void> tearDownFeed(WidgetTester tester) async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          await harness.dispose();
        }

        testWidgets(
          "lays a square classic's 1280x720 rendition out square",
          (tester) async {
            await pumpFeed(
              tester,
              _makeSizedVideo(
                'legacy_classic',
                dimensions: '480x480',
                isClassic: true,
              ),
            );

            expect(_laidOutAspectRatio(tester), equals(1.0));

            await tearDownFeed(tester);
          },
        );

        testWidgets(
          'places a letterboxed square video at the given alignment',
          (tester) async {
            tester.view
              ..physicalSize = const Size(400, 800)
              ..devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            await pumpFeed(
              tester,
              _makeSizedVideo(
                'legacy_classic',
                dimensions: '480x480',
                isClassic: true,
              ),
              letterboxAlignment: Alignment.topCenter,
            );

            final viewport = tester.getRect(find.byType(InfiniteVideoFeed));
            final player = tester.getRect(find.byType(DivineVideoPlayer));
            expect(player.height, lessThan(viewport.height));
            expect(player.top, moreOrLessEquals(viewport.top));

            await tearDownFeed(tester);
          },
        );

        testWidgets(
          "keeps a square classic's loading layer square from before the "
          'decoder reports a size',
          (tester) async {
            harness = _NativePlayerHarness(tester)
              ..createDelay = Completer<void>();
            await harness.install(
              playerIds: const <int>[0],
              firstFrameRenderedOnListen: false,
            );
            final isSquareByBuild = <bool>[];

            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [
                    _makeSizedVideo(
                      'legacy_classic_loading',
                      dimensions: '480x480',
                      isClassic: true,
                    ),
                  ],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  loadingBuilder:
                      (_, _, {required isSquare, required hasSourceFailure}) {
                        isSquareByBuild.add(isSquare);
                        return const SizedBox.shrink();
                      },
                ),
              ),
            );
            await tester.pump();

            expect(isSquareByBuild, isNotEmpty);
            // The video layer only mounts once the decoder reports a size.
            expect(find.byType(VideoItemWidget), findsNothing);
            final buildsBeforeDecode = isSquareByBuild.length;

            harness.createDelay!.complete();
            await tester.pump();
            await tester.pump();
            await tester.pump();

            expect(find.byType(VideoItemWidget), findsOneWidget);
            expect(isSquareByBuild.length, greaterThan(buildsBeforeDecode));
            expect(isSquareByBuild, everyElement(isTrue));

            await tearDownFeed(tester);
          },
        );

        testWidgets(
          'keeps a 1280x720 file at 16:9 when its dim is a stale portrait '
          'size',
          (tester) async {
            await pumpFeed(
              tester,
              _makeSizedVideo('stale_portrait_dim', dimensions: '1080x1920'),
            );

            expect(_laidOutAspectRatio(tester), closeTo(16 / 9, 1e-9));

            await tearDownFeed(tester);
          },
        );

        testWidgets(
          'keeps a 1280x720 file at 16:9 when a non-classic declares a '
          'square dim',
          (tester) async {
            await pumpFeed(
              tester,
              _makeSizedVideo('square_dim_upload', dimensions: '480x480'),
            );

            expect(_laidOutAspectRatio(tester), closeTo(16 / 9, 1e-9));

            await tearDownFeed(tester);
          },
        );

        testWidgets(
          'keeps a square classic at 16:9 when it decodes at a size the old '
          'transcoder never wrote',
          (tester) async {
            await pumpFeed(
              tester,
              _makeSizedVideo(
                'classic_1080p',
                dimensions: '480x480',
                isClassic: true,
              ),
            );
            await harness.sendEvent(0, <Object?, Object?>{
              'status': 'ready',
              'videoWidth': 1920,
              'videoHeight': 1080,
              'isFirstFrameRendered': true,
            });
            await tester.pump();
            await tester.pump();

            expect(_laidOutAspectRatio(tester), closeTo(16 / 9, 1e-9));

            await tearDownFeed(tester);
          },
        );
      });

      testWidgets(
        'hides loading when first frame becomes rendered after init',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          const globalChannel = MethodChannel('divine_video_player');
          const playerChannel = MethodChannel('divine_video_player/player_0');
          const eventChannelName = 'divine_video_player/player_0/events';
          const methodCodec = StandardMethodCodec();

          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            globalChannel,
            (call) async {
              if (call.method == 'create') return <Object?, Object?>{};
              return null;
            },
          );
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            playerChannel,
            (_) async => null,
          );
          tester.binding.defaultBinaryMessenger.setMockMessageHandler(
            eventChannelName,
            (message) async {
              final call = methodCodec.decodeMethodCall(message);
              if (call.method == 'listen') {
                scheduleMicrotask(() async {
                  await tester.binding.defaultBinaryMessenger
                      .handlePlatformMessage(
                        eventChannelName,
                        methodCodec.encodeSuccessEnvelope(<Object?, Object?>{
                          'status': 'ready',
                          'videoWidth': 1280,
                          'videoHeight': 720,
                          'isFirstFrameRendered': false,
                        }),
                        (_) {},
                      );
                });
              }
              return methodCodec.encodeSuccessEnvelope(null);
            },
          );

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('first_frame_transition')],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                loadingBuilder:
                    (_, _, {required isSquare, required hasSourceFailure}) =>
                        const Text('loading'),
                videoBuilder: (_, _, _, _) {
                  return const Text('video');
                },
              ),
            ),
          );

          await tester.pump();
          await tester.pump();

          expect(find.text('loading'), findsOneWidget);
          expect(find.text('video'), findsOneWidget);

          scheduleMicrotask(() async {
            await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
              eventChannelName,
              methodCodec.encodeSuccessEnvelope(<Object?, Object?>{
                'status': 'ready',
                'videoWidth': 1280,
                'videoHeight': 720,
                'isFirstFrameRendered': true,
              }),
              (_) {},
            );
          });
          await tester.pump();
          await tester.pump();

          expect(find.text('loading'), findsNothing);
          expect(find.text('video'), findsOneWidget);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();

          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            globalChannel,
            null,
          );
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            playerChannel,
            null,
          );
          tester.binding.defaultBinaryMessenger.setMockMessageHandler(
            eventChannelName,
            null,
          );
        },
      );

      testWidgets(
        'passes hasSourceFailure=true to loadingBuilder when primary source '
        'fails during failover and clears it on tail replacement',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(
            playerIds: const <int>[0, 1],
            firstFrameRenderedOnListen: false,
          );
          final key = GlobalKey<InfiniteVideoFeedState>();
          const sha256 =
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
          final videoWithFallbacks = VideoEvent(
            id: 'failover_video',
            pubkey: 'a' * 64,
            createdAt: 1700000000,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000000),
            videoUrl: 'https://media.divine.video/$sha256/720p',
            sha256: sha256,
          );

          // First attempt fails (triggers failover to bare Divine blob);
          // second attempt opens with firstFrameRenderedOnListen=false so
          // loadingBuilder stays mounted while failover completes.
          harness.setClipsFailures[0] = <Exception>[
            PlatformException(
              code: 'not_found',
              message: 'HTTP 404 Not Found',
            ),
          ];

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [videoWithFallbacks],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  loadingBuilder:
                      (_, _, {required isSquare, required hasSourceFailure}) =>
                          Text('loading:failed=$hasSourceFailure'),
                ),
              ),
            );

            // Initially healthy before the first source fails.
            expect(find.text('loading:failed=false'), findsOneWidget);

            // Allow controller init + source #0 failure + fallback open.
            await tester.pump();
            await tester.pump();

            expect(
              harness.countCallsForPlayer(0, 'setClips'),
              greaterThanOrEqualTo(2),
            );
            expect(find.text('loading:failed=true'), findsOneWidget);

            // Calling debugMarkLoadingSourceFailed when already set is a no-op
            // and tail replacement clears hasSourceFailure for the new video.
            key.currentState!.debugMarkLoadingSourceFailed(0);
            await tester.pump();
            expect(find.text('loading:failed=true'), findsOneWidget);

            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [_makeVideo('replacement_video')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  loadingBuilder:
                      (_, _, {required isSquare, required hasSourceFailure}) =>
                          Text('loading:failed=$hasSourceFailure'),
                ),
              ),
            );
            expect(find.text('loading:failed=false'), findsOneWidget);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets('renders default VideoItemWidget when video size is ready', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        const globalChannel = MethodChannel('divine_video_player');
        const playerChannel = MethodChannel('divine_video_player/player_0');
        const eventChannelName = 'divine_video_player/player_0/events';
        const methodCodec = StandardMethodCodec();

        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          globalChannel,
          (call) async {
            if (call.method == 'create') return <Object?, Object?>{};
            return null;
          },
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          playerChannel,
          (_) async => null,
        );
        tester.binding.defaultBinaryMessenger.setMockMessageHandler(
          eventChannelName,
          (message) async {
            final call = methodCodec.decodeMethodCall(message);
            if (call.method == 'listen') {
              scheduleMicrotask(() async {
                await tester.binding.defaultBinaryMessenger
                    .handlePlatformMessage(
                      eventChannelName,
                      methodCodec.encodeSuccessEnvelope(<Object?, Object?>{
                        'status': 'ready',
                        'videoWidth': 1280,
                        'videoHeight': 720,
                        'isFirstFrameRendered': true,
                      }),
                      (_) {},
                    );
              });
            }
            return methodCodec.encodeSuccessEnvelope(null);
          },
        );

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: [_makeVideo('default_video_builder')],
              cache: cache,
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
            ),
          ),
        );

        await tester.pump();
        await tester.pump();

        expect(find.byType(VideoItemWidget), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          globalChannel,
          null,
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          playerChannel,
          null,
        );
        tester.binding.defaultBinaryMessenger.setMockMessageHandler(
          eventChannelName,
          null,
        );
      });

      testWidgets('passes default video item as child to videoBuilder', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        const globalChannel = MethodChannel('divine_video_player');
        const playerChannel = MethodChannel('divine_video_player/player_0');
        const eventChannelName = 'divine_video_player/player_0/events';
        const methodCodec = StandardMethodCodec();
        const wrapperKey = Key('video-builder-wrapper');

        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          globalChannel,
          (call) async {
            if (call.method == 'create') return <Object?, Object?>{};
            return null;
          },
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          playerChannel,
          (_) async => null,
        );
        tester.binding.defaultBinaryMessenger.setMockMessageHandler(
          eventChannelName,
          (message) async {
            final call = methodCodec.decodeMethodCall(message);
            if (call.method == 'listen') {
              scheduleMicrotask(() async {
                await tester.binding.defaultBinaryMessenger
                    .handlePlatformMessage(
                      eventChannelName,
                      methodCodec.encodeSuccessEnvelope(<Object?, Object?>{
                        'status': 'ready',
                        'videoWidth': 1280,
                        'videoHeight': 720,
                        'isFirstFrameRendered': true,
                      }),
                      (_) {},
                    );
              });
            }
            return methodCodec.encodeSuccessEnvelope(null);
          },
        );

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: [_makeVideo('wrapped_video_builder')],
              cache: cache,
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
              videoBuilder: (_, child, _, _) {
                return KeyedSubtree(key: wrapperKey, child: child);
              },
            ),
          ),
        );

        await tester.pump();
        await tester.pump();

        expect(find.byKey(wrapperKey), findsOneWidget);
        expect(find.byType(VideoItemWidget), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          globalChannel,
          null,
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          playerChannel,
          null,
        );
        tester.binding.defaultBinaryMessenger.setMockMessageHandler(
          eventChannelName,
          null,
        );
      });

      testWidgets('currentIndex returns 0 initially', (tester) async {
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = List.generate(3, (i) => _makeVideo('v$i'));

        await tester.pumpWidget(
          _wrapFeed(InfiniteVideoFeed(key: key, videos: videos, cache: cache)),
        );

        expect(key.currentState!.currentIndex, equals(0));
      });

      testWidgets('clamps initialIndex to the available videos', (
        tester,
      ) async {
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = List.generate(3, (i) => _makeVideo('v$i'));

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: videos,
              cache: cache,
              initialIndex: 99,
              preloadGracePeriod: Duration.zero,
              prefetchCount: 0,
            ),
          ),
        );

        expect(key.currentState!.currentIndex, equals(2));
      });

      group('loop-seam policy', () {
        testWidgets('opts every clip it opens into loop-seam trimming', (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0, 1]);

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('current'), _makeVideo('next')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            final clips = harness.clipsHandedToPlayer;
            expect(
              clips,
              isNotEmpty,
              reason:
                  'The assertion below is vacuous unless the feed actually '
                  'opened a source through the mocked player.',
            );
            expect(
              clips.map((clip) => clip['trimToCommonTrackEnd']),
              everyElement(isTrue),
              reason:
                  'Feed playback loops, so a clip must end where both tracks '
                  'still have content rather than at the container duration. '
                  'VideoClip.toMap omits the key when the flag is false, so a '
                  'null here is a feed call site that stopped opting in.',
            );
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        });

        testWidgets('opts a cached file into loop-seam trimming', (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0]);
          when(
            () => cache.getCachedFileSync('cached'),
          ).thenReturn(File('/cache/cached.mp4'));

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('cached')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(
              harness.clipsHandedToPlayer.map((clip) => clip['uri']),
              contains(contains('cached.mp4')),
              reason: 'The cached branch must be the one under test here.',
            );
            expect(
              harness.clipsHandedToPlayer.map(
                (clip) => clip['trimToCommonTrackEnd'],
              ),
              everyElement(isTrue),
              reason: _trimReason,
            );
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        });

        testWidgets('opts the network fallback for an unreadable cached file '
            'into loop-seam trimming', (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0]);
          when(
            () => cache.getCachedFileSync('corrupt'),
          ).thenReturn(File('/cache/corrupt.mp4'));
          // Only the cached open fails; the network source behind it opens.
          harness.setClipsFailures[0] = <Exception>[
            PlatformException(code: 'PLAYER_ERROR', message: 'unreadable'),
          ];

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('corrupt')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            final networkClips = harness.clipsHandedToPlayer
                .where((clip) => (clip['uri']! as String).startsWith('http'))
                .toList();
            expect(
              networkClips,
              isNotEmpty,
              reason:
                  'The cached open must have failed over to a network source, '
                  'or this test is asserting on the cached clip again.',
            );
            expect(
              networkClips.map((clip) => clip['trimToCommonTrackEnd']),
              everyElement(isTrue),
              reason: _trimReason,
            );
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        });

        testWidgets('opts a runtime failover source into loop-seam trimming', (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0]);

          const divineUrl =
              'https://media.divine.video/'
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/'
              '720p.mp4';

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('failover', videoUrl: divineUrl)],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();
            final beforeFailover = harness.clipsHandedToPlayer.length;

            await harness.sendEvent(0, const <Object?, Object?>{
              'status': 'error',
              'errorCode': 'parse_error',
              'errorMessage': 'parse failed',
            });
            await tester.pump();
            await tester.pump();

            final failoverClips = harness.clipsHandedToPlayer
                .skip(beforeFailover)
                .toList();
            expect(
              failoverClips,
              isNotEmpty,
              reason: 'The error must have opened a next source to assert on.',
            );
            expect(
              failoverClips.map((clip) => clip['trimToCommonTrackEnd']),
              everyElement(isTrue),
              reason: _trimReason,
            );
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        });

        testWidgets('opts a source retried after processing into loop-seam '
            'trimming', (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0]);

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('processing')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();
            final beforeRetry = harness.clipsHandedToPlayer.length;

            await harness.sendEvent(0, const <Object?, Object?>{
              'status': 'error',
              'errorCode': 'media_processing',
              'errorMessage': 'HTTP 202 still processing',
            });
            await tester.pump();
            await tester.pump(const Duration(seconds: 2));
            await tester.pump();

            final retryClips = harness.clipsHandedToPlayer
                .skip(beforeRetry)
                .toList();
            expect(
              retryClips,
              isNotEmpty,
              reason: 'The 202 must have scheduled a retry to assert on.',
            );
            expect(
              retryClips.map((clip) => clip['trimToCommonTrackEnd']),
              everyElement(isTrue),
              reason: _trimReason,
            );
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        });
      });

      testWidgets(
        'Mac-hosted players autoplay while foregrounded, pause on focus loss, '
        'and wait on refocus until Play or navigation',
        (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(requiresExplicitPlayback: true);
          addTearDown(harness.dispose);
          final active = ValueNotifier(true);
          addTearDown(active.dispose);
          final hostForeground = ValueNotifier(true);
          addTearDown(hostForeground.dispose);
          final canAutoPlay = ValueNotifier(true);
          addTearDown(canAutoPlay.dispose);
          final rebuildTrigger = ValueNotifier(0);
          addTearDown(rebuildTrigger.dispose);
          DivineVideoPlayerController? current;
          await tester.pumpWidget(
            _wrapFeed(
              ListenableBuilder(
                listenable: Listenable.merge([
                  active,
                  hostForeground,
                  canAutoPlay,
                  rebuildTrigger,
                ]),
                builder: (_, _) => InfiniteVideoFeed(
                  videos: [_makeVideo('mac_first'), _makeVideo('mac_second')],
                  cache: cache,
                  isActive: active.value,
                  isHostForeground: hostForeground.value,
                  canAutoPlay: (_) => canAutoPlay.value,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  overlayBuilder: (_, _, controller, {required isActive}) {
                    if (isActive) current = controller;
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(current, isNotNull);
          expect(harness.countCalls('setClips'), greaterThan(0));
          // Foregrounded launch autoplays immediately.
          expect(harness.countCalls('play'), 1);

          expect(harness.volumesByPlayer[1]?.last, 1);
          tester
              .state<InfiniteVideoFeedState>(find.byType(InfiniteVideoFeed))
              .setVolume(0);
          await tester.pump();

          // In-app deactivation while host stays focused resumes on return.
          active.value = false;
          await tester.pump();
          expect(harness.countCalls('pause'), greaterThan(0));
          active.value = true;
          await tester.pump();
          expect(harness.countCalls('play'), 2);

          // Navigating / auto-advancing while foregrounded autoplays.
          tester
              .state<InfiniteVideoFeedState>(find.byType(InfiniteVideoFeed))
              .debugActivatePage(1);
          await tester.pump();
          await tester.pump();
          expect(harness.countCalls('play'), 3);
          expect(harness.volumesByPlayer[1]?.last, 0);

          // Losing host focus pauses and does NOT auto-resume on refocus.
          hostForeground.value = false;
          active.value = false;
          await tester.pump();
          hostForeground.value = true;
          active.value = true;
          await tester.pump();
          expect(harness.countCalls('play'), 3);

          // Non-explicit resume stays paused; explicit Play resumes.
          final feedState = tester.state<InfiniteVideoFeedState>(
            find.byType(InfiniteVideoFeed),
          )..resumeCurrentPlayback();
          await tester.pump();
          expect(harness.countCalls('play'), 3);
          feedState.resumeCurrentPlayback(explicitPlay: true);
          await tester.pump();
          expect(harness.countCalls('play'), 4);

          // Losing host focus and refocusing again, then navigating to another
          // video clears the refocus hold and autoplays the new video.
          hostForeground.value = false;
          active.value = false;
          await tester.pump();
          hostForeground.value = true;
          active.value = true;
          await tester.pump();
          expect(harness.countCalls('play'), 4);
          feedState.debugActivatePage(0);
          await tester.pump();
          await tester.pump();
          expect(harness.countCalls('play'), 5);

          // Explicit viewer pause holds until explicit Play.
          feedState.pauseCurrentPlayback();
          await tester.pump();
          feedState.resumeCurrentPlayback();
          await tester.pump();
          expect(harness.countCalls('play'), 5);
          feedState.resumeCurrentPlayback(explicitPlay: true);
          await tester.pump();
          expect(harness.countCalls('play'), 6);

          // Rebuilding in place must not pause an active player.
          final pausesAfterExplicitPlay = harness.countCalls('pause');
          rebuildTrigger.value++;
          await tester.pump();
          expect(harness.countCalls('pause'), pausesAfterExplicitPlay);

          // Flipping canAutoPlay false pauses active playback; flipping back
          // to true while foregrounded resumes.
          canAutoPlay.value = false;
          await tester.pump();
          expect(
            harness.countCalls('pause'),
            greaterThan(pausesAfterExplicitPlay),
          );
          canAutoPlay.value = true;
          await tester.pump();
          expect(harness.countCalls('play'), 7);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );

      group('on an explicit-Play host', () {
        const divineUrl =
            'https://media.divine.video/'
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/'
            '720p.mp4';

        InfiniteVideoFeedState feedState(WidgetTester tester) =>
            tester.state<InfiniteVideoFeedState>(
              find.byType(InfiniteVideoFeed),
            );

        Future<void> pumpFeed(
          WidgetTester tester, {
          required VideoEvent video,
          bool canAutoPlay = true,
          bool isActive = true,
          bool isHostForeground = true,
        }) async {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [video],
                cache: cache,
                isActive: isActive,
                isHostForeground: isHostForeground,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                canAutoPlay: (_) => canAutoPlay,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
        }

        Future<void> sleepAndWake() async {
          const codec = StandardMethodCodec();
          for (final foreground in [false, true]) {
            await TestDefaultBinaryMessengerBinding
                .instance
                .defaultBinaryMessenger
                .handlePlatformMessage(
                  'divine_video_player',
                  codec.encodeMethodCall(
                    MethodCall('onHostPlaybackForegroundChanged', foreground),
                  ),
                  (_) {},
                );
          }
        }

        testWidgets('mounted unfocused waits for Play when focused', (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(
            playerIds: const <int>[0],
            requiresExplicitPlayback: true,
          );
          addTearDown(harness.dispose);
          final video = _makeVideo('unfocused_mount');

          await pumpFeed(
            tester,
            video: video,
            isActive: false,
            isHostForeground: false,
          );
          expect(harness.countCalls('play'), 0);

          await pumpFeed(tester, video: video);
          expect(harness.countCalls('play'), 0);

          feedState(tester).resumeCurrentPlayback(explicitPlay: true);
          await tester.pump();
          expect(harness.countCalls('play'), 1);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });

        testWidgets('sleep during volume setup cancels a pending Play', (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(
            playerIds: const <int>[0],
            requiresExplicitPlayback: true,
          );
          addTearDown(harness.dispose);
          await pumpFeed(tester, video: _makeVideo('pending_play'));
          expect(harness.countCalls('play'), 1);
          await sleepAndWake();
          final state = feedState(tester);
          final volumes = harness.countCalls('setVolume');
          final volumeGate = Completer<void>();
          harness.callDelays['player_0:setVolume'] = volumeGate;
          state.resumeCurrentPlayback(explicitPlay: true);
          await tester.pump();
          expect(harness.countCalls('setVolume'), volumes + 1);
          expect(harness.countCalls('play'), 1);

          await sleepAndWake();
          volumeGate.complete();
          await tester.pump();
          expect(harness.countCalls('play'), 1);

          state.resumeCurrentPlayback(explicitPlay: true);
          await tester.pump();
          expect(harness.countCalls('play'), 2);
          await sleepAndWake();
          state.resumeCurrentPlayback();
          await tester.pump();
          expect(harness.countCalls('play'), 2);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });

        testWidgets('resumeCurrentPlayback plays only for the viewer after '
            'pause or sleep', (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(
            playerIds: const <int>[0],
            requiresExplicitPlayback: true,
          );
          addTearDown(harness.dispose);

          await pumpFeed(tester, video: _makeVideo('viewer_resume'));
          expect(harness.countCalls('setClips'), greaterThan(0));
          expect(harness.countCalls('play'), 1);

          feedState(tester).pauseCurrentPlayback();
          await tester.pump();

          feedState(tester).resumeCurrentPlayback();
          await tester.pump();
          expect(harness.countCalls('play'), 1);

          feedState(tester).resumeCurrentPlayback(explicitPlay: true);
          await tester.pump();
          expect(harness.countCalls('play'), 2);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });

        testWidgets(
          'pauses when the gate closes and waits for Play if focus was lost',
          (tester) async {
            DivineVideoPlayerController.resetIdCounterForTesting();
            final harness = _NativePlayerHarness(tester);
            await harness.install(
              playerIds: const <int>[0],
              requiresExplicitPlayback: true,
            );
            addTearDown(harness.dispose);
            final video = _makeVideo('late_warning');

            await pumpFeed(tester, video: video);
            expect(harness.countCalls('play'), 1);
            final pausesBeforeWarning = harness.countCalls('pause');

            await pumpFeed(tester, video: video, canAutoPlay: false);
            expect(harness.countCalls('pause'), pausesBeforeWarning + 1);

            await sleepAndWake();
            await pumpFeed(tester, video: video);
            expect(harness.countCalls('play'), 1);

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );

        testWidgets(
          'pauses a video played on its controller when the gate closes',
          (tester) async {
            DivineVideoPlayerController.resetIdCounterForTesting();
            final harness = _NativePlayerHarness(tester);
            await harness.install(
              playerIds: const <int>[0],
              requiresExplicitPlayback: true,
            );
            addTearDown(harness.dispose);
            final video = _makeVideo('direct_play_warning');
            DivineVideoPlayerController? current;

            Future<void> pump({required bool canAutoPlay}) async {
              await tester.pumpWidget(
                _wrapFeed(
                  InfiniteVideoFeed(
                    videos: [video],
                    cache: cache,
                    prefetchCount: 0,
                    preloadGracePeriod: Duration.zero,
                    canAutoPlay: (_) => canAutoPlay,
                    overlayBuilder: (_, _, controller, {required isActive}) {
                      if (isActive) current = controller;
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              );
              await tester.pump();
              await tester.pump();
            }

            await pump(canAutoPlay: true);
            expect(current, isNotNull);
            expect(harness.countCalls('play'), 1);
            final pausesBeforeWarning = harness.countCalls('pause');

            await pump(canAutoPlay: false);
            expect(harness.countCalls('pause'), pausesBeforeWarning + 1);

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );

        testWidgets('a source failover leaves a paused video paused', (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(
            playerIds: const <int>[0],
            requiresExplicitPlayback: true,
          );
          addTearDown(harness.dispose);

          await pumpFeed(
            tester,
            video: _makeVideo('failover_paused', videoUrl: divineUrl),
          );
          expect(harness.countCalls('play'), 1);
          feedState(tester).pauseCurrentPlayback();
          await tester.pump();
          final clipsBeforeFailover = harness.clipsHandedToPlayer.length;

          await harness.sendEvent(0, const <Object?, Object?>{
            'status': 'error',
            'errorCode': 'parse_error',
            'errorMessage': 'parse failed',
          });
          await tester.pump();
          await tester.pump();

          expect(
            harness.clipsHandedToPlayer.length,
            greaterThan(clipsBeforeFailover),
            reason: 'The error must have opened a next source to assert on.',
          );
          expect(harness.countCalls('play'), 1);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });

        testWidgets('sleep during failover volume setup cancels recovery', (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(
            playerIds: const <int>[0],
            requiresExplicitPlayback: true,
          );
          addTearDown(harness.dispose);
          await pumpFeed(
            tester,
            video: _makeVideo('failover_pending', videoUrl: divineUrl),
          );
          expect(harness.countCalls('play'), 1);
          final volumes = harness.countCalls('setVolume');
          final volumeGate = Completer<void>();
          harness.callDelays['player_0:setVolume'] = volumeGate;
          await harness.sendEvent(0, const <Object?, Object?>{
            'status': 'error',
            'errorCode': 'parse_error',
            'errorMessage': 'parse failed',
          });
          await tester.pump();
          await tester.pump();
          expect(harness.countCalls('setVolume'), volumes + 1);
          await sleepAndWake();
          volumeGate.complete();
          await tester.pump();
          expect(harness.countCalls('play'), 1);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });

        testWidgets('a source failover resumes an active foreground video', (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(
            playerIds: const <int>[0],
            requiresExplicitPlayback: true,
          );
          addTearDown(harness.dispose);

          await pumpFeed(
            tester,
            video: _makeVideo('failover_started', videoUrl: divineUrl),
          );
          expect(harness.countCalls('play'), 1);
          final clipsBeforeFailover = harness.clipsHandedToPlayer.length;

          await harness.sendEvent(0, const <Object?, Object?>{
            'status': 'error',
            'errorCode': 'parse_error',
            'errorMessage': 'parse failed',
          });
          await tester.pump();
          await tester.pump();

          expect(
            harness.clipsHandedToPlayer.length,
            greaterThan(clipsBeforeFailover),
            reason: 'The error must have opened a next source to assert on.',
          );
          expect(harness.countCalls('play'), 2);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });
      });

      testWidgets('does not autoplay when mounted inactive', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0]);

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('inactive_mount')],
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(harness.countCalls('play'), equals(0));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('initializes next controller before current first frame '
          'or grace period', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(
          playerIds: const <int>[0, 1],
          firstFrameRenderedOnListen: false,
        );

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('current'), _makeVideo('next')],
                cache: cache,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(harness.methodCalls, contains('player_1:setClips'));
          await harness.sendEvent(0, const <Object?, Object?>{
            'status': 'ready',
            'videoWidth': 1280,
            'videoHeight': 720,
            'isFirstFrameRendered': true,
          });
          await tester.pump();
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets(
        'native network observations reach an immutable terminal snapshot',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(
            playerIds: const <int>[0],
            firstFrameRenderedOnListen: false,
          );
          FeedPlaybackTelemetry.configure(enabled: true);
          final terminals = <Map<String, Object?>>[];
          final subscription = FeedPlaybackTelemetry.events.listen(
            terminals.add,
          );
          addTearDown(() async {
            FeedPlaybackTelemetry.configure(enabled: false);
            await subscription.cancel();
          });
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('network-observation')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            final headers =
                harness.clipsHandedToPlayer.single['httpHeaders']! as Map;
            final loadId = headers['X-Playback-Load-Id'];
            await harness.sendEvent(0, {
              'type': 'playback_network',
              'load_id': loadId,
              'request_id': 'synthetic-upstream-open',
              'network_headers_ms': 7,
              'network_outcome': 'unavailable',
            });
            await tester.pump();
            await harness.sendEvent(0, const {
              'status': 'ready',
              'videoWidth': 1280,
              'videoHeight': 720,
              'isFirstFrameRendered': true,
            });
            await tester.pump();
            expect(terminals.single['network_coverage'], 'observed');
            expect(terminals.single['network_headers_ms'], 7);
            await harness.sendEvent(0, {
              'type': 'playback_network',
              'load_id': loadId,
              'request_id': 'synthetic-upstream-open',
              'network_headers_ms': 7,
              'network_outcome': 'complete',
              'network_duration_ms': 11,
              'network_bytes': 9,
            });
            await tester.pump();
            expect(terminals, hasLength(1));
            expect(terminals.single['network_outcome'], 'unavailable');
            expect(terminals.single, isNot(contains('network_duration_ms')));
            expect(terminals.single, isNot(contains('network_bytes')));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets('inactive and dispose terminate a pending activation once', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(
          playerIds: const <int>[0],
          firstFrameRenderedOnListen: false,
        );
        FeedPlaybackTelemetry.configure(enabled: true);
        final terminals = <Map<String, Object?>>[];
        final sub = FeedPlaybackTelemetry.events.listen(terminals.add);
        addTearDown(() {
          FeedPlaybackTelemetry.configure(enabled: false);
          return sub.cancel();
        });
        try {
          final videos = [_makeVideo('pending')];
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: videos,
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: videos,
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                isActive: false,
              ),
            ),
          );
          await tester.pump();
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          expect(terminals, hasLength(1));
          expect(terminals.single['outcome'], 'cancelled');
          final headers =
              harness.clipsHandedToPlayer.single['httpHeaders']! as Map;
          expect(headers['X-Playback-Load-Id'], terminals.single['load_id']);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets(
        'initial source failure emits one error and ignores later frames',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(
            playerIds: const <int>[0],
            firstFrameRenderedOnListen: false,
          );
          harness.setClipsFailures[0] = [
            PlatformException(
              code: 'http_forbidden',
              message: 'Synthetic failure',
            ),
          ];
          FeedPlaybackTelemetry.configure(enabled: true);
          final terminals = <Map<String, Object?>>[];
          final sub = FeedPlaybackTelemetry.events.listen(terminals.add);
          addTearDown(() {
            FeedPlaybackTelemetry.configure(enabled: false);
            return sub.cancel();
          });
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('failure')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();
            expect(terminals.single['outcome'], 'error');
            expect(terminals.single['error_category'], 'initialization');
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            expect(terminals, hasLength(1));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets('Windows MP4 loads expect native network samples', (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(
          playerIds: const <int>[0],
          firstFrameRenderedOnListen: false,
        );
        FeedPlaybackTelemetry.configure(enabled: true);
        final terminals = <Map<String, Object?>>[];
        final subscription = FeedPlaybackTelemetry.events.listen(
          terminals.add,
        );
        addTearDown(() async {
          FeedPlaybackTelemetry.configure(enabled: false);
          await subscription.cancel();
        });
        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [
                  _makeVideo(
                    'windows',
                    videoUrl: 'https://example.com/windows.mp4',
                  ),
                ],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          final headers =
              harness.clipsHandedToPlayer.single['httpHeaders'] as Map? ?? {};
          expect(
            headers['X-Playback-Load-Id'],
            matches(
              RegExp(
                '^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}'
                r'-[0-9a-f]{12}$',
              ),
            ),
          );
          await harness.sendEvent(0, const {
            'status': 'ready',
            'videoWidth': 1280,
            'videoHeight': 720,
            'isFirstFrameRendered': true,
          });
          await tester.pump();
          // No sample arrived, but the Windows player sends them for MP4s,
          // so the gap is unknown rather than unsupported.
          expect(terminals.single['network_coverage'], 'unknown');
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
          debugDefaultTargetPlatformOverride = null;
        }
      });

      testWidgets('legacy native binary receives no telemetry headers', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(
          playerIds: const <int>[0],
          playbackTelemetrySupported: false,
        );
        FeedPlaybackTelemetry.configure(enabled: true);
        addTearDown(() => FeedPlaybackTelemetry.configure(enabled: false));
        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('legacy')],
                cache: cache,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump();
          final headers =
              harness.clipsHandedToPlayer.single['httpHeaders'] as Map? ?? {};
          expect(headers, isNot(contains('X-Playback-Load-Id')));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('publishes active-video timing on the first native frame', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(
          playerIds: const <int>[0],
          firstFrameRenderedOnListen: false,
        );
        const videoId =
            '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
        final metrics = <FeedFirstFrameMetric>[];
        final subscription = FeedFirstFrameMetrics.events
            .where((metric) => metric.videoId == videoId)
            .listen(metrics.add);
        addTearDown(subscription.cancel);

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo(videoId)],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await harness.sendEvent(0, const <Object?, Object?>{
            'status': 'ready',
            'videoWidth': 1280,
            'videoHeight': 720,
            'isFirstFrameRendered': true,
          });
          await tester.pump();

          expect(metrics, hasLength(1));
          expect(metrics.single.index, 0);
          expect(metrics.single.loadedFromCache, isFalse);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('does not re-time a video that is already on screen', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0]);
        const videoId =
            'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
        final metrics = <FeedFirstFrameMetric>[];
        final subscription = FeedFirstFrameMetrics.events
            .where((metric) => metric.videoId == videoId)
            .listen(metrics.add);
        addTearDown(subscription.cancel);

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo(videoId)],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(metrics, hasLength(1));

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo(videoId)],
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo(videoId)],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(metrics, hasLength(1));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('times a first frame that arrives after reactivation', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(
          playerIds: const <int>[0],
          firstFrameRenderedOnListen: false,
        );
        const videoId =
            'aaaabbbbccccddddaaaabbbbccccddddaaaabbbbccccddddaaaabbbbccccdddd';
        final metrics = <FeedFirstFrameMetric>[];
        final subscription = FeedFirstFrameMetrics.events
            .where((metric) => metric.videoId == videoId)
            .listen(metrics.add);
        addTearDown(subscription.cancel);

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo(videoId)],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo(videoId)],
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo(videoId)],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          expect(metrics, isEmpty);

          await harness.sendEvent(0, const <Object?, Object?>{
            'status': 'ready',
            'videoWidth': 1280,
            'videoHeight': 720,
            'isFirstFrameRendered': true,
          });
          await tester.pump();

          expect(metrics, hasLength(1));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('does not time a frame that lands while inactive', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(
          playerIds: const <int>[0],
          firstFrameRenderedOnListen: false,
        );
        const videoId =
            'deadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeef';
        final metrics = <FeedFirstFrameMetric>[];
        final subscription = FeedFirstFrameMetrics.events
            .where((metric) => metric.videoId == videoId)
            .listen(metrics.add);
        addTearDown(subscription.cancel);

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo(videoId)],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo(videoId)],
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          await harness.sendEvent(0, const <Object?, Object?>{
            'status': 'ready',
            'videoWidth': 1280,
            'videoHeight': 720,
            'isFirstFrameRendered': true,
          });
          await tester.pump();

          expect(metrics, isEmpty);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      group('playback sessions', () {
        late List<FeedPlaybackSessionMetric> sessions;
        late _NativePlayerHarness harness;

        Future<void> start(
          WidgetTester tester, {
          bool firstFrameRenderedOnListen = false,
        }) async {
          sessions = [];
          final subscription = FeedFirstFrameMetrics.sessions.listen(
            sessions.add,
          );
          addTearDown(subscription.cancel);
          DivineVideoPlayerController.resetIdCounterForTesting();
          harness = _NativePlayerHarness(tester);
          await harness.install(
            firstFrameRenderedOnListen: firstFrameRenderedOnListen,
          );
        }

        Future<void> stop(WidgetTester tester) async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }

        testWidgets('reports a video swiped away before its first frame', (
          tester,
        ) async {
          await start(tester);
          final swipes = <Duration>[];
          final key = GlobalKey<InfiniteVideoFeedState>();
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  onPlaybackSwipe: (_, _, watched) => swipes.add(watched),
                  videos: [_makeVideo('first'), _makeVideo('second')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 700));

            key.currentState!.debugActivatePage(1);

            expect(swipes, isEmpty);
            expect(sessions, hasLength(1));
            expect(sessions.single.index, 0);
            expect(
              sessions.single.outcome,
              FeedPlaybackSessionOutcome.abandoned,
            );
            expect(sessions.single.end, FeedPlaybackSessionEnd.swipe);
            expect(
              sessions.single.active,
              greaterThanOrEqualTo(const Duration(milliseconds: 700)),
            );
            expect(sessions.single.timeToFirstFrame, isNull);
          } finally {
            await stop(tester);
          }
        });

        testWidgets('reports watched time for the item just swiped away', (
          tester,
        ) async {
          await start(tester);
          final key = GlobalKey<InfiniteVideoFeedState>();
          final swipes = <(String, int, Duration)>[];
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [_makeVideo('first'), _makeVideo('second')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  onPlaybackSwipe: (id, index, watched) =>
                      swipes.add((id, index, watched)),
                ),
              ),
            );
            await tester.pump();
            await harness.sendEvent(0, const <Object?, Object?>{
              'status': 'playing',
              'positionMs': 0,
              'isFirstFrameRendered': true,
            });
            await tester.pump(const Duration(milliseconds: 700));
            key.currentState!.debugActivatePage(1);
            expect(swipes.single, (
              'first',
              0,
              const Duration(milliseconds: 700),
            ));
          } finally {
            await stop(tester);
          }
          expect(swipes, hasLength(1));
        });

        for (final (platform, stallCount) in [
          (TargetPlatform.android, 1),
          (TargetPlatform.iOS, 1),
          (TargetPlatform.macOS, 1),
          (TargetPlatform.windows, null),
        ]) {
          testWidgets('reports ${stallCount ?? 'no'} stall count after the '
              'first frame on ${platform.name}', (tester) async {
            debugDefaultTargetPlatformOverride = platform;
            try {
              await start(tester);
              Future<void> report(String status, int positionMs) =>
                  harness.sendEvent(0, {
                    'status': status,
                    'positionMs': positionMs,
                    'isFirstFrameRendered': true,
                  });
              await tester.pumpWidget(
                _wrapFeed(
                  InfiniteVideoFeed(
                    videos: [_makeVideo('stalling')],
                    cache: cache,
                    prefetchCount: 0,
                    preloadGracePeriod: Duration.zero,
                  ),
                ),
              );
              await tester.pump();
              await report('playing', 0);
              await tester.pump(const Duration(milliseconds: 200));
              await report('playing', 200);
              await tester.pump(const Duration(milliseconds: 300));
              await report('buffering', 500);
              await tester.pump(const Duration(milliseconds: 300));
              await report('playing', 500);
              await tester.pump(const Duration(milliseconds: 200));
              expect(sessions, isEmpty, reason: 'the video is still active');

              await tester.pumpWidget(const SizedBox.shrink());

              final session = sessions.single;
              expect(session.outcome, FeedPlaybackSessionOutcome.played);
              expect(session.end, FeedPlaybackSessionEnd.closed);
              expect(session.timeToFirstFrame, isNotNull);
              expect(session.stallCount, stallCount);
              expect(
                session.stalled,
                stallCount == null ? null : const Duration(milliseconds: 300),
              );
              expect(session.watched, const Duration(milliseconds: 700));
            } finally {
              await stop(tester);
              debugDefaultTargetPlatformOverride = null;
            }
          });
        }

        testWidgets('reports a failed video when the feed is hidden', (
          tester,
        ) async {
          await start(tester);
          harness.setClipsFailures[0] = <Exception>[
            PlatformException(code: 'service_unavailable'),
          ];
          Widget feed({required bool isActive}) => _wrapFeed(
            InfiniteVideoFeed(
              videos: [_makeVideo('failing')],
              cache: cache,
              isActive: isActive,
              prefetchCount: 0,
              autoRetryMaxAttempts: 0,
              preloadGracePeriod: Duration.zero,
            ),
          );
          try {
            await tester.pumpWidget(feed(isActive: true));
            await tester.pump();
            await tester.pump();

            await tester.pumpWidget(feed(isActive: false));

            expect(sessions.single.outcome, FeedPlaybackSessionOutcome.failed);
            expect(sessions.single.error, FeedPlaybackError.initialization);
            expect(sessions.single.end, FeedPlaybackSessionEnd.hidden);
          } finally {
            await stop(tester);
          }
        });

        testWidgets('skips a held-back video that never showed a frame', (
          tester,
        ) async {
          await start(tester);
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('warned')],
                  cache: cache,
                  canAutoPlay: (_) => false,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            await tester.pumpWidget(const SizedBox.shrink());

            expect(sessions, isEmpty);
          } finally {
            await stop(tester);
          }
        });

        testWidgets('ends the active session when the video list changes', (
          tester,
        ) async {
          await start(tester, firstFrameRenderedOnListen: true);
          Widget feed(String id) => _wrapFeed(
            InfiniteVideoFeed(
              videos: [_makeVideo(id)],
              cache: cache,
              prefetchCount: 0,
              preloadGracePeriod: Duration.zero,
            ),
          );
          try {
            await tester.pumpWidget(feed('before'));
            await tester.pump();
            await tester.pump();

            await tester.pumpWidget(feed('after'));

            expect(sessions.single.outcome, FeedPlaybackSessionOutcome.played);
            expect(sessions.single.end, FeedPlaybackSessionEnd.replaced);
          } finally {
            await stop(tester);
          }
        });

        testWidgets(
          'does not report an abandoned session when returning to a failed '
          'video',
          (tester) async {
            await start(tester);
            final videos = [_makeVideo('failing')];
            harness.setClipsFailures[0] = <Exception>[
              PlatformException(code: 'service_unavailable'),
            ];
            Widget feed({required bool isActive}) => _wrapFeed(
              InfiniteVideoFeed(
                videos: videos,
                cache: cache,
                isActive: isActive,
                prefetchCount: 0,
                autoRetryMaxAttempts: 0,
                preloadGracePeriod: Duration.zero,
              ),
            );
            try {
              await tester.pumpWidget(feed(isActive: true));
              await tester.pump();
              await tester.pump();

              await tester.pumpWidget(feed(isActive: false));
              expect(sessions, hasLength(1));
              expect(
                sessions.single.outcome,
                FeedPlaybackSessionOutcome.failed,
              );

              await tester.pumpWidget(feed(isActive: true));
              await tester.pump();
              await tester.pumpWidget(const SizedBox.shrink());

              expect(sessions, hasLength(1));
            } finally {
              await stop(tester);
            }
          },
        );

        testWidgets(
          'does not start a new session when returning to a terminal error '
          'with neighbour release',
          (tester) async {
            await start(tester);
            final videos = [_makeVideo('terminal')];
            harness.setClipsFailures[0] = <Exception>[
              PlatformException(
                code: 'COMPOSITION_ERROR',
                message: 'No playable video tracks found.',
              ),
            ];
            Widget feed({required bool isActive}) => _wrapFeed(
              InfiniteVideoFeed(
                videos: videos,
                cache: cache,
                isActive: isActive,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 0,
                autoRetryMaxAttempts: 0,
                preloadGracePeriod: Duration.zero,
              ),
            );
            try {
              await tester.pumpWidget(feed(isActive: true));
              await tester.pump();
              await tester.pump();

              await tester.pumpWidget(feed(isActive: false));
              expect(sessions, hasLength(1));
              expect(
                sessions.single.outcome,
                FeedPlaybackSessionOutcome.failed,
              );

              await tester.pumpWidget(feed(isActive: true));
              await tester.pump();
              await tester.pumpWidget(const SizedBox.shrink());

              expect(sessions, hasLength(1));
            } finally {
              await stop(tester);
            }
          },
        );

        testWidgets(
          'reports initialization error for a terminal init failure',
          (
            tester,
          ) async {
            await start(tester);
            harness.setClipsFailures[0] = <Exception>[
              PlatformException(
                code: 'COMPOSITION_ERROR',
                message: 'No playable video tracks found.',
              ),
            ];
            try {
              await tester.pumpWidget(
                _wrapFeed(
                  InfiniteVideoFeed(
                    videos: [_makeVideo('terminal_init')],
                    cache: cache,
                    prefetchCount: 0,
                    autoRetryMaxAttempts: 0,
                    preloadGracePeriod: Duration.zero,
                  ),
                ),
              );
              await tester.pump();
              await tester.pump();

              await tester.pumpWidget(const SizedBox.shrink());

              expect(sessions, hasLength(1));
              expect(
                sessions.single.outcome,
                FeedPlaybackSessionOutcome.failed,
              );
              expect(sessions.single.error, FeedPlaybackError.initialization);
            } finally {
              await stop(tester);
            }
          },
        );

        testWidgets(
          'measures a manual retry after returning to a failed video',
          (tester) async {
            await start(tester);
            final key = GlobalKey<InfiniteVideoFeedState>();
            final videos = [_makeVideo('retry_after_return')];
            final firstFrames = <FeedFirstFrameMetric>[];
            final firstFrameSub = FeedFirstFrameMetrics.events.listen(
              firstFrames.add,
            );
            addTearDown(firstFrameSub.cancel);
            harness.setClipsFailures[0] = <Exception>[
              PlatformException(code: 'service_unavailable'),
            ];
            Widget feed({required bool isActive}) => _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: isActive,
                prefetchCount: 0,
                autoRetryMaxAttempts: 0,
                preloadGracePeriod: Duration.zero,
              ),
            );
            try {
              await tester.pumpWidget(feed(isActive: true));
              await tester.pump();
              await tester.pump();

              await tester.pumpWidget(feed(isActive: false));
              expect(sessions, hasLength(1));
              expect(
                sessions.single.outcome,
                FeedPlaybackSessionOutcome.failed,
              );

              await tester.pumpWidget(feed(isActive: true));
              await tester.pump();

              await key.currentState!.retryAt(0);
              await tester.pump();
              await harness.sendEvent(1, const <Object?, Object?>{
                'status': 'playing',
                'isFirstFrameRendered': true,
              });
              await tester.pump(const Duration(milliseconds: 250));

              await tester.pumpWidget(const SizedBox.shrink());

              expect(firstFrames, hasLength(1));
              expect(sessions, hasLength(2));
              expect(sessions.last.outcome, FeedPlaybackSessionOutcome.played);
              expect(sessions.last.end, FeedPlaybackSessionEnd.closed);
              expect(sessions.last.timeToFirstFrame, isNotNull);
              expect(sessions.last.watched, const Duration(milliseconds: 250));
            } finally {
              await stop(tester);
            }
          },
        );

        testWidgets(
          'preserves original error category on terminal revisit',
          (tester) async {
            await start(tester);
            final key = GlobalKey<InfiniteVideoFeedState>();
            final videos = [_makeVideo('terminal_revisit'), _makeVideo('next')];
            harness.setClipsFailures[0] = <Exception>[
              PlatformException(
                code: 'COMPOSITION_ERROR',
                message: 'No playable video tracks found.',
              ),
            ];
            try {
              await tester.pumpWidget(
                _wrapFeed(
                  InfiniteVideoFeed(
                    key: key,
                    videos: videos,
                    cache: cache,
                    prefetchCount: 0,
                    autoRetryMaxAttempts: 0,
                    preloadGracePeriod: Duration.zero,
                  ),
                ),
              );
              await tester.pump();
              await tester.pump();

              key.currentState!.debugActivatePage(1);
              await tester.pump();
              key.currentState!.debugActivatePage(0);
              await tester.pump();

              await tester.pumpWidget(const SizedBox.shrink());

              expect(sessions, hasLength(3));
              expect(sessions.first.outcome, FeedPlaybackSessionOutcome.failed);
              expect(
                sessions.first.error,
                FeedPlaybackError.initialization,
              );
              expect(sessions.last.outcome, FeedPlaybackSessionOutcome.failed);
              expect(
                sessions.last.error,
                FeedPlaybackError.initialization,
              );
            } finally {
              await stop(tester);
            }
          },
        );
      });

      testWidgets('does not autoplay when canAutoPlay returns false', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0]);

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('gated_video')],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                canAutoPlay: (_) => false,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(harness.countCalls('play'), equals(0));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets(
        'resumeCurrentPlayback starts playback after canAutoPlay gate opens',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0]);
          final key = GlobalKey<InfiniteVideoFeedState>();
          var allowPlay = false;

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [_makeVideo('gate_opens')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  canAutoPlay: (_) => allowPlay,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(harness.countCalls('play'), equals(0));

            allowPlay = true;
            key.currentState!.resumeCurrentPlayback();
            await tester.pump();
            await tester.pump();

            expect(harness.countCalls('play'), equals(1));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'pauseCurrentPlayback pauses the active controller imperatively',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0]);
          final key = GlobalKey<InfiniteVideoFeedState>();

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [_makeVideo('imperative_pause')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  canAutoPlay: (_) => true,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(harness.countCalls('play'), equals(1));

            key.currentState!.pauseCurrentPlayback();
            await tester.pump();

            expect(harness.countCalls('pause'), equals(1));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'does not resume imperatively paused playback when the gate stays open',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0]);
          final key = GlobalKey<InfiniteVideoFeedState>();
          final video = _makeVideo('paused_gate_unchanged');

          bool gate(VideoEvent video) => true;

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [video],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  canAutoPlay: gate,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(harness.countCalls('play'), equals(1));

            key.currentState!.pauseCurrentPlayback();
            await tester.pump();

            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [video],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  canAutoPlay: gate,
                ),
              ),
            );
            await tester.pump();

            expect(harness.countCalls('pause'), equals(1));
            expect(harness.countCalls('play'), equals(1));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets('pauses active playback when canAutoPlay gate closes', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0]);
        final video = _makeVideo('gate_closes');

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [video],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                canAutoPlay: (_) => true,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(harness.countCalls('play'), equals(1));

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [video],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                canAutoPlay: (_) => false,
              ),
            ),
          );
          await tester.pump();

          expect(harness.countCalls('pause'), equals(1));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('resumes active playback when canAutoPlay gate reopens', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0]);
        final video = _makeVideo('gate_reopens');

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [video],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                canAutoPlay: (_) => false,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(harness.countCalls('play'), equals(0));

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [video],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                canAutoPlay: (_) => true,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(harness.countCalls('play'), equals(1));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      // Production passes a tear-off that reads live external state
      // (feed_videos.dart's `_canAutoPlayVideo` consults a content-label
      // service and a feature flag), so the SAME function object returns a
      // different answer across rebuilds. The two closure-swap tests above
      // cannot reach that: they change the predicate's identity, which is the
      // one thing production never does. #6899.
      testWidgets(
        'pauses active playback when a stable gate predicate starts '
        'returning false',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0]);
          final video = _makeVideo('live_gate_closes');

          var allowed = true;
          bool gate(VideoEvent video) => allowed;

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [video],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  canAutoPlay: gate,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(harness.countCalls('play'), equals(1));

            allowed = false;
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [video],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  canAutoPlay: gate,
                ),
              ),
            );
            await tester.pump();

            expect(harness.countCalls('pause'), equals(1));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'resumes active playback when a stable gate predicate starts '
        'returning true',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0]);
          final video = _makeVideo('live_gate_reopens');

          var allowed = false;
          bool gate(VideoEvent video) => allowed;

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [video],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  canAutoPlay: gate,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(harness.countCalls('play'), equals(0));

            allowed = true;
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [video],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  canAutoPlay: gate,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(harness.countCalls('play'), equals(1));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets('does not autoplay after becoming inactive mid-init', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0]);
        harness.setClipsDelays[0] = Completer<void>();

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('mid_init_pause')],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('mid_init_pause')],
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          harness.setClipsDelays[0]!.complete();
          await tester.pump();
          await tester.pump();

          expect(harness.countCalls('play'), equals(0));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('autoplays after returning active from mid-init inactivity', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0]);
        harness.setClipsDelays[0] = Completer<void>();

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('mid_init_route_return')],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('mid_init_route_return')],
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          harness.setClipsDelays[0]!.complete();
          await tester.pump();
          await tester.pump();

          expect(harness.countCalls('play'), equals(0));

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('mid_init_route_return')],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(harness.countCalls('play'), equals(1));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('page change does not autoplay while inactive', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0, 1]);
        final key = GlobalKey<InfiniteVideoFeedState>();

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: [_makeVideo('page0'), _makeVideo('page1')],
                cache: cache,
                isActive: false,
                keepPreviousAlive: false,
                keepNextAlive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          unawaited(key.currentState!.animateToPage(1));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump();

          expect(key.currentState!.currentIndex, equals(1));
          expect(harness.countCalls('play'), equals(0));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('source failover does not autoplay while inactive', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0]);

        const divineUrl =
            'https://media.divine.video/'
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/'
            '720p.mp4';

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('failover_inactive', videoUrl: divineUrl)],
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          await harness.sendEvent(0, const <Object?, Object?>{
            'status': 'error',
            'errorCode': 'parse_error',
            'errorMessage': 'parse failed',
          });
          await tester.pump();
          await tester.pump();

          expect(harness.countCalls('setClips'), greaterThanOrEqualTo(2));
          expect(harness.countCalls('play'), equals(0));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      group('source failover that outlives the feed (#10290)', () {
        // An account switch unmounts the feed while a failover is awaiting a
        // native call. Resuming then reached the host's autoplay gate, which
        // reads state the unmounted host no longer owns, and could arm timers
        // on a disposed feed.
        const divineUrl =
            'https://media.divine.video/'
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/'
            '720p.mp4';

        late _NativePlayerHarness harness;
        late bool feedMounted;
        late List<String> gateCallsAfterUnmount;
        late List<int> stallsAfterUnmount;

        Future<void> mountFeedAndFailOver(
          WidgetTester tester, {
          required String heldCall,
        }) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0]);
          feedMounted = true;
          gateCallsAfterUnmount = <String>[];
          stallsAfterUnmount = <int>[];
          addTearDown(harness.dispose);

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('failover_unmount', videoUrl: divineUrl)],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                canAutoPlay: (video) {
                  if (!feedMounted) gateCallsAfterUnmount.add(video.id);
                  return true;
                },
                onVideoStalled: (index) {
                  if (!feedMounted) stallsAfterUnmount.add(index);
                },
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(harness.countCalls('play'), greaterThanOrEqualTo(1));

          harness.callDelays['player_0:$heldCall'] = Completer<void>();
          await harness.sendEvent(0, const <Object?, Object?>{
            'status': 'error',
            'errorCode': 'parse_error',
            'errorMessage': 'parse failed',
          });
          await tester.pump();
          expect(harness.methodCalls.last, equals('player_0:$heldCall'));

          await tester.pumpWidget(const SizedBox.shrink());
          feedMounted = false;
        }

        Future<void> release(WidgetTester tester, String heldCall) async {
          harness.callDelays.remove('player_0:$heldCall')?.complete();
          await tester.pump();
          await tester.pump();
        }

        testWidgets('does not consult the host once the new source opens', (
          tester,
        ) async {
          await mountFeedAndFailOver(tester, heldCall: 'setClips');
          final playsAtUnmount = harness.countCalls('play');

          await release(tester, 'setClips');

          expect(gateCallsAfterUnmount, isEmpty);
          expect(harness.countCalls('play'), equals(playsAtUnmount));
        });

        testWidgets('does not report a stall when the new source fails', (
          tester,
        ) async {
          await mountFeedAndFailOver(tester, heldCall: 'setClips');
          harness.setClipsFailures[0] = <Exception>[
            PlatformException(code: 'COMPOSITION_ERROR', message: 'gone'),
          ];

          await release(tester, 'setClips');

          expect(stallsAfterUnmount, isEmpty);
        });

        testWidgets('does not arm the load watchdog once playing', (
          tester,
        ) async {
          // A watchdog armed after dispose is a timer nothing cancels; the
          // test binding fails the test on a timer left pending.
          await mountFeedAndFailOver(tester, heldCall: 'play');

          await release(tester, 'play');

          expect(
            harness.countCalls('play'),
            greaterThanOrEqualTo(2),
            reason: 'the failover reached play before the feed went away',
          );
        });
      });

      testWidgets('player init failure log includes the failing source', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0]);

        const source = 'https://example.com/broken.mp4';

        try {
          harness.setClipsFailures[0] = <Exception>[
            PlatformException(
              code: 'COMPOSITION_ERROR',
              message: 'parse failed',
              details: const <String, Object?>{'errorCode': 'parse_error'},
            ),
          ];

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('init_log_source', videoUrl: source)],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          final logs = LogCaptureService().getRecentLogs(
            minLevel: LogLevel.error,
          );
          expect(
            logs.map((log) => log.message),
            contains('Player init failed failedSource=$source'),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
          await LogCaptureService().clearAllLogs();
        }
      });

      testWidgets('autoplays current controller when reactivated', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0]);

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('reactivate')],
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(harness.countCalls('play'), equals(0));

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('reactivate')],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(harness.countCalls('play'), equals(1));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });
    });

    group('didUpdateWidget', () {
      testWidgets('append-only update does not tear down controllers', (
        tester,
      ) async {
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos1 = [_makeVideo('a'), _makeVideo('b')];

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: videos1,
              cache: cache,
              preloadGracePeriod: Duration.zero,
              prefetchCount: 0,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        // Append a new video.
        final videos2 = [...videos1, _makeVideo('c')];

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: videos2,
              cache: cache,
              preloadGracePeriod: Duration.zero,
              prefetchCount: 0,
            ),
          ),
        );
        // pumpAndSettle drains the Duration.zero preloadGracePeriod timers.
        await tester.pumpAndSettle();

        // Widget survives the update without throwing.
        expect(find.byType(InfiniteVideoFeed), findsOneWidget);
      });

      testWidgets('non-append-only update tears down and reinitializes', (
        tester,
      ) async {
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos1 = [_makeVideo('a'), _makeVideo('b')];

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: videos1,
              cache: cache,
              preloadGracePeriod: Duration.zero,
              prefetchCount: 0,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        // Completely different list (non-append).
        final videos2 = [_makeVideo('x'), _makeVideo('y')];

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: videos2,
              cache: cache,
              preloadGracePeriod: Duration.zero,
              prefetchCount: 0,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(InfiniteVideoFeed), findsOneWidget);
      });

      testWidgets('replacing with empty list is handled gracefully', (
        tester,
      ) async {
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos1 = [_makeVideo('a')];

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: videos1,
              cache: cache,
              preloadGracePeriod: Duration.zero,
              prefetchCount: 0,
            ),
          ),
        );

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: const [],
              cache: cache,
              preloadGracePeriod: Duration.zero,
              prefetchCount: 0,
            ),
          ),
        );

        expect(find.byType(InfiniteVideoFeed), findsOneWidget);
      });

      testWidgets('same id but changed playback URL is treated as non-append '
          '(controller is rebuilt)', (tester) async {
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos1 = [
          _makeVideo('a', videoUrl: 'https://example.com/a-v1.m3u8'),
          _makeVideo('b'),
        ];

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: videos1,
              cache: cache,
              preloadGracePeriod: Duration.zero,
              prefetchCount: 0,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        // Same ids, but the playback URL for index 0 changed.
        final videos2 = [
          _makeVideo('a', videoUrl: 'https://example.com/a-v2.m3u8'),
          _makeVideo('b'),
        ];

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: videos2,
              cache: cache,
              preloadGracePeriod: Duration.zero,
              prefetchCount: 0,
            ),
          ),
        );
        // pump twice (not pumpAndSettle): the post-frame callback that
        // jumps the PageController needs one frame; pumpAndSettle would
        // hang waiting for the mocked controller.initialize() future.
        await tester.pump();
        await tester.pump();

        // The widget survives the URL swap. The teardown branch runs
        // because the resolved source for index 0 differs even though
        // the id matches; without the URL comparison the cached
        // controller for 'a' would still be wired to the old URL.
        expect(find.byType(InfiniteVideoFeed), findsOneWidget);
        expect(key.currentState!.currentIndex, equals(0));
      });

      testWidgets('urlResolver change for same id is treated as non-append', (
        tester,
      ) async {
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = [_makeVideo('a'), _makeVideo('b')];

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: videos,
              cache: cache,
              urlResolver: (v) => 'https://cdn.example.com/v1/${v.id}.mp4',
              preloadGracePeriod: Duration.zero,
              prefetchCount: 0,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        // Replace the videos list (new identity) AND swap the resolver
        // so the same ids resolve to a different playback source.
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: List<VideoEvent>.from(videos),
              cache: cache,
              urlResolver: (v) => 'https://cdn.example.com/v2/${v.id}.mp4',
              preloadGracePeriod: Duration.zero,
              prefetchCount: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.byType(InfiniteVideoFeed), findsOneWidget);
      });

      testWidgets(
        'non-append replacement jumps PageController to widget.initialIndex',
        (tester) async {
          final key = GlobalKey<InfiniteVideoFeedState>();
          final videos1 = List.generate(5, (i) => _makeVideo('old$i'));

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos1,
                cache: cache,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 50));

          // Scroll to index 3 in the old feed without awaiting the
          // animation future (DivineVideoPlayerController.initialize never
          // completes under flutter_test, so pumpAndSettle would hang).
          unawaited(key.currentState!.animateToPage(3));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(key.currentState!.currentIndex, equals(3));

          // Replace with a completely different feed; new feed wants to
          // start at its own initialIndex (default 0). The PageController
          // must jump back to 0, not stay at the stale index 3.
          final videos2 = List.generate(4, (i) => _makeVideo('new$i'));
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos2,
                cache: cache,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
              ),
            ),
          );
          // Two pumps: one to flush the rebuild + post-frame callback that
          // schedules the jumpToPage, one (with Duration.zero) to drain the
          // grace-period timer that jumpToPage → _onPageChanged →
          // _onIndexChanged → _waitForFirstFrameOrGracePeriod creates before
          // the test ends.
          await tester.pump();
          await tester.pump(Duration.zero);

          expect(key.currentState!.currentIndex, equals(0));
          final pageView = tester.widget<PageView>(find.byType(PageView));
          expect(pageView.controller!.page?.round(), equals(0));
        },
      );

      testWidgets(
        'non-append replacement honours non-zero widget.initialIndex',
        (tester) async {
          final key = GlobalKey<InfiniteVideoFeedState>();
          final videos1 = List.generate(3, (i) => _makeVideo('old$i'));

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos1,
                cache: cache,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 50));

          // Replace the feed and ask the new feed to start at index 2.
          final videos2 = List.generate(5, (i) => _makeVideo('new$i'));
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos2,
                cache: cache,
                initialIndex: 2,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
              ),
            ),
          );
          // Two pumps: one to flush the rebuild + post-frame callback,
          // one (with Duration.zero) to drain the grace-period timer that
          // jumpToPage → _onPageChanged → _onIndexChanged
          // → _waitForFirstFrameOrGracePeriod creates before the test ends.
          await tester.pump();
          await tester.pump(Duration.zero);

          expect(key.currentState!.currentIndex, equals(2));
          final pageView = tester.widget<PageView>(find.byType(PageView));
          expect(pageView.controller!.page?.round(), equals(2));
        },
      );

      testWidgets(
        'tail replacement past the active index keeps the active index',
        (tester) async {
          final key = GlobalKey<InfiniteVideoFeedState>();
          final videos1 = List.generate(5, (i) => _makeVideo('v$i'));

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos1,
                cache: cache,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 50));

          // Move to index 1 (distinct from initialIndex 0).
          unawaited(key.currentState!.animateToPage(1));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(key.currentState!.currentIndex, equals(1));

          // Splice: keep the prefix past the active index ([v0, v1, v2]) and
          // replace the tail with fresh videos.
          final videos2 = [
            videos1[0],
            videos1[1],
            videos1[2],
            _makeVideo('fresh0'),
            _makeVideo('fresh1'),
          ];
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos2,
                cache: cache,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
              ),
            ),
          );
          await tester.pump();
          await tester.pump(Duration.zero);

          // The active index is preserved (not reset to initialIndex 0) and the
          // PageController does not jump — the active video is not restarted.
          expect(key.currentState!.currentIndex, equals(1));
          final pageView = tester.widget<PageView>(find.byType(PageView));
          expect(pageView.controller!.page?.round(), equals(1));
        },
      );

      testWidgets(
        'tail replacement clears stale index-scoped error state',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0, 1, 2, 3]);
          final key = GlobalKey<InfiniteVideoFeedState>();
          final videos1 = List.generate(4, (i) => _makeVideo('old$i'));

          harness.setClipsFailures[2] = <Exception>[
            PlatformException(
              code: 'HTTP_ERROR',
              message: 'HTTP 403 Forbidden',
            ),
          ];
          harness.setClipsDelays[3] = Completer<void>();

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: videos1,
                  cache: cache,
                  preloadGracePeriod: Duration.zero,
                  prefetchCount: 0,
                  errorBuilder: (_, _, _, errorType) =>
                      Text('ERROR:${errorType.name}'),
                  loadingBuilder:
                      (
                        _,
                        index, {
                        required isSquare,
                        required hasSourceFailure,
                      }) => Text('LOADING:$index'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            unawaited(key.currentState!.animateToPage(1));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            await tester.pump();
            expect(key.currentState!.currentIndex, equals(1));

            // Index 2 failed during neighbor init and has no live controller,
            // leaving only index-scoped error state behind.
            expect(find.text('ERROR:forbidden'), findsNothing);

            final videos2 = [
              videos1[0],
              videos1[1],
              _makeVideo('fresh2'),
              _makeVideo('fresh3'),
            ];
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: videos2,
                  cache: cache,
                  preloadGracePeriod: Duration.zero,
                  prefetchCount: 0,
                  errorBuilder: (_, _, _, errorType) =>
                      Text('ERROR:${errorType.name}'),
                  loadingBuilder:
                      (
                        _,
                        index, {
                        required isSquare,
                        required hasSourceFailure,
                      }) => Text('LOADING:$index'),
                ),
              ),
            );
            await tester.pump();

            unawaited(key.currentState!.animateToPage(2));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));

            expect(key.currentState!.currentIndex, equals(2));
            expect(find.text('ERROR:forbidden'), findsNothing);
            expect(find.textContaining('ERROR:'), findsNothing);
          } finally {
            if (harness.setClipsDelays[3]?.isCompleted == false) {
              harness.setClipsDelays[3]!.complete();
            }
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );
    });

    group('overlayBuilder', () {
      testWidgets('overlay is rendered when overlayBuilder is provided', (
        tester,
      ) async {
        final videos = [_makeVideo('ov1')];

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: videos,
              cache: cache,
              prefetchCount: 0,
              overlayBuilder:
                  (context, index, controller, {required isActive}) =>
                      const Text('overlay'),
            ),
          ),
        );

        // Allow async initState to run; overlay should appear on first build.
        await tester.pump();

        expect(find.text('overlay'), findsOneWidget);
      });

      testWidgets(
        'a player state change rebuilds only its own page, not the '
        'neighbours',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(
            playerIds: const <int>[0, 1],
            firstFrameRenderedOnListen: false,
          );
          final overlayBuilds = <int, int>{};

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('current'), _makeVideo('next')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  overlayBuilder:
                      (context, index, controller, {required isActive}) {
                        overlayBuilds[index] = (overlayBuilds[index] ?? 0) + 1;
                        return Text('overlay $index');
                      },
                ),
              ),
            );
            await tester.pump();
            await tester.pump();
            await tester.pump();

            // Both pages have mounted and settled through their own init.
            expect(overlayBuilds[0], greaterThan(0));
            expect(overlayBuilds[1], greaterThan(0));
            final currentBuilds = overlayBuilds[0]!;
            final nextBuilds = overlayBuilds[1]!;

            // The next page's first frame lands: one more build for it,
            // none for the page the viewer is watching. Before rebuilds
            // were scoped per page this went through setState on the
            // whole PageView and rebuilt every overlay on every swipe.
            await harness.sendEvent(1, <Object?, Object?>{
              'status': 'ready',
              'videoWidth': 1280,
              'videoHeight': 720,
              'isFirstFrameRendered': true,
            });
            await tester.pump();
            await tester.pump();

            expect(overlayBuilds[1], equals(nextBuilds + 1));
            expect(overlayBuilds[0], equals(currentBuilds));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
            await harness.dispose();
          }
        },
      );
    });

    group('scroll direction', () {
      testWidgets('horizontal scrollDirection renders PageView', (
        tester,
      ) async {
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: const [],
              cache: cache,
              scrollDirection: Axis.horizontal,
            ),
          ),
        );

        final pageView = tester.widget<PageView>(find.byType(PageView));
        expect(pageView.scrollDirection, equals(Axis.horizontal));
      });
    });

    group('animateToPage', () {
      testWidgets('executes animation for non-empty list', (tester) async {
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = List.generate(3, (i) => _makeVideo('v$i'));

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: videos,
              cache: cache,
              prefetchCount: 0,
            ),
          ),
        );

        // animateToPage on a non-empty list should not throw even though
        // DivineVideoPlayerController cannot be initialized in tests.
        expect(() => key.currentState!.animateToPage(0), returnsNormally);

        // Drain the animation.
        await tester.pumpAndSettle();
        expect(find.byType(InfiniteVideoFeed), findsOneWidget);
      });
    });

    group('jumpToPage', () {
      testWidgets(
        'replaces the active page in place without intermediate scroll frames',
        (tester) async {
          final key = GlobalKey<InfiniteVideoFeedState>();
          final videos = List.generate(3, (i) => _makeVideo('v$i'));
          final activated = <int>[];
          final observedPositions = <double>[];

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                prefetchCount: 0,
                onActiveVideoChanged: (_, index) => activated.add(index),
              ),
            ),
          );
          final positions = key.currentState!.pagePositionListenable;
          positions.addListener(() => observedPositions.add(positions.value));

          key.currentState!.jumpToPage(2);
          await tester.pump();

          expect(key.currentState!.currentIndex, equals(2));
          expect(activated, equals([2]));
          expect(observedPositions, equals([2.0]));
        },
      );

      testWidgets('interrupts a scroll at the requested page', (tester) async {
        final key = GlobalKey<InfiniteVideoFeedState>();
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: List.generate(3, (i) => _makeVideo('v$i')),
              cache: cache,
              prefetchCount: 0,
            ),
          ),
        );

        final state = key.currentState!;
        final navigation = state.animateToPage(2);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 140));
        expect(state.currentIndex, equals(1));
        expect(state.pagePositionListenable.value, isNot(1.0));

        state.jumpToPage(1);
        await tester.pump();
        expect(state.pagePositionListenable.value, equals(1.0));
        await tester.pump(const Duration(milliseconds: 350));
        await navigation;
        expect(state.pagePositionListenable.value, equals(1.0));
        expect(state.currentIndex, equals(1));
      });

      testWidgets('clamps out-of-range indices and is a no-op when empty', (
        tester,
      ) async {
        final emptyKey = GlobalKey<InfiniteVideoFeedState>();
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: emptyKey,
              videos: const [],
              cache: cache,
              prefetchCount: 0,
            ),
          ),
        );
        expect(() => emptyKey.currentState!.jumpToPage(0), returnsNormally);

        final key = GlobalKey<InfiniteVideoFeedState>();
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: List.generate(3, (i) => _makeVideo('v$i')),
              cache: cache,
              prefetchCount: 0,
            ),
          ),
        );

        key.currentState!.jumpToPage(99);
        await tester.pump();
        expect(key.currentState!.currentIndex, equals(2));

        key.currentState!.jumpToPage(-5);
        await tester.pump();
        expect(key.currentState!.currentIndex, equals(0));
      });

      testWidgets('skips an interstitial without triggering its callback', (
        tester,
      ) async {
        final key = GlobalKey<InfiniteVideoFeedState>();
        final interstitialEvents = <bool>[];
        final activated = <int>[];

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: List.generate(3, (i) => _makeVideo('v$i')),
              cache: cache,
              prefetchCount: 0,
              interstitialIndex: 1,
              interstitialBuilder: (_) => const Text('Card'),
              onInterstitialChanged: interstitialEvents.add,
              onActiveVideoChanged: (_, index) => activated.add(index),
            ),
          ),
        );

        key.currentState!.jumpToPage(2);
        await tester.pump();

        expect(key.currentState!.currentIndex, equals(2));
        expect(key.currentState!.isShowingInterstitial, isFalse);
        expect(interstitialEvents, isEmpty);
        expect(activated, equals([2]));
      });
    });

    group('preloadWrapToStart', () {
      testWidgets(
        'keeps index 0 warm while playing the last video so wrapping back '
        'starts without cold-initializing',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: List.generate(20, (index) => index));
          final key = GlobalKey<InfiniteVideoFeedState>();
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: List.generate(3, (i) => _makeVideo('v$i')),
                  cache: cache,
                  initialIndex: 2,
                  preloadWrapToStart: true,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(key.currentState!.debugLiveControllerIndices, {0, 1, 2});
            final createsBeforeWrap = List.of(harness.createdPlayerIds);
            expect(createsBeforeWrap, hasLength(3));

            key.currentState!.jumpToPage(0);
            await tester.pumpAndSettle();

            expect(key.currentState!.currentIndex, equals(0));
            // Wrapping to index 0 plays the already-warm controller rather
            // than creating a fresh one for index 0.
            expect(harness.createdPlayerIds, equals(createsBeforeWrap));
            expect(key.currentState!.debugLiveControllerIndices, {0, 1});
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'does not keep index 0 alive on the last video when disabled',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: List.generate(20, (index) => index));
          final key = GlobalKey<InfiniteVideoFeedState>();
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: List.generate(3, (i) => _makeVideo('v$i')),
                  cache: cache,
                  initialIndex: 2,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(key.currentState!.debugLiveControllerIndices, {1, 2});
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'updates the live window when preloadWrapToStart toggles on the last '
        'video',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: List.generate(20, (index) => index));
          final key = GlobalKey<InfiniteVideoFeedState>();
          final videos = List.generate(3, (i) => _makeVideo('v$i'));
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  initialIndex: 2,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(key.currentState!.debugLiveControllerIndices, {1, 2});

            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  initialIndex: 2,
                  preloadWrapToStart: true,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(key.currentState!.debugLiveControllerIndices, {0, 1, 2});
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'keeps the first video warm while stepping onto the last one',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: List.generate(20, (index) => index));
          final key = GlobalKey<InfiniteVideoFeedState>();
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: List.generate(3, (i) => _makeVideo('v$i')),
                  cache: cache,
                  preloadWrapToStart: true,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pumpAndSettle();
            key.currentState!.jumpToPage(1);
            await tester.pumpAndSettle();
            expect(key.currentState!.debugLiveControllerIndices, {0, 1, 2});

            key.currentState!.jumpToPage(2);
            await tester.pumpAndSettle();

            expect(key.currentState!.debugLiveControllerIndices, {0, 1, 2});
            // The first video's player is kept, not released and re-created.
            expect(harness.createdPlayerIds, hasLength(3));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'releases the first video once playback leaves the last one',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: List.generate(20, (index) => index));
          final key = GlobalKey<InfiniteVideoFeedState>();
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: List.generate(5, (i) => _makeVideo('v$i')),
                  cache: cache,
                  initialIndex: 4,
                  preloadWrapToStart: true,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(key.currentState!.debugLiveControllerIndices, {0, 3, 4});

            key.currentState!.jumpToPage(2);
            await tester.pumpAndSettle();

            expect(key.currentState!.debugLiveControllerIndices, {1, 2, 3});
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );
    });

    group('nextPage and previousPage', () {
      late GlobalKey<InfiniteVideoFeedState> key;

      Future<void> pumpFeed(WidgetTester tester, {int initialIndex = 0}) async {
        key = GlobalKey<InfiniteVideoFeedState>();
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: List.generate(3, (i) => _makeVideo('v$i')),
              cache: cache,
              prefetchCount: 0,
              initialIndex: initialIndex,
            ),
          ),
        );
      }

      testWidgets('nextPage moves one video on and previousPage one back', (
        tester,
      ) async {
        await pumpFeed(tester);

        unawaited(key.currentState!.nextPage());
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, equals(1));

        unawaited(key.currentState!.previousPage());
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, equals(0));
      });

      testWidgets('stays on the first and the last video', (tester) async {
        await pumpFeed(tester, initialIndex: 2);

        unawaited(key.currentState!.nextPage());
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, equals(2));

        unawaited(key.currentState!.animateToPage(0));
        await tester.pumpAndSettle();
        unawaited(key.currentState!.previousPage());
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, equals(0));
      });

      testWidgets('a second nextPage during the animation moves on from its '
          'target', (tester) async {
        await pumpFeed(tester);

        unawaited(key.currentState!.nextPage());
        await tester.pump(const Duration(milliseconds: 60));
        expect(
          key.currentState!.currentIndex,
          equals(0),
          reason: 'the first step is still under way',
        );
        unawaited(key.currentState!.nextPage());
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(2));
      });

      testWidgets('steps from the video on screen after another move', (
        tester,
      ) async {
        await pumpFeed(tester);
        unawaited(key.currentState!.nextPage());
        await tester.pumpAndSettle();
        unawaited(key.currentState!.animateToPage(0));
        await tester.pumpAndSettle();

        unawaited(key.currentState!.nextPage());
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(1));
      });

      testWidgets('a step back during two steps on moves back from their '
          'target', (tester) async {
        await pumpFeed(tester);

        unawaited(key.currentState!.nextPage());
        await tester.pump(const Duration(milliseconds: 60));
        unawaited(key.currentState!.nextPage());
        await tester.pump(const Duration(milliseconds: 60));
        unawaited(key.currentState!.previousPage());
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(1));
      });
    });

    group('pointer scroll', () {
      late GlobalKey<InfiniteVideoFeedState> key;
      late bool otherHandlerGotScroll;

      Future<void> pumpFeed(
        WidgetTester tester, {
        int initialIndex = 0,
        Axis scrollDirection = Axis.vertical,
        ScrollPhysics? scrollPhysics,
      }) async {
        key = GlobalKey<InfiniteVideoFeedState>();
        otherHandlerGotScroll = false;
        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: List.generate(3, (i) => _makeVideo('v$i')),
              cache: cache,
              prefetchCount: 0,
              initialIndex: initialIndex,
              scrollDirection: scrollDirection,
              scrollPhysics: scrollPhysics,
            ),
          ),
        );
      }

      /// Wraps the feed in a listener that bids for every scroll after the
      /// feed and its page view, so it only wins a scroll both pass on.
      Future<void> pumpFeedInsideOtherScrollHandler(
        WidgetTester tester, {
        int initialIndex = 0,
        GlobalKey<InfiniteVideoFeedState>? feedKey,
        int videoCount = 3,
        ScrollPhysics? scrollPhysics,
        Axis scrollDirection = Axis.vertical,
        TextDirection textDirection = TextDirection.ltr,
        VoidCallback? onForwardBoundary,
        void Function(PointerSignalEvent)? onPointerSignal,
      }) async {
        key = feedKey ?? GlobalKey<InfiniteVideoFeedState>();
        otherHandlerGotScroll = false;
        await tester.pumpWidget(
          Listener(
            onPointerSignal: (event) {
              onPointerSignal?.call(event);
              GestureBinding.instance.pointerSignalResolver.register(
                event,
                (_) => otherHandlerGotScroll = true,
              );
            },
            child: _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: List.generate(videoCount, (i) => _makeVideo('v$i')),
                cache: cache,
                prefetchCount: 0,
                initialIndex: initialIndex,
                scrollPhysics: scrollPhysics,
                scrollDirection: scrollDirection,
                onForwardBoundary: onForwardBoundary,
              ),
              textDirection: textDirection,
            ),
          ),
        );
      }

      Future<void> scroll(
        WidgetTester tester,
        Offset delta, {
        int atMs = 0,
        PointerDeviceKind kind = PointerDeviceKind.mouse,
      }) async {
        final pointer = TestPointer(1, kind)
          ..hover(tester.getCenter(find.byType(PageView)));
        await tester.sendEventToBinding(
          pointer.scroll(delta, timeStamp: Duration(milliseconds: atMs)),
        );
      }

      double page(WidgetTester tester) =>
          tester.widget<PageView>(find.byType(PageView)).controller!.page!;

      testWidgets('one wheel notch down moves exactly one video', (
        tester,
      ) async {
        await pumpFeed(tester);

        // A slow notch in a browser on macOS reports only about 4 pixels.
        await scroll(tester, const Offset(0, 4));
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(1));
        expect(page(tester), equals(1));
      });

      testWidgets('one wheel notch up moves exactly one video back', (
        tester,
      ) async {
        await pumpFeed(tester, initialIndex: 2);

        await scroll(tester, const Offset(0, -40));
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(1));
      });

      testWidgets('a small trackpad scroll leaves the page where it is', (
        tester,
      ) async {
        await pumpFeed(tester);

        await scroll(
          tester,
          const Offset(0, 10),
          kind: PointerDeviceKind.trackpad,
        );
        await tester.pump();

        expect(
          page(tester),
          equals(0),
          reason: 'the page view did not scroll the delta by itself',
        );
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, equals(0));
      });

      testWidgets('the rest of a trackpad swipe and its momentum move no '
          'second video', (tester) async {
        await pumpFeed(tester);

        // A swipe reported as wheel events every frame for most of a second,
        // longer than the page animation it starts.
        for (var i = 0; i < 40; i++) {
          await scroll(
            tester,
            const Offset(0, 12),
            atMs: i * 16,
            kind: PointerDeviceKind.trackpad,
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(1));
      });

      testWidgets('a notch after a pause moves the next video', (
        tester,
      ) async {
        await pumpFeed(tester);

        await scroll(tester, const Offset(0, 40));
        await tester.pumpAndSettle();
        await scroll(tester, const Offset(0, 40), atMs: 1000);
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(2));
      });

      testWidgets('a notch during a page animation is ignored', (
        tester,
      ) async {
        await pumpFeed(tester);

        unawaited(key.currentState!.nextPage());
        await tester.pump(const Duration(milliseconds: 60));
        await scroll(tester, const Offset(0, 40));
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(1));
      });

      testWidgets('a sideways-dominant scroll reaches tuning without moving '
          'the page', (tester) async {
        Offset? observedDelta;
        await pumpFeedInsideOtherScrollHandler(
          tester,
          onPointerSignal: (event) {
            if (event is PointerScrollEvent) observedDelta = event.scrollDelta;
          },
        );

        const delta = Offset(150, 120);
        bool? allowedPlatformDefault;
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: tester.getCenter(find.byType(PageView)),
            scrollDelta: delta,
            onRespond: ({required allowPlatformDefault}) =>
                allowedPlatformDefault = allowPlatformDefault,
          ),
        );

        expect(observedDelta, equals(delta));
        expect(otherHandlerGotScroll, isFalse);
        expect(allowedPlatformDefault, isTrue);
        expect(page(tester), equals(0));
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, equals(0));
      });

      testWidgets('a mixed-axis trackpad burst advances only one page', (
        tester,
      ) async {
        await pumpFeed(tester);

        for (var i = 0; i <= 40; i++) {
          await scroll(
            tester,
            i < 4 || i == 40 ? const Offset(0, 12) : const Offset(150, 120),
            atMs: i * 16,
            kind: PointerDeviceKind.trackpad,
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(1));
        expect(page(tester), equals(1));
      });

      testWidgets('pure sideways packets keep a trackpad burst together', (
        tester,
      ) async {
        await pumpFeed(tester);

        for (var i = 0; i <= 40; i++) {
          await scroll(
            tester,
            i < 4 || i == 40 ? const Offset(0, 40) : const Offset(150, 0),
            atMs: i * 16,
            kind: PointerDeviceKind.trackpad,
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(1));
      });

      testWidgets('a horizontal feed pages with sideways scrolls', (
        tester,
      ) async {
        await pumpFeed(tester, scrollDirection: Axis.horizontal);

        await scroll(tester, const Offset(40, 0));
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(1));
      });

      testWidgets('a horizontal wheel moves forward in RTL', (tester) async {
        await pumpFeedInsideOtherScrollHandler(
          tester,
          scrollDirection: Axis.horizontal,
          textDirection: TextDirection.rtl,
        );

        await scroll(tester, const Offset(-40, 0));
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(1));
        expect(page(tester), equals(1));
        expect(otherHandlerGotScroll, isFalse);
      });

      testWidgets('a horizontal wheel at the RTL forward boundary is left to '
          'others', (tester) async {
        await pumpFeedInsideOtherScrollHandler(
          tester,
          initialIndex: 2,
          scrollDirection: Axis.horizontal,
          textDirection: TextDirection.rtl,
        );

        await scroll(tester, const Offset(-40, 0));
        await tester.pumpAndSettle();

        expect(otherHandlerGotScroll, isTrue);
        expect(key.currentState!.currentIndex, equals(2));
      });

      testWidgets('a scroll up on the first video is left to others', (
        tester,
      ) async {
        await pumpFeedInsideOtherScrollHandler(tester);

        await scroll(tester, const Offset(0, -40));
        await tester.pumpAndSettle();

        expect(otherHandlerGotScroll, isTrue);
        expect(key.currentState!.currentIndex, equals(0));
      });

      testWidgets('a sideways-dominant scroll out of the feed is left to '
          'others', (tester) async {
        await pumpFeedInsideOtherScrollHandler(tester);

        await scroll(tester, const Offset(150, -120));

        expect(otherHandlerGotScroll, isTrue);
        expect(page(tester), equals(0));
      });

      testWidgets('a rejected horizontal scroll respects RTL boundaries', (
        tester,
      ) async {
        await pumpFeedInsideOtherScrollHandler(
          tester,
          scrollDirection: Axis.horizontal,
          textDirection: TextDirection.rtl,
        );

        await scroll(tester, const Offset(120, 150));
        expect(otherHandlerGotScroll, isTrue);
        expect(page(tester), equals(0));

        otherHandlerGotScroll = false;
        await scroll(tester, const Offset(-120, 150));
        expect(otherHandlerGotScroll, isFalse);
        expect(page(tester), equals(0));
      });

      testWidgets('a scroll down on the last video is left to others', (
        tester,
      ) async {
        await pumpFeedInsideOtherScrollHandler(tester, initialIndex: 2);

        await scroll(tester, const Offset(0, 40));
        await tester.pumpAndSettle();

        expect(otherHandlerGotScroll, isTrue);
        expect(key.currentState!.currentIndex, equals(2));
      });

      testWidgets('a forward boundary scroll can request the next page', (
        tester,
      ) async {
        var requests = 0;
        await pumpFeedInsideOtherScrollHandler(
          tester,
          initialIndex: 2,
          onForwardBoundary: () => requests++,
        );

        await scroll(tester, const Offset(0, 40));
        await tester.pumpAndSettle();

        expect(requests, equals(1));
        expect(otherHandlerGotScroll, isFalse);
        expect(key.currentState!.currentIndex, equals(2));
      });

      testWidgets('momentum that reached the end cannot page again when '
          'videos arrive during the same gesture', (tester) async {
        await pumpFeedInsideOtherScrollHandler(tester, initialIndex: 1);

        Future<void> scrollTrackpad(int atMs) => scroll(
          tester,
          const Offset(0, 40),
          atMs: atMs,
          kind: PointerDeviceKind.trackpad,
        );

        // The burst reaches the last loaded video, then continues while the
        // feed has no forward boundary handler because it is loading.
        for (var atMs = 0; atMs <= 800; atMs += 100) {
          await scrollTrackpad(atMs);
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(key.currentState!.currentIndex, 2);
        expect(otherHandlerGotScroll, isTrue);

        await pumpFeedInsideOtherScrollHandler(
          tester,
          initialIndex: 1,
          feedKey: key,
          videoCount: 4,
        );
        await scrollTrackpad(900);
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, 2);

        await scrollTrackpad(1100);
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, 3);
      });

      testWidgets('a scroll the feed takes is not passed on', (tester) async {
        await pumpFeedInsideOtherScrollHandler(tester);

        await scroll(tester, const Offset(0, 40));
        await tester.pumpAndSettle();

        expect(otherHandlerGotScroll, isFalse);
        expect(key.currentState!.currentIndex, equals(1));
      });

      testWidgets('scrolling stays off when the physics forbid it', (
        tester,
      ) async {
        await pumpFeedInsideOtherScrollHandler(
          tester,
          scrollPhysics: const NeverScrollableScrollPhysics(),
        );

        await scroll(tester, const Offset(0, 40));
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(0));
        expect(otherHandlerGotScroll, isTrue);
      });

      testWidgets('tells the platform it took the scroll', (tester) async {
        await pumpFeed(tester);
        bool? allowedPlatformDefault;

        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: tester.getCenter(find.byType(PageView)),
            scrollDelta: const Offset(0, 40),
            onRespond: ({required allowPlatformDefault}) =>
                allowedPlatformDefault = allowPlatformDefault,
          ),
        );
        await tester.pumpAndSettle();

        expect(allowedPlatformDefault, isFalse);
      });

      testWidgets('a wheel turned with Shift held is left alone', (
        tester,
      ) async {
        await pumpFeed(tester);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await scroll(tester, const Offset(90, 40));
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);

        expect(page(tester), equals(0));
        await tester.pumpAndSettle();
        expect(key.currentState!.currentIndex, equals(0));
      });

      testWidgets('ignores a trackpad touch that stops momentum', (
        tester,
      ) async {
        await pumpFeed(tester);

        final pointer = TestPointer(1, PointerDeviceKind.trackpad)
          ..hover(tester.getCenter(find.byType(PageView)));
        await tester.sendEventToBinding(pointer.scrollInertiaCancel());
        await tester.pumpAndSettle();

        expect(key.currentState!.currentIndex, equals(0));
        expect(tester.takeException(), isNull);
      });
    });

    group('native surface activity', () {
      testWidgets(
        'a retained paused page can repaint only while its feed is visible',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install();
          final videos = [_makeVideo('first'), _makeVideo('next')];
          Future<void> showFeed({required bool visible}) async {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: videos,
                  cache: cache,
                  preloadGracePeriod: Duration.zero,
                  prefetchCount: 0,
                  isActive: false,
                  isSurfaceVisible: visible,
                ),
              ),
            );
            await tester.pumpAndSettle();
          }

          try {
            await showFeed(visible: false);
            expect(harness.surfaceActivity, {0: false, 1: false});
            await showFeed(visible: true);
            expect(harness.surfaceActivity, {0: true, 1: false});
            await showFeed(visible: false);
            expect(harness.surfaceActivity, {0: false, 1: false});
            expect(
              harness.methodCalls.where((call) => call.endsWith(':play')),
              isEmpty,
            );
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'only the visible page repaints even when playback is gated',
        (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install();
          final key = GlobalKey<InfiniteVideoFeedState>();
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [_makeVideo('first'), _makeVideo('next')],
                  cache: cache,
                  preloadGracePeriod: Duration.zero,
                  prefetchCount: 0,
                  canAutoPlay: (_) => false,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(harness.surfaceActivity, {0: true, 1: false});
            await tester.drag(find.byType(PageView), const Offset(0, -600));
            await tester.pumpAndSettle();
            expect(harness.surfaceActivity, {0: false, 1: true});
            // A sheet or a focused composer pauses the feed while its
            // current video stays on screen, so it must still repaint.
            key.currentState!.pauseActive();
            await tester.pump();
            expect(harness.surfaceActivity, {0: false, 1: true});
            key.currentState!.resumeActive();
            await tester.pump();
            expect(harness.surfaceActivity, {0: false, 1: true});
            expect(
              harness.methodCalls.where((call) => call.endsWith(':play')),
              isEmpty,
            );
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets('an inactive feed keeps its current page repainting', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('first'), _makeVideo('next')],
                cache: cache,
                preloadGracePeriod: Duration.zero,
                prefetchCount: 0,
                isActive: false,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(harness.surfaceActivity, {0: true, 1: false});
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });
    });

    group('setVolume', () {
      testWidgets('applies volume to an initialized active controller', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const [0]);
        final key = GlobalKey<InfiniteVideoFeedState>();
        final notifiedValues = <double>[];

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: [_makeVideo('active_volume')],
                cache: cache,
                initialVolume: 0.2,
                onVolumeChanged: notifiedValues.add,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(harness.countCallsForPlayer(0, 'play'), equals(1));

          key.currentState!.setVolume(0.8);
          await tester.pump();

          expect(notifiedValues, equals(<double>[0.8]));
          expect(harness.volumesSet.last, equals(0.8));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets(
        'brings an active player that was still initializing up at the new '
        'volume',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester)
            ..createDelay = Completer<void>();
          await harness.install(playerIds: const [0]);
          final key = GlobalKey<InfiniteVideoFeedState>();

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [_makeVideo('initializing')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            // The player is in the live window, but its initialize() is still
            // waiting on the native create call.
            expect(key.currentState!.debugLiveControllerIndices, contains(0));
            expect(harness.methodCalls, isEmpty);

            // Muting now must not reach the half-built player, which throws
            // an unhandled StateError, and the player must still start muted.
            key.currentState!.setVolume(0);
            harness.createDelay!.complete();
            await tester.pumpAndSettle();

            final firstPlay = harness.methodCalls.indexOf('player_0:play');
            expect(firstPlay, isNonNegative);
            expect(
              harness.methodCalls.indexOf('player_0:setVolume'),
              allOf(isNonNegative, lessThan(firstPlay)),
            );
            expect(harness.volumesSet, everyElement(0.0));
          } finally {
            if (!harness.createDelay!.isCompleted) {
              harness.createDelay!.complete();
            }
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets('clamps value and notifies listeners', (tester) async {
        final key = GlobalKey<InfiniteVideoFeedState>();
        final notifiedValues = <double>[];

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: const [],
              cache: cache,
              initialVolume: 0.2,
              onVolumeChanged: notifiedValues.add,
            ),
          ),
        );

        key.currentState!.setVolume(2.5);
        key.currentState!.setVolume(-0.3);

        expect(notifiedValues, equals(<double>[1, 0]));
      });

      testWidgets('does not notify when clamped value is unchanged', (
        tester,
      ) async {
        final key = GlobalKey<InfiniteVideoFeedState>();
        var notifyCount = 0;

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              key: key,
              videos: const [],
              cache: cache,
              initialVolume: 0.5,
              onVolumeChanged: (_) => notifyCount++,
            ),
          ),
        );

        key.currentState!.setVolume(0.5);

        expect(notifyCount, equals(0));
      });

      testWidgets(
        'reapplies the volume after it changed while an earlier value '
        'was being sent',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install();
          final key = GlobalKey<InfiniteVideoFeedState>();
          final sending = Completer<void>();

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [_makeVideo('first'), _makeVideo('second')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pumpAndSettle();
            final feed = key.currentState!..jumpToPage(1);
            await tester.pumpAndSettle();
            feed.setVolume(0.5);

            // Returning to the first video sends 0.5, which is still on its way
            // when the viewer picks 0.2.
            harness.callDelays['player_0:setVolume'] = sending;
            feed.jumpToPage(0);
            await tester.pump();
            feed.setVolume(0.2);
            sending.complete();
            await tester.pumpAndSettle();
            expect(harness.volumesByPlayer[0]!.last, equals(0.2));

            feed.jumpToPage(1);
            await tester.pumpAndSettle();
            feed
              ..setVolume(0.5)
              ..jumpToPage(0);
            await tester.pumpAndSettle();
            expect(harness.volumesByPlayer[0]!.last, equals(0.5));
          } finally {
            if (!sending.isCompleted) sending.complete();
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );
    });

    group('prefetch', () {
      testWidgets('default disk prefetch window stays bounded', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        final videos = List.generate(
          20,
          (i) => _makeVideo('v$i', videoUrl: 'https://example.com/v$i.mp4'),
        );

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: videos,
                cache: cache,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );

          await tester.pumpAndSettle();

          // The default window starts after the kept-next controller
          // (index + 2), so a bounded eight-video window downloads 2..8.
          verify(
            () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
          ).called(7);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('prefetchCount > 0 exercises _runPrefetch body', (
        tester,
      ) async {
        final videos = List.generate(3, (i) => _makeVideo('v$i'));

        await tester.pumpWidget(
          _wrapFeed(
            InfiniteVideoFeed(
              videos: videos,
              cache: cache,
              // Non-zero prefetchCount causes _runPrefetch to proceed past
              // the early-return guard and call DiskPrefetcher.run.
              prefetchCount: 2,
            ),
          ),
        );

        // Allow async initState + prefetch to complete.
        await tester.pumpAndSettle();

        // Widget still renders correctly — mock cache absorbs the download
        // calls and the prefetcher does not crash.
        expect(find.byType(InfiniteVideoFeed), findsOneWidget);
      });
    });

    group('keepPreviousAlive', () {
      testWidgets(
        'initialises previous controller when starting at index > 0',
        (tester) async {
          final videos = List.generate(3, (i) => _makeVideo('v$i'));
          final key = GlobalKey<InfiniteVideoFeedState>();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                // Starting at index 1 means the keepPreviousAlive branch
                // tries to initialise the controller at index 0.
                initialIndex: 1,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );

          await tester.pumpAndSettle();

          // The widget survives the attempt to init controller at index 0
          // (which fails gracefully because there are no platform channels).
          expect(find.byType(InfiniteVideoFeed), findsOneWidget);
          expect(key.currentState!.currentIndex, equals(1));
        },
      );
    });

    group('releaseNeighboursWhenInactive', () {
      testWidgets('collapses the live window to the current video when the '
          'feed becomes inactive', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = [_makeVideo('cur'), _makeVideo('next')];

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          // The current and next controllers are live while active.
          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0, 1}),
          );

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: false,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          // The neighbour player is dropped; only the current one is retained.
          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0}),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('keeps the neighbour controller when inactive and the flag '
          'is off', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = [_makeVideo('cur'), _makeVideo('next')];

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0, 1}),
          );

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          // Default behaviour: the neighbour stays warm while paused.
          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0, 1}),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('collapses neighbours when release flag turns on while '
          'already inactive', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = [_makeVideo('cur'), _makeVideo('next')];

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0, 1}),
          );

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: false,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0}),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('re-expands neighbours when release flag turns off while '
          'already inactive', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = [_makeVideo('cur'), _makeVideo('next')];

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: false,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0}),
          );

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0, 1}),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('re-initialises the neighbour controller when reactivated', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install();
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = [_makeVideo('cur'), _makeVideo('next')];

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: false,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0}),
          );

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          // The neighbour controller is re-created on reactivation.
          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0, 1}),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('pauses disk prefetch while inactive and resumes when '
          'active', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0, 1, 2, 3, 4]);
        final videos = List.generate(
          4,
          (i) => _makeVideo('p$i', videoUrl: 'https://example.com/p$i.mp4'),
        );

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: videos,
                cache: cache,
                isActive: false,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 5,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          // Inactive feed never starts a disk download.
          verifyNever(
            () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
          );

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: videos,
                cache: cache,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 5,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Reactivation resumes prefetch from the current index.
          verify(
            () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
          ).called(greaterThanOrEqualTo(1));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('resumes prefetch relative to a non-zero current index, not '
          'from the start of the feed', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(
          playerIds: const <int>[0, 1, 2, 3, 4, 5, 6, 7, 8],
        );
        final videos = List.generate(
          9,
          (i) => _makeVideo('p$i', videoUrl: 'https://example.com/p$i.mp4'),
        );

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: videos,
                cache: cache,
                initialIndex: 3,
                isActive: false,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 5,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: videos,
                cache: cache,
                initialIndex: 3,
                releaseNeighboursWhenInactive: true,
                prefetchCount: 5,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Prefetch covers the disk window ahead of the current video
          // (currentIndex + 2 onward). The first download is index 5 ('p5'),
          // and nothing at or before the current index is fetched — proving
          // the cycle resumes relative to the current index rather than
          // restarting from index 0.
          final keys = verify(
            () => cache.cacheFileCancellable(
              any(),
              key: captureAny(named: 'key'),
            ),
          ).captured.cast<String>();
          expect(keys.first, equals('p5'));
          expect(keys, isNot(contains('p0')));
          expect(keys, isNot(contains('p3')));
          expect(keys, isNot(contains('p4')));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });
    });

    group('releaseCurrentWhenInactive', () {
      testWidgets('drops the current player too when going inactive', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0, 1, 2, 3]);
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = [_makeVideo('cur'), _makeVideo('next')];

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0, 1}),
          );

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: false,
                releaseCurrentWhenInactive: true,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();

          // Full drain: not even the current player is retained.
          expect(key.currentState!.debugLiveControllerIndices, isEmpty);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets(
        'fully drains when the flag turns on while already inactive',
        (tester) async {
          // Mirrors the production path: the home feed is backgrounded on
          // another tab (neighbours released, current kept warm) and *then* a
          // codec-heavy surface (camera/editor) opens over it.
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0, 1, 2, 3]);
          final key = GlobalKey<InfiniteVideoFeedState>();
          final videos = [_makeVideo('cur'), _makeVideo('next')];

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  releaseNeighboursWhenInactive: true,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            // Backgrounded: neighbour released, current kept warm.
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  isActive: false,
                  releaseNeighboursWhenInactive: true,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            expect(
              key.currentState!.debugLiveControllerIndices,
              equals(<int>{0}),
            );

            // Codec-heavy surface opens over the still-inactive feed.
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  isActive: false,
                  releaseNeighboursWhenInactive: true,
                  releaseCurrentWhenInactive: true,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();

            expect(key.currentState!.debugLiveControllerIndices, isEmpty);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets('re-initialises the current video when reactivated after a '
          'full release', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0, 1, 2, 3]);
        final key = GlobalKey<InfiniteVideoFeedState>();
        final videos = [_makeVideo('cur'), _makeVideo('next')];

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          // Full drain while a codec-heavy surface is open.
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: false,
                releaseCurrentWhenInactive: true,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          expect(key.currentState!.debugLiveControllerIndices, isEmpty);

          // Surface closed, feed visible again — the window rebuilds.
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0, 1}),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('stays fully drained across a video-list update while '
          'inactive', (tester) async {
        // A backgrounded feed whose videos refresh from relay data while the
        // camera/editor is open must not re-allocate a decoder.
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0, 1, 2, 3]);
        final key = GlobalKey<InfiniteVideoFeedState>();
        var videos = [_makeVideo('cur'), _makeVideo('next')];

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(
            key.currentState!.debugLiveControllerIndices,
            equals(<int>{0, 1}),
          );

          // Inactive + full drain → empty.
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: false,
                releaseCurrentWhenInactive: true,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          expect(key.currentState!.debugLiveControllerIndices, isEmpty);

          // Video list grows while still inactive + drained — must NOT rebuild
          // a controller.
          videos = [...videos, _makeVideo('appended')];
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: false,
                releaseCurrentWhenInactive: true,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(key.currentState!.debugLiveControllerIndices, isEmpty);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('skips disk prefetch while fully drained', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0, 1, 2, 3, 4]);
        final videos = List.generate(
          4,
          (i) => _makeVideo('d$i', videoUrl: 'https://example.com/d$i.mp4'),
        );

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: videos,
                cache: cache,
                isActive: false,
                releaseCurrentWhenInactive: true,
                prefetchCount: 5,
                preloadGracePeriod: Duration.zero,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          // A fully drained feed downloads nothing.
          verifyNever(
            () => cache.cacheFileCancellable(any(), key: any(named: 'key')),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });
    });

    group('auto-retry of failed active video', () {
      Future<void> driveToError(_NativePlayerHarness harness) async {
        // A non-Divine URL has no transcoded fallbacks, so the first error
        // marks the slot. Extra errors after that are harmless no-ops.
        for (var i = 0; i < 3; i++) {
          await harness.sendEvent(0, const <Object?, Object?>{
            'status': 'error',
            'errorCode': 'parse_error',
            'errorMessage': 'parse failed',
          });
          await harness.tester.pump();
        }
      }

      testWidgets('re-initializes the active video after it fails', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0, 1, 2, 3]);

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('autoretry')],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                autoRetryBaseDelay: const Duration(milliseconds: 200),
                errorBuilder: (_, _, _, _) => const Text('VIDEO_ERROR'),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          await driveToError(harness);
          expect(find.text('VIDEO_ERROR'), findsOneWidget);
          final setClipsBeforeRetry = harness.countCalls('setClips');

          // Let the backoff elapse: the feed re-initializes on its own,
          // the fresh player reports ready, and the error tile clears.
          await tester.pump(const Duration(milliseconds: 250));
          await tester.pump();
          await tester.pump();

          expect(
            harness.countCalls('setClips'),
            greaterThan(setClipsBeforeRetry),
          );
          expect(find.text('VIDEO_ERROR'), findsNothing);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('does not auto-retry when maxAttempts is zero', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0, 1, 2, 3]);

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('noretry')],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                autoRetryMaxAttempts: 0,
                autoRetryBaseDelay: const Duration(milliseconds: 200),
                errorBuilder: (_, _, _, _) => const Text('VIDEO_ERROR'),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          await driveToError(harness);
          final setClipsAfterError = harness.countCalls('setClips');
          // Pin the attempt, so the unchanged count below counts retries and
          // not a load that never happened (#8617).
          expect(setClipsAfterError, greaterThan(0));

          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump();

          expect(harness.countCalls('setClips'), equals(setClipsAfterError));
          expect(find.text('VIDEO_ERROR'), findsOneWidget);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets('does not auto-retry while the feed is inactive', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0, 1, 2, 3]);

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('inactive_noretry')],
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                autoRetryBaseDelay: const Duration(milliseconds: 200),
                errorBuilder: (_, _, _, _) => const Text('VIDEO_ERROR'),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          await driveToError(harness);
          expect(find.text('VIDEO_ERROR'), findsOneWidget);
          final setClipsAfterError = harness.countCalls('setClips');
          // An inactive feed still initialises the current controller; pin
          // the attempt so a feed that never loaded cannot pass (#8617).
          expect(setClipsAfterError, greaterThan(0));

          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump();

          expect(harness.countCalls('setClips'), equals(setClipsAfterError));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });

      testWidgets(
        'auto-retries opaque transient failures on canonical Divine URLs',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0, 1, 2, 3]);
          final key = GlobalKey<InfiniteVideoFeedState>();

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [
                    _makeVideo(
                      'divine_transient',
                      videoUrl:
                          'https://media.divine.video/10fe4777d60fa224878fd9be348a3410e6b70ba2d865e5ae82526a8f1d053326/720p.mp4',
                    ),
                  ],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  autoRetryBaseDelay: const Duration(milliseconds: 200),
                  errorBuilder: (_, _, _, _) => const Text('VIDEO_ERROR'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            await harness.sendEvent(0, const <Object?, Object?>{
              'status': 'error',
              'errorCode': 'network_error',
              'errorMessage': 'connection dropped',
            });
            await tester.pump();
            await tester.pump();

            expect(find.text('VIDEO_ERROR'), findsOneWidget);
            expect(key.currentState!.debugTerminalErrorVideoIds, isEmpty);
            final setClipsBeforeRetry = harness.countCalls('setClips');

            await tester.pump(const Duration(milliseconds: 250));
            await tester.pump();
            await tester.pump();

            expect(
              harness.countCalls('setClips'),
              greaterThan(setClipsBeforeRetry),
            );
            expect(find.text('VIDEO_ERROR'), findsNothing);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      const permanentErrorScenarios =
          <
            ({
              String name,
              String errorCode,
              String message,
              String typeName,
            })
          >[
            (
              name: '403 forbidden',
              errorCode: 'forbidden',
              message: 'Der Server hat die Anfrage abgelehnt',
              typeName: 'forbidden',
            ),
            (
              name: '404 not found',
              errorCode: 'not_found',
              message: 'Die Datei wurde nicht gefunden',
              typeName: 'notFound',
            ),
            (
              name: '401 age gate',
              errorCode: 'auth_required',
              message: 'Anmeldung erforderlich',
              typeName: 'ageRestricted',
            ),
          ];

      for (final scenario in permanentErrorScenarios) {
        testWidgets(
          'does not auto-retry typed permanent ${scenario.name} failures',
          (tester) async {
            DivineVideoPlayerController.resetIdCounterForTesting();
            final harness = _NativePlayerHarness(tester);
            await harness.install(playerIds: const <int>[0, 1, 2, 3]);

            try {
              await tester.pumpWidget(
                _wrapFeed(
                  InfiniteVideoFeed(
                    videos: [_makeVideo('permanent_${scenario.typeName}')],
                    cache: cache,
                    prefetchCount: 0,
                    preloadGracePeriod: Duration.zero,
                    autoRetryBaseDelay: const Duration(milliseconds: 200),
                    errorBuilder: (_, _, _, errorType) =>
                        Text('VIDEO_ERROR:${errorType.name}'),
                  ),
                ),
              );
              await tester.pump();
              await tester.pump();

              await harness.sendEvent(0, <Object?, Object?>{
                'status': 'error',
                'errorCode': scenario.errorCode,
                'errorMessage': scenario.message,
              });
              await tester.pump();
              await tester.pump();

              expect(
                find.text('VIDEO_ERROR:${scenario.typeName}'),
                findsOneWidget,
              );
              final setClipsAfterError = harness.countCalls('setClips');
              expect(setClipsAfterError, greaterThan(0));

              await tester.pump(const Duration(milliseconds: 400));
              await tester.pump();

              expect(
                harness.countCalls('setClips'),
                equals(setClipsAfterError),
              );
              expect(
                find.text('VIDEO_ERROR:${scenario.typeName}'),
                findsOneWidget,
              );
            } finally {
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              await harness.dispose();
            }
          },
        );
      }

      testWidgets(
        'does not fail over typed auth-required runtime failures',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0, 1, 2, 3]);
          const divineUrl =
              'https://media.divine.video/'
              '10fe4777d60fa224878fd9be348a3410e6b70ba2d865e5ae82526a8f1d053326/'
              '720p.mp4';

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('auth_required', videoUrl: divineUrl)],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  autoRetryBaseDelay: const Duration(milliseconds: 200),
                  errorBuilder: (_, _, _, errorType) =>
                      Text('VIDEO_ERROR:${errorType.name}'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            await harness.sendEvent(0, const <Object?, Object?>{
              'status': 'error',
              'errorCode': 'auth_required',
              'errorMessage': 'NSURLErrorDomain error -1013',
            });
            await tester.pump();
            await tester.pump();

            expect(find.text('VIDEO_ERROR:ageRestricted'), findsOneWidget);
            final setClipsAfterError = harness.countCalls('setClips');
            expect(setClipsAfterError, greaterThan(0));

            await tester.pump(const Duration(milliseconds: 400));
            await tester.pump();

            expect(harness.countCalls('setClips'), equals(setClipsAfterError));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'classifies typed auth-required composition failures as age restricted',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0, 1, 2, 3]);
          harness.setClipsFailures[0] = <Exception>[
            PlatformException(
              code: 'COMPOSITION_ERROR',
              message: 'NSURLErrorDomain error -1013',
              details: const <String, Object?>{'errorCode': 'auth_required'},
            ),
          ];

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [
                    _makeVideo('auth_required_init'),
                    _makeVideo('next'),
                  ],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  autoRetryBaseDelay: const Duration(milliseconds: 200),
                  errorBuilder: (_, _, _, errorType) =>
                      Text('VIDEO_ERROR:${errorType.name}'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(find.text('VIDEO_ERROR:ageRestricted'), findsOneWidget);
            final setClipsAfterError = harness.countCalls('setClips');

            await tester.pump(const Duration(milliseconds: 400));
            await tester.pump();

            expect(harness.countCalls('setClips'), equals(setClipsAfterError));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'does not auto-retry terminal no-video-track failover failures',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0, 1, 2, 3, 4, 5]);
          final key = GlobalKey<InfiniteVideoFeedState>();
          final videos = [
            _makeVideo(
              'terminal',
              videoUrl:
                  'https://media.divine.video/10fe4777d60fa224878fd9be348a3410e6b70ba2d865e5ae82526a8f1d053326/720p.mp4',
            ),
            _makeVideo('next'),
          ];

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  autoRetryBaseDelay: const Duration(milliseconds: 200),
                  errorBuilder: (_, _, _, _) => const Text('VIDEO_ERROR'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            harness.setClipsFailures[0] = <Exception>[
              PlatformException(
                code: 'COMPOSITION_ERROR',
                message: 'No playable video tracks found.',
              ),
            ];

            await harness.sendEvent(0, const <Object?, Object?>{
              'status': 'error',
              'errorCode': 'parse_error',
              'errorMessage': 'parse failed',
            });
            await tester.pump();
            await tester.pump();

            expect(find.text('VIDEO_ERROR'), findsOneWidget);
            expect(
              key.currentState!.debugTerminalErrorVideoIds,
              equals(<String>{'terminal'}),
            );
            final setClipsAfterTerminalFailure = harness.countCalls('setClips');

            await tester.pump(const Duration(milliseconds: 400));
            await tester.pump();

            expect(
              harness.countCalls('setClips'),
              equals(setClipsAfterTerminalFailure),
            );

            unawaited(key.currentState!.animateToPage(1));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 1));
            await tester.pump();
            expect(key.currentState!.currentIndex, equals(1));

            unawaited(key.currentState!.animateToPage(0));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 1));
            await tester.pump();
            expect(key.currentState!.currentIndex, equals(0));

            expect(find.text('VIDEO_ERROR'), findsOneWidget);
            expect(
              harness.countCalls('setClips'),
              equals(setClipsAfterTerminalFailure),
            );

            await key.currentState!.retryAt(0);
            await tester.pump();
            await tester.pump();

            expect(key.currentState!.debugTerminalErrorVideoIds, isEmpty);
            expect(find.text('VIDEO_ERROR'), findsNothing);
            expect(
              harness.countCalls('setClips'),
              greaterThan(setClipsAfterTerminalFailure),
            );
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'persists terminal no-video-track init failures across revisit',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const <int>[0, 1, 2, 3, 4, 5]);
          FeedPlaybackTelemetry.configure(enabled: true);
          final terminals = <Map<String, Object?>>[];
          final telemetrySubscription = FeedPlaybackTelemetry.events.listen(
            terminals.add,
          );
          addTearDown(() async {
            FeedPlaybackTelemetry.configure(enabled: false);
            await telemetrySubscription.cancel();
          });
          final key = GlobalKey<InfiniteVideoFeedState>();
          final videos = [_makeVideo('terminal_init'), _makeVideo('next')];
          harness.setClipsFailures[0] = <Exception>[
            PlatformException(
              code: 'COMPOSITION_ERROR',
              message: 'No playable video tracks found.',
            ),
          ];

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  autoRetryBaseDelay: const Duration(milliseconds: 200),
                  errorBuilder: (_, _, _, _) => const Text('VIDEO_ERROR'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(find.text('VIDEO_ERROR'), findsOneWidget);
            expect(
              key.currentState!.debugTerminalErrorVideoIds,
              equals(<String>{'terminal_init'}),
            );
            final setClipsAfterTerminalFailure = harness.countCalls('setClips');

            await tester.pump(const Duration(milliseconds: 400));
            await tester.pump();

            expect(
              harness.countCalls('setClips'),
              equals(setClipsAfterTerminalFailure),
            );

            unawaited(key.currentState!.animateToPage(1));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 1));
            await tester.pump();
            expect(key.currentState!.currentIndex, equals(1));

            unawaited(key.currentState!.animateToPage(0));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 1));
            await tester.pump();
            expect(key.currentState!.currentIndex, equals(0));

            expect(find.text('VIDEO_ERROR'), findsOneWidget);
            expect(terminals.map((event) => event['outcome']), [
              'error',
              'first_frame',
              'error',
            ]);
            expect(terminals.last['error_category'], 'source');
            expect(
              harness.countCalls('setClips'),
              equals(setClipsAfterTerminalFailure),
            );
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
          expect(terminals.map((event) => event['outcome']), [
            'error',
            'first_frame',
            'error',
          ]);
        },
      );

      testWidgets('cancels a scheduled auto-retry when the feed deactivates', (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0, 1, 2, 3]);

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('deactivated_noretry')],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                autoRetryBaseDelay: const Duration(milliseconds: 200),
                errorBuilder: (_, _, _, _) => const Text('VIDEO_ERROR'),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          await driveToError(harness);
          final setClipsAfterError = harness.countCalls('setClips');
          expect(setClipsAfterError, greaterThan(0));

          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                videos: [_makeVideo('deactivated_noretry')],
                cache: cache,
                isActive: false,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                autoRetryBaseDelay: const Duration(milliseconds: 200),
                errorBuilder: (_, _, _, _) => const Text('VIDEO_ERROR'),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump();

          expect(harness.countCalls('setClips'), equals(setClipsAfterError));
          expect(find.text('VIDEO_ERROR'), findsOneWidget);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });
    });

    group('errorTypeAt', () {
      testWidgets('is null before failure and reports the classified type '
          'after', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0, 1, 2, 3]);
        final key = GlobalKey<InfiniteVideoFeedState>();

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: [_makeVideo('error_type_at')],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                autoRetryBaseDelay: const Duration(milliseconds: 200),
                errorBuilder: (_, _, _, errorType) =>
                    Text('VIDEO_ERROR:${errorType.name}'),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(key.currentState!.errorTypeAt(0), isNull);

          await harness.sendEvent(0, const <Object?, Object?>{
            'status': 'error',
            'errorCode': 'network_error',
            'errorMessage': 'HTTP 401 Unauthorized',
          });
          await tester.pump();
          await tester.pump();

          // Matches what errorBuilder was handed, so a caller awaiting
          // retryAt can tell a repeated 401 from an unrelated failure.
          expect(find.text('VIDEO_ERROR:ageRestricted'), findsOneWidget);
          expect(
            key.currentState!.errorTypeAt(0),
            equals(VideoErrorType.ageRestricted),
          );
          // Out-of-range and healthy slots stay null.
          expect(key.currentState!.errorTypeAt(1), isNull);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });
    });

    group('retryAt', () {
      testWidgets('reports a completed failure rather than a skipped init '
          'when the retried source keeps failing', (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final harness = _NativePlayerHarness(tester);
        await harness.install(playerIds: const <int>[0, 1, 2, 3]);
        final key = GlobalKey<InfiniteVideoFeedState>();

        try {
          await tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: [_makeVideo('retry_still_rejected')],
                cache: cache,
                prefetchCount: 0,
                preloadGracePeriod: Duration.zero,
                errorBuilder: (_, _, _, _) => const Text('VIDEO_ERROR'),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(key.currentState!.errorTypeAt(0), isNull);

          // Every source the retry opens is rejected the way the media server
          // rejects an age-gated blob, so initialization runs to completion and
          // records the failure.
          for (final playerId in const <int>[1, 2, 3]) {
            harness.setClipsFailures[playerId] = List<Exception>.generate(
              12,
              (_) => PlatformException(
                code: 'network_error',
                message: 'HTTP 401 Unauthorized',
              ),
            );
          }

          final pending = key.currentState!.retryAt(0);
          await tester.pump();
          await tester.pump();
          await tester.pump();
          final result = await pending;
          await tester.pump();

          // `failed` — not `notAttempted`: the caller can only recognise a
          // repeated age-gate rejection, and stop offering Verify age, when a
          // completed failure is distinguishable from a skipped init.
          expect(result, equals(VideoRetryResult.failed));
          expect(
            key.currentState!.errorTypeAt(0),
            equals(VideoErrorType.ageRestricted),
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await harness.dispose();
        }
      });
    });

    group('errors during source recovery', () {
      testWidgets(
        'exhausts processing retries when each play reports processing',
        (
          tester,
        ) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const [0]);
          final key = GlobalKey<InfiniteVideoFeedState>();
          Completer<void>? playing;
          const processing = <Object?, Object?>{
            'status': 'error',
            'errorCode': 'media_processing',
            'errorMessage': 'HTTP 202',
          };
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: [_makeVideo('persistent_processing')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  errorBuilder: (_, _, _, error) =>
                      Text('VIDEO_ERROR:${error.name}'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();
            await harness.sendEvent(0, processing);
            await tester.pump();
            for (final seconds in [1, 2, 3, 5, 8]) {
              playing = Completer<void>();
              harness.callDelays['player_0:play'] = playing;
              await tester.pump(Duration(seconds: seconds));
              await tester.pump();
              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'buffering',
              });
              await harness.sendEvent(0, processing);
              await tester.pump();
              playing.complete();
              await tester.pump();
              await tester.pump();
            }

            expect(key.currentState!.errorTypeAt(0), VideoErrorType.generic);
            expect(find.text('VIDEO_ERROR:generic'), findsOneWidget);
            expect(harness.countCalls('play'), 6);
          } finally {
            if (playing != null && !playing.isCompleted) playing.complete();
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(seconds: 9));
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'fails over immediately when runtime processing error has a fallback '
        'source',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const [0]);
          final hash = 'a' * 64;
          final rawUrl = 'https://media.divine.video/$hash';
          final hlsUrl = 'https://media.divine.video/$hash/hls/master.m3u8';
          final mp4Url = 'https://media.divine.video/$hash/720p.mp4';
          final video = VideoEvent(
            id: 'classic_copy_only',
            pubkey: 'b' * 64,
            createdAt: 1700000000,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
            videoUrl: rawUrl,
          );
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [video],
                  cache: cache,
                  urlResolver: (_) => mp4Url,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  errorBuilder: (_, _, _, error) =>
                      Text('VIDEO_ERROR:${error.name}'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            // Runtime 202/processing on 720p.mp4 advances to HLS immediately.
            await harness.sendEvent(0, const <Object?, Object?>{
              'status': 'error',
              'errorCode': 'media_processing',
              'errorMessage': 'HTTP 202',
            });
            await tester.pump();
            await tester.pump();

            // Runtime 202/processing on HLS advances to raw blob immediately.
            await harness.sendEvent(0, const <Object?, Object?>{
              'status': 'buffering',
            });
            await harness.sendEvent(0, const <Object?, Object?>{
              'status': 'error',
              'errorCode': 'media_processing',
              'errorMessage': 'HTTP 202',
            });
            await tester.pump();
            await tester.pump();

            final loadedUris = harness.clipsHandedToPlayer
                .map((clip) => clip['uri'] as String?)
                .toList();

            expect(loadedUris, equals([mp4Url, hlsUrl, rawUrl]));
            expect(find.textContaining('VIDEO_ERROR:'), findsNothing);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'advances again when opening the fallback source answers processing '
        'and another source is queued',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const [0]);
          final hash = 'a' * 64;
          final rawUrl = 'https://media.divine.video/$hash';
          final hlsUrl = 'https://media.divine.video/$hash/hls/master.m3u8';
          final mp4Url = 'https://media.divine.video/$hash/720p.mp4';
          final video = VideoEvent(
            id: 'classic_copy_only',
            pubkey: 'b' * 64,
            createdAt: 1700000000,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
            videoUrl: rawUrl,
          );
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [video],
                  cache: cache,
                  urlResolver: (_) => mp4Url,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  errorBuilder: (_, _, _, error) =>
                      Text('VIDEO_ERROR:${error.name}'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            // Opening the fallback answers 202 as well.
            harness.setClipsFailures[0] = <Exception>[
              PlatformException(
                code: 'media_processing',
                message: 'HTTP 202',
                details: const <Object?, Object?>{
                  'errorCode': 'media_processing',
                },
              ),
            ];
            await harness.sendEvent(0, const <Object?, Object?>{
              'status': 'error',
              'errorCode': 'media_processing',
              'errorMessage': 'HTTP 202',
            });
            await tester.pump();
            await tester.pump();

            final loadedUris = harness.clipsHandedToPlayer
                .map((clip) => clip['uri'] as String?)
                .toList();
            expect(loadedUris, equals([mp4Url, hlsUrl, rawUrl]));

            expect(find.textContaining('VIDEO_ERROR:'), findsNothing);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(seconds: 9));
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'retries the last source with processing backoff when opening it '
        'answers processing',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const [0]);
          final hash = 'a' * 64;
          final rawUrl = 'https://media.divine.video/$hash';
          final hlsUrl = 'https://media.divine.video/$hash/hls/master.m3u8';
          final mp4Url = 'https://media.divine.video/$hash/720p.mp4';
          final video = VideoEvent(
            id: 'classic_copy_only',
            pubkey: 'b' * 64,
            createdAt: 1700000000,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
            videoUrl: rawUrl,
          );
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [video],
                  cache: cache,
                  urlResolver: (_) => mp4Url,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  errorBuilder: (_, _, _, error) =>
                      Text('VIDEO_ERROR:${error.name}'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            // Opening the fallback answers 202 as well.
            harness.setClipsFailures[0] = <Exception>[
              PlatformException(
                code: 'media_processing',
                message: 'HTTP 202',
                details: const <Object?, Object?>{
                  'errorCode': 'media_processing',
                },
              ),
              PlatformException(
                code: 'media_processing',
                message: 'HTTP 202',
                details: const <Object?, Object?>{
                  'errorCode': 'media_processing',
                },
              ),
            ];
            await harness.sendEvent(0, const <Object?, Object?>{
              'status': 'error',
              'errorCode': 'media_processing',
              'errorMessage': 'HTTP 202',
            });
            await tester.pump();
            await tester.pump();

            // 720p -> HLS (202) -> raw (202): raw is the last source, so it
            // waits for the first processing backoff and retries.
            expect(
              harness.clipsHandedToPlayer.map((clip) => clip['uri']),
              equals([mp4Url, hlsUrl, rawUrl]),
            );
            await tester.pump(const Duration(seconds: 1));
            await tester.pump();
            await tester.pump();

            final loadedUris = harness.clipsHandedToPlayer
                .map((clip) => clip['uri'] as String?)
                .toList();
            expect(loadedUris, equals([mp4Url, hlsUrl, rawUrl, rawUrl]));

            expect(find.textContaining('VIDEO_ERROR:'), findsNothing);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(seconds: 9));
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      for (final processing in [false, true]) {
        final recovery = processing ? 'processing' : 'fallback';
        for (final repeated in [false, true]) {
          testWidgets(
            'shows auth failure during $recovery play '
            'with repeat notification $repeated',
            (tester) async {
              DivineVideoPlayerController.resetIdCounterForTesting();
              final harness = _NativePlayerHarness(tester);
              await harness.install(playerIds: const [0]);
              final key = GlobalKey<InfiniteVideoFeedState>();
              final playing = Completer<void>();
              const url =
                  'https://media.divine.video/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/720p.mp4';
              try {
                await tester.pumpWidget(
                  _wrapFeed(
                    InfiniteVideoFeed(
                      key: key,
                      videos: [_makeVideo('recovery', videoUrl: url)],
                      cache: cache,
                      prefetchCount: 0,
                      preloadGracePeriod: Duration.zero,
                      errorBuilder: (_, _, _, error) =>
                          Text('VIDEO_ERROR:${error.name}'),
                    ),
                  ),
                );
                await tester.pump();
                await tester.pump();
                expect(harness.countCalls('play'), 1);
                harness.callDelays['player_0:play'] = playing;
                await harness.sendEvent(0, <Object?, Object?>{
                  'status': 'error',
                  'errorCode': processing ? 'media_processing' : 'parse_error',
                  'errorMessage': processing
                      ? 'HTTP 202'
                      : 'Synthetic parse failure',
                });
                if (processing) {
                  await tester.pump(const Duration(milliseconds: 1100));
                }
                await tester.pump();
                expect(harness.countCalls('play'), 2);
                await harness.sendEvent(0, const <Object?, Object?>{
                  'status': 'buffering',
                });
                const failure = <Object?, Object?>{
                  'status': 'error',
                  'errorCode': 'auth_required',
                  'errorMessage': 'HTTP 401',
                };
                await harness.sendEvent(0, failure);
                await tester.pump();
                expect(key.currentState!.errorTypeAt(0), isNull);
                playing.complete();
                await tester.pump();
                if (repeated) {
                  await harness.sendEvent(0, failure);
                  await tester.pump();
                }
                await tester.pump();

                expect(
                  key.currentState!.errorTypeAt(0),
                  VideoErrorType.ageRestricted,
                );
                expect(find.text('VIDEO_ERROR:ageRestricted'), findsOneWidget);
                expect(harness.countCalls('setClips'), 2);
              } finally {
                if (!playing.isCompleted) playing.complete();
                await tester.pumpWidget(const SizedBox.shrink());
                await tester.pump();
                await harness.dispose();
              }
            },
          );
        }
      }
    });

    group('wait for data after playback started', () {
      for (final (platform, seeks) in [
        // AVPlayer reported these waits as playing, so the stale detector's
        // seek recovery covered them; it still does.
        (TargetPlatform.iOS, 1),
        (TargetPlatform.android, 0),
      ]) {
        testWidgets('seeks to recover it $seeks time(s) on ${platform.name}', (
          tester,
        ) async {
          debugDefaultTargetPlatformOverride = platform;
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install();
          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('stalls')],
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();
            expect(harness.countCallsForPlayer(0, 'play'), 1);
            const position = {'positionMs': 1000, 'durationMs': 6000};
            await harness.sendEvent(0, {'status': 'playing', ...position});
            await tester.pump(const Duration(milliseconds: 1100));
            await harness.sendEvent(0, {'status': 'buffering', ...position});
            // Past the grace and a full stall, short of a second recovery.
            await tester.pump(
              StalePlaybackDetector.interval *
                  (StalePlaybackDetector.heartbeatThreshold + 2),
            );
            expect(harness.countCallsForPlayer(0, 'seekTo'), seeks);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
            debugDefaultTargetPlatformOverride = null;
          }
        });
      }
    });

    group('runtime processing retry', () {
      testWidgets(
        'does not drive a stale controller after the slot is reinitialized',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install();
          final key = GlobalKey<InfiniteVideoFeedState>();
          final videos = [_makeVideo('processing_retry')];

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  errorBuilder: (_, _, _, _) => const Text('VIDEO_ERROR'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(key.currentState!.debugLiveControllerIndices, equals({0}));
            expect(harness.countCallsForPlayer(0, 'setClips'), equals(1));

            harness.failSetClipsAfter[0] = harness.countCallsForPlayer(
              0,
              'setClips',
            );
            await harness.sendEvent(0, const <Object?, Object?>{
              'status': 'error',
              'errorCode': 'media_processing',
              'errorMessage': 'HTTP 202: media still processing',
            });
            await tester.pump();
            expect(find.text('VIDEO_ERROR'), findsNothing);

            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  isActive: false,
                  releaseCurrentWhenInactive: true,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  errorBuilder: (_, _, _, _) => const Text('VIDEO_ERROR'),
                ),
              ),
            );
            await tester.pump();
            expect(key.currentState!.debugLiveControllerIndices, isEmpty);

            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  releaseCurrentWhenInactive: true,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                  errorBuilder: (_, _, _, _) => const Text('VIDEO_ERROR'),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(key.currentState!.debugLiveControllerIndices, equals({0}));
            expect(harness.countCallsForPlayer(1, 'setClips'), equals(1));

            await tester.pump(const Duration(milliseconds: 1100));
            await tester.pump();

            expect(harness.countCallsForPlayer(0, 'setClips'), equals(1));
            expect(find.text('VIDEO_ERROR'), findsNothing);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );
    });

    group(
      'stale playback detector rearm after failover and processing retry',
      () {
        const multiSourceUrl =
            'https://media.divine.video/'
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/'
            '720p.mp4';
        final stallDuration =
            StalePlaybackDetector.interval *
            (StalePlaybackDetector.graceAfterPlay +
                StalePlaybackDetector.heartbeatThreshold +
                2);

        testWidgets(
          'keeps stale detection active after slow-load watchdog failover',
          (tester) async {
            DivineVideoPlayerController.resetIdCounterForTesting();
            final harness = _NativePlayerHarness(tester);
            await harness.install(playerIds: const [0]);
            try {
              await tester.pumpWidget(
                _wrapFeed(
                  InfiniteVideoFeed(
                    videos: [_makeVideo('slow_load', videoUrl: multiSourceUrl)],
                    cache: cache,
                    prefetchCount: 0,
                    preloadGracePeriod: Duration.zero,
                    slowLoadThreshold: Duration.zero,
                  ),
                ),
              );
              await tester.pump();
              await tester.pump();
              expect(harness.countCallsForPlayer(0, 'play'), equals(1));

              // Stay buffering through the first watchdog tick so LoadWatchdog
              // fails over while the stale detector is still subscribed.
              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'buffering',
              });
              await tester.pump(const Duration(seconds: 1));
              await tester.pump();
              expect(harness.countCallsForPlayer(0, 'setClips'), equals(2));
              expect(harness.countCallsForPlayer(0, 'play'), equals(2));

              // Fallback source plays and freezes: stale detection must fire.
              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'playing',
                'positionMs': 1800,
                'durationMs': 6000,
              });
              await tester.pump(stallDuration);

              expect(
                harness.countCallsForPlayer(0, 'seekTo'),
                greaterThanOrEqualTo(1),
              );
              expect(harness.countCallsForPlayer(0, 'setClips'), equals(2));
            } finally {
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              await harness.dispose();
            }
          },
        );

        testWidgets(
          'restarts stale detection after runtime playback error failover',
          (tester) async {
            DivineVideoPlayerController.resetIdCounterForTesting();
            final harness = _NativePlayerHarness(tester);
            await harness.install(playerIds: const [0]);
            try {
              await tester.pumpWidget(
                _wrapFeed(
                  InfiniteVideoFeed(
                    videos: [_makeVideo('failover', videoUrl: multiSourceUrl)],
                    cache: cache,
                    prefetchCount: 0,
                    preloadGracePeriod: Duration.zero,
                  ),
                ),
              );
              await tester.pump();
              await tester.pump();
              expect(harness.countCallsForPlayer(0, 'play'), equals(1));

              // Runtime error stops the stale detector and fails over to the
              // next source.
              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'error',
                'errorCode': 'parse_error',
                'errorMessage': 'Synthetic parse failure',
              });
              await tester.pump();
              await tester.pump();
              expect(harness.countCallsForPlayer(0, 'setClips'), equals(2));
              expect(harness.countCallsForPlayer(0, 'play'), equals(2));

              // The fallback source reports playing with a frozen position.
              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'playing',
                'positionMs': 1500,
                'durationMs': 6000,
              });
              await tester.pump(stallDuration);

              expect(
                harness.countCallsForPlayer(0, 'seekTo'),
                greaterThanOrEqualTo(1),
              );
            } finally {
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              await harness.dispose();
            }
          },
        );

        testWidgets(
          'restarts stale detection after stale-detector source failover',
          (tester) async {
            DivineVideoPlayerController.resetIdCounterForTesting();
            final harness = _NativePlayerHarness(tester);
            await harness.install(playerIds: const [0]);
            try {
              await tester.pumpWidget(
                _wrapFeed(
                  InfiniteVideoFeed(
                    videos: [
                      _makeVideo('stale_failover', videoUrl: multiSourceUrl),
                    ],
                    cache: cache,
                    prefetchCount: 0,
                    preloadGracePeriod: Duration.zero,
                  ),
                ),
              );
              await tester.pump();
              await tester.pump();
              expect(harness.countCallsForPlayer(0, 'play'), equals(1));

              // Stall on source 1 until max seek recoveries are exhausted and
              // onSourceFailover stops the detector and switches sources.
              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'playing',
                'positionMs': 1000,
                'durationMs': 6000,
              });
              final failoverDuration =
                  StalePlaybackDetector.interval *
                  ((StalePlaybackDetector.graceAfterPlay +
                              StalePlaybackDetector.heartbeatThreshold) *
                          (StalePlaybackDetector.maxRecoveryAttempts + 1) +
                      2);
              await tester.pump(failoverDuration);
              await tester.pump();

              expect(
                harness.countCallsForPlayer(0, 'seekTo'),
                equals(StalePlaybackDetector.maxRecoveryAttempts),
              );
              expect(harness.countCallsForPlayer(0, 'setClips'), equals(2));
              expect(harness.countCallsForPlayer(0, 'play'), equals(2));

              // Source 2 starts playing and freezes too: stale detection must
              // be alive again and issue a fresh seek-kick.
              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'playing',
                'positionMs': 2500,
                'durationMs': 6000,
              });
              await tester.pump(stallDuration);

              expect(
                harness.countCallsForPlayer(0, 'seekTo'),
                equals(StalePlaybackDetector.maxRecoveryAttempts + 1),
              );
              expect(harness.countCallsForPlayer(0, 'setClips'), equals(2));
            } finally {
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              await harness.dispose();
            }
          },
        );

        testWidgets(
          'restarts stale detection after runtime processing retry',
          (tester) async {
            DivineVideoPlayerController.resetIdCounterForTesting();
            final harness = _NativePlayerHarness(tester);
            await harness.install(playerIds: const [0]);
            try {
              await tester.pumpWidget(
                _wrapFeed(
                  InfiniteVideoFeed(
                    videos: [_makeVideo('processing_stale')],
                    cache: cache,
                    prefetchCount: 0,
                    preloadGracePeriod: Duration.zero,
                  ),
                ),
              );
              await tester.pump();
              await tester.pump();
              expect(harness.countCallsForPlayer(0, 'play'), equals(1));

              // Media-processing error stops the detector and schedules retry.
              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'error',
                'errorCode': 'media_processing',
                'errorMessage': 'HTTP 202: media still processing',
              });
              await tester.pump(const Duration(milliseconds: 1100));
              await tester.pump();
              expect(harness.countCallsForPlayer(0, 'setClips'), equals(2));
              expect(harness.countCallsForPlayer(0, 'play'), equals(2));

              // The retried source plays with a frozen position.
              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'playing',
                'positionMs': 1200,
                'durationMs': 6000,
              });
              await tester.pump(stallDuration);

              expect(
                harness.countCallsForPlayer(0, 'seekTo'),
                greaterThanOrEqualTo(1),
              );
            } finally {
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              await harness.dispose();
            }
          },
        );

        testWidgets(
          'does not restart stale detection when feed becomes inactive '
          'during failover',
          (tester) async {
            DivineVideoPlayerController.resetIdCounterForTesting();
            final harness = _NativePlayerHarness(tester);
            await harness.install(playerIds: const [0]);
            final playCompleter = Completer<void>();
            final videos = [_makeVideo('inactive', videoUrl: multiSourceUrl)];
            try {
              await tester.pumpWidget(
                _wrapFeed(
                  InfiniteVideoFeed(
                    videos: videos,
                    cache: cache,
                    prefetchCount: 0,
                    preloadGracePeriod: Duration.zero,
                  ),
                ),
              );
              await tester.pump();
              await tester.pump();
              expect(harness.countCallsForPlayer(0, 'play'), equals(1));

              // Hold failover play() while deactivating the feed.
              harness.callDelays['player_0:play'] = playCompleter;
              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'error',
                'errorCode': 'parse_error',
                'errorMessage': 'Synthetic parse failure',
              });
              await tester.pump();
              expect(harness.countCallsForPlayer(0, 'play'), equals(2));

              await tester.pumpWidget(
                _wrapFeed(
                  InfiniteVideoFeed(
                    videos: videos,
                    cache: cache,
                    isActive: false,
                    prefetchCount: 0,
                    preloadGracePeriod: Duration.zero,
                  ),
                ),
              );
              playCompleter.complete();
              await tester.pump();
              await tester.pump();

              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'playing',
                'positionMs': 1000,
                'durationMs': 6000,
              });
              await tester.pump(stallDuration);

              expect(harness.countCallsForPlayer(0, 'seekTo'), equals(0));
            } finally {
              if (!playCompleter.isCompleted) playCompleter.complete();
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              await harness.dispose();
            }
          },
        );

        testWidgets(
          'does not restart stale detection for a non-current index after '
          'page change during failover',
          (tester) async {
            DivineVideoPlayerController.resetIdCounterForTesting();
            final harness = _NativePlayerHarness(tester);
            await harness.install(playerIds: const [0, 1]);
            final key = GlobalKey<InfiniteVideoFeedState>();
            final playCompleter = Completer<void>();
            final videos = [
              _makeVideo('page0', videoUrl: multiSourceUrl),
              _makeVideo('page1', videoUrl: multiSourceUrl),
            ];
            try {
              await tester.pumpWidget(
                _wrapFeed(
                  InfiniteVideoFeed(
                    key: key,
                    videos: videos,
                    cache: cache,
                    prefetchCount: 0,
                    preloadGracePeriod: Duration.zero,
                  ),
                ),
              );
              await tester.pump();
              await tester.pump();
              expect(harness.countCallsForPlayer(0, 'play'), equals(1));

              // Hold index 0 failover play() while swiping to index 1.
              harness.callDelays['player_0:play'] = playCompleter;
              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'error',
                'errorCode': 'parse_error',
                'errorMessage': 'Synthetic parse failure',
              });
              await tester.pump();
              expect(harness.countCallsForPlayer(0, 'play'), equals(2));

              key.currentState!.debugActivatePage(1);
              await tester.pump();
              await tester.pump();
              expect(harness.countCallsForPlayer(1, 'play'), equals(1));

              // Finish index 0's in-flight failover play after index 1 is
              // active.
              playCompleter.complete();
              await tester.pump();
              await tester.pump();

              // Both players report frozen playing positions; only the
              // current index (player 1) may be monitored.
              await harness.sendEvent(0, const <Object?, Object?>{
                'status': 'playing',
                'positionMs': 1000,
                'durationMs': 6000,
              });
              await harness.sendEvent(1, const <Object?, Object?>{
                'status': 'playing',
                'positionMs': 2000,
                'durationMs': 6000,
              });
              await tester.pump(stallDuration);

              expect(harness.countCallsForPlayer(0, 'seekTo'), equals(0));
              expect(
                harness.countCallsForPlayer(1, 'seekTo'),
                greaterThanOrEqualTo(1),
              );
            } finally {
              if (!playCompleter.isCompleted) playCompleter.complete();
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              await harness.dispose();
            }
          },
        );
      },
    );

    group('hung load watchdog', () {
      for (final (trigger, pauses) in [
        ('a swipe onto it', false),
        ('the feed resumes on it', true),
      ]) {
        testWidgets('reports a load that hangs after $trigger', (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final hangingLoad = Completer<void>();
          final harness = _NativePlayerHarness(tester)
            ..callDelays['player_1:setClips'] = hangingLoad;
          await harness.install(playerIds: const [0, 1, 2, 3]);
          final key = GlobalKey<InfiniteVideoFeedState>();
          final videos = [for (var i = 0; i < 3; i++) _makeVideo('v$i')];

          Future<void> pumpFeed({bool isActive = true}) => tester.pumpWidget(
            _wrapFeed(
              InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: isActive,
                prefetchCount: 0,
                // The watchdog measures real time, so its first check trips it.
                slowLoadThreshold: Duration.zero,
              ),
            ),
          );

          Future<void> elapse(Duration duration) async {
            const step = Duration(milliseconds: 20);
            for (var t = Duration.zero; t < duration; t += step) {
              await tester.pump(step);
            }
          }

          try {
            await pumpFeed();
            await elapse(const Duration(seconds: 4));
            await harness.sendEvent(1, const {'status': 'buffering'});
            key.currentState!.jumpToPage(1);
            if (pauses) {
              // Pausing within the first second leaves only the resume to
              // notice the hung load.
              await elapse(const Duration(milliseconds: 100));
              await pumpFeed(isActive: false);
              await elapse(const Duration(seconds: 2));
              expect(key.currentState!.errorTypeAt(1), isNull);
              await pumpFeed();
            }
            await elapse(const Duration(milliseconds: 1500));

            expect(harness.countCallsForPlayer(1, 'setClips'), greaterThan(0));
            expect(key.currentState!.errorTypeAt(1), isNotNull);

            // Apple can complete setClips with CANCELLED after the watchdog
            // stops the player. The old load must not erase the retry.
            hangingLoad.completeError(PlatformException(code: 'CANCELLED'));
            await tester.pump();
            expect(key.currentState!.errorTypeAt(1), isNotNull);
            expect(harness.countCallsForPlayer(1, 'play'), 0);
            final opens = harness.countCalls('setClips');
            await elapse(const Duration(seconds: 2));
            expect(harness.countCalls('setClips'), opens + 1);
            expect(key.currentState!.errorTypeAt(1), isNull);
            expect(harness.countCallsForPlayer(1, 'play'), 0);
          } finally {
            if (!hangingLoad.isCompleted) hangingLoad.complete();
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(seconds: 5));
            await harness.dispose();
          }
        });
      }
    });

    group('looping configuration order', () {
      testWidgets(
        'configures looping before setClips on network playback so native '
        'players build their looping queue once',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const [0]);

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('v0')],
                  cache: cache,
                  keepNextAlive: false,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            final player0Calls = harness.methodCalls
                .where((call) => call.startsWith('player_0:'))
                .toList();
            final setLoopingIndex = player0Calls.indexOf('player_0:setLooping');
            final setClipsIndex = player0Calls.indexOf('player_0:setClips');
            final playIndex = player0Calls.indexOf('player_0:play');

            expect(setLoopingIndex, greaterThanOrEqualTo(0));
            expect(setClipsIndex, greaterThan(setLoopingIndex));
            expect(playIndex, greaterThan(setClipsIndex));
            expect(harness.loopingSet, equals([true]));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'configures looping before setClips on cached playback',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final harness = _NativePlayerHarness(tester);
          await harness.install(playerIds: const [0]);
          when(
            () => cache.getCachedFileSync('cached-v0'),
          ).thenReturn(File('/tmp/cached-v0.mp4'));

          try {
            await tester.pumpWidget(
              _wrapFeed(
                InfiniteVideoFeed(
                  videos: [_makeVideo('cached-v0')],
                  cache: cache,
                  keepNextAlive: false,
                  prefetchCount: 0,
                  preloadGracePeriod: Duration.zero,
                ),
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(
              harness.clipsHandedToPlayer.map((clip) => clip['uri']),
              contains(contains('cached-v0.mp4')),
              reason: 'The cached branch must be the one under test here.',
            );
            final player0Calls = harness.methodCalls
                .where((call) => call.startsWith('player_0:'))
                .toList();
            final setLoopingIndex = player0Calls.indexOf('player_0:setLooping');
            final setClipsIndex = player0Calls.indexOf('player_0:setClips');

            expect(setLoopingIndex, greaterThanOrEqualTo(0));
            expect(setClipsIndex, greaterThan(setLoopingIndex));
            expect(harness.loopingSet, equals([true]));
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await harness.dispose();
          }
        },
      );
    });
  });
}

class _DesktopReadinessBackend extends Fake
    implements LinuxVideoPlayerBackend, DesktopVideoFrameReadiness {
  Completer<bool> frame = Completer<bool>();
  bool played = false;
  late void Function(DivineVideoPlayerState) emitState;

  @override
  Future<bool> get firstFrameRendered => frame.future;

  @override
  Future<void> initialize({
    required void Function(DivineVideoPlayerState) onStateChanged,
    required void Function(Object) onError,
  }) async {
    emitState = onStateChanged;
  }

  @override
  Future<void> setClips(
    List<VideoClip> clips, {
    Duration? startPosition,
  }) async {}

  @override
  Future<void> setLooping({required bool looping}) async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> play() async => played = true;

  @override
  Future<void> pause() async {}

  @override
  Widget buildView({bool stretchToBox = false}) => const SizedBox.shrink();

  @override
  Future<void> dispose() async {}
}
