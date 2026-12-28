import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';

class _MockFile extends Mock implements File {}

/// Simulated shared-bandwidth network transfer (player stream or disk
/// prefetch).
class _SimulatedTransfer {
  _SimulatedTransfer({
    required this.id,
    required this.videoKey,
    required this.source,
    required this.totalBytes,
    required this.rttMs,
    required this.onBytes,
    required this.onComplete,
  }) : remainingRttMs = rttMs.toDouble();

  final int id;
  final String videoKey;
  final String source; // 'player' or 'prefetch'
  final int totalBytes;
  double remainingRttMs;
  final void Function(int deltaBytes, int cumulativeBytes) onBytes;
  final void Function() onComplete;

  int downloadedBytes = 0;
  bool cancelled = false;
  bool paused = false;
  bool completed = false;
  final int rttMs;

  bool get isActive => !cancelled && !paused && !completed;
}

/// Fair-share shared-bandwidth mobile link simulator driven by deterministic
/// ticks (works inside `fakeAsync` or real time with 10ms steps).
class _SharedNetworkLink {
  _SharedNetworkLink({required this.bytesPerMs});

  /// Total link capacity in bytes/ms (e.g. 500 bytes/ms = 4 Mbps).
  final double bytesPerMs;

  final List<_SimulatedTransfer> _transfers = [];
  int _nextId = 0;

  int totalBytesDownloaded = 0;
  int playerBytesDownloaded = 0;
  int prefetchBytesDownloaded = 0;
  int duplicateDownloadCount = 0;
  int peakConcurrentTransfers = 0;

  _SimulatedTransfer startTransfer({
    required String videoKey,
    required String source,
    required int totalBytes,
    required int rttMs,
    required void Function(int deltaBytes, int cumulativeBytes) onBytes,
    required void Function() onComplete,
  }) {
    final activeForSameVideo = _transfers.any(
      (t) => t.isActive && t.videoKey == videoKey,
    );
    if (activeForSameVideo) duplicateDownloadCount++;

    final transfer = _SimulatedTransfer(
      id: _nextId++,
      videoKey: videoKey,
      source: source,
      totalBytes: totalBytes,
      rttMs: rttMs,
      onBytes: onBytes,
      onComplete: onComplete,
    )..remainingRttMs = rttMs.toDouble();
    _transfers.add(transfer);
    _recordPeak();
    return transfer;
  }

  void _recordPeak() {
    final active = _transfers.where((t) => t.isActive).length;
    if (active > peakConcurrentTransfers) {
      peakConcurrentTransfers = active;
    }
  }

  void tick(int dtMs) {
    final active = _transfers.where((t) => t.isActive).toList();
    if (active.isEmpty) return;
    if (active.length > peakConcurrentTransfers) {
      peakConcurrentTransfers = active.length;
    }

    // First advance RTT for transfers still waiting on headers.
    final streaming = <_SimulatedTransfer>[];
    for (final t in active) {
      if (t.remainingRttMs > 0) {
        t.remainingRttMs = max(0, t.remainingRttMs - dtMs);
        if (t.remainingRttMs == 0) streaming.add(t);
      } else {
        streaming.add(t);
      }
    }
    if (streaming.isEmpty) return;

    final sharePerTransfer = (bytesPerMs * dtMs) / streaming.length;
    for (final t in streaming) {
      if (!t.isActive) continue;
      final remaining = t.totalBytes - t.downloadedBytes;
      final delta = min(remaining, max(1, sharePerTransfer.round()));
      t.downloadedBytes += delta;
      totalBytesDownloaded += delta;
      if (t.source == 'player') {
        playerBytesDownloaded += delta;
      } else {
        prefetchBytesDownloaded += delta;
      }
      t.onBytes(delta, t.downloadedBytes);
      if (t.downloadedBytes >= t.totalBytes && !t.cancelled) {
        t.completed = true;
        t.onComplete();
      }
    }
    _transfers.removeWhere((t) => t.cancelled || t.completed);
  }

  void cancelAll() {
    for (final t in _transfers) {
      t.cancelled = true;
    }
    _transfers.clear();
  }
}

/// Simulated MediaCacheManager backed by [_SharedNetworkLink].
class _SimulatedMediaCache extends Mock implements MediaCacheManager {
  _SimulatedMediaCache({
    required this.link,
    required this.fileBytes,
    required this.rttMs,
    Set<String> preCachedIds = const {},
  }) {
    for (final id in preCachedIds) {
      _cached[id] = _fakeFileFor(id);
    }
  }

  final _SharedNetworkLink link;
  final int fileBytes;
  final int rttMs;
  final Map<String, File> _cached = {};
  final Set<String> _inFlightKeys = {};

  static File _fakeFileFor(String id) {
    final f = _MockFile();
    when(() => f.path).thenReturn('/tmp/sim_cache/$id.mp4');
    when(f.existsSync).thenReturn(true);
    return f;
  }

  @override
  File? getCachedFileSync(String key) => _cached[key];

  @override
  Future<void> removeCachedFile(String key) async {
    _cached.remove(key);
  }

