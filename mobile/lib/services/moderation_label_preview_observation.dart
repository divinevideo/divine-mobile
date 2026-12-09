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
  late final _changes = StreamController<int>.broadcast(
    sync: true,
    onListen: _onFirstListener,
    onCancel: _onLastListener,
  );
  final _requiredRelays = <String>{};
  late final Set<String> requiredRelays = UnmodifiableSetView(_requiredRelays);
  StreamSubscription<Map<String, RelayConnectionStatus>>? _subscription;
  bool disconnected = true;
  bool _scheduled = false;
  bool _emitting = false;
  bool _closing = false;
  bool _closed = false;
  int _revision = 0;

  Stream<int> get changes => _changes.stream;
  bool get hasListeners => _changes.hasListener;
  bool get isWatching => _subscription != null;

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
    if (!_closed && hasListeners) {
      _emitting = true;
      try {
        _changes.add(_revision);
      } finally {
        _emitting = false;
      }
    }
  }

  void close() {
    if (_closed || _closing) return;
    _closing = true;
    if (_emitting) {
      // A listener can dispose its account. Finish that delivery before adding
      // its terminal invalidation to the synchronous broadcast controller.
      scheduleMicrotask(_finishClose);
    } else {
      _finishClose();
    }
  }

  void _finishClose() {
    // The owner has already retired its state. Deliver that invalidation before
    // closing, including when an earlier batch notification is still queued.
    notify();
    _flush();
    _closed = true;
    stopWatching();
    unawaited(_changes.close());
  }
}
