// MPL-2.0
import 'dart:async';
import 'dart:convert';

import 'package:concord_protocol/concord_protocol.dart';
import 'package:concord_repository/src/sealed_chat_transport.dart';
import 'package:concord_repository/src/websocket_relay.dart';

abstract interface class RelayGateway {
  Stream<Map<String, dynamic>> subscribe(Map<String, dynamic> filter);
  Future<void> publish(Map<String, dynamic> event);
}

/// Optional historical boundary for the gateway's current subscriptions.
abstract interface class RelayHistoryStatus {
  /// Completes once every current subscription has received EOSE, or with an
  /// error if one times out, closes or is cancelled first.
  Future<void> get historyReady;

  /// A response reached its raw event limit before EOSE, including duplicates.
  bool get historyLimited;
}

/// Limit state for an authority stream, independent of unrelated subscriptions.
abstract interface class RelayScopedHistoryStatus
    implements RelayHistoryStatus {
  bool historyLimitedForAuthor(String pubkey);
}

/// Current transport catch-up state; a previous EOSE does not authorize
/// writes while a reconnect is still fetching fresh authority.
abstract interface class RelaySynchronizationStatus {
  bool get synchronized;
}

abstract interface class AccountScopedStore {
  Future<void> put(String key, String value);
  Future<String?> get(String key);
  Future<void> remove(String key);
  Future<void> clearAccount();

  /// Atomically updates records and their index, including removals.
  Future<void> writeBatch(Map<String, String> values, {List<String> remove});
}

/// In-memory store; the app binds this to db_client/protected storage
/// keyed `concord:v1:<pubkey>` so account switches isolate data.
class InMemoryConcordStore implements AccountScopedStore {
  InMemoryConcordStore(this.pubkey);
  final String pubkey;
  final _data = <String, String>{};
  String scoped(String k) => 'concord:v1:$pubkey:$k';
  @override
  Future<void> put(String k, String v) async => _data[scoped(k)] = v;
  @override
  Future<String?> get(String k) async => _data[scoped(k)];
  @override
  Future<void> remove(String k) async => _data.remove(scoped(k));
  @override
  Future<void> clearAccount() async =>
      _data.removeWhere((k, _) => k.startsWith('concord:v1:$pubkey:'));
  @override
  Future<void> writeBatch(
    Map<String, String> values, {
    List<String> remove = const [],
  }) async {
    final before = {..._data};
    try {
      for (final entry in values.entries) {
        await put(entry.key, entry.value);
      }
      for (final key in remove) {
        await this.remove(key);
      }
    } on Object {
      _data
        ..clear()
        ..addAll(before);
      rethrow;
    }
  }
}

/// Held stream material used only to recover this account's pending messages.
typedef ConcordOutboxReadKey = ({GroupKey key, int epoch});

class ConcordRepository {
  ConcordRepository({
    required this.relay,
    required this.store,
    required this.cipher,
    this.sealedTransport,
    this.historyLimit = 200,
    this.controlState,
    this.canPublish,
    this.historicalOutboxKeys,
    this.outboxAuthor,
  }) : assert(historyLimit > 0, 'historyLimit must be positive');

  /// Recent delivered wraps retained per room. Unsent records are kept.
  final int historyLimit;
  final RelayGateway relay;
  ConcordControlState? Function()? controlState;
  bool Function()? canPublish;
  Map<String, ConcordOutboxReadKey> Function()? historicalOutboxKeys;
  final String? outboxAuthor;
  final AccountScopedStore store;
  final StreamCipher cipher;

  /// Live sealed-send transport (kind 1059 wraps). When present, sends
  /// prefer it over the legacy synchronous envelope path.
  final SealedChatTransport? sealedTransport;
  final _messages = <ChatMessage>[];
  final _controls = <ControlEvent>[];
  final _pendingIds = <String>[];
  final _sealed = <String, Map<String, dynamic>>{};
  // Only exact, verified deliveries retained in this channel can be skipped.
  // Never trust IDs from storage or suppress a pending send's relay echo.
  final _verifiedDeliveries = <String, ({String rumorId, String encoded})>{};

  List<String> get pendingIds => List.unmodifiable(_pendingIds);

