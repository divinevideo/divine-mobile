// ABOUTME: Service for tracking which videos have been viewed by the user with engagement metrics
// ABOUTME: Stores view history with timestamps, loop counts, and watch duration for smart feed ordering
// ABOUTME: Split storage: seen set (id+lastSeen) in Drift seen_videos table (unbounded, ~1yr TTL),
// ABOUTME: rich metrics (loops/durations) stay bounded in SharedPreferences JSON (1000).

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:flutter/foundation.dart'
    show compute, kIsWeb, visibleForTesting;
import 'package:openvine/observability/performance_phase_timer.dart';
import 'package:openvine/services/performance_monitoring_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

/// Engagement metrics for a seen video
class SeenVideoMetrics {
  SeenVideoMetrics({
    required this.videoId,
    required this.firstSeenAt,
    required this.lastSeenAt,
    this.loopCount = 0,
    this.totalWatchDuration = Duration.zero,
    this.lastWatchDuration = Duration.zero,
  });

  final String videoId;
  final DateTime firstSeenAt;
  DateTime lastSeenAt;
  int loopCount;
  Duration totalWatchDuration;
  Duration lastWatchDuration;

  void updateSession({
    required DateTime timestamp,
    int? loops,
    Duration? watchDuration,
  }) {
    lastSeenAt = timestamp;
    if (loops != null) loopCount += loops;
    if (watchDuration != null) {
      lastWatchDuration = watchDuration;
      totalWatchDuration += watchDuration;
    }
  }

  Map<String, dynamic> toJson() => {
    'videoId': videoId,
    'firstSeenAt': firstSeenAt.millisecondsSinceEpoch,
    'lastSeenAt': lastSeenAt.millisecondsSinceEpoch,
    'loopCount': loopCount,
    'totalWatchDurationMs': totalWatchDuration.inMilliseconds,
    'lastWatchDurationMs': lastWatchDuration.inMilliseconds,
  };

  factory SeenVideoMetrics.fromJson(Map<String, dynamic> json) =>
      SeenVideoMetrics(
        videoId: json['videoId'] as String,
        firstSeenAt: DateTime.fromMillisecondsSinceEpoch(
          json['firstSeenAt'] as int,
        ),
        lastSeenAt: DateTime.fromMillisecondsSinceEpoch(
          json['lastSeenAt'] as int,
        ),
        loopCount: json['loopCount'] as int? ?? 0,
        totalWatchDuration: Duration(
          milliseconds: json['totalWatchDurationMs'] as int? ?? 0,
        ),
        lastWatchDuration: Duration(
          milliseconds: json['lastWatchDurationMs'] as int? ?? 0,
        ),
      );
}

/// Service for tracking seen videos with engagement metrics.
///
/// Storage split (fixes 1000-cap truncation for heavy viewers — p90 6,458/30d):
/// * Seen set (id + lastSeen) → Drift `seen_videos` table, unbounded (~1yr TTL),
///   indexed on `videoId`/`lastSeenAt`. Reads via DAO, writes batched.
/// * Rich metrics (loops, watch durations) → bounded SharedPreferences JSON
///   (`seen_video_metrics`, 1000 most recent). Keeps existing ANR-safe size.
///
/// Migration: on first init with a DB available, existing SharedPreferences
/// JSON is bulk-inserted into `seen_videos` (idempotent), then retained.
/// When no DB is present (tests, early startup), falls back to pure
/// SharedPreferences in-memory set so tests stay hermetic without a Drift
/// instance.
class SeenVideosService {
  SeenVideosService({
    Duration? saveDebounceDuration,
    AppDatabase? database,
    @visibleForTesting SharedPreferences? prefsOverride,
    PerformanceTraceMonitor performanceMonitor =
        const NoOpPerformanceTraceMonitor(),
  }) : _saveDebounceDuration =
           saveDebounceDuration ?? const Duration(milliseconds: 100),
       _database = database,
       _prefsOverride = prefsOverride,
       _performanceMonitor = performanceMonitor;

