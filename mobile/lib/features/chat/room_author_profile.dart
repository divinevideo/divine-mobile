// ABOUTME: Resolves public room authors' names using their profile metadata.

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart'
    show FutureProviderFamily, ProviderListenable;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart'
    show Filter, RelayType, UnauthenticatedSigner, WebSocketChannelFactory;
import 'package:nostr_sdk/relay/read_scope.dart';
import 'package:openvine/features/chat/concord_session.dart';
import 'package:openvine/features/chat/room_catalog_provider.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/user_profile_providers.dart';

final Provider<String?> roomAuthorRelayProvider = Provider<String?>(
  (ref) => concordInviteUrl.isEmpty ? null : concordRelayUrl,
);

typedef RoomAuthorProfileRead = Future<String?> Function(String pubkey);

class _RoomProfileReadIncomplete implements Exception {
  const _RoomProfileReadIncomplete();
}

final Provider<RoomAuthorProfileRead?> roomAuthorProfileReadProvider =
    Provider.autoDispose<RoomAuthorProfileRead?>((ref) {
      final url = ref.watch(roomAuthorRelayProvider);
      if (url == null) return null;
      ref.watch(currentAuthStateProvider);
      ref.watch(currentAccountActivationReceiptProvider);
      final reader = RoomAuthorProfileReader(url);
      ref.listen(hiddenAuthorFilterProvider, (_, hidden) {
        reader.cancelWhere(hidden);
      });
      ref.listen(vanishedProfilePubkeysProvider, (_, next) {
        final vanished = next.value;
        if (vanished != null) reader.cancelWhere(vanished.contains);
      });
      ref.onDispose(
        () => runProviderDetached(
          reader.close(),
          'close room profile reads',
          logName: 'RoomAuthorProfile',
        ),
      );
      return reader.read;
    });

/// Reads only the build-configured Rooms relay with a separate, signer-free
/// client. Keep the app's environment relay policy on its own client.
class RoomAuthorProfileReader {
  RoomAuthorProfileReader(this._url, {WebSocketChannelFactory? channelFactory})
    : _client = NostrClient(
        config: NostrClientConfig(
          signer: const UnauthenticatedSigner(),
          webSocketChannelFactory: channelFactory,
        ),
        relayManagerConfig: RelayManagerConfig(
          defaultRelayUrl: _url,
          allowedRelayHost: Uri.parse(_url).host,
        ),
      );

  final String _url;
  final NostrClient _client;
  static const _maxRecentReads = 128;
  final _pending = <String, ({Future<String?> result, ReadScope scope})>{};
  final _recent = <String, ({Future<String?> result, DateTime? expiresAt})>{};
  bool _closed = false;

  Future<String?> read(String pubkey) {
    if (_closed) return Future.value();
    final now = DateTime.now();
    _recent.removeWhere((_, entry) => entry.expiresAt?.isAfter(now) == false);
    final recent = _recent.remove(pubkey);
    if (recent != null) {
      _recent[pubkey] = recent;
      return recent.result;
    }
    return _pending.putIfAbsent(pubkey, () {
      final scope = ReadScope();
      return (result: scope.run(() => _query(pubkey, scope)), scope: scope);
    }).result;
  }

  Future<String?> _query(String pubkey, ReadScope scope) async {
    String? name;
    var incomplete = false;
    try {
      final result = await _client.queryEventsDetailed(
        [
          Filter(kinds: [0], authors: [pubkey], limit: 1),
        ],
        tempRelays: [_url],
        relayTypes: const [RelayType.temp],
        useCache: false,
        requireAllRelaysSettled: true,
      );
      if (_closed || scope.isEnded) return null;
      for (final event in result.events) {
        if (event.kind == 0 && event.pubkey == pubkey) {
          final metadata = jsonDecode(event.content) as Object?;
          if (metadata is Map<String, dynamic>) {
            name = _displayName(
              metadata['display_name'] ?? metadata['displayName'],
              metadata['name'],
            );
          }
          break;
        }
      }
      incomplete = name == null && (result.timedOut || result.noRelays);
      if (incomplete) throw const _RoomProfileReadIncomplete();
      return name;
    } on FormatException {
      return null;
    } finally {
      final pending = _pending[pubkey];
      if (pending != null && pending.scope == scope) {
        _pending.remove(pubkey);
        if (!_closed && !incomplete && !scope.isEnded) {
          if (_recent.length == _maxRecentReads) {
            _recent.remove(_recent.keys.first);
          }
          _recent[pubkey] = (
            result: pending.result,
            expiresAt: name == null
                ? DateTime.now().add(const Duration(seconds: 15))
                : null,
          );
        }
      }
    }
  }

  Future<void> close() {
    _closed = true;
    cancelWhere((_) => true);
    return _client.dispose();
  }

  void cancelWhere(bool Function(String pubkey) predicate) {
    for (final author in _pending.keys.where(predicate).toList()) {
      _pending.remove(author)?.scope.end();
    }
    _recent.removeWhere((author, _) => predicate(author));
  }
}

ProviderListenable<AsyncValue<String?>>? roomAuthorNameSource(
  WidgetRef ref,
  String pubkey,
) => ref.watch(roomAuthorRelayProvider) == null
    ? null
    : roomAuthorNameProvider(pubkey);

final FutureProviderFamily<String?, String> roomAuthorNameProvider =
    FutureProvider.autoDispose.family<String?, String>((
      ref,
      pubkey,
    ) async {
      if (pubkey.isEmpty || ref.watch(profileVanishedProvider(pubkey))) {
        return null;
      }
      final hidden = ref.watch(
        hiddenAuthorFilterProvider.select((filter) => filter(pubkey)),
      );
      var refreshOnResume = false;
      ref.listen(isAppInForegroundProvider, (_, foreground) {
        if (foreground && refreshOnResume) ref.invalidateSelf();
      });
      final vanishedStatus = ref.watch(vanishedProfilePubkeysProvider.future);
      final read = ref.watch(roomAuthorProfileReadProvider);
      final profile = await ref.watch(fetchUserProfileProvider(pubkey).future);
      final name = _displayName(profile?.displayName, profile?.name);
      if (name != null) return name;
      if (hidden || !ref.mounted || read == null) return null;

      // Discord bridge profiles can exist only on the community relay.
      final vanished = await vanishedStatus;
      if (!ref.mounted ||
          vanished.contains(pubkey) ||
          ref.read(hiddenAuthorFilterProvider)(pubkey)) {
        return null;
      }
      if (!ref.read(isAppInForegroundProvider)) {
        refreshOnResume = true;
        return null;
      }
      try {
        final roomName = await read(pubkey);
        return ref.mounted && !ref.read(hiddenAuthorFilterProvider)(pubkey)
            ? roomName
            : null;
      } on Exception {
        refreshOnResume = true;
        rethrow;
      }
    }, retry: _retryRoomAuthorName);

Duration? _retryRoomAuthorName(int retryCount, Object error) =>
    error is _RoomProfileReadIncomplete && retryCount < 3
    ? Duration(seconds: retryCount < 2 ? retryCount + 1 : 30)
    : null;

String? _displayName(Object? displayName, Object? name) {
  if (displayName is String && displayName.trim().isNotEmpty) {
    return displayName.trim();
  }
  if (name is String && name.trim().isNotEmpty) return name.trim();
  return null;
}
