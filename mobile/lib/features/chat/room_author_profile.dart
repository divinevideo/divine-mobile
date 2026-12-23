// ABOUTME: Resolves public room authors using the Divine profile reader.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart'
    show FutureProviderFamily, ProviderListenable;
import 'package:models/models.dart';
import 'package:openvine/features/chat/concord_session.dart';
import 'package:openvine/features/chat/room_catalog_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';

final Provider<String?> roomAuthorRelayProvider = Provider<String?>(
  (ref) => concordInviteUrl.isEmpty ? null : concordRelayUrl,
);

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
      final relayUrl = ref.watch(roomAuthorRelayProvider);
      final profile = await ref.watch(fetchUserProfileProvider(pubkey).future);
      if (!ref.mounted || relayUrl == null || _hasName(profile)) return profile;

      // Discord bridge profiles can exist only on the community relay.
      final reader = ref.read(profileReadRepositoryProvider);
      if (reader == null) return profile;
      final result = await reader.readRawProfileFromRelays(
        pubkey: pubkey,
        onlyRelayUrl: relayUrl,
      );
      final roomProfile = result.profile;
      return roomProfile?.pubkey == pubkey && _hasName(roomProfile)
          ? roomProfile
          : profile;
    });

bool _hasName(UserProfile? profile) =>
    (profile?.displayName?.trim().isNotEmpty ?? false) ||
    (profile?.name?.trim().isNotEmpty ?? false);