  @override
  CancellableCacheOperation cacheFileCancellable(
    String url, {
    required String key,
    String? aliasKey,
    Map<String, String>? authHeaders,
  }) {
    final existing =
        _cached[key] ?? (aliasKey != null ? _cached[aliasKey] : null);
    if (existing != null) return CancellableCacheOperation.completed(existing);

    final completer = Completer<CancellableDownloadResult>();
    final progress = StreamController<int>.broadcast(sync: true);
    var isCancelled = false;
    _inFlightKeys.add(key);

    final transfer = link.startTransfer(
      videoKey: aliasKey ?? key,
      source: 'prefetch',
      totalBytes: fileBytes,
      rttMs: rttMs,
      onBytes: (_, cumulative) {
        if (!progress.isClosed) progress.add(cumulative);
      },
      onComplete: () {
        _inFlightKeys.remove(key);
        if (isCancelled || completer.isCompleted) return;
        final file = _fakeFileFor(key);
        _cached[key] = file;
        if (aliasKey != null) _cached[aliasKey] = file;
        completer.complete(
          CancellableDownloadResult(file: file, statusCode: 200),
        );
        unawaited(progress.close());
      },
    );

    final download = _SimDownload(
      result: completer.future,
      progressBytes: progress.stream,
      isCancelledGetter: () => isCancelled,
      onCancel: () {
        if (isCancelled) return;
        isCancelled = true;
        transfer.cancelled = true;
        _inFlightKeys.remove(key);
        if (!completer.isCompleted) {
          completer.complete(const CancellableDownloadResult(file: null));
        }
        if (!progress.isClosed) unawaited(progress.close());
      },
    );
    return CancellableCacheOperation.fromDownload(download, cacheKey: key);
  }
}

class _SimDownload extends CancellableDownload {
  _SimDownload({
    required this.result,
    required this.progressBytes,
    required this.isCancelledGetter,
    required this.onCancel,
  });

  @override
  final Future<CancellableDownloadResult> result;
  @override
  final Stream<int> progressBytes;
  final bool Function() isCancelledGetter;
  final void Function() onCancel;

  @override
  bool get isCancelled => isCancelledGetter();

  @override
  void cancel() => onCancel();
}

/// Simulated native player instance driven by [_SharedNetworkLink].
class _SimNativePlayer {
  _SimNativePlayer({
    required this.playerId,
    required this.link,
    required this.emitEvent,
    required this.networkStartupBytes,
    required this.pausedBufferCapBytes,
    required this.clipTotalBytes,
    required this.bitrateBytesPerMs,
    required this.networkRttMs,
    required this.localOpenMs,
    required this.firstFrameDecodeMs,
  });

  final int playerId;
  final _SharedNetworkLink link;
  final void Function(Map<Object?, Object?> event) emitEvent;
  final int networkStartupBytes;
  final int pausedBufferCapBytes;
  final int clipTotalBytes;
  final double bitrateBytesPerMs;
  final int networkRttMs;
  final int localOpenMs;
  final int firstFrameDecodeMs;

  bool disposed = false;
  bool playing = false;
  bool ready = false;
  bool firstFrameSent = false;
  bool isLocal = false;
  double positionMs = 0;
  int bufferedBytes = 0;
  bool buffering = false;
  _SimulatedTransfer? activeTransfer;
  Completer<void>? pendingSetClips;
  int pendingLocalOpenRemainingMs = 0;
  int pendingFirstFrameRemainingMs = -1;
  int loadSeq = 0;

  void setClips(String uri, Completer<void> done) {
    loadSeq++;
    activeTransfer?.cancelled = true;
    activeTransfer = null;
    if (pendingSetClips != null && !pendingSetClips!.isCompleted) {
      pendingSetClips!.completeError(
        PlatformException(code: 'CANCELLED', message: 'Superseded'),
      );
    }
    pendingSetClips = done;
    ready = false;
    firstFrameSent = false;
    positionMs = 0;
    bufferedBytes = 0;
    buffering = false;
    pendingFirstFrameRemainingMs = -1;

    isLocal = uri.startsWith('/') || uri.startsWith('file://');
    if (isLocal) {
      pendingLocalOpenRemainingMs = localOpenMs;
      bufferedBytes = clipTotalBytes;
      return;
    }

    pendingLocalOpenRemainingMs = 0;
    final videoKey = Uri.parse(uri).pathSegments.last.replaceAll('.mp4', '');
    final mySeq = loadSeq;
    activeTransfer = link.startTransfer(
      videoKey: videoKey,
      source: 'player',
      totalBytes: clipTotalBytes,
      rttMs: networkRttMs,
      onBytes: (_, cumulative) {
        if (disposed || loadSeq != mySeq) return;
        bufferedBytes = cumulative;
        if (!ready && bufferedBytes >= networkStartupBytes) {
          ready = true;
          pendingFirstFrameRemainingMs = firstFrameDecodeMs;
          final c = pendingSetClips;
          pendingSetClips = null;
          if (c != null && !c.isCompleted) c.complete();
          _emitState();
        }
        // Paused neighbour caps read-ahead at 2s forward buffer.
        if (!playing && bufferedBytes >= pausedBufferCapBytes) {
          activeTransfer?.paused = true;
        }
      },
      onComplete: () {
        if (disposed || loadSeq != mySeq) return;
        bufferedBytes = clipTotalBytes;
        if (!ready) {
          ready = true;
          pendingFirstFrameRemainingMs = firstFrameDecodeMs;
          final c = pendingSetClips;
          pendingSetClips = null;
          if (c != null && !c.isCompleted) c.complete();
          _emitState();
        }
      },
    );
  }

  void play() {
    if (disposed) return;
    playing = true;
    if (activeTransfer != null &&
        !activeTransfer!.completed &&
        !activeTransfer!.cancelled) {
      activeTransfer!.paused = false;
    }
    _emitState();
  }

