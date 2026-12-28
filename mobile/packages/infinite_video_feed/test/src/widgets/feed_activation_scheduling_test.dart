import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';

class _MockFile extends Mock implements File {
  _MockFile(this._path);

  final String _path;

  @override
  String get path => _path;
}

class _SimTransfer {
  _SimTransfer({
    required this.videoKey,
    required this.kind,
    required this.totalBytes,
    required this.ttfbMs,
    this.readyThresholdBytes,
    this.pauseAfterBytes,
    this.onReady,
    this.onProgress,
    this.onComplete,
  }) : remainingTtfbMs = ttfbMs;

  final String videoKey;
  final String kind;
  final int totalBytes;
  int remainingTtfbMs;
  final int ttfbMs;
  final int? readyThresholdBytes;
  int? pauseAfterBytes;
  final void Function()? onReady;
  final void Function(int bytes)? onProgress;
  final void Function({required bool cancelled})? onComplete;

  double downloadedBytes = 0;
  bool readyFired = false;
  bool done = false;
  bool cancelled = false;

  bool get isWaitingForData =>
      !done &&
      !cancelled &&
      (pauseAfterBytes == null || downloadedBytes < pauseAfterBytes!);

  void cancel() {
    if (done || cancelled) return;
    cancelled = true;
    done = true;
    onComplete?.call(cancelled: true);
  }
}

class _SharedLink {
  _SharedLink({required this.bandwidthBytesPerSec});

  final int bandwidthBytesPerSec;
  final List<_SimTransfer> _transfers = [];
  int totalBytesDownloaded = 0;
  int cancelledPrefetchBytes = 0;
  final playerOpens = <String>[];
  final Map<String, Set<String>> sourcesByVideo = {};

  _SimTransfer start(_SimTransfer t) {
    if (t.kind == 'player') playerOpens.add(t.videoKey);
    _transfers.add(t);
    (sourcesByVideo[t.videoKey] ??= {}).add(t.kind);
    return t;
  }

  void tick(int deltaMs) {
    final active = _transfers.where((t) => t.isWaitingForData).toList();
    if (active.isEmpty) return;

    final streaming = <_SimTransfer>[];
    for (final t in active) {
      if (t.remainingTtfbMs > 0) {
        t.remainingTtfbMs = math.max(0, t.remainingTtfbMs - deltaMs);
      } else {
        streaming.add(t);
      }
    }

    if (streaming.isEmpty) return;
    final bytesPerStream =
        (bandwidthBytesPerSec * (deltaMs / 1000.0)) / streaming.length;

    for (final t in streaming) {
      final ceiling = t.pauseAfterBytes != null
          ? math.min(t.totalBytes, t.pauseAfterBytes!)
          : t.totalBytes;
      final remaining = ceiling - t.downloadedBytes;
      if (remaining <= 0) continue;
      final chunk = math.min(bytesPerStream, remaining);
      t.downloadedBytes += chunk;
      totalBytesDownloaded += chunk.round();
      t.onProgress?.call(t.downloadedBytes.round());

      if (!t.readyFired &&
          t.readyThresholdBytes != null &&
          t.downloadedBytes >= t.readyThresholdBytes!) {
        t.readyFired = true;
        t.onReady?.call();
      }
      if (t.downloadedBytes >= t.totalBytes && !t.done) {
        t.done = true;
        t.onComplete?.call(cancelled: false);
      }
    }

    _transfers.removeWhere((t) => t.done);
  }

  void recordCancel(_SimTransfer t) {
    if (t.kind == 'prefetch') {
      cancelledPrefetchBytes += t.downloadedBytes.round();
    }
    t.cancel();
    _transfers.remove(t);
  }

  int get doubleDownloadedVideos =>
      sourcesByVideo.values.where((s) => s.length > 1).length;
}

class _SimDownload implements CancellableDownload {
  _SimDownload(this._link, this._videoKey, this._filePath, this._totalBytes) {
    _transfer = _link.start(
      _SimTransfer(
        videoKey: _videoKey,
        kind: 'prefetch',
        totalBytes: _totalBytes,
        ttfbMs: 80,
        onProgress: (bytes) {
          if (!_progressController.isClosed) _progressController.add(bytes);
        },
        onComplete: ({required cancelled}) {
          if (!_completer.isCompleted) {
            if (cancelled) {
              _completer.complete(const CancellableDownloadResult(file: null));
            } else {
              final f = _MockFile(_filePath);
              onFileCached?.call(_videoKey, f);
              _completer.complete(CancellableDownloadResult(file: f));
            }
          }
          unawaited(_progressController.close());
        },
      ),
    );
  }

  final _SharedLink _link;
  final String _videoKey;
  final String _filePath;
  final int _totalBytes;
  void Function(String key, File file)? onFileCached;

  late final _SimTransfer _transfer;
  final _completer = Completer<CancellableDownloadResult>();
  final _progressController = StreamController<int>.broadcast(sync: true);
  bool _cancelled = false;

  @override
  void cancel() {
    if (_cancelled || _completer.isCompleted) return;
    _cancelled = true;
    _link.recordCancel(_transfer);
  }

  @override
  Future<File?> get file async => (await result).file;

  @override
  bool get isCancelled => _cancelled;

  @override
  Stream<int> get progressBytes => _progressController.stream;

  @override
  Future<CancellableDownloadResult> get result => _completer.future;
}