  Future<void> _restoreOutbox() async {
    final legacy = await store.get('sealed');
    var index = await store.get('sealed:index');
    if (_closed) return;
    if (index == null && legacy != null) {
      final records = jsonDecode(legacy) as Map<String, dynamic>;
      index = jsonEncode(records.keys.toList());
      await _serial(() async {
        if (_closed) return;
        await store.writeBatch(
          {
            for (final entry in records.entries)
              'sealed:${entry.key}': jsonEncode(entry.value),
            'sealed:index': index!,
          },
          remove: ['sealed'],
        );
      });
    }
    if (_closed) return;
    _verifiedDeliveries.clear();
    _sealed.clear();
    if (index == null) return;
    for (final id in (jsonDecode(index) as List).cast<String>()) {
      final saved = await store.get('sealed:$id');
      if (saved == null) throw const FormatException('missing sealed record');
      _sealed[id] = jsonDecode(saved) as Map<String, dynamic>;
    }
    if (_closed) return;
    await _serial(() async {
      if (!_closed) await _saveSealed({..._sealed});
    });
  }

  final _changes = StreamController<void>.broadcast();
  Future<void> _incoming = Future.value();
  final _closingSignal = Completer<void>();
  Stream<void> get changes => _changes.stream;
  StreamSubscription<Map<String, dynamic>>? _subscription;
  Timer? _expiryTimer;
  // Deadlines come from message data: a far-off one can overflow Duration on
  // native, and the web fires any wait over about 24 days at once. Waiting at
  // most a week and re-arming avoids both.
  static const _maxDeadlineWait = Duration(days: 7);
  static const _maxExpiryRetrySeconds = 60;
  int _expiryRetrySeconds = 1;
  int? _expiryRetryAt;
  bool _expiryErrorReported = false;
  final _legacyExpirations = <String, int?>{};
  bool _legacyExpiryLoaded = false;
  bool _foreground = true;
  int _expiryPurges = 0;
  Future<void> _writes = Future.value();
  bool _closed = false;
  bool _ready = false;
  bool _requiresRestore = false;
  String? _channelId;
  int _epoch = 0;
  late String _streamSeedHex;
  late String _streamPubkey;
  int Function() _now = () => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _writes.then((_) => operation());
    _writes = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  void _notify() {
    _scheduleExpiry();
    if (!_closed) _changes.add(null);
  }

  /// Pauses expiry timers in the background; returning purges what expired.
  ///
  /// Throws the store's error if that purge fails, after reporting it on
  /// [changes].
  Future<void> setForeground({required bool foreground}) async {
    if (_closed || _foreground == foreground) return;
    _foreground = foreground;
    _expiryTimer?.cancel();
    _expiryTimer = null;
    if (!foreground || !_ready) return;
    try {
      await purgeExpired(now: _now());
    } on Object catch (error, stack) {
      _reportExpiryFailure(error, stack);
      rethrow;
    }
  }

  Iterable<int> get _expirationTimes =>
      _legacyExpirations.values.whereType<int>().followedBy(
        _sealed.values.map((record) => record['expiresAt']).whereType<int>(),
      );

  void _scheduleExpiry() {
    _expiryTimer?.cancel();
    _expiryTimer = null;
    if (_closed || !_ready || !_foreground || _expiryPurges > 0) return;
    final now = _now();
    final retryAt = _expiryRetryAt;
    int? next;
    for (final expiry in _expirationTimes) {
      // Later messages still disappear at their deadlines while earlier
      // durable removals wait for a retry.
      final deadline = retryAt != null && retryAt > now && expiry <= now
          ? retryAt
          : expiry;
      if (next == null || deadline < next) next = deadline;
    }
    if (next == null) return;
    final seconds = next <= now
        ? 0
        : (next - now).clamp(0, _maxDeadlineWait.inSeconds);
    _expiryTimer = Timer(Duration(seconds: seconds), _onExpiryDeadline);
  }

  void _onExpiryDeadline() {
    _expiryTimer = null;
    final now = _now();
    final retryAt = _expiryRetryAt;
    if (retryAt != null && now < retryAt) {
      // Fold the new display deadline without writing during the backoff.
      _notify();
      return;
    }
    unawaited(purgeExpired(now: now).catchError(_reportExpiryFailure));
  }

  void _reportExpiryFailure(Object error, StackTrace stack) {
    if (_closed) return;
    if (_expiryErrorReported) {
      // More messages could have expired since the first failure.
      _changes.add(null);
      return;
    }
    _expiryErrorReported = true;
    _changes.addError(error, stack);
  }