  void pause() {
    if (disposed) return;
    playing = false;
    if (activeTransfer != null && bufferedBytes >= pausedBufferCapBytes) {
      activeTransfer!.paused = true;
    }
    _emitState();
  }

  void stop() {
    if (disposed) return;
    playing = false;
    ready = false;
    firstFrameSent = false;
    activeTransfer?.cancelled = true;
    activeTransfer = null;
    if (pendingSetClips != null && !pendingSetClips!.isCompleted) {
      pendingSetClips!.completeError(
        PlatformException(code: 'CANCELLED', message: 'Stopped'),
      );
    }
    pendingSetClips = null;
    _emitState();
  }

  void dispose() {
    disposed = true;
    playing = false;
    activeTransfer?.cancelled = true;
    activeTransfer = null;
    if (pendingSetClips != null && !pendingSetClips!.isCompleted) {
      pendingSetClips!.completeError(
        PlatformException(code: 'CANCELLED', message: 'Disposed'),
      );
    }
    pendingSetClips = null;
  }

  int _positionReportAccumMs = 0;

  void tick(int dtMs) {
    if (disposed) return;

    if (isLocal && !ready && pendingLocalOpenRemainingMs > 0) {
      pendingLocalOpenRemainingMs -= dtMs;
      if (pendingLocalOpenRemainingMs <= 0) {
        ready = true;
        pendingFirstFrameRemainingMs = firstFrameDecodeMs;
        final c = pendingSetClips;
        pendingSetClips = null;
        if (c != null && !c.isCompleted) c.complete();
        _emitState();
      }
      return;
    }

    if (ready && !firstFrameSent && pendingFirstFrameRemainingMs >= 0) {
      pendingFirstFrameRemainingMs -= dtMs;
      if (pendingFirstFrameRemainingMs <= 0) {
        firstFrameSent = true;
        pendingFirstFrameRemainingMs = -1;
        _emitState();
      }
    }

    if (playing && ready && firstFrameSent) {
      final consumedBytes = (positionMs * bitrateBytesPerMs).round();
      final neededForStep = ((positionMs + dtMs) * bitrateBytesPerMs).round();
      if (!isLocal &&
          bufferedBytes < neededForStep &&
          bufferedBytes < clipTotalBytes) {
        if (!buffering) {
          buffering = true;
          _emitState();
        }
      } else {
        final wasBuffering = buffering;
        if (buffering &&
            (isLocal ||
                bufferedBytes >= consumedBytes + 125000 ||
                bufferedBytes >= clipTotalBytes)) {
          buffering = false;
        }
        if (!buffering) {
          positionMs = (positionMs + dtMs) % 6000;
          _positionReportAccumMs += dtMs;
          if (wasBuffering || _positionReportAccumMs >= 200) {
            _positionReportAccumMs = 0;
            _emitState();
          }
        }
      }
    }
  }

  void _emitState() {
    if (disposed) return;
    final status = !ready
        ? 'buffering'
        : buffering
        ? 'buffering'
        : playing
        ? 'playing'
        : 'paused';
    emitEvent(<Object?, Object?>{
      'status': status,
      'positionMs': positionMs.round(),
      'durationMs': 6000,
      'bufferedPositionMs': (bufferedBytes / bitrateBytesPerMs).round().clamp(
        0,
        6000,
      ),
      'currentClipIndex': 0,
      'clipCount': 1,
      'isLooping': true,
      'volume': 1.0,
      'playbackSpeed': 1.0,
      'isFirstFrameRendered': firstFrameSent,
      'videoWidth': ready ? 720 : 0,
      'videoHeight': ready ? 1280 : 0,
    });
  }
}

class _ScheduledCall {
  _ScheduledCall(this.remainingMs, this.completer);
  int remainingMs;
  final Completer<void> completer;
}

class _SimStreamHandler extends MockStreamHandler {
  _SimStreamHandler({required this.onCancelCallback});
  final void Function() onCancelCallback;
  MockStreamHandlerEventSink? sink;

  @override
  void onListen(Object? arguments, MockStreamHandlerEventSink events) {
    sink = events;
  }

  @override
  void onCancel(Object? arguments) {
    sink = null;
    onCancelCallback();
  }
}

class _BenchmarkHarness {
  _BenchmarkHarness(
    this.tester, {
    required this.link,
    this.networkStartupBytes = 320 * 1024,
    this.networkRttMs = 120,
  });

  static const _createLatencyMs = 45;
  static const _channelRoundTripMs = 3;
  static const int _pausedBufferCapBytes = 500 * 1024;
  static const int _clipTotalBytes = 1500 * 1024;
  static const _localOpenMs = 30;
  static const _firstFrameDecodeMs = 35;

  final WidgetTester tester;
  final _SharedNetworkLink link;
  final int networkStartupBytes;
  final int networkRttMs;

  static const _globalChannel = MethodChannel('divine_video_player');

  final Map<int, _SimNativePlayer> players = {};
  final Map<int, _SimStreamHandler> _streamHandlers = {};
  final Set<int> _registeredChannels = {};
  final List<_ScheduledCall> _scheduledCalls = [];
  final Map<int, double> appliedVolumes = {};
  int totalPlayersCreated = 0;
  int totalPlayersDisposed = 0;
  int peakLivePlayers = 0;

  Future<void> _delay(int ms) {
    if (ms <= 0) return Future<void>.value();
    final c = Completer<void>();
    _scheduledCalls.add(_ScheduledCall(ms, c));
    return c.future;
  }