class _SimMediaCache extends Mock implements MediaCacheManager {
  _SimMediaCache({
    required this.link,
    required this.videoSizeBytes,
    Set<String> preCachedKeys = const {},
  }) {
    for (final key in preCachedKeys) {
      files[key] = _MockFile('/cache/$key.mp4');
    }
  }

  final _SharedLink link;
  final int videoSizeBytes;
  final Map<String, File> files = {};

  @override
  File? getCachedFileSync(String key) => files[key];

  @override
  Future<void> removeCachedFile(String key) async {
    files.remove(key);
  }

  @override
  CancellableCacheOperation cacheFileCancellable(
    String url, {
    required String key,
    String? aliasKey,
    Map<String, String>? authHeaders,
  }) {
    final existing = files[key];
    if (existing != null) {
      return CancellableCacheOperation.completed(existing);
    }
    final dl = _SimDownload(link, key, '/cache/$key.mp4', videoSizeBytes)
      ..onFileCached = (k, f) {
        files[k] = f;
        if (aliasKey != null) files[aliasKey] = f;
      };
    return CancellableCacheOperation.fromDownload(dl, cacheKey: key);
  }
}

class _SimPlayerState {
  _SimPlayerState(this.id);

  final int id;
  bool disposed = false;
  bool initialized = false;
  bool hasDecodedOnce = false;
  bool playing = false;
  bool firstFrameSent = false;
  bool isLocal = false;
  int sourceEpoch = 0;
  _SimTransfer? transfer;
  int decodeRemainingMs = 0;
  bool waitingForDecode = false;
  int initRemainingMs = 0;
  Completer<void>? initCompleter;
  int localReadyRemainingMs = 0;
  Completer<void>? pendingSetClips;
  int playCallsForCurrentClip = 0;
}

class _SimNativePlayers {
  _SimNativePlayers({
    required this.tester,
    required this.link,
    required this.videoSizeBytes,
    required this.initialBufferBytes,
  });

  final WidgetTester tester;
  final _SharedLink link;
  final int videoSizeBytes;
  final int initialBufferBytes;

  static const _globalChannel = MethodChannel('divine_video_player');
  static const _codec = StandardMethodCodec();

  final Map<int, _SimPlayerState> _players = {};
  final Set<int> _installedIds = {};
  int createCount = 0;
  int disposeCount = 0;
  int resetForReuseCount = 0;
  int peakLivePlayers = 0;
  int duplicatePlayCount = 0;
  bool failNextReset = false;
  final failedResetPlayers = <int>{};
  final loadedAfterFailedReset = <int>{};