  Future<void> _loadLegacyExpirations() async {
    if (_legacyExpiryLoaded || _closed) return;
    final index = await store.get('index');
    if (_closed) return;
    for (final id in (index ?? '').split(',').where((id) => id.isNotEmpty)) {
      final meta = (await store.get('meta:$id'))?.split('|');
      if (_closed) return;
      _legacyExpirations[id] = meta != null && meta.length > 3
          ? int.tryParse(meta[3])
          : null;
    }
    _legacyExpiryLoaded = true;
  }

  Future<void> _saveSealed(
    Map<String, Map<String, dynamic>> updated, {
    Set<String> changed = const {},
  }) async {
    final delivered =
        updated.entries.where((e) => e.value['pending'] != true).toList()
          ..sort((a, b) {
            final aWrap = a.value['wrap'] as Map;
            final bWrap = b.value['wrap'] as Map;
            final time = (aWrap['created_at'] as int).compareTo(
              bWrap['created_at'] as int,
            );
            return time == 0 ? a.key.compareTo(b.key) : time;
          });
    final evicted = delivered
        .take(
          delivered.length > historyLimit ? delivered.length - historyLimit : 0,
        )
        .map((e) => e.key)
        .toSet();
    final removed = {
      ..._sealed.keys.where((id) => !updated.containsKey(id)),
      ...evicted,
    };
    updated.removeWhere((id, _) => evicted.contains(id));
    await store.writeBatch({
      for (final id in changed)
        if (updated.containsKey(id)) 'sealed:$id': jsonEncode(updated[id]),
      'sealed:index': jsonEncode(updated.keys.toList()),
    }, remove: removed.map((id) => 'sealed:$id').toList());
    final legacyPending = _pendingIds
        .where((id) => !_sealed.containsKey(id))
        .toList();
    _sealed
      ..clear()
      ..addAll(updated);
    _pendingIds
      ..clear()
      ..addAll(legacyPending)
      ..addAll(
        updated.entries
            .where((e) => e.value['pending'] == true)
            .map((e) => e.key),
      );
    _verifiedDeliveries.removeWhere(
      (_, entry) => removed.contains(entry.rumorId),
    );
    _messages.removeWhere((m) => removed.contains(m.id));
    _controls.removeWhere((c) => removed.contains(c.id));
  }

  Future<void> _record(String id, Map<String, dynamic> record) =>
      _serial(() async {
        if (_closed) throw StateError('chat is closed');
        await _saveSealed({..._sealed, id: record}, changed: {id});
        _notify();
      });

  Future<void> _acknowledge(String id) => _serial(() async {
    final current = _sealed[id];
    if (_closed || current == null || current['pending'] != true) return;
    final updated = {...current, 'pending': false};
    await _saveSealed({..._sealed, id: updated}, changed: {id});
    _notify();
  });

  /// Restores encrypted history and owns the selected channel subscription.
  Future<void> startChannel({
    required String channelId,
    required int epoch,
    required String streamSeedHex,
    required String streamPubkey,
    int Function()? now,
  }) async {
    if (_closed) throw StateError('chat is closed');
    _ready = false;
    _requiresRestore = true;
    await _subscription?.cancel();
    if (_closed) return;
    _subscription = null;
    _expiryTimer?.cancel();
    _channelId = channelId;
    _epoch = epoch;
    _streamSeedHex = streamSeedHex;
    _streamPubkey = streamPubkey;
    if (now != null) _now = now;
    await restore();
    if (_closed) return;
    await purgeExpired(now: _now());
    if (_closed) return;
    _controls.clear();
    for (final record in _sealed.values.toList()) {
      if (_closed) return;
      await _openRecord(Map<String, dynamic>.from(record['wrap'] as Map));
    }
    if (_closed) return;
    _ready = true;
    _subscription = sealedTransport!
        .subscribeWraps(streamPubkey: streamPubkey, limit: historyLimit)
        .listen(
          _ingestIncoming,
          onError: (Object error, StackTrace stack) {
            if (!_closed) _changes.addError(error, stack);
          },
        );
    _notify();
  }

  void _ingestIncoming(Map<String, dynamic> wrap) {
    // Offer one job per room at a time. A history burst must not monopolize
    // the shared workers, and a closed room must stop submitting work.
    _incoming = _incoming.then((_) => ingestSealedWrap(wrap)).catchError(
      (Object error, StackTrace stack) {
        if (!_closed) _changes.addError(error, stack);
      },
    );
  }