  void install() {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _globalChannel,
      (call) async {
        if (call.method == 'create') {
          final id = (call.arguments as Map)['id'] as int;
          totalPlayersCreated++;
          _registerPlayerChannels(id);
          await _delay(_createLatencyMs);
          final player = _SimNativePlayer(
            playerId: id,
            link: link,
            emitEvent: (event) => _sendEvent(id, event),
            networkStartupBytes: networkStartupBytes,
            pausedBufferCapBytes: _pausedBufferCapBytes,
            clipTotalBytes: _clipTotalBytes,
            bitrateBytesPerMs: _clipTotalBytes / 6000.0,
            networkRttMs: networkRttMs,
            localOpenMs: _localOpenMs,
            firstFrameDecodeMs: _firstFrameDecodeMs,
          );
          players[id] = player;
          if (players.length > peakLivePlayers) {
            peakLivePlayers = players.length;
          }
          return <Object?, Object?>{
            'textureId': id + 1,
            'playbackTelemetrySupported': true,
            'surfaceActivitySupported': true,
            'requiresExplicitPlayback': false,
          };
        }
        if (call.method == 'dispose') {
          final id = (call.arguments as Map)['id'] as int;
          _disposePlayer(id);
          return null;
        }
        return null;
      },
    );
  }

  void _disposePlayer(int id) {
    final p = players.remove(id);
    if (p != null) {
      totalPlayersDisposed++;
      p.dispose();
    }
  }

  void _registerPlayerChannels(int id) {
    if (!_registeredChannels.add(id)) return;
    final methodChannel = MethodChannel('divine_video_player/player_$id');
    final eventChannel = EventChannel('divine_video_player/player_$id/events');

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      methodChannel,
      (call) async {
        await _delay(_channelRoundTripMs);
        final p = players[id];
        if (p == null || p.disposed) return null;
        switch (call.method) {
          case 'setClips':
            final clips = (call.arguments as Map)['clips'] as List;
            final uri = (clips.first as Map)['uri'] as String;
            final completer = Completer<void>();
            p.setClips(uri, completer);
            await completer.future;
          case 'setVolume':
            appliedVolumes[id] = ((call.arguments as Map)['volume'] as num)
                .toDouble();
          case 'play':
            p.play();
          case 'pause':
            p.pause();
          case 'resetForReuse':
          case 'stop':
            p.stop();
        }
        return null;
      },
    );

    final handler = _SimStreamHandler(
      onCancelCallback: () => _disposePlayer(id),
    );
    _streamHandlers[id] = handler;
    tester.binding.defaultBinaryMessenger.setMockStreamHandler(
      eventChannel,
      handler,
    );
  }

  void _sendEvent(int id, Map<Object?, Object?> event) {
    _streamHandlers[id]?.sink?.success(event);
  }

  void tick(int dtMs) {
    final ready = <_ScheduledCall>[];
    for (final s in _scheduledCalls) {
      s.remainingMs -= dtMs;
      if (s.remainingMs <= 0) ready.add(s);
    }
    _scheduledCalls.removeWhere((s) => s.remainingMs <= 0);
    for (final s in ready) {
      if (!s.completer.isCompleted) s.completer.complete();
    }
    for (final p in players.values.toList()) {
      p.tick(dtMs);
    }
  }

  void dispose() {
    link.cancelAll();
    for (final s in _scheduledCalls) {
      if (!s.completer.isCompleted) s.completer.complete();
    }
    _scheduledCalls.clear();
    for (final p in players.values) {
      p.dispose();
    }
    players.clear();
    _streamHandlers.clear();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _globalChannel,
      null,
    );
    for (final id in _registeredChannels) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel('divine_video_player/player_$id'),
        null,
      );
      tester.binding.defaultBinaryMessenger.setMockStreamHandler(
        EventChannel('divine_video_player/player_$id/events'),
        null,
      );
    }
    _registeredChannels.clear();
  }
}

int _percentile(List<int> values, int p) {
  if (values.isEmpty) return 0;
  final sorted = List<int>.of(values)..sort();
  final rank = ((p / 100.0) * sorted.length).ceil().clamp(1, sorted.length);
  return sorted[rank - 1];
}

List<VideoEvent> _makeVideos(int count) => List.generate(
  count,
  (i) => VideoEvent(
    id: 'vid_$i',
    pubkey: 'pk',
    createdAt: i,
    content: '',
    timestamp: DateTime(2026),
    videoUrl: 'https://cdn.example.com/vid_$i.mp4',
  ),
);

Future<void> _advanceSimulation(
  WidgetTester tester,
  _SharedNetworkLink link,
  _BenchmarkHarness harness,
  int totalMs, {
  int stepMs = 25,
}) async {
  var remaining = totalMs;
  while (remaining > 0) {
    final dt = min(stepMs, remaining);
    link.tick(dt);
    harness.tick(dt);
    await tester.pump(Duration(milliseconds: dt));
    remaining -= dt;
  }
}

class _BenchmarkResult {
  const _BenchmarkResult({
    required this.subsequentCount,
    required this.hitCount,
    required this.hitP50Ms,
    required this.hitP95Ms,
    required this.missCount,
    required this.missP50Ms,
    required this.missP95Ms,
    required this.allP95Ms,
    required this.abandonedCount,
    required this.stallCount,
    required this.stallMs,
    required this.peakLivePlayers,
    required this.totalPlayersCreated,
    required this.totalPlayersDisposed,
    required this.duplicateDownloads,
    required this.totalBytesDownloaded,
    required this.mbPerWatchedMin,
    required this.watchedMs,
  });