  /// Production debounce window for rewriting the bounded SharedPreferences
  /// metrics blob (`seen_video_metrics`, up to ~200 KB at 1000 entries).
  ///
  /// The Drift `seen_videos` table already persists each view immediately on
  /// the database isolate, and [dispose] / [clearSeenVideos] flush any pending
  /// save. Coalescing the SharedPreferences rewrite to 2 seconds avoids
  /// re-encoding and fsyncing ~200 KB on every feed swipe while scrolling.
  static const Duration productionSaveDebounceDuration = Duration(seconds: 2);

  /// Minimum JSON payload size (chars) decoded on a background isolate.
  static const int _backgroundJsonDecodeThreshold = 4096;

  /// Minimum metrics list length encoded on a background isolate.
  static const int _backgroundJsonEncodeThreshold = 64;

  /// Maximum Drift rows merged per UI event-loop turn before yielding.
  static const int _dbMergeChunkSize = 2000;

  /// Legacy id-only list, read once and removed after migrating to metrics.
  ///
  /// Still present on installs that have not launched since the metrics
  /// format landed, so account cleanup must keep clearing it.
  static const String legacySeenVideosStorageKey = 'seen_video_ids';

  /// Current seen-video metrics, rewritten on every debounced save.
  static const String seenVideosMetricsStorageKey = 'seen_video_metrics';

  /// Gates the one-time copy of [seenVideosMetricsStorageKey] into Drift.
  ///
  /// Cleared with the data it gates: left set while the metrics and the Drift
  /// rows are wiped, it would tell the next account's first launch that a
  /// migration it never ran had already happened.
  static const String seenVideosMigratedStorageKey =
      'seen_videos_migrated_to_db';
  static const int _maxSeenVideos = 1000;

  final Map<String, SeenVideoMetrics> _seenVideos = {};
  final Map<String, int> _seenLastSeenUs = {};
  final Set<String> _unseenDuringInit = {};
  final Duration _saveDebounceDuration;
  final AppDatabase? _database;
  final SharedPreferences? _prefsOverride;
  final PerformanceTraceMonitor _performanceMonitor;
  SharedPreferences? _prefs;
  bool _isInitialized = false;
  Future<void>? _initializeFuture;
  late Completer<void> _preferencesReady;
  Timer? _saveDebounceTimer;
  Timer? _hydrateYieldTimer;
  Completer<void>? _hydrateYieldCompleter;
  Completer<void>? _pendingSaveCompleter;
  Future<void> _saveWriteChain = Future<void>.value();

  /// Set by [suspend] for the length of an account switch.
  bool _suspended = false;
  bool _historyInterrupted = false;
  bool _disposed = false;

  /// True while [_loadSeenVideos] is reading/decoding persisted preferences, so
  /// concurrent cold-start writes cannot overwrite the stored metrics blob with
  /// a partial in-memory map before the existing history is merged.
  bool _isLoadingPrefs = false;
  bool _saveDeferredDuringLoad = false;

  bool get isInitialized => _isInitialized;
  int get seenVideoCount => _seenLastSeenUs.length;
  AppDatabase? get _effectiveDb => _database;

  Future<void> initialize() {
    if (_isInitialized) return Future.value();
    final pending = _initializeFuture;
    if (pending != null) return pending;
    _historyInterrupted = false;
    _preferencesReady = Completer<void>();
    final future = _initialize();
    _initializeFuture = future;
    return future;
  }

