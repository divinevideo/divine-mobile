// ABOUTME: Resolves public room authors' names using their profile metadata.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart'
    show FutureProviderFamily, ProviderListenable;
import 'package:models/models.dart' show UserProfile;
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

@visibleForTesting
final Provider<WebSocketChannelFactory?> roomAuthorChannelFactoryProvider =
    Provider<WebSocketChannelFactory?>((ref) => null);

typedef RoomAuthorProfileRead = Future<String?> Function(String pubkey);

class _RoomProfileReadIncomplete implements Exception {
  const _RoomProfileReadIncomplete(this.previousName);

  final String? previousName;
}

final Provider<String?> _roomAuthorReadyAccount = Provider.autoDispose<String?>(
  (ref) {
    ref.watch(currentAuthStateProvider);
    ref.watch(currentAccountActivationReceiptProvider);
    ref.watch(blocklistVersionProvider);
    final account = ref.watch(authServiceProvider).currentPublicKeyHex;
    final blocklists = ref.watch(contentBlocklistRepositoryProvider);
    String? readyAccount() =>
        account != null && blocklists.dmHiddenPubkeysForAccount(account) != null
        ? account
        : null;
    final ready = readyAccount();
    final subscription = blocklists.stateStream.listen((_) {
      if (ref.mounted && readyAccount() != ready) ref.invalidateSelf();
    });
    ref.onDispose(
      () => runProviderDetached(
        subscription.cancel(),
        'stop watching room name policy',
        logName: 'RoomAuthorProfile',
      ),
    );
    return ready;
  },
);

final Provider<RoomAuthorProfileRead?> roomAuthorProfileReadProvider =
    Provider.autoDispose<RoomAuthorProfileRead?>((ref) {
      final url = ref.watch(roomAuthorRelayProvider);
      if (url == null) return null;
      ref.watch(currentAuthStateProvider);
      ref.watch(currentAccountActivationReceiptProvider);
      final account = ref.watch(_roomAuthorReadyAccount);
      if (account == null ||
          ref.read(authServiceProvider).currentPublicKeyHex != account) {
        return null;
      }
      final blocklists = ref.watch(contentBlocklistRepositoryProvider);
      final reader = RoomAuthorProfileReader(
        url,
        channelFactory: ref.watch(roomAuthorChannelFactoryProvider),
      );
      ref.listen(hiddenAuthorFilterProvider, (_, hidden) {
        reader.cancelWhere(
          (pubkey) =>
              hidden(pubkey) ||
              blocklists.isHiddenFromDmsForAccount(account, pubkey) != false,
        );
      });
      ref.listen(vanishedProfilePubkeysProvider, (_, next) {
        final vanished = next.value;
        if (vanished != null) reader.cancelWhere(vanished.contains);
      });
      ref.listen(isAppInForegroundProvider, (_, foreground) {
        if (!foreground) reader.cancelWhere((_) => true, evictRecent: false);
      });
      ref.onDispose(
        () => runProviderDetached(
          reader.close(),
          'close room profile reads',
          logName: 'RoomAuthorProfile',
        ),
      );
      return (pubkey) async {
        var sawUnreadyPolicy = false;
        bool baseAllowed() =>
            ref.mounted &&
            ref.read(authServiceProvider).currentPublicKeyHex == account &&
            ref.read(_roomAuthorReadyAccount) == account &&
            ref.read(isAppInForegroundProvider) &&
            !ref.read(hiddenAuthorFilterProvider)(pubkey) &&
            !(ref
                    .read(vanishedProfilePubkeysProvider)
                    .value
                    ?.contains(pubkey) ??
                true);
        bool canRead() {
          if (!baseAllowed()) return false;
          final hidden = blocklists.isHiddenFromDmsForAccount(account, pubkey);
          if (hidden == null) {
            sawUnreadyPolicy = true;
            return false;
          }
          return !hidden;
        }

        bool shouldRetryAfterUnready() =>
            sawUnreadyPolicy &&
            baseAllowed() &&
            blocklists.isHiddenFromDmsForAccount(account, pubkey) != true;

        if (!canRead()) {
          if (shouldRetryAfterUnready()) {
            throw _RoomProfileReadIncomplete(reader.cachedName(pubkey));
          }
          return null;
        }
        final name = await reader.read(pubkey, canRead: canRead);
        if (name == null &&
            (shouldRetryAfterUnready() ||
                (baseAllowed() &&
                    blocklists.isHiddenFromDmsForAccount(account, pubkey) ==
                        null))) {
          throw _RoomProfileReadIncomplete(reader.cachedName(pubkey));
        }
        return name;
      };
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
  final _recent =
      <String, ({String? name, Future<String?> result, DateTime expiresAt})>{};
  bool _closed = false;

  String? cachedName(String pubkey) => _recent[pubkey]?.name;

  Future<String?> read(String pubkey, {bool Function()? canRead}) {
    if (_closed) return Future.value();
    final now = DateTime.now();
    final recent = _recent.remove(pubkey);
    if (recent != null) {
      _recent[pubkey] = recent;
      if (recent.expiresAt.isAfter(now)) return recent.result;
    }
    if (!(_pending[pubkey]?.scope.canRead ?? true)) _pending.remove(pubkey);
    return _pending.putIfAbsent(pubkey, () {
      final scope = ReadScope(canRead: canRead);
      final unlink = ReadScope.current?.onEnd(scope.end);
      final result = scope.run(() => _query(pubkey, scope));
      return (
        result: unlink == null ? result : result.whenComplete(unlink),
        scope: scope,
      );
    }).result;
  }

  Future<String?> _query(String pubkey, ReadScope scope) async {
    String? name;
    var cacheable = false;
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
      if (_closed || !scope.canRead) return null;
      for (final event in result.events) {
        if (event.kind == 0 &&
            event.pubkey.toLowerCase() == pubkey.toLowerCase()) {
          final metadata = jsonDecode(event.content) as Object?;
          if (metadata is Map<String, dynamic>) {
            name =
                _displayName(
                  metadata['display_name'],
                  metadata['displayName'],
                ) ??
                _displayName(metadata['name'], null);
          }
          break;
        }
      }
      if (name == null && (result.timedOut || result.noRelays)) {
        throw _RoomProfileReadIncomplete(_recent[pubkey]?.name);
      }
      cacheable = true;
      return name;
    } on FormatException {
      return null;
    } finally {
      final pending = _pending[pubkey];
      if (pending != null && pending.scope == scope) {
        _pending.remove(pubkey);
        if (!_closed && cacheable && scope.canRead) {
          _recent.remove(pubkey);
          if (_recent.length == _maxRecentReads) {
            _recent.remove(_recent.keys.first);
          }
          _recent[pubkey] = (
            name: name,
            result: pending.result,
            expiresAt: DateTime.now().add(
              name == null
                  ? const Duration(seconds: 15)
                  : const Duration(minutes: 5),
            ),
          );
        }
      }
      scope.end();
    }
  }

  Future<void> close() {
    _closed = true;
    cancelWhere((_) => true);
    return _client.dispose();
  }

  void cancelWhere(
    bool Function(String pubkey) predicate, {
    bool evictRecent = true,
  }) {
    for (final author in _pending.keys.where(predicate).toList()) {
      _pending.remove(author)?.scope.end();
    }
    if (evictRecent) _recent.removeWhere((author, _) => predicate(author));
  }
}