  final int subsequentCount;
  final int hitCount;
  final int hitP50Ms;
  final int hitP95Ms;
  final int missCount;
  final int missP50Ms;
  final int missP95Ms;
  final int allP95Ms;
  final int abandonedCount;
  final int stallCount;
  final int stallMs;
  final int peakLivePlayers;
  final int totalPlayersCreated;
  final int totalPlayersDisposed;
  final int duplicateDownloads;
  final int totalBytesDownloaded;
  final double mbPerWatchedMin;
  final int watchedMs;
}

void main() {
  Future<_BenchmarkResult> runScenario(
    WidgetTester tester, {
    required int videoCount,
    required Set<String> preCachedIds,
    required List<int> dwellScheduleMs,
    double linkBytesPerMs = 500, // 4 Mbps
    int networkStartupBytes = 320 * 1024,
    int networkRttMs = 120,
  }) async {
    DivineVideoPlayerController.resetIdCounterForTesting();
    final link = _SharedNetworkLink(bytesPerMs: linkBytesPerMs);
    final cache = _SimulatedMediaCache(
      link: link,
      fileBytes: 1500 * 1024,
      rttMs: 60,
      preCachedIds: preCachedIds,
    );
    final harness = _BenchmarkHarness(
      tester,
      link: link,
      networkStartupBytes: networkStartupBytes,
      networkRttMs: networkRttMs,
    )..install();

    final sessions = <FeedPlaybackSessionMetric>[];
    final sub = FeedFirstFrameMetrics.sessions.listen(sessions.add);
    addTearDown(sub.cancel);
    final feedKey = GlobalKey<InfiniteVideoFeedState>();

    try {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(400, 800)),
            child: InfiniteVideoFeed(
              key: feedKey,
              videos: _makeVideos(videoCount),
              cache: cache,
            ),
          ),
        ),
      );

      await _advanceSimulation(tester, link, harness, dwellScheduleMs[0]);
      for (var i = 1; i < dwellScheduleMs.length; i++) {
        feedKey.currentState!.debugActivatePage(i);
        await _advanceSimulation(tester, link, harness, dwellScheduleMs[i]);
      }

      // Unmount to flush final session.
      await tester.pumpWidget(const SizedBox.shrink());
      await _advanceSimulation(tester, link, harness, 100);

      final subsequent = sessions.where((s) => s.index > 0).toList();
      final hitTtffs = subsequent
          .where((s) => s.loadedFromCache && s.timeToFirstFrame != null)
          .map((s) => s.timeToFirstFrame!.inMilliseconds)
          .toList();
      final missTtffs = subsequent
          .where((s) => !s.loadedFromCache && s.timeToFirstFrame != null)
          .map((s) => s.timeToFirstFrame!.inMilliseconds)
          .toList();
      final allTtffs = subsequent
          .where((s) => s.timeToFirstFrame != null)
          .map((s) => s.timeToFirstFrame!.inMilliseconds)
          .toList();
      final abandoned = subsequent
          .where((s) => s.outcome == FeedPlaybackSessionOutcome.abandoned)
          .length;
      final totalStalls = sessions.fold<int>(
        0,
        (acc, s) => acc + (s.stallCount ?? 0),
      );
      final totalStallMs = sessions.fold<int>(
        0,
        (acc, s) => acc + (s.stalled?.inMilliseconds ?? 0),
      );
      final totalWatchedMs = sessions.fold<int>(
        0,
        (acc, s) => acc + (s.watched?.inMilliseconds ?? 0),
      );
      final watchedMin = totalWatchedMs / 60000.0;
      final mbPerWatchedMin = watchedMin > 0
          ? (link.totalBytesDownloaded / (1024 * 1024)) / watchedMin
          : 0.0;

      return _BenchmarkResult(
        subsequentCount: subsequent.length,
        hitCount: hitTtffs.length,
        hitP50Ms: _percentile(hitTtffs, 50),
        hitP95Ms: _percentile(hitTtffs, 95),
        missCount: missTtffs.length,
        missP50Ms: _percentile(missTtffs, 50),
        missP95Ms: _percentile(missTtffs, 95),
        allP95Ms: _percentile(allTtffs, 95),
        abandonedCount: abandoned,
        stallCount: totalStalls,
        stallMs: totalStallMs,
        peakLivePlayers: harness.peakLivePlayers,
        totalPlayersCreated: harness.totalPlayersCreated,
        totalPlayersDisposed: harness.totalPlayersDisposed,
        duplicateDownloads: link.duplicateDownloadCount,
        totalBytesDownloaded: link.totalBytesDownloaded,
        mbPerWatchedMin: mbPerWatchedMin,
        watchedMs: totalWatchedMs,
      );
    } finally {
      harness.dispose();
    }
  }

  group('shared-bandwidth activation benchmarks', () {
    testWidgets('normal_4mbps: pools controllers and eliminates duplicate '
        'downloads', (tester) async {
      final result = await runScenario(
        tester,
        videoCount: 20,
        preCachedIds: {'vid_2', 'vid_5', 'vid_8', 'vid_11', 'vid_14', 'vid_17'},
        dwellScheduleMs: const [
          2500,
          2200,
          2800,
          1800,
          2500,
          3200,
          1900,
          2400,
          2600,
          2100,
          2900,
          2000,
          2500,
          3100,
          1800,
          2400,
          2700,
          2200,
          2600,
          2500,
        ],
      );
      expect(result.peakLivePlayers, lessThanOrEqualTo(3));
      expect(result.totalPlayersCreated, lessThanOrEqualTo(4));
      expect(result.duplicateDownloads, equals(0));
      expect(result.hitP95Ms, lessThanOrEqualTo(5));
      expect(result.missP95Ms, lessThanOrEqualTo(300));
      expect(result.abandonedCount, equals(0));
    });

    testWidgets('rapid_4mbps: coalesces rapid bursts without wasting '
        'bandwidth', (tester) async {
      final result = await runScenario(
        tester,
        videoCount: 24,
        preCachedIds: {'vid_3', 'vid_9', 'vid_15', 'vid_21'},
        dwellScheduleMs: const [
          2500,
          300,
          300,
          300,
          300,
          3500,
          300,
          300,
          300,
          300,
          3500,
          2000,
          2000,
          250,
          250,
          250,
          250,
          3500,
          250,
          250,
          250,
          3500,
          2000,
          2000,
        ],
      );
      expect(result.peakLivePlayers, lessThanOrEqualTo(3));
      expect(result.duplicateDownloads, equals(0));
      expect(result.hitP95Ms, lessThanOrEqualTo(5));
      expect(result.missP95Ms, lessThanOrEqualTo(1600));
    });

    testWidgets('fast_skip_2.5mbps: prioritizes active and next video on '
        'constrained links', (tester) async {
      final result = await runScenario(
        tester,
        videoCount: 16,
        preCachedIds: const {},
        linkBytesPerMs: 312.5,
        dwellScheduleMs: const [
          1800,
          1400,
          1600,
          1300,
          1900,
          1500,
          1400,
          1700,
          1300,
          1800,
          1500,
          1400,
          1600,
          1500,
          1700,
          2000,
        ],
      );
      expect(result.peakLivePlayers, lessThanOrEqualTo(3));
      expect(result.duplicateDownloads, equals(0));
      expect(result.abandonedCount, lessThanOrEqualTo(5));
      expect(result.missCount, greaterThanOrEqualTo(10));
    });

    testWidgets('mixed_cellular_3mbps: preserves hits while lowering '
        'cache-miss activation latency', (tester) async {
      final result = await runScenario(
        tester,
        videoCount: 30,
        preCachedIds: {
          'vid_2',
          'vid_6',
          'vid_10',
          'vid_14',
          'vid_18',
          'vid_22',
          'vid_26',
        },
        linkBytesPerMs: 375, // 3 Mbps cellular
        dwellScheduleMs: const [
          2200,
          1800,
          2600,
          1500,
          2800,
          3200,
          350,
          350,
          350,
          3200,
          2400,
          1600,
          2900,
          2100,
          3000,
          300,
          300,
          300,
          300,
          3400,
          2200,
          1700,
          2800,
          2500,
          1900,
          400,
          400,
          3000,
          2400,
          2600,
        ],
      );
      expect(result.peakLivePlayers, lessThanOrEqualTo(3));
      expect(result.duplicateDownloads, equals(0));
      expect(result.hitP95Ms, lessThanOrEqualTo(5));
      expect(result.allP95Ms, lessThanOrEqualTo(2000));
    });

    testWidgets('congested_1.8mbps: bounds stalls under link saturation', (
      tester,
    ) async {
      final result = await runScenario(
        tester,
        videoCount: 10,
        preCachedIds: {'vid_3', 'vid_7'},
        linkBytesPerMs: 225, // 1.8 Mbps (< 2.0 Mbps clip bitrate)
        dwellScheduleMs: const [
          3500,
          3500,
          3500,
          3500,
          3500,
          3500,
          3500,
          3500,
          3500,
          3500,
        ],
      );
      expect(result.peakLivePlayers, lessThanOrEqualTo(3));
      expect(result.duplicateDownloads, equals(0));
      expect(result.hitP95Ms, lessThanOrEqualTo(5));
    });

    testWidgets('combined Dart + Android 500ms buffer: normal_4mbps', (
      tester,
    ) async {
      final result = await runScenario(
        tester,
        videoCount: 20,
        preCachedIds: {'vid_2', 'vid_5', 'vid_8', 'vid_11', 'vid_14', 'vid_17'},
        networkStartupBytes: 180 * 1024,
        dwellScheduleMs: const [
          2500,
          2200,
          2800,
          1800,
          2500,
          3200,
          1900,
          2400,
          2600,
          2100,
          2900,
          2000,
          2500,
          3100,
          1800,
          2400,
          2700,
          2200,
          2600,
          2500,
        ],
      );
      expect(result.duplicateDownloads, equals(0));
      expect(result.hitP95Ms, lessThanOrEqualTo(5));
      expect(result.missP95Ms, lessThanOrEqualTo(150));
    });

    testWidgets('combined Dart + Android 500ms buffer: rapid_4mbps', (
      tester,
    ) async {
      final result = await runScenario(
        tester,
        videoCount: 24,
        preCachedIds: {'vid_3', 'vid_9', 'vid_15', 'vid_21'},
        networkStartupBytes: 180 * 1024,
        dwellScheduleMs: const [
          2500,
          300,
          300,
          300,
          300,
          3500,
          300,
          300,
          300,
          300,
          3500,
          2000,
          2000,
          250,
          250,
          250,
          250,
          3500,
          250,
          250,
          250,
          3500,
          2000,
          2000,
        ],
      );
      expect(result.duplicateDownloads, equals(0));
      expect(result.hitP95Ms, lessThanOrEqualTo(5));
      expect(result.missP95Ms, lessThanOrEqualTo(900));
    });

    testWidgets('combined Dart + Android 500ms buffer: mixed_cellular_3mbps', (
      tester,
    ) async {
      final result = await runScenario(
        tester,
        videoCount: 30,
        preCachedIds: {
          'vid_2',
          'vid_6',
          'vid_10',
          'vid_14',
          'vid_18',
          'vid_22',
          'vid_26',
        },
        linkBytesPerMs: 375,
        networkStartupBytes: 180 * 1024,
        dwellScheduleMs: const [
          2200,
          1800,
          2600,
          1500,
          2800,
          3200,
          350,
          350,
          350,
          3200,
          2400,
          1600,
          2900,
          2100,
          3000,
          300,
          300,
          300,
          300,
          3400,
          2200,
          1700,
          2800,
          2500,
          1900,
          400,
          400,
          3000,
          2400,
          2600,
        ],
      );
      expect(result.duplicateDownloads, equals(0));
      expect(result.hitP95Ms, lessThanOrEqualTo(5));
      expect(result.missP95Ms, lessThanOrEqualTo(1200));
    });
  });

  group('activation optimization regressions', () {
    testWidgets('a jump to a cold page stops the previous disk cycle', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedNetworkLink(bytesPerMs: 500);
      final cache = _SimulatedMediaCache(
        link: link,
        fileBytes: 1500 * 1024,
        rttMs: 60,
        preCachedIds: {'vid_0', 'vid_1'},
      );
      final harness = _BenchmarkHarness(tester, link: link)..install();
      addTearDown(harness.dispose);
      final key = GlobalKey<InfiniteVideoFeedState>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: InfiniteVideoFeed(
            key: key,
            videos: _makeVideos(6),
            cache: cache,
          ),
        ),
      );
      await _advanceSimulation(tester, link, harness, 500);
      final beforeJump = link.prefetchBytesDownloaded;
      expect(beforeJump, greaterThan(0));
      key.currentState!.debugActivatePage(3);
      await _advanceSimulation(tester, link, harness, 300);
      expect(link.playerBytesDownloaded, greaterThan(0));
      expect(link.prefetchBytesDownloaded, beforeJump);
      await tester.pumpWidget(const SizedBox.shrink());
      await _advanceSimulation(tester, link, harness, 50);
    });

    testWidgets(
      'a cached jump cannot race the next player with stale prefetch',
      (
        tester,
      ) async {
        DivineVideoPlayerController.resetIdCounterForTesting();
        final link = _SharedNetworkLink(bytesPerMs: 500);
        final cache = _SimulatedMediaCache(
          link: link,
          fileBytes: 1500 * 1024,
          rttMs: 60,
          preCachedIds: {'vid_0', 'vid_1', 'vid_3'},
        );
        final harness = _BenchmarkHarness(tester, link: link)..install();
        addTearDown(harness.dispose);
        final key = GlobalKey<InfiniteVideoFeedState>();
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: InfiniteVideoFeed(
              key: key,
              videos: _makeVideos(6),
              cache: cache,
            ),
          ),
        );
        await _advanceSimulation(tester, link, harness, 3150);
        final beforeJump = link.prefetchBytesDownloaded;
        expect(beforeJump, inExclusiveRange(0, cache.fileBytes));
        key.currentState!.debugActivatePage(3);
        await _advanceSimulation(tester, link, harness, 500);
        expect(link.playerBytesDownloaded, greaterThan(0));
        expect(link.duplicateDownloadCount, 0);
        await tester.pumpWidget(const SizedBox.shrink());
        await _advanceSimulation(tester, link, harness, 50);
      },
    );

    testWidgets('a single swipe allows reversal while rapid skips cancel '
        'unrendered streams immediately', (tester) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedNetworkLink(bytesPerMs: 125); // 1 Mbps (slow)
      final cache = _SimulatedMediaCache(
        link: link,
        fileBytes: 1500 * 1024,
        rttMs: 60,
      );
      final harness = _BenchmarkHarness(
        tester,
        link: link,
        networkRttMs: 300,
      )..install();
      final feedKey = GlobalKey<InfiniteVideoFeedState>();

      try {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(size: Size(400, 800)),
              child: InfiniteVideoFeed(
                key: feedKey,
                videos: _makeVideos(4),
                cache: cache,
              ),
            ),
          ),
        );

        // Let vid_0 initialize and start downloading, but swipe before it
        // renders its first frame.
        await _advanceSimulation(tester, link, harness, 200);
        expect(feedKey.currentState!.debugLiveControllerIndices, contains(0));

        feedKey.currentState!.debugActivatePage(1);
        await _advanceSimulation(tester, link, harness, 50);

        // Allow a quick reversal, then retire the unfinished stream.
        expect(feedKey.currentState!.debugLiveControllerIndices, {0, 1});
        await _advanceSimulation(tester, link, harness, 200);
        expect(feedKey.currentState!.debugLiveControllerIndices, {1});

        // A second forward swipe within 450 ms starts a burst. Release
        // this skipped stream immediately to prioritize the active player.
        feedKey.currentState!.debugActivatePage(2);
        await _advanceSimulation(tester, link, harness, 50);
        expect(feedKey.currentState!.debugLiveControllerIndices, {2});
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await _advanceSimulation(tester, link, harness, 50);
        harness.dispose();
      }
    });

    testWidgets('rapid swipe burst defers speculative network next-preload '
        'until settle but warms disk-cached next immediately', (tester) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedNetworkLink(bytesPerMs: 500);
      final cache = _SimulatedMediaCache(
        link: link,
        fileBytes: 1500 * 1024,
        rttMs: 60,
        preCachedIds: {'vid_4', 'vid_5', 'vid_6'},
      );
      final harness = _BenchmarkHarness(tester, link: link)..install();
      final feedKey = GlobalKey<InfiniteVideoFeedState>();

      try {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(size: Size(400, 800)),
              child: InfiniteVideoFeed(
                key: feedKey,
                videos: _makeVideos(8),
                cache: cache,
              ),
            ),
          ),
        );
        await _advanceSimulation(tester, link, harness, 1500);

        // Two consecutive fast swipes (< 450ms apart) trigger rapid-swipe
        // coalescing at index 2 (where index 3 is NOT cached).
        feedKey.currentState!.debugActivatePage(1);
        await _advanceSimulation(tester, link, harness, 150);
        feedKey.currentState!.debugActivatePage(2);
        await _advanceSimulation(tester, link, harness, 100);

        expect(
          feedKey.currentState!.debugLiveControllerIndices,
          isNot(contains(3)),
        );

        // Swiping rapidly onto index 4 (where index 4 and index 5 are cached
        // on disk) warms index 5 immediately (< 220ms settle delay).
        feedKey.currentState!.debugActivatePage(3);
        await _advanceSimulation(tester, link, harness, 150);
        feedKey.currentState!.debugActivatePage(4);
        await _advanceSimulation(tester, link, harness, 200, stepMs: 10);

        expect(
          feedKey.currentState!.debugLiveControllerIndices,
          contains(5),
        );

        // Swiping rapidly onto index 6 (where index 6 is cached and index 7
        // is NOT cached) defers index 7 until the 220ms settle timer elapses.
        feedKey.currentState!.debugActivatePage(5);
        await _advanceSimulation(tester, link, harness, 150);
        feedKey.currentState!.debugActivatePage(6);
        await _advanceSimulation(tester, link, harness, 180, stepMs: 10);

        expect(
          feedKey.currentState!.debugLiveControllerIndices,
          isNot(contains(7)),
        );

        await _advanceSimulation(tester, link, harness, 150, stepMs: 10);
        expect(
          feedKey.currentState!.debugLiveControllerIndices,
          contains(7),
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await _advanceSimulation(tester, link, harness, 50);
        harness.dispose();
      }
    });

    testWidgets('swiping onto a mid-init controller waits for setClips '
        'before calling play', (tester) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedNetworkLink(bytesPerMs: 200);
      final cache = _SimulatedMediaCache(
        link: link,
        fileBytes: 1500 * 1024,
        rttMs: 60,
        preCachedIds: {'vid_0'},
      );
      final harness = _BenchmarkHarness(
        tester,
        link: link,
        networkRttMs: 250,
      )..install();
      final feedKey = GlobalKey<InfiniteVideoFeedState>();

      try {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(size: Size(400, 800)),
              child: InfiniteVideoFeed(
                key: feedKey,
                videos: _makeVideos(3),
                cache: cache,
              ),
            ),
          ),
        );

        // vid_0 is cached so it opens fast; vid_1 initializes and enters
        // setClips on the network. After 300ms, vid_1 is initialized but
        // setClips is still awaiting network startup bytes.
        await _advanceSimulation(tester, link, harness, 300);
        final vid1Player = harness.players.values.last;
        expect(vid1Player.ready, isFalse);

        // Swipe to vid_1 while setClips is still in flight.
        feedKey.currentState!.debugActivatePage(1);
        await _advanceSimulation(tester, link, harness, 50);
        expect(vid1Player.playing, isFalse);

        // Once setClips finishes, _initController activates playback cleanly.
        await _advanceSimulation(tester, link, harness, 4000);
        expect(vid1Player.ready, isTrue);
        expect(vid1Player.playing, isTrue);
        expect(vid1Player.firstFrameSent, isTrue);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await _advanceSimulation(tester, link, harness, 50);
        harness.dispose();
      }
    });

    testWidgets('recycled controller receives updated feed volume on reuse', (
      tester,
    ) async {
      DivineVideoPlayerController.resetIdCounterForTesting();
      final link = _SharedNetworkLink(bytesPerMs: 500);
      final cache = _SimulatedMediaCache(
        link: link,
        fileBytes: 1500 * 1024,
        rttMs: 60,
        preCachedIds: {'vid_0', 'vid_1', 'vid_2', 'vid_3'},
      );
      final harness = _BenchmarkHarness(tester, link: link)..install();
      final feedKey = GlobalKey<InfiniteVideoFeedState>();

      try {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(size: Size(400, 800)),
              child: InfiniteVideoFeed(
                key: feedKey,
                videos: _makeVideos(4),
                cache: cache,
              ),
            ),
          ),
        );

        await _advanceSimulation(tester, link, harness, 500);
        feedKey.currentState!.debugActivatePage(1);
        await _advanceSimulation(tester, link, harness, 500);

        // Change feed volume while player 0 stays alive in keepPreviousAlive.
        feedKey.currentState!.setVolume(0.25);
        await _advanceSimulation(tester, link, harness, 100);

        // Swipe to index 2: player 0 is evicted and recycled for index 3,
        // which must apply the updated 0.25 volume to the recycled player.
        feedKey.currentState!.debugActivatePage(2);
        await _advanceSimulation(tester, link, harness, 500);

        expect(harness.totalPlayersCreated, equals(3));
        expect(harness.appliedVolumes[0], equals(0.25));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await _advanceSimulation(tester, link, harness, 50);
        harness.dispose();
      }
    });
  });
}