  /// Makes [videoIds] ready for synchronous filtering during startup.
  ///
  /// The bounded preferences blob may contain views whose database write
  /// failed. Load it alongside the page query, without waiting for the
  /// remaining database history or its migration.
  Future<void> initializeForFeed([Iterable<String>? videoIds]) async {
    if (_isInitialized || _disposed || _suspended) return;
    if (videoIds != null && videoIds.isEmpty) return;
    final trace = _performanceMonitor.startOperationTrace(
      'feed_wait_seen_history',
    );
    trace.putAttribute(
      'initialization_state',
      _initializeFuture == null ? 'not_started' : 'in_progress',
    );
    final phases = PerformancePhaseTimer(trace)..startPhase('wait_ms');
    var ready = false;
    try {
      final history = initialize();
      final db = _effectiveDb;
      if (videoIds != null && db != null) {
        try {
          final rows = await db.seenVideosDao.getByIds(videoIds);
          await _preferencesReady.future;
          if (_suspended || _disposed) return;
          // A completed initialization may already have been cleared.
          if (!_isInitialized) _mergeSeenRows(rows);
          ready = true;
          trace.setMetric('page_rows', rows.length);
          return;
        } catch (error) {
          Log.warning(
            'Seen page query failed, waiting for history: $error',
            name: 'SeenVideosService',
            category: LogCategory.system,
          );
        }
      }
      await history;
      ready = _isInitialized;
    } finally {
      phases.finishPhase();
      trace.putAttribute('completion', ready ? 'ready' : 'not_ready');
      unawaited(trace.stop());
    }
  }

  Future<void> _initialize() async {
    final trace = _performanceMonitor.startOperationTrace(
      'seen_videos_initialize',
    );
    trace
      ..putAttribute('completion', 'success')
      ..putAttribute(
        'storage',
        _effectiveDb == null ? 'preferences' : 'database',
      );
    final phases = PerformancePhaseTimer(trace, accumulate: true)
      ..startPhase('preferences_ms');
    try {
      _prefs = _prefsOverride ?? await SharedPreferences.getInstance();
      await _loadSeenVideos(trace, phases);
      phases.finishPhase();
      if (_effectiveDb != null && !_suspended) {
        unawaited(
          _effectiveDb!.seenVideosDao.pruneExpired().then<void>(
            (_) {},
            onError: (Object e, StackTrace s) {},
          ),
        );
      }
      if (_historyInterrupted) {
        trace.putAttribute('completion', 'partial');
        return;
      }
      _isInitialized = true;
      Log.info(
        '📱️ SeenVideosService initialized with ${_seenLastSeenUs.length} seen videos (${_seenVideos.length} with metrics)',
        name: 'SeenVideosService',
        category: LogCategory.system,
      );
    } catch (e) {
      trace
        ..putAttribute('completion', 'error')
        ..putAttribute('failed_phase', phases.currentPhase ?? 'finalize');
      Log.error(
        'Failed to initialize SeenVideosService: $e',
        name: 'SeenVideosService',
        category: LogCategory.system,
      );
    } finally {
      phases.finishPhase();
      trace
        ..setMetric('seen_count', _seenLastSeenUs.length)
        ..setMetric('metrics_count', _seenVideos.length);
      unawaited(trace.stop());
      if (!_preferencesReady.isCompleted) _preferencesReady.complete();
      _unseenDuringInit.clear();
      if (!_isInitialized) _initializeFuture = null;
    }
  }

  static List<SeenVideoMetrics> _decodeSeenMetricsJson(String rawJson) {
    final metricsList = jsonDecode(rawJson) as List<dynamic>;
    return [
      for (final json in metricsList)
        SeenVideoMetrics.fromJson(json as Map<String, dynamic>),
    ];
  }

  static String _encodeSeenMetricsJson(List<SeenVideoMetrics> metrics) {
    final encoded = [for (final item in metrics) item.toJson()];
    return jsonEncode(encoded);
  }