ProviderListenable<AsyncValue<String?>>? roomAuthorNameSource(
  WidgetRef ref,
  String pubkey,
) =>
    !TickerMode.valuesOf(ref.context).enabled ||
        ref.watch(roomAuthorRelayProvider) == null
    ? null
    : roomAuthorNameProvider(pubkey).select(
        (state) => switch (state.error) {
          _RoomProfileReadIncomplete(previousName: final name?) => AsyncData(
            name,
          ),
          _ => state,
        },
      );

final FutureProviderFamily<String?, String> roomAuthorNameProvider =
    FutureProvider.autoDispose.family<String?, String>((
      ref,
      pubkey,
    ) async {
      if (pubkey.isEmpty || ref.watch(profileVanishedProvider(pubkey))) {
        return null;
      }
      final scope = ReadScope();
      ref
        ..onCancel(scope.end)
        ..onDispose(scope.end)
        ..onResume(() {
          if (scope.isEnded) {
            scheduleMicrotask(() {
              if (ref.mounted) ref.invalidateSelf();
            });
          }
        });
      final hidden = ref.watch(
        hiddenAuthorFilterProvider.select((filter) => filter(pubkey)),
      );
      var refreshOnResume = false;
      var pendingRoomName = false;
      ref.listen(isAppInForegroundProvider, (_, foreground) {
        if (!foreground && pendingRoomName) refreshOnResume = true;
        if (foreground && refreshOnResume) ref.invalidateSelf();
      });
      final vanishedStatus = ref.watch(vanishedProfilePubkeysProvider.future);
      final read = ref.watch(roomAuthorProfileReadProvider);
      UserProfile? profile;
      try {
        profile = await ref.watch(fetchUserProfileProvider(pubkey).future);
      } on Exception {
        profile = null;
      }
      final name = _displayName(profile?.displayName, profile?.name);
      if (name != null) return name;
      if (hidden || !ref.mounted || read == null) return null;

      // Discord bridge profiles can exist only on the community relay.
      final vanished = await vanishedStatus;
      if (!ref.mounted ||
          scope.isEnded ||
          vanished.contains(pubkey) ||
          (ref.read(vanishedProfilePubkeysProvider).value?.contains(pubkey) ??
              true) ||
          ref.read(hiddenAuthorFilterProvider)(pubkey)) {
        return null;
      }
      if (!ref.read(isAppInForegroundProvider)) {
        refreshOnResume = true;
        return null;
      }
      try {
        pendingRoomName = true;
        final roomName = await scope.run(() => read(pubkey));
        return ref.mounted && !ref.read(hiddenAuthorFilterProvider)(pubkey)
            ? roomName
            : null;
      } on Exception {
        refreshOnResume = true;
        rethrow;
      } finally {
        pendingRoomName = false;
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
