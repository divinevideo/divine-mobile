// ABOUTME: Owns active preview observers and their relay-status snapshot.
// ABOUTME: Coalesces a synchronous label batch without postponing label application.
import 'dart:async';
import 'dart:collection';

import 'package:nostr_client/nostr_client.dart';

class ModerationLabelPreviewObservation {
  ModerationLabelPreviewObservation({
    required Map<String, RelayConnectionStatus> Function() readStatuses,
    required Stream<Map<String, RelayConnectionStatus>> Function()
    statusChanges,
    required void Function() onFirstListener,
    required void Function() onLastListener,
    required void Function() onRelayChange,
  }) : _readStatuses = readStatuses,
       _statusChanges = statusChanges,
       _onFirstListener = onFirstListener,
       _onLastListener = onLastListener,
       _onRelayChange = onRelayChange;

  final Map<String, RelayConnectionStatus> Function() _readStatuses;
  final Stream<Map<String, RelayConnectionStatus>> Function() _statusChanges;
  final void Function() _onFirstListener;
  final void Function() _onLastListener;
  final void Function() _onRelayChange;
  // Async dispatch lets cancellation inside a notification retire the last
  // subscriber immediately, before a replacement listener is attached.
  late final _changes = StreamController<int>.broadcast(
    onListen: _onFirstListener,
    onCancel: _onLastListener,
  );
  final _requiredRelays = <String>{};
  late final Set<String> requiredRelays = UnmodifiableSetView(_requiredRelays);
  StreamSubscription<Map<String, RelayConnectionStatus>>? _subscription;
  bool disconnected = true;
  bool _scheduled = false;
  bool _closed = false;
  int _revision = 0;
  Object _demandEpoch = Object();

  Stream<int> get changes => _changes.stream;
  bool get hasListeners => _changes.hasListener;
  bool get isWatching => _subscription != null;

  /// A lease snapshot cannot be revived by a later first listener.
  bool Function() captureDemand() {
    final epoch = _demandEpoch;
    return () => !_closed && hasListeners && identical(epoch, _demandEpoch);
  }

  void watchRelays() {
    if (_closed || !hasListeners || isWatching) return;
    _update(_readStatuses());
    _subscription = _statusChanges().listen(_update);
  }

  void _update(Map<String, RelayConnectionStatus> statuses) {
    if (_closed || !hasListeners) return;
    final wanted = statuses.values
        .where((status) => status.isConfigured)
        .map((status) => status.url)
        .toSet();
    final changed =
        wanted.length != _requiredRelays.length ||
        !wanted.containsAll(_requiredRelays);
    _requiredRelays
      ..clear()
      ..addAll(wanted);
    final wasDisconnected = disconnected;
    disconnected =
        wanted.isEmpty ||
        wanted.any((url) => statuses[url]?.isConnected != true);
    // The owner first invalidates or updates its proof using this snapshot.
    _onRelayChange();
    if (changed || disconnected != wasDisconnected) notify();
  }

  void stopWatching() {
    _demandEpoch = Object();
    unawaited(_subscription?.cancel());
    _subscription = null;
    _requiredRelays.clear();
    disconnected = true;
  }

  void notify() {
    if (_closed || !hasListeners) return;
    _revision++;
    if (_scheduled) return;
    _scheduled = true;
    // Consumers read labels/readiness directly. Only their refresh notification
    // is deferred to the next microtask, before the next event or frame.
    scheduleMicrotask(_flush);
  }

  void _flush() {
    if (!_scheduled) return;
    _scheduled = false;
    if (!_closed && hasListeners) _changes.add(_revision);
  }

  void close() {
    if (_closed) return;
    // The owner has already retired its state. Deliver that invalidation before
    // closing, including when an earlier batch notification is still queued.
    notify();
    _flush();
    _closed = true;
    stopWatching();
    unawaited(_changes.close());
  }
}