  Future<void> _loadSeenVideos(
    PerformanceTrace trace,
    PerformancePhaseTimer phases,
  ) async {
    if (_prefs == null) return;
    try {
      _isLoadingPrefs = true;
      phases.startPhase('preferences_decode_ms');
      final metricsJson = _prefs!.getString(seenVideosMetricsStorageKey);
      if (metricsJson != null) {
        trace.setMetric('preferences_json_chars', metricsJson.length);
        final decodedMetrics =
            !kIsWeb && metricsJson.length >= _backgroundJsonDecodeThreshold
            ? await compute(_decodeSeenMetricsJson, metricsJson)
            : _decodeSeenMetricsJson(metricsJson);
        // Merge decoded history without clearing so views recorded on cold
        // start while the worker isolate was decoding are preserved.
        for (final metrics in decodedMetrics) {
          if (_unseenDuringInit.contains(metrics.videoId)) {
            _saveDeferredDuringLoad = true;
            continue;
          }
          final existing = _seenVideos[metrics.videoId];
          if (existing == null ||
              metrics.lastSeenAt.isAfter(existing.lastSeenAt)) {
            _seenVideos[metrics.videoId] = metrics;
          }
          final decodedUs = metrics.lastSeenAt.microsecondsSinceEpoch;
          final existingUs = _seenLastSeenUs[metrics.videoId];
          if (existingUs == null || decodedUs > existingUs) {
            _seenLastSeenUs[metrics.videoId] = decodedUs;
          }
        }
        _isLoadingPrefs = false;
        Log.debug(
          '📱 Loaded ${_seenVideos.length} seen videos with metrics',
          name: 'SeenVideosService',
          category: LogCategory.system,
        );
      } else {
        final legacyList = _prefs!.getStringList(legacySeenVideosStorageKey);
        if (legacyList != null && legacyList.isNotEmpty) {
          final now = DateTime.now();
          final nowUs = now.microsecondsSinceEpoch;
          for (final videoId in legacyList) {
            if (_unseenDuringInit.contains(videoId)) {
              _saveDeferredDuringLoad = true;
              continue;
            }
            _seenVideos.putIfAbsent(
              videoId,
              () => SeenVideoMetrics(
                videoId: videoId,
                firstSeenAt: now,
                lastSeenAt: now,
              ),
            );
            _seenLastSeenUs.putIfAbsent(videoId, () => nowUs);
          }
          _isLoadingPrefs = false;
          Log.info(
            '📱 Migrated ${_seenVideos.length} videos from legacy format',
            name: 'SeenVideosService',
            category: LogCategory.system,
          );
          phases.startPhase('legacy_migration_ms');
          await _saveSeenVideosNow(
            initializationTrace: trace,
            initializationPhases: phases,
          );
          if (!_suspended) {
            await _prefs!.remove(legacySeenVideosStorageKey);
          }
        } else {
          _isLoadingPrefs = false;
        }
      }
      if (_saveDeferredDuringLoad && !_suspended && !_disposed) {
        _saveDeferredDuringLoad = false;
        unawaited(_scheduleSeenVideosSave());
      }
      if (_effectiveDb != null) {
        try {
          _preferencesReady.complete();
          final rowCount = await _loadDatabaseHistory(trace, phases);
          if (_disposed || _historyInterrupted) return;
          // Keep what was read, so a switch that rolls back keeps it, but do
          // not migrate into the table the incoming account now owns.
          if (_suspended) return;
          final migrated =
              _prefs!.getBool(seenVideosMigratedStorageKey) ?? false;
          if (!migrated && rowCount == 0 && _seenVideos.isNotEmpty) {
            phases.startPhase('database_migration_ms');
            await _migrateMetricsToDb(trace, phases);
            if (_suspended) return;
            await _prefs!.setBool(seenVideosMigratedStorageKey, true);
          } else if (rowCount != 0 && !migrated) {
            phases.startPhase('migration_marker_ms');
            await _prefs!.setBool(seenVideosMigratedStorageKey, true);
          }
          Log.debug(
            '📱 Seen DB hydrated: $rowCount rows, merged to ${_seenLastSeenUs.length} total',
            name: 'SeenVideosService',
            category: LogCategory.system,
          );
        } catch (e) {
          trace
            ..putAttribute('completion', 'partial')
            ..putAttribute('failed_phase', phases.currentPhase ?? 'finalize');
          Log.warning(
            'Seen DB hydrate failed, using prefs set: $e',
            name: 'SeenVideosService',
            category: LogCategory.system,
          );
        }
      }
    } catch (e) {
      _isLoadingPrefs = false;
      if (_saveDeferredDuringLoad && !_suspended && !_disposed) {
        _saveDeferredDuringLoad = false;
        unawaited(_scheduleSeenVideosSave());
      }
      trace
        ..putAttribute('completion', 'partial')
        ..putAttribute('failed_phase', phases.currentPhase ?? 'finalize');
      Log.error(
        'Error loading seen videos: $e',
        name: 'SeenVideosService',
        category: LogCategory.system,
      );
    }
  }

