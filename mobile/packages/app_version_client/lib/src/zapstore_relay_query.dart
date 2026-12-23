import 'dart:convert';

import 'package:app_version_client/src/models/zapstore_release.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Opens a WebSocket to a relay.
typedef WebSocketConnector = WebSocketChannel Function(Uri uri);

/// Zapstore's release events.
const _releaseKind = 30063;

/// The channel Zapstore offers to everybody.
const _publicChannel = 'main';

/// Only the newest releases matter; older ones are no longer offered.
const _releaseLimit = 5;

const _subscriptionId = 'divine-releases';

/// Asks the relay behind [channel] for the newest releases of [appId] that
/// [publisher] listed.
///
/// Event signatures are not checked: the answer only says what the store
/// shows, and installing it still goes through Zapstore's own checks.
///
/// Throws a [FormatException] when the relay ends the query or the
/// connection without a complete answer.
Future<List<ZapstoreRelease>> queryZapstoreReleases(
  WebSocketChannel channel, {
  required String appId,
  required String publisher,
}) async {
  await channel.ready;
  channel.sink.add(
    jsonEncode([
      'REQ',
      _subscriptionId,
      {
        'kinds': [_releaseKind],
        'authors': [publisher],
        '#i': [appId],
        'limit': _releaseLimit,
      },
    ]),
  );

  final releases = <ZapstoreRelease>[];
  await for (final message in channel.stream) {
    final frame = jsonDecode(message as String) as List<dynamic>;
    switch (frame.first) {
      case 'EVENT':
        final release = _readRelease(
          frame[2] as Map<String, dynamic>,
          publisher: publisher,
        );
        if (release != null) releases.add(release);
      case 'EOSE':
        return releases;
      case 'CLOSED':
        throw const FormatException('Zapstore relay refused the query');
    }
  }
  throw const FormatException('Zapstore relay closed before answering');
}

/// The release [event] describes, or null when Zapstore does not offer it to
/// everybody.
ZapstoreRelease? _readRelease(
  Map<String, dynamic> event, {
  required String publisher,
}) {
  if (event['pubkey'] != publisher || event['kind'] != _releaseKind) {
    return null;
  }

  final tags = (event['tags'] as List<dynamic>).cast<List<dynamic>>();
  List<String> valuesOf(String name) => [
    for (final tag in tags)
      if (tag.length > 1 && tag.first == name) tag[1] as String,
  ];

  final versions = valuesOf('version');
  final channels = valuesOf('c');
  if (versions.isEmpty) return null;
  if (channels.isNotEmpty && !channels.contains(_publicChannel)) return null;
  return ZapstoreRelease(version: versions.first, platforms: valuesOf('f'));
}
