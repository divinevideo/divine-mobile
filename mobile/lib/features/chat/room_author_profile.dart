// ABOUTME: Resolves public room authors using the Divine profile reader.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart'
    show FutureProviderFamily, ProviderListenable;
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart'
    show Filter, RelayType, UnauthenticatedSigner, WebSocketChannelFactory;
import 'package:openvine/features/chat/concord_session.dart';
import 'package:openvine/features/chat/room_catalog_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/user_profile_providers.dart';

final Provider<String?> roomAuthorRelayProvider = Provider<String?>(
  (ref) => concordInviteUrl.isEmpty ? null : concordRelayUrl,
);

typedef RoomAuthorProfileRead = Future<UserProfile?> Function(String pubkey);

final Provider<RoomAuthorProfileRead?> roomAuthorProfileReadProvider =
    Provider.autoDispose<RoomAuthorProfileRead?>((ref) {
      final url = ref.watch(roomAuthorRelayProvider);
      if (url == null) return null;
      ref.watch(currentAuthStateProvider);
      ref.watch(currentAccountActivationReceiptProvider);
      final reader = RoomAuthorProfileReader(url);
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
  final _pending = <String, Future<UserProfile?>>{};
  final _recent =
      <String, ({Future<UserProfile?> result, DateTime expiresAt})>{};
  bool _closed = false;

  Future<UserProfile?> read(String pubkey) {
    if (_closed) return Future.value();
    final now = DateTime.now();
    _recent.removeWhere((_, entry) => !entry.expiresAt.isAfter(now));
    final recent = _recent.remove(pubkey);
    if (recent != null) {
      _recent[pubkey] = recent;
      return recent.result;
    }
    final pending = _pending[pubkey];
    if (pending != null) return pending;
    final result = _query(pubkey);
    _pending[pubkey] = result;
    return result;
  }

  Future<UserProfile?> _query(String pubkey) async {
    UserProfile? profile;
    try {
      final result = await _client.queryEventsDetailed(
        [
          Filter(kinds: [0], authors: [pubkey], limit: 1),
        ],
        tempRelays: [_url],
        relayTypes: const [RelayType.temp],
        useCache: false,
      );
      for (final event in result.events) {
        if (event.kind == 0 && event.pubkey == pubkey) {
          profile = UserProfile.fromNostrEvent(event);
          break;
        }
      }
      return _closed ? null : profile;
    } on Exception {
      return null;
    } finally {
      final result = _pending.remove(pubkey);
      if (!_closed && result != null) {
        if (_recent.length == _maxRecentReads) {
          _recent.remove(_recent.keys.first);
        }
        _recent[pubkey] = (
          result: result,
          expiresAt: DateTime.now().add(
            profile == null
                ? const Duration(seconds: 15)
                : const Duration(minutes: 5),
          ),
        );
      }
    }
  }

  Future<void> close() {
    _closed = true;
    _pending.clear();
    _recent.clear();
    return _client.dispose();
  }
}

ProviderListenable<AsyncValue<UserProfile?>>? roomAuthorProfileSource(
  WidgetRef ref,
  String pubkey,
) => ref.watch(roomAuthorRelayProvider) == null
    ? null
    : roomAuthorProfileProvider(pubkey);

final FutureProviderFamily<UserProfile?, String> roomAuthorProfileProvider =
    FutureProvider.autoDispose.family<UserProfile?, String>((
      ref,
      pubkey,
    ) async {
      if (pubkey.isEmpty || ref.watch(profileVanishedProvider(pubkey))) {
        return null;
      }
      final hidden = ref.watch(hiddenAuthorFilterProvider);
      if (hidden(pubkey)) return null;
      final read = ref.watch(roomAuthorProfileReadProvider);
      final profile = await ref.watch(fetchUserProfileProvider(pubkey).future);
      final name = _displayName(profile);
      if (name != null) return profile?.copyWith(displayName: name);
      if (!ref.mounted || read == null) {
        return profile;
      }

      // Discord bridge profiles can exist only on the community relay.
      final roomProfile = await read(pubkey);
      if (!ref.mounted || ref.read(hiddenAuthorFilterProvider)(pubkey)) {
        return null;
      }
      final roomName = _displayName(roomProfile);
      return roomProfile?.pubkey == pubkey && roomName != null
          ? roomProfile?.copyWith(
              displayName: roomName,
              picture: profile?.hasAvatar == true ? profile?.picture : null,
            )
          : profile;
    });

String? _displayName(UserProfile? profile) => switch (profile) {
  UserProfile(displayName: final name?) when name.trim().isNotEmpty =>
    name.trim(),
  UserProfile(name: final name?) when name.trim().isNotEmpty => name.trim(),
  _ => null,
};