  void _mergeSeenRows(List<SeenVideoRow> rows) {
    for (final row in rows) {
      if (_unseenDuringInit.contains(row.videoId)) continue;
      final us = row.lastSeenAt * Duration.microsecondsPerMillisecond;
      final existing = _seenLastSeenUs[row.videoId];
      if (existing == null || us > existing) {
        _seenLastSeenUs[row.videoId] = us;
      }
    }
  }

  Future<int> _loadDatabaseHistory(
    PerformanceTrace trace,
    PerformancePhaseTimer phases,
  ) async {
    var count = 0;
    String? after;
    do {
      phases.startPhase('database_read_ms');
      final rows = await _effectiveDb!.seenVideosDao.getHistoryPage(
        limit: _dbMergeChunkSize,
        after: after,
      );
      phases.startPhase('database_merge_ms');
      _mergeSeenRows(rows);
      count += rows.length;
      trace.setMetric('database_rows', count);
      if (rows.length < _dbMergeChunkSize) return count;
      after = rows.last.videoId;
      await _yieldToEventLoop();
    } while (!_disposed && !_suspended);
    _historyInterrupted = true;
    return count;
  }

  /// Yields one event-loop turn via an owned, cancellable timer so chunked
  /// Drift hydration lets frames paint without introducing `Future.delayed` or
  /// an uncancellable timer wait.
  Future<void> _yieldToEventLoop() {
    if (_disposed) return Future<void>.value();
    final completer = Completer<void>();
    _hydrateYieldCompleter = completer;
    _hydrateYieldTimer = Timer(Duration.zero, () {
      _hydrateYieldTimer = null;
      _hydrateYieldCompleter = null;
      if (!completer.isCompleted) completer.complete();
    });
    return completer.future;
  }

  Future<void> _migrateMetricsToDb(
    PerformanceTrace trace,
    PerformancePhaseTimer phases,
  ) async {
    final db = _effectiveDb;
    if (db == null || _seenVideos.isEmpty) return;
    try {
      final rows = _seenVideos.values
          .map(
            (m) => SeenVideoRow(
              videoId: m.videoId,
              firstSeenAt: m.firstSeenAt.millisecondsSinceEpoch,
              lastSeenAt: m.lastSeenAt.millisecondsSinceEpoch,
            ),
          )
          .toList();
      await db.seenVideosDao.markSeenBatch(rows);
      Log.info(
        '📱 Migrated ${rows.length} seen ids to Drift',
        name: 'SeenVideosService',
        category: LogCategory.system,
      );
    } catch (e) {
      trace
        ..putAttribute('completion', 'partial')
        ..putAttribute(
          'failed_phase',
          phases.currentPhase ?? 'database_migration_ms',
        );
      Log.warning(
        'Seen DB migration failed: $e',
        name: 'SeenVideosService',
        category: LogCategory.system,
      );
    }
  }

  Future<void> _saveSeenVideosNow({
    PerformanceTrace? initializationTrace,
    PerformancePhaseTimer? initializationPhases,
  }) {
    final write = _saveWriteChain.then(
      (_) => _performSeenVideosSave(
        initializationTrace: initializationTrace,
        initializationPhases: initializationPhases,
      ),
    );
    _saveWriteChain = write.catchError((Object _) {});
    return write;
  }