  /// Waits for relay history and the verified ingestion it already delivered.
  ///
  /// Gateways without historical status retain their immediate-start behavior.
  /// Closing releases the waiter even if a relay never supplies its boundary.
  ///
  /// Throws the gateway's history error, such as a [TimeoutException].
  Future<void> waitForHistory() async {
    if (_closed) return;
    if (relay case final RelayHistoryStatus status) {
      await Future.any<void>([status.historyReady, _closingSignal.future]);
    }
    if (_closed) return;
    await Future.any<void>([
      _incoming,
      _closingSignal.future,
    ]);
  }

  String? _tag(Map<String, dynamic> rumor, String name) {
    for (final tag in (rumor['tags'] as List).cast<List<dynamic>>()) {
      if (tag.length >= 2 && tag[0] == name) return tag[1] as String;
    }
    return null;
  }

  int? _expiration(Map<String, dynamic> rumor) {
    if (rumor['kind'] == 5 || rumor['kind'] == 1740) return null;
    final expiration = _tag(rumor, 'expiration');
    if (expiration == null) return null;
    if (!RegExp(r'^(0|[1-9][0-9]*)$').hasMatch(expiration)) {
      throw const FormatException('invalid expiration');
    }
    return int.tryParse(expiration);
  }

  Future<Map<String, dynamic>> _open(Map<String, dynamic> wrap) async {
    final opened = await openSealedIncoming(
      wrap: wrap,
      expectedChannelId: _channelId!,
      expectedEpoch: _epoch,
      streamSeedHex: _streamSeedHex,
      streamPubkey: _streamPubkey,
    );
    final rumor = opened['rumor'] as Map<String, dynamic>;
    if (_tag(rumor, 'channel') != _channelId ||
        _tag(rumor, 'epoch') != '$_epoch') {
      throw const FormatException('channel binding mismatch');
    }
    return rumor;
  }

  Future<void> _openRecord(Map<String, dynamic> wrap) async {
    try {
      Map<String, dynamic> rumor;
      if (wrap['pubkey'] == _streamPubkey) {
        rumor = await _open(wrap);
      } else {
        final retained = _sealed.values
            .where(
              (r) =>
                  r['pending'] == true &&
                  (r['wrap'] as Map)['id'] == wrap['id'],
            )
            .firstOrNull;
        final held = historicalOutboxKeys?.call()[wrap['pubkey']];
        if (retained == null || held == null || outboxAuthor == null) return;
        final opened = await openSealedIncoming(
          wrap: wrap,
          expectedChannelId: _channelId!,
          expectedEpoch: held.epoch,
          streamSeedHex: held.key.seedHex,
          streamPubkey: held.key.pubkey,
        );
        rumor = opened['rumor'] as Map<String, dynamic>;
        if (rumor['pubkey'] != outboxAuthor ||
            (rumor['kind'] != 9 && rumor['kind'] != 1111)) {
          return;
        }
      }
      if (_closed) return;
      _applyRumor(rumor);
      final id = rumor['id'] as String;
      if (_sealed[id]?['pending'] == false) {
        _verifiedDeliveries[wrap['id'] as String] = (
          rumorId: id,
          encoded: jsonEncode(wrap),
        );
      }
    } on FormatException {
      // Invalid local records never become timeline state.
    }
  }

  /// Validates, deduplicates and persists only unexpired encrypted events.
  Future<void> ingestSealedWrap(Map<String, dynamic> wrap) async {
    if (_closed) return;
    final previous = _verifiedDeliveries[wrap['id']];
    if (previous != null && previous.encoded == jsonEncode(wrap)) return;
    Map<String, dynamic> rumor;
    try {
      rumor = await _open(wrap);
    } on FormatException {
      return;
    }
    final expiration = _expiration(rumor);
    if (expiration != null && expiration <= _now()) return;
    if (!const {9, 1111, 5, 7, 3302}.contains(rumor['kind'])) return;
    final id = rumor['id'] as String;
    await _serial(() async {
      if (_closed) return;
      final existing = _sealed[id];
      if (existing != null) {
        if (existing['pending'] == true) {
          final acknowledged = {...existing, 'pending': false};
          await _saveSealed({..._sealed, id: acknowledged}, changed: {id});
          _notify();
        }
        return;
      }
      final record = <String, dynamic>{
        'wrap': wrap,
        'pending': false,
        'expiresAt': expiration,
      };
      await _saveSealed({..._sealed, id: record}, changed: {id});
      if (_sealed.containsKey(id)) {
        _applyRumor(rumor);
        _verifiedDeliveries[wrap['id'] as String] = (
          rumorId: id,
          encoded: jsonEncode(wrap),
        );
      }
      _notify();
    });
  }