  void install({int maxPlayers = 40}) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _globalChannel,
      (call) async {
        if (call.method == 'create') {
          final id = (call.arguments as Map)['id'] as int;
          createCount++;
          final state = _SimPlayerState(id);
          _players[id] = state;
          final live = _players.values.where((p) => !p.disposed).length;
          if (live > peakLivePlayers) peakLivePlayers = live;
          final ready = Completer<void>();
          state
            ..initCompleter = ready
            ..initRemainingMs = 45;
          await ready.future;
          state.initialized = true;
          return <Object?, Object?>{
            'textureId': id,
            'playbackTelemetrySupported': true,
            'surfaceActivitySupported': true,
            'requiresExplicitPlayback': false,
          };
        }
        if (call.method == 'dispose') {
          final id = (call.arguments as Map)['id'] as int;
          _markDisposed(id);
          return null;
        }
        return null;
      },
    );

    for (var id = 0; id < maxPlayers; id++) {
      _installedIds.add(id);
      final channel = MethodChannel('divine_video_player/player_$id');
      final events = 'divine_video_player/player_$id/events';

      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async {
          final p = _players[id];
          if (p == null || p.disposed) return null;
          switch (call.method) {
            case 'setLooping':
            case 'setVolume':
            case 'setSurfaceActive':
              return null;
            case 'pause':
              p.playing = false;
              if (p.transfer != null && !p.isLocal) {
                final current = p.transfer!.downloadedBytes.round();
                p.transfer!.pauseAfterBytes = math.max(current, 500000);
              }
              return null;
            case 'stop':
            case 'resetForReuse':
              if (call.method == 'resetForReuse' && failNextReset) {
                failNextReset = false;
                failedResetPlayers.add(id);
                throw PlatformException(code: 'RESET_FAILED');
              }
              if (call.method == 'resetForReuse') resetForReuseCount++;
              p
                ..playing = false
                ..firstFrameSent = false
                ..waitingForDecode = false
                ..decodeRemainingMs = 0
                ..localReadyRemainingMs = 0
                ..playCallsForCurrentClip = 0;
              if (p.transfer != null) {
                link.recordCancel(p.transfer!);
                p.transfer = null;
              }
              if (p.pendingSetClips != null &&
                  !p.pendingSetClips!.isCompleted) {
                p.pendingSetClips!.complete();
              }
              return null;
            case 'play':
              p.playCallsForCurrentClip++;
              if (p.playCallsForCurrentClip > 1) duplicatePlayCount++;
              p.playing = true;
              if (p.transfer != null) {
                p.transfer!.pauseAfterBytes = null;
              }
              _emitState(p);
              return null;
            case 'setClips':
              if (failedResetPlayers.contains(id)) {
                loadedAfterFailedReset.add(id);
              }
              final args = (call.arguments! as Map).cast<Object?, Object?>();
              final clips = (args['clips']! as List)
                  .cast<Map<Object?, Object?>>();
              final uri = clips.first['uri']! as String;
              p.sourceEpoch = (args['sourceEpoch'] as int?) ?? p.sourceEpoch;
              if (p.transfer != null) {
                link.recordCancel(p.transfer!);
                p.transfer = null;
              }
              p
                ..firstFrameSent = false
                ..playCallsForCurrentClip = 0;

              final completer = Completer<void>();
              p.pendingSetClips = completer;

              if (uri.startsWith('/cache/')) {
                p.isLocal = true;
                p.localReadyRemainingMs = p.hasDecodedOnce ? 35 : 65;
              } else {
                p.isLocal = false;
                final key = Uri.parse(uri).pathSegments.last.replaceFirst(
                  '.mp4',
                  '',
                );
                final decodeMs = p.hasDecodedOnce ? 30 : 55;
                p.transfer = link.start(
                  _SimTransfer(
                    videoKey: key,
                    kind: 'player',
                    totalBytes: videoSizeBytes,
                    ttfbMs: 80,
                    readyThresholdBytes: initialBufferBytes,
                    pauseAfterBytes: p.playing ? null : 500000,
                    onReady: () {
                      if (p.disposed ||
                          !identical(p.pendingSetClips, completer)) {
                        return;
                      }
                      p
                        ..waitingForDecode = true
                        ..decodeRemainingMs = decodeMs;
                      if (!completer.isCompleted) completer.complete();
                    },
                  ),
                );
              }
              await completer.future;
              return null;
          }
          return null;
        },
      );

      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        events,
        (message) {
          final call = _codec.decodeMethodCall(message);
          if (call.method == 'cancel') {
            _markDisposed(id);
          }
          return Future.value(_codec.encodeSuccessEnvelope(null));
        },
      );
    }
  }

  Future<void> advanceMs(int totalMs) async {
    const step = 25;
    for (var elapsed = 0; elapsed < totalMs; elapsed += step) {
      link.tick(step);
      tick(step);
      await tester.pump(const Duration(milliseconds: step));
    }
  }

  void tick(int deltaMs) {
    for (final p in _players.values) {
      if (p.disposed) continue;
      if (p.initCompleter != null && !p.initCompleter!.isCompleted) {
        p.initRemainingMs -= deltaMs;
        if (p.initRemainingMs <= 0) {
          p.initCompleter!.complete();
          p.initCompleter = null;
        }
      }
      if (p.localReadyRemainingMs > 0) {
        p.localReadyRemainingMs -= deltaMs;
        if (p.localReadyRemainingMs <= 0) {
          p
            ..hasDecodedOnce = true
            ..firstFrameSent = true;
          _emitState(p);
          if (p.pendingSetClips != null && !p.pendingSetClips!.isCompleted) {
            p.pendingSetClips!.complete();
          }
        }
      }
      if (p.waitingForDecode) {
        p.decodeRemainingMs -= deltaMs;
        if (p.decodeRemainingMs <= 0) {
          p
            ..waitingForDecode = false
            ..hasDecodedOnce = true
            ..firstFrameSent = true;
          _emitState(p);
        }
      }
    }
  }

  void _markDisposed(int id) {
    final p = _players[id];
    if (p == null || p.disposed) return;
    disposeCount++;
    p
      ..disposed = true
      ..playing = false;
    if (p.transfer != null) {
      link.recordCancel(p.transfer!);
      p.transfer = null;
    }
    if (p.initCompleter != null && !p.initCompleter!.isCompleted) {
      p.initCompleter!.complete();
    }
    if (p.pendingSetClips != null && !p.pendingSetClips!.isCompleted) {
      p.pendingSetClips!.complete();
    }
  }

  void _emitState(_SimPlayerState p) {
    if (p.disposed) return;
    final event = <Object?, Object?>{
      'status': p.playing ? 'playing' : 'ready',
      'positionMs': 0,
      'durationMs': 6000,
      'videoWidth': p.firstFrameSent ? 720 : 0,
      'videoHeight': p.firstFrameSent ? 1280 : 0,
      'isFirstFrameRendered': p.firstFrameSent,
      'sourceEpoch': p.sourceEpoch,
    };
    unawaited(
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'divine_video_player/player_${p.id}/events',
        _codec.encodeSuccessEnvelope(event),
        (_) {},
      ),
    );
  }

  Future<void> dispose() async {
    for (final p in _players.values) {
      p
        ..disposed = true
        ..playing = false;
      if (p.transfer != null) {
        link.recordCancel(p.transfer!);
        p.transfer = null;
      }
      if (p.initCompleter != null && !p.initCompleter!.isCompleted) {
        p.initCompleter!.complete();
      }
      if (p.pendingSetClips != null && !p.pendingSetClips!.isCompleted) {
        p.pendingSetClips!.complete();
      }
    }
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _globalChannel,
      null,
    );
    for (final id in _installedIds) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel('divine_video_player/player_$id'),
        null,
      );
      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'divine_video_player/player_$id/events',
        null,
      );
    }
  }
}

List<VideoEvent> _makeVideos(int count) => List.generate(
  count,
  (i) => VideoEvent(
    id: 'vid_$i',
    pubkey: 'pk',
    createdAt: i,
    content: '',
    timestamp: DateTime.utc(2026),
    videoUrl: 'https://media.divine.video/vid_$i.mp4',
  ),
);