  Future<void> _performSeenVideosSave({
    PerformanceTrace? initializationTrace,
    PerformancePhaseTimer? initializationPhases,
  }) async {
    if (_prefs == null || _suspended || _isLoadingPrefs) return;
    try {
      final sortedVideos = _seenVideos.values.toList()
        ..sort((a, b) => b.lastSeenAt.compareTo(a.lastSeenAt));
      final videosToSave = sortedVideos.length > _maxSeenVideos
          ? sortedVideos.sublist(0, _maxSeenVideos)
          : sortedVideos;
      if (videosToSave.length < _seenVideos.length) {
        _seenVideos.clear();
        for (final metrics in videosToSave) {
          _seenVideos[metrics.videoId] = metrics;
        }
      }
      // Snapshot before awaiting an isolate so concurrent in-memory updates
      // cannot mutate elements while the worker encodes them.
      final snapshot = [
        for (final m in videosToSave)
          SeenVideoMetrics(
            videoId: m.videoId,
            firstSeenAt: m.firstSeenAt,
            lastSeenAt: m.lastSeenAt,
            loopCount: m.loopCount,
            totalWatchDuration: m.totalWatchDuration,
            lastWatchDuration: m.lastWatchDuration,
          ),
      ];
      final encoded =
          !kIsWeb && snapshot.length >= _backgroundJsonEncodeThreshold
          ? await compute(_encodeSeenMetricsJson, snapshot)
          : _encodeSeenMetricsJson(snapshot);
      if (_prefs == null || _suspended) return;
      await _prefs!.setString(seenVideosMetricsStorageKey, encoded);
      Log.debug(
        '📱 Saved ${snapshot.length} seen videos with metrics (seen set: ${_seenLastSeenUs.length})',
        name: 'SeenVideosService',
        category: LogCategory.system,
      );
    } catch (e) {
      initializationTrace
        ?..putAttribute('completion', 'partial')
        ..putAttribute(
          'failed_phase',
          initializationPhases?.currentPhase ?? 'legacy_migration_ms',
        );
      Log.error(
        'Error saving seen videos: $e',
        name: 'SeenVideosService',
        category: LogCategory.system,
      );
    }
  }

  Future<void> _scheduleSeenVideosSave() {
    if (_disposed) return Future.value();
    if (_isLoadingPrefs || (_initializeFuture != null && _prefs == null)) {
      _saveDeferredDuringLoad = true;
      return Future.value();
    }
    if (_prefs == null) return Future.value();
    _saveDebounceTimer?.cancel();
    final completer = _pendingSaveCompleter ??= Completer<void>();
    _saveDebounceTimer = Timer(
      _saveDebounceDuration,
      () => unawaited(_flushPendingSeenVideosSave()),
    );
    return completer.future;
  }

  Future<void> _flushPendingSeenVideosSave() async {
    _saveDebounceTimer?.cancel();
    _saveDebounceTimer = null;
    final completer = _pendingSaveCompleter;
    if (completer == null) return;
    _pendingSaveCompleter = null;
    try {
      await _saveSeenVideosNow();
      if (!completer.isCompleted) completer.complete();
    } catch (error, stackTrace) {
      if (!completer.isCompleted) completer.completeError(error, stackTrace);
    }
  }

  bool hasSeenVideo(String videoId) => _seenLastSeenUs.containsKey(videoId);

  /// When the video was last watched, or null when it never was.
  DateTime? lastSeenAt(String videoId) {
    final us = _seenLastSeenUs[videoId];
    return us == null ? null : DateTime.fromMicrosecondsSinceEpoch(us);
  }

  Set<String> getSeenVideoIds() => _seenLastSeenUs.keys.toSet();

