// MPL-2.0
import 'dart:async';
import 'dart:convert';

import 'package:concord_protocol/concord_protocol.dart';
import 'package:concord_repository/src/concord_repository.dart';

/// Activity derived from retained, verified messages in one channel.
class RoomActivitySummary {
  const RoomActivitySummary({
    required this.channelId,
    this.latestMessage,
    this.unreadCount = 0,
    this.recentMessageCount = 0,
    List<String> recentAuthors = const [],
    this.historyLimited = false,
    this.loading = true,
    this.loadFailed = false,
  }) : _recentAuthors = recentAuthors;

  final String channelId;
  final ChatMessage? latestMessage;

  /// Retained messages from others not yet read on this device; unlike the
  /// other counts, not limited to the last 24 hours.
  final int unreadCount;
  final int recentMessageCount;
  final List<String> _recentAuthors;

  /// Unique contributors in the last 24 hours, newest contributor first.
  List<String> get recentAuthors => List.unmodifiable(_recentAuthors);

  /// Set once the relay's history reply hit its limit or the retained wrap
  /// window filled; the counts may then be lower bounds.
  final bool historyLimited;
  final bool loading;
  final bool loadFailed;
}

/// Unread totals for an indicator that covers several rooms.
extension RoomActivityTotals on Iterable<RoomActivitySummary> {
  /// Unread messages across every room.
  int get totalUnread =>
      fold(0, (total, summary) => total + summary.unreadCount);

  /// Whether [totalUnread] may be a lower bound. A limited room can have
  /// evicted unread messages even after all its retained messages are read.
  bool get totalUnreadLimited => any((summary) => summary.historyLimited);
}

/// One owned channel session and the store scoped to its account and relay.
class RoomActivityChannel {
  const RoomActivityChannel({
    required this.channelId,
    required this.repository,
    required this.store,
    required this.streamSeedHex,
    required this.streamPubkey,
    this.epoch = 0,
  });

  final int epoch;

  final String channelId;
  final ConcordRepository repository;
  final AccountScopedStore store;
  final String streamSeedHex;
  final String streamPubkey;
}

/// Owns room sessions shared by the catalog and the active chat screen.
///
/// Read state stores exact message IDs rather than a timestamp watermark:
/// a late delivery must remain unread even when its timestamp sorts earlier.
/// Metadata uses a separate key and never rewrites encrypted message records.
class RoomActivityRepository {
  RoomActivityRepository({
    required this.ownPubkey,
    required List<RoomActivityChannel> channels,
    int Function()? now,
  }) : _now = now ?? _currentTime {
    for (final channel in channels) {
      if (_sources.containsKey(channel.channelId)) {
        throw ArgumentError.value(channel.channelId, 'channels', 'Duplicate');
      }
      _sources[channel.channelId] = _ActivitySource(channel);
      _summaries[channel.channelId] = RoomActivitySummary(
        channelId: channel.channelId,
      );
    }
  }

  final String ownPubkey;
  final int Function() _now;
  final _sources = <String, _ActivitySource>{};
  final _summaries = <String, RoomActivitySummary>{};
  final _changes = StreamController<void>.broadcast();
  Timer? _activityTimer;
  bool _foreground = true;
  bool _closed = false;
  Future<void>? _closing;

  static int _currentTime() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  // How far back a message counts as recent activity, in seconds.
  static const int _recentWindowSeconds = 24 * 60 * 60;

  // How far past this device's clock a message may be dated and still count
  // as current, allowing for a sender whose clock runs fast.
  static const int _maxFutureSkewSeconds = 15 * 60;

  // A sender chooses its own created_at, and the web fires a wait longer
  // than about 24 days at once, so a distant boundary is reached in steps.
  static const int _maxDeadlineWaitSeconds = 7 * 24 * 60 * 60;

  Map<String, RoomActivitySummary> get summaries =>
      Map.unmodifiable(_summaries);
  Stream<void> get changes => _changes.stream;

  /// Whether the last [setForeground] call put this in the foreground.
  bool get foreground => _foreground;

  /// Pauses deadline timers and change-driven refreshes in the background;
  /// returning reconciles each started room. Never throws: a failure marks
  /// only that room's summary.
  Future<void> setForeground({required bool foreground}) async {
    if (_closed || _foreground == foreground) return;
    _foreground = foreground;
    _activityTimer?.cancel();
    _activityTimer = null;
    await Future.wait<void>([
      for (final source in _sources.values)
        _setSourceForeground(source, foreground: foreground),
    ]);
  }