  void _applyRumor(Map<String, dynamic> rumor) {
    final id = rumor['id'] as String;
    final kind = rumor['kind'] as int;
    final expiresAt = _expiration(rumor);
    if (expiresAt != null && expiresAt <= _now()) return;
    if (kind == 9 || kind == 1111) {
      if (_messages.any((m) => m.id == id)) return;
      _messages.add(
        ChatMessage(
          id: id,
          channelId: _channelId!,
          author: rumor['pubkey'] as String,
          mentionedPubkeys: (rumor['tags'] as List)
              .whereType<List<dynamic>>()
              .where((tag) => tag.length >= 2 && tag[0] == 'p')
              .map((tag) => tag[1] as String),
          body: rumor['content'] as String,
          createdAt: rumor['created_at'] as int,
          ms: int.tryParse(_tag(rumor, 'ms') ?? '0') ?? 0,
          expiresAt: expiresAt,
          threadRootId: kind == 1111 ? _tag(rumor, 'E') : null,
        ),
      );
      return;
    }
    final type = switch (kind) {
      5 => ControlType.delete,
      7 => ControlType.reaction,
      3302 => ControlType.edit,
      _ => null,
    };
    if (type == null) return;
    for (final tag in (rumor['tags'] as List).cast<List<dynamic>>()) {
      if (tag.length < 2 || tag[0] != 'e') continue;
      _controls.add(
        ControlEvent(
          type: type,
          citation: ConcordCitation.fromTags(
            (rumor['tags'] as List).whereType<List<Object?>>(),
          ),
          id: id,
          targetId: tag[1] as String,
          createdAt: rumor['created_at'] as int,
          ms: int.tryParse(_tag(rumor, 'ms') ?? '0') ?? 0,
          actor: rumor['pubkey'] as String,
          body: rumor['content'] as String,
          emoji: rumor['content'] as String,
        ),
      );
    }
  }

  Future<void> close() async {
    if (!_closingSignal.isCompleted) _closingSignal.complete();
    _closed = true;
    _expiryTimer?.cancel();
    await _subscription?.cancel();
    if (relay case final WebSocketRelayGateway gateway) await gateway.close();
    await _writes;
    await _changes.close();
  }

  /// Restores persisted messages after an offline restart and returns
  /// ids whose publish was interrupted (still pending) for retry.
  Future<List<String>> restore() async {
    _messages.clear();
    _pendingIds.clear();
    _controls.clear();
    await _restoreOutbox();
    // Sends and purges rewrite the index from this map, so it is rebuilt on
    // the same queue rather than while one of them is running.
    await _serial(() async {
      final index = await store.get('index');
      _legacyExpirations.clear();
      _legacyExpiryLoaded = false;
      for (final id in (index ?? '').split(',').where((id) => id.isNotEmpty)) {
        final meta = (await store.get('meta:$id'))?.split('|');
        final expiresAt = meta != null && meta.length > 3
            ? int.tryParse(meta[3])
            : null;
        // Kept even without a body, so a purge still removes its other rows.
        _legacyExpirations[id] = expiresAt;
        final body = await store.get('msg:$id');
        if (body == null) continue;
        _messages.add(
          ChatMessage(
            id: id,
            channelId: meta != null && meta.isNotEmpty ? meta[0] : '',
            author: meta != null && meta.length > 1 ? meta[1] : '',
            body: body,
            createdAt: meta != null && meta.length > 2
                ? int.tryParse(meta[2]) ?? 0
                : 0,
            expiresAt: expiresAt,
          ),
        );
        if (await store.get('sent:$id') != '1') _pendingIds.add(id);
      }
      _legacyExpiryLoaded = true;
    });
    return List.unmodifiable(_pendingIds);
  }