  /// Every seen video's ID, the most recently watched first.
  ///
  /// Covers the whole history, unlike [getVideosByRecency], which only knows
  /// the videos that still have metrics.
  List<String> getSeenVideoIdsByRecency() {
    final entries = _seenLastSeenUs.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final entry in entries) entry.key];
  }

  SeenVideoMetrics? getVideoMetrics(String videoId) => _seenVideos[videoId];
  Future<void> markVideoAsSeen(String videoId) async =>
      recordVideoView(videoId);

  Future<void> recordVideoView(
    String videoId, {
    int? loopCount,
    Duration? watchDuration,
  }) async {
    _unseenDuringInit.remove(videoId);
    final now = DateTime.now();
    final existing = _seenVideos[videoId];
    if (existing != null) {
      existing.updateSession(
        timestamp: now,
        loops: loopCount,
        watchDuration: watchDuration,
      );
      Log.debug(
        '📱 Updated video metrics: $videoId (loops: ${existing.loopCount}, watch: ${existing.totalWatchDuration.inSeconds}s)',
        name: 'SeenVideosService',
        category: LogCategory.system,
      );
    } else {
      _seenVideos[videoId] = SeenVideoMetrics(
        videoId: videoId,
        firstSeenAt: now,
        lastSeenAt: now,
        loopCount: loopCount ?? 0,
        totalWatchDuration: watchDuration ?? Duration.zero,
        lastWatchDuration: watchDuration ?? Duration.zero,
      );
      Log.debug(
        '📱️ Marking video as seen: $videoId',
        name: 'SeenVideosService',
        category: LogCategory.system,
      );
    }
    _seenLastSeenUs[videoId] = now.microsecondsSinceEpoch;
    await Future.wait([
      _persistSeenVideo(
        videoId,
        firstSeenAt: _seenVideos[videoId]!.firstSeenAt.millisecondsSinceEpoch,
        lastSeenAt: now.millisecondsSinceEpoch,
      ),
      _scheduleSeenVideosSave(),
    ]);
  }

  Future<void> markVideosAsSeen(List<String> videoIds) async {
    var hasChanges = false;
    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;
    final nowUs = now.microsecondsSinceEpoch;
    for (final videoId in videoIds) {
      _unseenDuringInit.remove(videoId);
      final existingUs = _seenLastSeenUs[videoId];
      if (existingUs == null) {
        _seenLastSeenUs[videoId] = nowUs;
        _seenVideos.putIfAbsent(
          videoId,
          () => SeenVideoMetrics(
            videoId: videoId,
            firstSeenAt: now,
            lastSeenAt: now,
          ),
        );
        hasChanges = true;
      } else if (!_seenVideos.containsKey(videoId)) {
        _seenVideos[videoId] = SeenVideoMetrics(
          videoId: videoId,
          firstSeenAt: DateTime.fromMicrosecondsSinceEpoch(existingUs),
          lastSeenAt: now,
        );
        _seenLastSeenUs[videoId] = nowUs;
        hasChanges = true;
      }
    }
    if (hasChanges) {
      await Future.wait([
        _persistSeenVideos(videoIds, nowMs: nowMs),
        _scheduleSeenVideosSave(),
      ]);
    }
  }

  Future<void> _persistSeenVideo(
    String videoId, {
    required int firstSeenAt,
    required int lastSeenAt,
  }) async {
    final database = _effectiveDb;
    if (database == null || _suspended) return;
    try {
      await database.seenVideosDao.markSeen(
        videoId,
        firstSeenAt: firstSeenAt,
        lastSeenAt: lastSeenAt,
      );
    } catch (error) {
      Log.warning(
        'Seen DB write failed; preferences remain available: $error',
        name: 'SeenVideosService',
        category: LogCategory.system,
      );
    }
  }

  Future<void> _persistSeenVideos(
    Iterable<String> videoIds, {
    required int nowMs,
  }) async {
    final database = _effectiveDb;
    if (database == null || _suspended) return;
    try {
      await database.seenVideosDao.upsertBatch(videoIds, nowMs: nowMs);
    } catch (error) {
      Log.warning(
        'Seen DB batch write failed; preferences remain available: $error',
        name: 'SeenVideosService',
        category: LogCategory.system,
      );
    }
  }

  List<SeenVideoMetrics> getVideosByRecency({int? limit}) {
    final sorted = _seenVideos.values.toList()
      ..sort((a, b) => b.lastSeenAt.compareTo(a.lastSeenAt));
    return limit != null && limit < sorted.length
        ? sorted.sublist(0, limit)
        : sorted;
  }

  List<String> getVideosNotSeenSince(Duration duration) {
    final cutoffUs =
        DateTime.now().microsecondsSinceEpoch - duration.inMicroseconds;
    return _seenLastSeenUs.entries
        .where((e) => e.value < cutoffUs)
        .map((e) => e.key)
        .toList();
  }

  bool wasSeenRecently(
    String videoId, {
    Duration within = const Duration(hours: 24),
  }) {
    final lastSeenUs = _seenLastSeenUs[videoId];
    if (lastSeenUs == null) return false;
    final cutoffUs =
        DateTime.now().microsecondsSinceEpoch - within.inMicroseconds;
    return lastSeenUs > cutoffUs;
  }

  Future<void> clearSeenVideos() async {
    await _initializeFuture;
    Log.debug(
      '📱️ Clearing all seen videos',
      name: 'SeenVideosService',
      category: LogCategory.system,
    );
    _seenVideos.clear();
    _seenLastSeenUs.clear();
    await _flushPendingSeenVideosSave();
    await _saveWriteChain;
    if (_prefs != null) {
      await _prefs!.remove(seenVideosMetricsStorageKey);
      await _prefs!.remove(legacySeenVideosStorageKey);
      await _prefs!.remove(seenVideosMigratedStorageKey);
    }
    if (_effectiveDb != null) {
      await _effectiveDb!.seenVideosDao.clearAll();
    }
  }

  Future<void> markVideoAsUnseen(String videoId) async {
    final initInProgress = _initializeFuture != null && !_isInitialized;
    if (initInProgress) {
      _unseenDuringInit.add(videoId);
    }
    final wasInMemory = _seenLastSeenUs.containsKey(videoId);
    if (!wasInMemory && !initInProgress) return;
    Log.debug(
      '📱️ Marking video as unseen: $videoId',
      name: 'SeenVideosService',
      category: LogCategory.system,
    );
    _seenLastSeenUs.remove(videoId);
    _seenVideos.remove(videoId);
    if (_effectiveDb != null && !_suspended) {
      try {
        await _effectiveDb!.seenVideosDao.remove(videoId);
      } catch (_) {
        // best-effort cleanup: remove failure is non-fatal
      }
    }
    if (wasInMemory) {
      await _scheduleSeenVideosSave();
    }
  }

  Map<String, dynamic> getStatistics() {
    final totalLoops = _seenVideos.values.fold<int>(
      0,
      (sum, metrics) => sum + metrics.loopCount,
    );
    final totalWatchTime = _seenVideos.values.fold<Duration>(
      Duration.zero,
      (sum, metrics) => sum + metrics.totalWatchDuration,
    );
    return {
      'totalSeen': _seenLastSeenUs.length,
      'metricsCount': _seenVideos.length,
      'storageLimit': _maxSeenVideos,
      'percentageFull': (_seenVideos.length / _maxSeenVideos * 100)
          .toStringAsFixed(1),
      'totalLoops': totalLoops,
      'totalWatchTimeMinutes': totalWatchTime.inMinutes,
      'averageLoopsPerVideo': _seenVideos.isEmpty
          ? 0
          : (totalLoops / _seenVideos.length).toStringAsFixed(1),
    };
  }

  /// Stops writing this account's history to the device until [resume].
  ///
  /// An account switch calls this on the outgoing account's service before
  /// the incoming sign-in clears the device-wide history. The outgoing feed
  /// records its last view as it is torn down, after that cleanup, and the
  /// next account would load it as its own (#8313). A save still waiting on
  /// its debounce is not written; the history in memory is kept, and an
  /// initialization still running keeps loading history but writes nothing.
  void suspend() => _suspended = true;

  /// Undoes [suspend], for a switch that rolled back and left this account
  /// signed in.
  void resume() {
    _suspended = false;
    // Only a rollback may read more pages of the outgoing account's history.
    if (_historyInterrupted && !_disposed) unawaited(initialize());
  }

  Future<void> dispose() async {
    _disposed = true;
    _hydrateYieldTimer?.cancel();
    _hydrateYieldTimer = null;
    final yieldCompleter = _hydrateYieldCompleter;
    _hydrateYieldCompleter = null;
    if (yieldCompleter != null && !yieldCompleter.isCompleted) {
      yieldCompleter.complete();
    }
    await _flushPendingSeenVideosSave();
    await _saveWriteChain;
  }
}