  // Each room reconciles once its own purge settles, so a stalled room
  // cannot hold back the other rooms' summaries.
  Future<void> _setSourceForeground(
    _ActivitySource source, {
    required bool foreground,
  }) async {
    try {
      await source.channel.repository.setForeground(foreground: foreground);
      if (_closed || !foreground || !_foreground || !source.started) return;
      await _refresh(source);
    } on Object catch (error, stack) {
      _failed(source, error, stack);
    }
  }

  /// Throws [ArgumentError] for a channel outside the catalog.
  ConcordRepository repositoryFor(String channelId) =>
      _source(channelId).channel.repository;

  _ActivitySource _source(String channelId) =>
      _sources[channelId] ??
      (throw ArgumentError.value(channelId, 'channelId', 'Unknown room'));

  void _notify() {
    if (!_closed) _changes.add(null);
  }

  void refreshModeration() {
    for (final source in _sources.values) {
      source.channel.repository.refreshModeration();
    }
  }

  /// Starts independent rooms; a failed room remains individually retryable.
  Future<void> start() async {
    if (_closed) throw StateError('Room activity is closed');
    await Future.wait<void>([
      for (final id in _sources.keys)
        ensureStarted(id).catchError((Object _) {
          // ensureStarted records the failure on this room's summary.
        }),
    ]);
  }

  /// Concurrent callers share the same restoration and relay subscription.
  ///
  /// Throws [ArgumentError] for an unknown room; the future fails with a
  /// [StateError] after [close], or with the room's load error.
  Future<void> ensureStarted(String channelId) {
    if (_closed) return Future.error(StateError('Room activity is closed'));
    final source = _source(channelId);
    if (source.started) return Future.value();
    final starting = source.starting;
    if (starting != null) return starting;
    return source.starting = _initialize(source).whenComplete(() {
      source.starting = null;
    });
  }

  Future<void> _initialize(_ActivitySource source) async {
    source
      ..loading = true
      ..loadError = null;
    _publish(source);
    source.subscription ??= source.channel.repository.changes.listen(
      (_) => _refreshInBackground(source),
      onError: (Object error, StackTrace stack) =>
          _failed(source, error, stack),
    );
    try {
      final saved = await source.channel.store.get(source.readKey);
      if (_closed) return;
      final readIds = saved == null
          ? <String>{}
          : (jsonDecode(saved) as List).cast<String>().toSet();
      source.readIds = readIds;
      await source.channel.repository.startChannel(
        channelId: source.channel.channelId,
        epoch: source.channel.epoch,
        streamSeedHex: source.channel.streamSeedHex,
        streamPubkey: source.channel.streamPubkey,
        now: _now,
      );
      await source.channel.repository.waitForHistory();
      if (_closed) return;
      if (source.loadError case final failure?) {
        Error.throwWithStackTrace(failure.error, failure.stackTrace);
      }
      source
        ..started = true
        ..loading = false;
      await _refresh(source);
    } on Object catch (error, stack) {
      _failed(source, error, stack);
      rethrow;
    }
  }

  void _failed(_ActivitySource source, Object error, StackTrace stack) {
    if (_closed) return;
    source
      ..started = false
      ..loading = false
      ..loadError ??= AsyncError(error, stack);
    _publish(source);
  }

  void _refreshInBackground(_ActivitySource source) {
    if (_closed || !_foreground) return;
    unawaited(
      _refresh(source).catchError((Object error, StackTrace stack) {
        _failed(source, error, stack);
      }),
    );
  }

  Future<void> _refresh(_ActivitySource source) async {
    final saved = await source.channel.store.get('sealed:index');
    if (_closed) return;
    final pending = source.channel.repository.pendingIds.toSet();
    final retainedWraps = saved == null
        ? 0
        : (jsonDecode(saved) as List)
              .cast<String>()
              .where((id) => !pending.contains(id))
              .length;
    final relay = source.channel.repository.relay;
    final wireLimited = switch (relay) {
      final RelayHistoryStatus status => status.historyLimited,
      _ => false,
    };
    if (wireLimited ||
        retainedWraps >= source.channel.repository.historyLimit) {
      source.historyLimited = true;
    }
    _publish(source);
  }