  /// Republishes messages whose publish was interrupted before restart.
  Future<void> retryPending({String? messageId}) async {
    if (canPublish?.call() == false) {
      throw StateError('Community authority is unavailable');
    }
    await purgeExpired(now: _now());
    for (final id in [
      ..._pendingIds,
    ].where((id) => messageId == null || id == messageId)) {
      final sealed = _sealed[id];
      if (sealed != null) {
        // A retained draft survives rotation, but its old carrier must never
        // become a send in the refreshed room merely because retry was tapped.
        if (pendingRequiresDraftRestore(id)) {
          throw StateError(
            'Restore this earlier-epoch draft before sending again',
          );
        }
        try {
          if (canPublish?.call() == false) {
            throw StateError('Community authority is unavailable');
          }
          await relay.publish(Map<String, dynamic>.from(sealed['wrap'] as Map));
        } on Object {
          if (_sealed[id]?['pending'] != false) rethrow;
        }
        await _acknowledge(id);
        continue;
      }
      final saved = await store.get('outgoing:$id');
      if (saved == null) {
        throw StateError('pending message has no saved envelope');
      }
      await relay.publish(jsonDecode(saved) as Map<String, dynamic>);
      await _acknowledgeLegacy(id);
    }
  }

  Future<void> _acknowledgeLegacy(String id) => _serial(() async {
    // A purge that ran first removed the id; a late receipt must not restore
    // its rows.
    if (_closed || !_legacyExpirations.containsKey(id)) return;
    await store.put('sent:$id', '1');
    _pendingIds.remove(id);
    _notify();
  });

  /// Purges expired messages from memory and the account-scoped store.
  ///
  /// Throws the store's error. A running foreground room retries due work
  /// on a capped backoff.
  Future<void> purgeExpired({required int now}) async {
    _expiryPurges++;
    try {
      await _serial(() async {
        if (_closed) return;
        final expired = _sealed.entries
            .where(
              (e) =>
                  e.value['expiresAt'] is int &&
                  (e.value['expiresAt'] as int) <= now,
            )
            .map((e) => e.key)
            .toSet();
        if (expired.isNotEmpty) {
          final kept = {..._sealed}
            ..removeWhere((id, _) => expired.contains(id));
          await _saveSealed(kept);
          _notify();
        }
        if (_closed) return;
        await _loadLegacyExpirations();
        if (_closed) return;
        final expiredLegacy = _legacyExpirations.entries
            .where((entry) => entry.value != null && entry.value! <= now)
            .map((entry) => entry.key)
            .toSet();
        if (expiredLegacy.isEmpty) return;
        final kept = {..._legacyExpirations}
          ..removeWhere((id, _) => expiredLegacy.contains(id));
        await store.writeBatch(
          {'index': kept.keys.join(',')},
          remove: [
            for (final id in expiredLegacy)
              for (final key in ['msg', 'meta', 'sent', 'outgoing']) '$key:$id',
          ],
        );
        _messages.removeWhere((m) => m.isExpiredAt(now));
        for (final id in expiredLegacy) {
          _legacyExpirations.remove(id);
          _pendingIds.remove(id);
        }
        _notify();
      });
      _expiryRetryAt = null;
      _expiryRetrySeconds = 1;
      _expiryErrorReported = false;
    } on Object {
      final failedAt = _now();
      if (_expirationTimes.any((expiry) => expiry <= failedAt)) {
        _expiryRetryAt = failedAt + _expiryRetrySeconds;
        _expiryRetrySeconds = (_expiryRetrySeconds * 2).clamp(
          1,
          _maxExpiryRetrySeconds,
        );
      }
      rethrow;
    } finally {
      _expiryPurges--;
      _scheduleExpiry();
    }
  }

  /// Sends [body] on the legacy envelope path, persisting it before publish.
  ///
  /// Throws a [StateError] after [close], or the store's or relay's error.
  Future<StreamEnvelope> send({
    required String communityId,
    required String channelId,
    required String author,
    required String body,
    required int createdAt,
    int? expiresAt,
  }) async {
    final streamId = deriveStreamId(communityId, channelId);
    final id = deriveMessageId(streamId, author, createdAt, body);
    final env = StreamEnvelope.seal(
      cipher,
      streamId: streamId,
      plaintext: body,
      createdAt: createdAt,
    );
    // Persist before publish so an interrupted publish is recoverable. The
    // write queue keeps this, each receipt and every purge in order.
    await _serial(() async {
      if (_closed) throw StateError('chat repository is closed');
      await _loadLegacyExpirations();
      if (_closed) throw StateError('chat repository is closed');
      await store.writeBatch({
        'msg:$id': body,
        'meta:$id': '$channelId|$author|$createdAt|${expiresAt ?? ''}',
        'index': {..._legacyExpirations.keys, id}.join(','),
        'outgoing:$id': jsonEncode(env.toEventJson(author)),
      });
      _legacyExpirations[id] = expiresAt;
      _messages.add(
        ChatMessage(
          id: id,
          channelId: channelId,
          author: author,
          body: body,
          createdAt: createdAt,
          expiresAt: expiresAt,
        ),
      );
      _pendingIds.add(id);
      _notify();
    });
    await relay.publish(env.toEventJson(author));
    await _acknowledgeLegacy(id);
    return env;
  }

