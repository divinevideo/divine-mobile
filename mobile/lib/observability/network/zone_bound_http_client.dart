// ABOUTME: http.Client decorator that connects and closes in one error zone.
// ABOUTME: Lets a client be used and closed from different error zones.

import 'dart:async';

import 'package:http/http.dart' as http;

/// Connects and closes an [http.Client] in the error zone this wrapper was
/// created in.
///
/// Closing a client listens to each connection attempt still in progress, from
/// the zone that closes. Dart never delivers a future's error to a listener in
/// another error zone; it reports the error as uncaught in the future's own
/// zone. So closing a client while a request from another error zone was still
/// connecting reported a raw `SocketException: Connection attempt cancelled`,
/// on top of the error the request itself received.
///
/// The app has more than one error zone: go_router runs every redirect inside
/// its own `runZonedGuarded`, and a provider rebuilt by a read there starts
/// its request in that zone (#12554). `KeycastRpc` does the same for its own
/// client.
class ZoneBoundHttpClient extends http.BaseClient {
  ZoneBoundHttpClient(this._inner);

  final http.Client _inner;
  final Zone _homeZone = Zone.current;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (Zone.current.inSameErrorZone(_homeZone)) return _inner.send(request);
    // Completing a future from another error zone is allowed; listening to
    // one across error zones is not.
    final completer = Completer<http.StreamedResponse>();
    _homeZone.run(() {
      unawaited(
        Future<http.StreamedResponse>.sync(
          () => _inner.send(request),
        ).then(completer.complete, onError: completer.completeError),
      );
    });
    return completer.future;
  }

  @override
  void close() => _homeZone.run(_inner.close);
}