  void _publish(_ActivitySource source) {
    if (_closed) return;
    final now = _now();
    final pending = source.channel.repository.pendingIds.toSet();
    final messages = source.channel.repository
        .timeline(now: now)
        .messages
        .where(
          (message) =>
              message.channelId == source.channel.channelId &&
              !pending.contains(message.id),
        )
        .toList();
    source.nextBoundary = _nextBoundary(messages, now);
    // A sender chooses its own created_at, so a message dated further ahead
    // than clock drift explains cannot be the latest one or recent activity.
    final current = messages
        .where((message) => message.createdAt <= now + _maxFutureSkewSeconds)
        .toList();
    final recentMessages = current
        .where((message) => message.createdAt >= now - _recentWindowSeconds)
        .toList();
    final authors = <String>{
      for (final message in recentMessages.reversed) message.author,
    };
    _summaries[source.channel.channelId] = RoomActivitySummary(
      channelId: source.channel.channelId,
      latestMessage: current.lastOrNull,
      unreadCount: messages
          .where(
            (message) =>
                message.author != ownPubkey &&
                !source.readIds.contains(message.id),
          )
          .length,
      recentMessageCount: recentMessages.length,
      recentAuthors: List.unmodifiable(authors),
      historyLimited: source.historyLimited,
      loading: source.loading,
      loadFailed: source.loadError != null,
    );
    _notify();
    _scheduleActivityRefresh();
  }

  // When a message next enters or ages out of _publish's windows.
  static int? _nextBoundary(Iterable<ChatMessage> messages, int now) {
    int? next;
    for (final message in messages) {
      final boundary = message.createdAt > now + _maxFutureSkewSeconds
          ? message.createdAt - _maxFutureSkewSeconds
          : message.createdAt + _recentWindowSeconds + 1;
      if (boundary > now && (next == null || boundary < next)) {
        next = boundary;
      }
    }
    return next;
  }

  void _scheduleActivityRefresh() {
    _activityTimer?.cancel();
    _activityTimer = null;
    if (_closed || !_foreground) return;
    int? next;
    for (final source in _sources.values.where((source) => source.started)) {
      final boundary = source.nextBoundary;
      if (boundary != null && (next == null || boundary < next)) {
        next = boundary;
      }
    }
    if (next == null) return;
    final seconds = (next - _now()).clamp(0, _maxDeadlineWaitSeconds);
    _activityTimer = Timer(Duration(seconds: seconds), () {
      _activityTimer = null;
      _sources.values.where((source) => source.started).forEach(_publish);
    });
  }

  /// Durably records [messages] from others as read, starting the room first
  /// if needed; later arrivals stay unread.
  ///
  /// Throws the room's load error or the store's write error.
  Future<void> markRead(
    String channelId,
    Iterable<ChatMessage> messages,
  ) async {
    final source = _source(channelId);
    final ids = {
      for (final message in messages)
        if (message.channelId == channelId && message.author != ownPubkey)
          message.id,
    };
    await ensureStarted(channelId);
    if (_closed) return;
    final writing = source.writes.then((_) async {
      if (_closed) return;
      final pending = source.channel.repository.pendingIds.toSet();
      final updated = {...source.readIds, ...ids.difference(pending)};
      if (updated.length == source.readIds.length) return;
      await source.channel.store.put(
        source.readKey,
        jsonEncode(updated.toList()),
      );
      if (_closed) return;
      source.readIds = updated;
      _publish(source);
    });
    source.writes = writing.catchError((Object _) {});
    await writing;
  }

  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _closed = true;
    _activityTimer?.cancel();
    await Future.wait<void>([
      for (final source in _sources.values) _closeSource(source),
    ]);
    await _changes.close();
  }

  Future<void> _closeSource(_ActivitySource source) async {
    // Stop the encrypted writer and relay listener immediately, even while
    // an independent read-state write is still awaiting persistence.
    final closing = source.channel.repository.close();
    final subscription = source.subscription;
    await Future.wait<void>([
      closing,
      if (subscription != null) subscription.cancel(),
      source.writes,
    ]);
  }
}

class _ActivitySource {
  _ActivitySource(this.channel);

  final RoomActivityChannel channel;
  // Reserved metadata namespace, separate from all encrypted record keys.
  String get readKey => 'room-activity:v1:read:${channel.channelId}';
  Set<String> readIds = {};
  bool started = false;
  bool loading = true;
  AsyncError? loadError;
  bool historyLimited = false;
  // Computed by each publish so scheduling never re-folds a timeline.
  int? nextBoundary;
  Future<void>? starting;
  Future<void> writes = Future.value();
  // Owned here and cancelled by RoomActivityRepository._closeSource.
  // ignore: cancel_subscriptions
  StreamSubscription<void>? subscription;
}