  /// Sends a kind-9 rumor through the sealed plane: the transport seals
  /// it with the async session signer and publishes a kind-1059 wrap.
  /// Persists before publish so an interrupted send stays recoverable.
  Future<Map<String, dynamic>> sendSealedMessage({
    required String channelId,
    required String author,
    required String body,
    required int createdAt,
    required int ms,
    required String streamSeedHex,
    required String streamPubkey,
    Iterable<String> mentionedPubkeys = const [],
    int epoch = 0,
    int? expiresAt,
  }) async {
    if (_closed ||
        (_requiresRestore && !_ready) ||
        canPublish?.call() == false) {
      throw StateError('chat history has not loaded');
    }
    final transport = sealedTransport;
    if (transport == null) {
      throw StateError('sealed transport requires the active Divine signer');
    }
    final tags = <List<String>>[
      ['channel', channelId],
      ['epoch', '$epoch'],
      ['ms', '$ms'],
      for (final pubkey in mentionedPubkeys.toSet()) ['p', pubkey],
      if (expiresAt != null) ['expiration', '$expiresAt'],
    ];
    final id = computeEventId(
      pubkey: author,
      createdAt: createdAt,
      kind: 9,
      tags: tags,
      content: body,
    );
    final rumor = <String, dynamic>{
      'id': id,
      'kind': 9,
      'pubkey': author,
      'created_at': createdAt,
      'tags': tags,
      'content': body,
    };
    final wrap = await transport.prepareRumor(
      rumor: rumor,
      streamSeedHex: streamSeedHex,
      streamPubkey: streamPubkey,
    );
    if (canPublish?.call() == false) {
      throw StateError('Community authority changed while signing');
    }
    await _record(id, {'wrap': wrap, 'pending': true, 'expiresAt': expiresAt});
    _messages.add(
      ChatMessage(
        id: id,
        channelId: channelId,
        author: author,
        body: body,
        createdAt: createdAt,
        ms: ms,
        mentionedPubkeys: mentionedPubkeys,
        expiresAt: expiresAt,
      ),
    );
    _notify();
    try {
      if (canPublish?.call() == false) {
        throw StateError('Community authority is unavailable');
      }
      await relay.publish(wrap);
    } on Object {
      if (_sealed[id]?['pending'] != false) rethrow;
    }
    await _acknowledge(id);
    return wrap;
  }

  /// Opens a received kind-1059 wrap through the sealed transport.
  Future<Map<String, dynamic>> openSealedIncoming({
    required Map<String, dynamic> wrap,
    required String expectedChannelId,
    required int expectedEpoch,
    required String streamSeedHex,
    required String streamPubkey,
  }) {
    final transport = sealedTransport;
    if (transport == null) {
      throw StateError('sealed transport requires the active Divine signer');
    }
    return transport.openIncoming(
      wrap: wrap,
      expectedChannelId: expectedChannelId,
      expectedEpoch: expectedEpoch,
      streamSeedHex: streamSeedHex,
      streamPubkey: streamPubkey,
    );
  }

  bool pendingRequiresDraftRestore(String id) =>
      _channelId != null &&
      _sealed[id]?['pending'] == true &&
      (_sealed[id]!['wrap'] as Map)['pubkey'] != _streamPubkey;

  Future<void> discardPendingDraft(String id) => _serial(() async {
    if (_closed || _sealed[id]?['pending'] != true) return;
    final retained = {..._sealed}..remove(id);
    await _saveSealed(retained);
    _notify();
  });
  void refreshModeration() => _notify();
  void ingestControl(ControlEvent c) => _controls.add(c);
  FoldedThread timeline({required int now}) => foldControls(
    _messages,
    _controls,
    now: now,
    moderation: controlState?.call(),
  );
  Future<void> acceptInvite(String communityId) =>
      store.put('invite:$communityId', 'accepted');
  Future<bool> hasAcceptedInvite(String communityId) async =>
      await store.get('invite:$communityId') == 'accepted';
}
