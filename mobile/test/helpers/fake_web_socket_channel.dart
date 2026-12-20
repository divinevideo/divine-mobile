// ABOUTME: In-memory WebSocket channel and factory for tests that drive a
// ABOUTME: relay's REQ/EVENT/EOSE exchange without opening a socket.

import 'dart:async';

import 'package:nostr_sdk/nostr_sdk.dart' show WebSocketChannelFactory;
import 'package:web_socket_channel/web_socket_channel.dart';

/// In-memory [WebSocketSink] that records frames and never touches a socket.
class FakeWebSocketSink implements WebSocketSink {
  /// Frames the client sent, in order.
  final List<dynamic> added = [];
  final Completer<void> _done = Completer<void>();

  @override
  void add(dynamic data) => added.add(data);

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream<dynamic> stream) async {
    await stream.forEach(add);
  }

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {
    if (!_done.isCompleted) _done.complete();
  }

  @override
  Future<void> get done => _done.future;
}

/// In-memory [WebSocketChannel] whose inbound stream is driven by the test
/// through [simulateMessage].
class FakeWebSocketChannel implements WebSocketChannel {
  FakeWebSocketChannel({Future<void>? readyFuture})
    : _ready = readyFuture ?? Future<void>.value();

  final FakeWebSocketSink _sink = FakeWebSocketSink();
  final StreamController<dynamic> _controller =
      StreamController<dynamic>.broadcast();
  final Future<void> _ready;

  /// Frames the client sent, in order.
  List<dynamic> get sentFrames => _sink.added;

  /// Pushes a raw server frame down to the connected client.
  void simulateMessage(dynamic message) => _controller.add(message);

  @override
  WebSocketSink get sink => _sink;

  @override
  Stream<dynamic> get stream => _controller.stream;

  @override
  Future<void> get ready => _ready;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not mocked');
}

/// Hands out [FakeWebSocketChannel]s and, when [readyError] is set, makes the
/// handshake fail so `RelayBase.connect()` reports a dead connection.
class FakeWebSocketChannelFactory implements WebSocketChannelFactory {
  FakeWebSocketChannelFactory({this.readyError});

  /// Error the handshake of every created channel fails with.
  final Object? readyError;

  /// Every channel created so far, in order.
  final List<FakeWebSocketChannel> createdChannels = [];

  final Completer<FakeWebSocketChannel> _firstChannel = Completer();

  /// The most recently created channel.
  FakeWebSocketChannel get lastChannel => createdChannels.last;

  /// Completes when the first channel is created.
  Future<FakeWebSocketChannel> get firstChannel => _firstChannel.future;

  @override
  WebSocketChannel create(Uri uri) {
    final channel = FakeWebSocketChannel(
      readyFuture: readyError != null
          ? Future<void>.error(readyError!)
          : Future<void>.value(),
    );
    createdChannels.add(channel);
    if (!_firstChannel.isCompleted) _firstChannel.complete(channel);
    return channel;
  }
}