void main() {
  group('InfiniteVideoFeed activation scheduling and controller pooling', () {
    testWidgets('a slow next source leaves reverse playback warm and bounds '
        'the prefetch wait', (tester) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedLink(bandwidthBytesPerSec: 625000);
      final players = _SimNativePlayers(
        tester: tester,
        link: link,
        videoSizeBytes: 1500000,
        initialBufferBytes: 155000,
      )..install();
      addTearDown(players.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: InfiniteVideoFeed(
            key: key,
            initialIndex: 1,
            videos: _makeVideos(5),
            cache: _SimMediaCache(
              link: link,
              videoSizeBytes: 1500000,
              preCachedKeys: {'vid_0', 'vid_1'},
            ),
            prefetchCount: 4,
          ),
        ),
      );
      await players.advanceMs(200);
      link._transfers
              .singleWhere((t) => t.videoKey == 'vid_2')
              .pauseAfterBytes =
          0;
      await players.advanceMs(500);
      expect(key.currentState!.debugLiveControllerIndices, {0, 1, 2});
      expect(
        players._players.values.where((p) => p.firstFrameSent),
        hasLength(2),
      );
      expect(link.sourcesByVideo['vid_3'], isNull);
      await players.advanceMs(2700);
      expect(link.sourcesByVideo['vid_3'], {'prefetch'});
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a jump past prefetch cannot duplicate the next stream', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedLink(bandwidthBytesPerSec: 625000);
      final players = _SimNativePlayers(
        tester: tester,
        link: link,
        videoSizeBytes: 1500000,
        initialBufferBytes: 155000,
      )..install();
      addTearDown(players.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: InfiniteVideoFeed(
            key: key,
            videos: _makeVideos(5),
            cache: _SimMediaCache(
              link: link,
              videoSizeBytes: 1500000,
              preCachedKeys: {'vid_0', 'vid_1', 'vid_3'},
            ),
            prefetchCount: 4,
          ),
        ),
      );
      await players.advanceMs(2500);
      expect(link.sourcesByVideo['vid_2'], {'prefetch'});
      key.currentState!.debugActivatePage(3);
      await players.advanceMs(800);
      expect(link.sourcesByVideo['vid_4'], {'player'});
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a timed-out coalesce gives the next player priority', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedLink(bandwidthBytesPerSec: 625000);
      final players = _SimNativePlayers(
        tester: tester,
        link: link,
        videoSizeBytes: 1500000,
        initialBufferBytes: 155000,
      )..install();
      addTearDown(players.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: InfiniteVideoFeed(
            key: key,
            videos: _makeVideos(5),
            cache: _SimMediaCache(
              link: link,
              videoSizeBytes: 1500000,
              preCachedKeys: {'vid_0', 'vid_1'},
            ),
            prefetchCount: 4,
          ),
        ),
      );
      await players.advanceMs(500);
      expect(link.sourcesByVideo['vid_2'], {'prefetch'});
      key.currentState!.debugActivatePage(1);
      await players.advanceMs(300);
      expect(link.sourcesByVideo['vid_2'], {'prefetch'});
      await players.advanceMs(150);
      expect(link.sourcesByVideo['vid_2'], {'prefetch', 'player'});
      expect(link.sourcesByVideo['vid_3'], isNull);
      await players.advanceMs(500);
      expect(link.sourcesByVideo['vid_3'], {'prefetch'});
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('replacing the next video stops the old prefetch cycle', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedLink(bandwidthBytesPerSec: 625000);
      final videos = _makeVideos(5);
      final cache = _SimMediaCache(link: link, videoSizeBytes: 1500000);
      final players = _SimNativePlayers(
        tester: tester,
        link: link,
        videoSizeBytes: 1500000,
        initialBufferBytes: 155000,
      )..install();
      addTearDown(players.dispose);
      Widget feed(List<VideoEvent> list) => Directionality(
        textDirection: TextDirection.ltr,
        child: InfiniteVideoFeed(videos: list, cache: cache, prefetchCount: 4),
      );

      await tester.pumpWidget(feed(videos));
      await players.advanceMs(1500);
      expect(link._transfers.any((t) => t.videoKey == 'vid_2'), isTrue);
      await tester.pumpWidget(feed([videos.first, videos.last]));
      await players.advanceMs(100);
      expect(link.sourcesByVideo['vid_3'], isNull);
      expect(link._transfers.any((t) => t.videoKey == 'vid_2'), isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('appending pages waits for the existing neighbour load', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedLink(bandwidthBytesPerSec: 625000);
      final videos = _makeVideos(4);
      final cache = _SimMediaCache(
        link: link,
        videoSizeBytes: 1500000,
        preCachedKeys: {'vid_0'},
      );
      final players = _SimNativePlayers(
        tester: tester,
        link: link,
        videoSizeBytes: 1500000,
        initialBufferBytes: 155000,
      )..install();
      addTearDown(players.dispose);
      Widget feed(List<VideoEvent> list) => Directionality(
        textDirection: TextDirection.ltr,
        child: InfiniteVideoFeed(videos: list, cache: cache, prefetchCount: 4),
      );

      await tester.pumpWidget(feed(videos.sublist(0, 2)));
      await players.advanceMs(250);
      expect(link.sourcesByVideo['vid_1'], {'player'});
      expect(players._players[1]!.firstFrameSent, isFalse);
      await tester.pumpWidget(feed(videos));
      await players.advanceMs(50);
      expect(link.sourcesByVideo['vid_2'], isNull);
      await players.advanceMs(500);
      expect(players._players[1]!.firstFrameSent, isTrue);
      expect(link.sourcesByVideo['vid_2'], {'prefetch'});
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('retires a failed reset before waiting for prefetch', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final videos = _makeVideos(5);
      final link = _SharedLink(bandwidthBytesPerSec: 625000);
      final players = _SimNativePlayers(
        tester: tester,
        link: link,
        videoSizeBytes: 1500000,
        initialBufferBytes: 155000,
      )..install();
      addTearDown(players.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: InfiniteVideoFeed(
            key: key,
            videos: videos,
            cache: _SimMediaCache(
              link: link,
              videoSizeBytes: 1500000,
              preCachedKeys: {'vid_0', 'vid_1', 'vid_2'},
            ),
          ),
        ),
      );
      await players.advanceMs(800);
      key.currentState!.debugActivatePage(1);
      await players.advanceMs(800);
      expect(link.sourcesByVideo['vid_3'], {'prefetch'});
      players.failNextReset = true;
      key.currentState!.debugActivatePage(2);
      await players.advanceMs(100);
      expect(players.failedResetPlayers, hasLength(1));
      expect(link.sourcesByVideo['vid_3'], {'prefetch'});
      key.currentState!.debugActivatePage(3);
      await players.advanceMs(800);
      expect(tester.takeException(), isNull);
      expect(players.loadedAfterFailedReset, isEmpty);
      expect(
        players._players.values.any(
          (p) => p.playing && p.firstFrameSent && !p.disposed,
        ),
        isTrue,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('replaces a player whose reset fails during checkout', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final videos = _makeVideos(5);
      final link = _SharedLink(bandwidthBytesPerSec: 625000);
      final players = _SimNativePlayers(
        tester: tester,
        link: link,
        videoSizeBytes: 1500000,
        initialBufferBytes: 155000,
      )..install();
      addTearDown(players.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: InfiniteVideoFeed(
            key: key,
            videos: videos,
            cache: _SimMediaCache(
              link: link,
              videoSizeBytes: 1500000,
              preCachedKeys: videos.map((video) => video.id).toSet(),
            ),
          ),
        ),
      );
      await players.advanceMs(300);
      key.currentState!.debugActivatePage(1);
      await players.advanceMs(300);
      players.failNextReset = true;
      key.currentState!.debugActivatePage(2);
      await players.advanceMs(300);

      expect(players.failedResetPlayers, hasLength(1));
      expect(players.loadedAfterFailedReset, isEmpty);
      expect(players.disposeCount, 1);
      expect(
        players._players.values.where((p) => p.firstFrameSent && !p.disposed),
        hasLength(3),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
      'recycles warm controllers across swipes without exceeding live window '
      'and drains the pool on disposal',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final link = _SharedLink(bandwidthBytesPerSec: 625000);
        final videos = _makeVideos(8);
        final cache = _SimMediaCache(
          link: link,
          videoSizeBytes: 1500000,
          preCachedKeys: videos.map((v) => v.id).toSet(),
        );
        final players = _SimNativePlayers(
          tester: tester,
          link: link,
          videoSizeBytes: 1500000,
          initialBufferBytes: 155000,
        )..install();

        final sessions = <FeedPlaybackSessionMetric>[];
        final sub = FeedFirstFrameMetrics.sessions.listen(sessions.add);
        addTearDown(sub.cancel);
        final key = GlobalKey<InfiniteVideoFeedState>();

        try {
          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: const MediaQueryData(),
                child: InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  prefetchCount: 4,
                ),
              ),
            ),
          );

          await players.advanceMs(800);
          for (var i = 1; i < videos.length; i++) {
            key.currentState!.debugActivatePage(i);
            await players.advanceMs(800);
          }

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 50));

          // Bounded pool reuses the evicted controller instead of creating
          // one native player per video.
          expect(players.createCount, equals(3));
          expect(players.resetForReuseCount, greaterThanOrEqualTo(4));
          expect(players.peakLivePlayers, equals(3));
          expect(players.duplicatePlayCount, equals(0));
          expect(players.disposeCount, equals(players.createCount));

          // Preserves ~0ms subsequent cache-hit activation latency.
          final subsequentHits = sessions.where(
            (s) =>
                s.index > 0 &&
                s.loadedFromCache &&
                s.outcome == FeedPlaybackSessionOutcome.played,
          );
          expect(subsequentHits.length, equals(videos.length - 1));
          for (final sample in subsequentHits) {
            expect(
              sample.timeToFirstFrame!.inMilliseconds,
              lessThanOrEqualTo(2),
            );
          }
        } finally {
          await players.dispose();
        }
      },
    );

    testWidgets(
      'coalesces in-flight disk prefetch during normal viewing into local '
      'cache hits without double-downloading',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final link = _SharedLink(bandwidthBytesPerSec: 625000);
        final videos = _makeVideos(8);
        final cache = _SimMediaCache(link: link, videoSizeBytes: 1500000);
        final players = _SimNativePlayers(
          tester: tester,
          link: link,
          videoSizeBytes: 1500000,
          initialBufferBytes: 155000,
        )..install();

        final sessions = <FeedPlaybackSessionMetric>[];
        final sub = FeedFirstFrameMetrics.sessions.listen(sessions.add);
        addTearDown(sub.cancel);
        final key = GlobalKey<InfiniteVideoFeedState>();

        try {
          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: const MediaQueryData(),
                child: InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  prefetchCount: 4,
                ),
              ),
            ),
          );

          await players.advanceMs(3500);
          for (var i = 1; i < videos.length; i++) {
            key.currentState!.debugActivatePage(i);
            await players.advanceMs(3500);
          }

          final subsequent = sessions.where((s) => s.index > 0).toList();
          final hits = subsequent
              .where(
                (s) =>
                    s.loadedFromCache &&
                    s.outcome == FeedPlaybackSessionOutcome.played,
              )
              .toList();

          // Progress-aware coalescing converts in-flight prefetches into
          // local cache hits instead of cancelling and re-downloading them.
          expect(hits.length, greaterThanOrEqualTo(4));
          expect(link.doubleDownloadedVideos, lessThanOrEqualTo(1));
          expect(players.createCount, equals(3));
          expect(players.resetForReuseCount, greaterThanOrEqualTo(5));

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 50));
          expect(players.disposeCount, equals(players.createCount));
        } finally {
          await players.dispose();
        }
      },
    );

    testWidgets(
      'gives active video priority and avoids double-downloading during rapid '
      'swipes without premature duplicate play()',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final link = _SharedLink(bandwidthBytesPerSec: 375000);
        final videos = _makeVideos(10);
        final cache = _SimMediaCache(link: link, videoSizeBytes: 1500000);
        final players = _SimNativePlayers(
          tester: tester,
          link: link,
          videoSizeBytes: 1500000,
          initialBufferBytes: 155000,
        )..install();

        final sessions = <FeedPlaybackSessionMetric>[];
        final sub = FeedFirstFrameMetrics.sessions.listen(sessions.add);
        addTearDown(sub.cancel);
        final key = GlobalKey<InfiniteVideoFeedState>();

        try {
          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: const MediaQueryData(),
                child: InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  prefetchCount: 4,
                ),
              ),
            ),
          );

          // Flick rapidly through 4 videos, then pause on the 5th.
          final dwells = [400, 350, 350, 350, 2500, 350, 350, 350, 350, 2500];
          await players.advanceMs(dwells[0]);
          for (var i = 1; i < videos.length; i++) {
            key.currentState!.debugActivatePage(i);
            await players.advanceMs(dwells[i]);
          }

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 50));

          final settled = sessions.where(
            (s) =>
                (s.index == 4 || s.index == 9) &&
                s.outcome == FeedPlaybackSessionOutcome.played,
          );
          expect(settled.length, equals(2));
          for (final sample in settled) {
            expect(
              sample.timeToFirstFrame!.inMilliseconds,
              lessThanOrEqualTo(1100),
            );
          }
          expect(link.doubleDownloadedVideos, equals(0));
          expect(players.duplicatePlayCount, equals(0));
          expect(players.disposeCount, equals(players.createCount));
        } finally {
          await players.dispose();
        }
      },
    );

    for (final releaseNeighbours in [false, true]) {
      testWidgets(
        'drains the pool when inactive with '
        'releaseNeighboursWhenInactive=$releaseNeighbours',
        (tester) async {
          DivineVideoPlayerController.resetIdCounterForTesting();
          final link = _SharedLink(bandwidthBytesPerSec: 625000);
          final videos = _makeVideos(6);
          final cache = _SimMediaCache(
            link: link,
            videoSizeBytes: 1500000,
            preCachedKeys: videos.map((v) => v.id).toSet(),
          );
          final players = _SimNativePlayers(
            tester: tester,
            link: link,
            videoSizeBytes: 1500000,
            initialBufferBytes: 155000,
          )..install();
          final key = GlobalKey<InfiniteVideoFeedState>();

          Widget buildFeed({required bool isActive}) => Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(),
              child: InfiniteVideoFeed(
                key: key,
                videos: videos,
                cache: cache,
                isActive: isActive,
                releaseNeighboursWhenInactive: releaseNeighbours,
              ),
            ),
          );

          try {
            await tester.pumpWidget(buildFeed(isActive: true));
            await players.advanceMs(400);
            key.currentState!.debugActivatePage(1);
            await players.advanceMs(400);
            key.currentState!.debugActivatePage(2);
            await players.advanceMs(400);
            // At the end there is no next slot to take the evicted player.
            key.currentState!.debugActivatePage(3);
            await players.advanceMs(400);
            key.currentState!.debugActivatePage(4);
            await players.advanceMs(400);
            key.currentState!.debugActivatePage(5);
            await players.advanceMs(400);
            expect(key.currentState!.debugRecycledControllerCount, 1);

            await tester.pumpWidget(buildFeed(isActive: false));
            await tester.pump(const Duration(milliseconds: 50));

            expect(key.currentState!.debugRecycledControllerCount, equals(0));
            final retained = releaseNeighbours ? {5} : {4, 5};
            expect(key.currentState!.debugLiveControllerIndices, retained);
            expect(players.disposeCount, players.createCount - retained.length);

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(milliseconds: 50));
            expect(players.disposeCount, equals(players.createCount));
          } finally {
            await players.dispose();
          }
        },
      );
    }
    testWidgets('a second same-turn jump retires the first prefetch', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedLink(bandwidthBytesPerSec: 375000);
      final players = _SimNativePlayers(
        tester: tester,
        link: link,
        videoSizeBytes: 1500000,
        initialBufferBytes: 155000,
      )..install();
      addTearDown(players.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: InfiniteVideoFeed(
            key: key,
            videos: _makeVideos(6),
            initialIndex: 1,
            cache: _SimMediaCache(
              link: link,
              videoSizeBytes: 1500000,
              preCachedKeys: {'vid_0', 'vid_1'},
            ),
            prefetchCount: 4,
          ),
        ),
      );
      await players.advanceMs(400);
      expect(link.sourcesByVideo['vid_2'], {'player'});
      key.currentState!
        ..debugActivatePage(0)
        ..debugActivatePage(3);
      await players.advanceMs(150);
      expect(link.sourcesByVideo['vid_3'], {'player'});
      expect(link.sourcesByVideo['vid_2'], {'player'});
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('reversing before the first frame keeps both sources open', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedLink(bandwidthBytesPerSec: 375000);
      final players = _SimNativePlayers(
        tester: tester,
        link: link,
        videoSizeBytes: 1500000,
        initialBufferBytes: 155000,
      )..install();
      addTearDown(players.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: InfiniteVideoFeed(
            key: key,
            videos: _makeVideos(4),
            cache: _SimMediaCache(link: link, videoSizeBytes: 1500000),
            prefetchCount: 0,
          ),
        ),
      );
      await players.advanceMs(150);
      expect(link.playerOpens, ['vid_0']);
      key.currentState!.debugActivatePage(1);
      await players.advanceMs(150);
      expect(link.playerOpens, ['vid_0', 'vid_1']);
      key.currentState!.debugActivatePage(0);
      await players.advanceMs(2000);
      expect(link.playerOpens, ['vid_0', 'vid_1']);
      expect(key.currentState!.debugLiveControllerIndices, {0, 1});
      final playing = players._players.values.singleWhere((p) => p.playing);
      expect(playing.transfer?.videoKey, 'vid_0');
      expect(playing.firstFrameSent, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('pausing during swipe settle still warms the next clip', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedLink(bandwidthBytesPerSec: 375000);
      final players = _SimNativePlayers(
        tester: tester,
        link: link,
        videoSizeBytes: 1500000,
        initialBufferBytes: 155000,
      )..install();
      addTearDown(players.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: InfiniteVideoFeed(
            key: key,
            videos: _makeVideos(4),
            cache: _SimMediaCache(
              link: link,
              videoSizeBytes: 1500000,
              preCachedKeys: {'vid_0', 'vid_1', 'vid_2'},
            ),
            prefetchCount: 0,
          ),
        ),
      );
      await players.advanceMs(300);
      key.currentState!.debugActivatePage(1);
      await players.advanceMs(200);
      key.currentState!.debugActivatePage(2);
      await players.advanceMs(100);
      expect(link.playerOpens, isEmpty);
      key.currentState!.pauseActive();
      await players.advanceMs(300);
      key.currentState!.resumeActive();
      await players.advanceMs(300);
      expect(link.playerOpens, ['vid_3']);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('a cached next page warms during a rapid network swipe', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedLink(bandwidthBytesPerSec: 375000);
      final players = _SimNativePlayers(
        tester: tester,
        link: link,
        videoSizeBytes: 1500000,
        initialBufferBytes: 155000,
      )..install();
      addTearDown(players.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      final sessions = <FeedPlaybackSessionMetric>[];
      final sub = FeedFirstFrameMetrics.sessions.listen(sessions.add);
      addTearDown(sub.cancel);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: InfiniteVideoFeed(
            key: key,
            videos: _makeVideos(6),
            cache: _SimMediaCache(
              link: link,
              videoSizeBytes: 1500000,
              preCachedKeys: {'vid_0', 'vid_1', 'vid_3'},
            ),
            prefetchCount: 0,
          ),
        ),
      );
      await players.advanceMs(300);
      key.currentState!.debugActivatePage(1);
      await players.advanceMs(200);
      key.currentState!.debugActivatePage(2);
      await players.advanceMs(200);
      expect(link.sourcesByVideo.keys, ['vid_2']);
      key.currentState!.debugActivatePage(3);
      await players.advanceMs(150);
      expect(link.sourcesByVideo['vid_4'], isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      final hit = sessions.singleWhere((sample) => sample.index == 3);
      expect(hit.loadedFromCache, isTrue);
      expect(hit.timeToFirstFrame, Duration.zero);
      expect(players.peakLivePlayers, 3);
    });

    testWidgets(
      'cancels pending rapid-swipe settle timer when another swipe lands '
      'during the settle window',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final link = _SharedLink(bandwidthBytesPerSec: 625000);
        final videos = _makeVideos(6);
        final cache = _SimMediaCache(
          link: link,
          videoSizeBytes: 1500000,
          preCachedKeys: videos.take(5).map((v) => v.id).toSet(),
        );
        final players = _SimNativePlayers(
          tester: tester,
          link: link,
          videoSizeBytes: 1500000,
          initialBufferBytes: 155000,
        )..install();
        final key = GlobalKey<InfiniteVideoFeedState>();

        try {
          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: const MediaQueryData(),
                child: InfiniteVideoFeed(
                  key: key,
                  videos: videos,
                  cache: cache,
                  prefetchCount: 0,
                ),
              ),
            ),
          );

          await players.advanceMs(200);
          // Swipe again before the 220 ms settle delay expires
          // while the rapid-swipe settle timer is actively armed.
          key.currentState!.debugActivatePage(1);
          await players.advanceMs(100);
          key.currentState!.debugActivatePage(2);
          await players.advanceMs(50);
          expect(key.currentState!.debugLiveControllerIndices, {1, 2, 3});
          key.currentState!.debugActivatePage(3);
          // The cached page warms while network work stays deferred.
          // Let the first frame land before interrupting its settle timer.
          await players.advanceMs(125);
          expect(
            players._players.values.any((p) => p.playing && p.firstFrameSent),
            isTrue,
          );
          key.currentState!.debugActivatePage(4);
          await players.advanceMs(150);
          expect(key.currentState!.debugLiveControllerIndices, {3, 4});
          await players.advanceMs(150);

          expect(key.currentState!.debugLiveControllerIndices, {3, 4, 5});

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 50));
          expect(players.disposeCount, equals(players.createCount));
        } finally {
          await players.dispose();
        }
      },
    );

    testWidgets(
      'promotes an off-screen prefetch coalesce wait on early swipe and '
      'completes pending promotions on deactivation',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final link = _SharedLink(bandwidthBytesPerSec: 625000);
        final videos = _makeVideos(8);
        final cache = _SimMediaCache(link: link, videoSizeBytes: 1500000);
        final players = _SimNativePlayers(
          tester: tester,
          link: link,
          videoSizeBytes: 1500000,
          initialBufferBytes: 155000,
        )..install();
        final key = GlobalKey<InfiniteVideoFeedState>();

        Widget buildFeed({
          required List<VideoEvent> list,
          bool isActive = true,
        }) => Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(),
            child: InfiniteVideoFeed(
              key: key,
              videos: list,
              cache: cache,
              prefetchCount: 4,
              isActive: isActive,
              releaseNeighboursWhenInactive: true,
            ),
          ),
        );

        try {
          await tester.pumpWidget(buildFeed(list: videos));
          // Dwell long enough for index 0 and 1 to finish preparing and for
          // DiskPrefetcher to be actively downloading index 2 (>384 KB).
          await players.advanceMs(2600);
          // Swipe to 1 (normal dwell -> streak == 0): index 2 enters prefetch
          // coalescing wait because DiskPrefetcher is mid-download of vid_2.
          key.currentState!.debugActivatePage(1);
          await players.advanceMs(100);
          expect(link.sourcesByVideo['vid_2'], {'prefetch'});
          // Swipe onto 2 while index 2 is waiting to coalesce -> hits
          // _promotePrefetchWait(2) immediately.
          key.currentState!.debugActivatePage(2);
          await players.advanceMs(100);
          expect(link.sourcesByVideo['vid_2'], {'prefetch', 'player'});
          expect(link._transfers.any((t) => t.kind == 'prefetch'), isFalse);
          await players.advanceMs(2700);

          expect(link._transfers.any((t) => t.videoKey == 'vid_4'), isTrue);
          // Now index 2 is playing, index 3 is preloaded, and DiskPrefetcher
          // is downloading index 4. Replace tail starting at index 4 so
          // didUpdateWidget cancels the stale active prefetch at >=
          // commonPrefix.
          final replacedTail = [
            ...videos.sublist(0, 4),
            ..._makeVideos(4).map(
              (v) => v.copyWith(
                id: 'tail_${v.id}',
                videoUrl: 'https://media.divine.video/tail_${v.id}.mp4',
              ),
            ),
          ];
          await tester.pumpWidget(buildFeed(list: replacedTail));
          expect(link._transfers.any((t) => t.videoKey == 'vid_4'), isFalse);
          // Advance ~1.2s so index 4 ('tail_vid_0') is actively mid-download
          // in DiskPrefetcher (~750 KB of 1.5 MB) when we swipe to index 3.
          await players.advanceMs(1200);

          // Swipe to index 3 and deactivate the feed cleanly.
          key.currentState!.debugActivatePage(3);
          await tester.pump();
          await tester.pumpWidget(
            buildFeed(list: replacedTail, isActive: false),
          );
          await tester.pump(const Duration(milliseconds: 50));

          expect(key.currentState!.debugRecycledControllerCount, equals(0));

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 50));
          expect(players.disposeCount, equals(players.createCount));
        } finally {
          await players.dispose();
        }
      },
    );

    testWidgets(
      'completes pending prefetch coalesce waits when feed becomes inactive',
      (tester) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final link = _SharedLink(bandwidthBytesPerSec: 625000);
        final videos = _makeVideos(6);
        final cache = _SimMediaCache(link: link, videoSizeBytes: 1500000);
        final players = _SimNativePlayers(
          tester: tester,
          link: link,
          videoSizeBytes: 1500000,
          initialBufferBytes: 155000,
        )..install();
        final key = GlobalKey<InfiniteVideoFeedState>();

        Widget buildFeed({required bool isActive}) => Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(),
            child: InfiniteVideoFeed(
              key: key,
              videos: videos,
              cache: cache,
              prefetchCount: 4,
              isActive: isActive,
              releaseNeighboursWhenInactive: true,
            ),
          ),
        );

        try {
          await tester.pumpWidget(buildFeed(isActive: true));
          // Wait until index 2 is mid-download in DiskPrefetcher (>384 KB).
          await players.advanceMs(2600);
          // Swipe to index 1 so index 2 registers in
          // _prefetchCoalescePromotions.
          key.currentState!.debugActivatePage(1);
          await tester.pump();
          expect(link.sourcesByVideo['vid_2'], {'prefetch'});
          // Deactivate while index 2 is still awaiting coalesce completion.
          await tester.pumpWidget(buildFeed(isActive: false));
          await tester.pump(const Duration(milliseconds: 50));

          expect(key.currentState!.debugRecycledControllerCount, equals(0));
          expect(key.currentState!.debugLiveControllerIndices, {1});
          expect(link.sourcesByVideo['vid_2'], {'prefetch'});
          expect(link._transfers.any((t) => t.videoKey == 'vid_2'), isFalse);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 50));
          expect(players.disposeCount, equals(players.createCount));
        } finally {
          await players.dispose();
        }
      },
    );
  });
}
