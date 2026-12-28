// ABOUTME: Keeps room mention observation scoped to the active eligible account.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:models/models.dart';
import 'package:openvine/features/chat/chat_mention_repository.dart';
import 'package:openvine/features/chat/concord_store.dart';
import 'package:openvine/features/chat/room_activity_provider.dart';
import 'package:openvine/features/chat/room_catalog_provider.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:rxdart/rxdart.dart';

String? _eligibleOwner(Ref ref) {
  if (!ref.watch(isFeatureEnabledProvider(FeatureFlag.concordChat))) {
    return null;
  }
  ref.watch(currentAuthStateProvider);
  final auth = ref.watch(authServiceProvider);
  final owner = auth.currentPublicKeyHex;
  final signer = auth.currentIdentity;
  if (ref.watch(isDmRestrictedProvider) ||
      !auth.isAuthenticated ||
      owner == null ||
      signer == null) {
    return null;
  }
  return owner;
}

typedef _MentionScope = ({String owner, String community, String scope});

// Only publish identifiers. The notifications feed can keep the last rows
// and read markers without retaining the catalog, room sessions or sockets.
final _visitedScope = Provider<BehaviorSubject<_MentionScope>>((ref) {
  _eligibleOwner(ref);
  final scopes = BehaviorSubject<_MentionScope>();
  ref.onDispose(() => unawaited(scopes.close()));
  return scopes;
});

final _lastVisit = StreamProvider<_MentionScope>(
  (ref) => ref.watch(_visitedScope).stream,
);

/// Passive source for the app badge. Never opens a room, even on refresh.
final backgroundChatMentionsProvider = Provider<ChatMentionRepository?>((ref) {
  final owner = _eligibleOwner(ref);
  if (owner == null) return null;
  final scope = ref.watch(_lastVisit).asData?.value;
  if (scope == null || scope.owner != owner) return null;
  return ref.watch(_inboxProvider(scope));
});

/// Only visible Rooms surfaces watch this provider. Reuse their existing
/// timelines so mentions never need an independent relay or history replay.
final Provider<ChatMentionRepository?> chatMentionRepositoryProvider =
    Provider.autoDispose<ChatMentionRepository?>((ref) {
      final owner = _eligibleOwner(ref);
      if (owner == null) return null;
      final catalog = currentConcordCatalog(ref);
      if (catalog == null || !catalog.ready) return null;
      final activity = ref.watch(roomActivityRepositoryProvider);
      if (activity == null) return null;
      final community = catalog.communities.first;
      final scope = (
        owner: owner,
        community: community.id,
        scope: catalog.scope,
      );
      final visits = ref.watch(_visitedScope);
      final source = ref.watch(_inboxProvider(scope));
      if (visits.valueOrNull != scope) visits.add(scope);

      Future<void> bind() async {
        await source.initialize();
        if (!ref.mounted) return;
        for (final channel in community.channels) {
          final room = activity.repositoryFor(catalog.channelId(channel));
          void refresh() {
            if (!source.isEnrolled(channel)) return;
            source.updateRoom(
              channel,
              room.timeline(now: source.now()).messages,
            );
          }

          final subscription = room.changes.listen(
            (_) => refresh(),
            // The shared activity repository owns channel errors and retries.
            onError: (Object error) {},
          );
          ref.onDispose(() => unawaited(subscription.cancel()));
          refresh();
        }
      }

      runProviderDetached(
        bind(),
        'observe open room mentions',
        logName: 'ChatMentions',
      );
      return source;
    });

final ProviderFamily<ChatMentionRepository, _MentionScope> _inboxProvider =
    Provider.autoDispose.family<ChatMentionRepository, _MentionScope>((
      ref,
      scope,
    ) {
      final owner = scope.owner;
      final dao = ref.watch(databaseProvider).concordStoreDao;
      final follows = ref.watch(followRepositoryProvider);
      final blocked = createBlockedAuthorFilter(ref);
      final blocklist = ref.watch(contentBlocklistRepositoryProvider);
      final profiles = ref.watch(profileRepositoryProvider);
      final source = ChatMentionRepository(
        loadActors: (authors) async => [
          for (final profile
              in await profiles?.getCachedProfiles(pubkeys: authors.toList()) ??
                  <UserProfile>[])
            ActorInfo(
              pubkey: profile.pubkey,
              displayName: profile.bestDisplayName,
              pictureUrl: profile.picture,
            ),
        ],
        owner: owner,
        communityId: scope.community,
        store: DriftConcordStore(
          dao: dao,
          account: owner,
          scope: '${scope.scope}/mentions',
        ),
        now: () => DateTime.now().millisecondsSinceEpoch ~/ 1000,
        canNotify: (author) => follows.isFollowing(author) && !blocked(author),
      );
      final followChanges = follows.followingStream.listen(
        (_) => source.reevaluate(),
      );
      // Per-pubkey changes and whole-state reloads (an account switch) each
      // reach only one of these streams.
      final blockChanges = blocklist.changes.listen((_) => source.reevaluate());
      final blockStates = blocklist.stateStream.listen(
        (_) => source.reevaluate(),
      );
      final close = ref.read(accountStateWriteBarrierProvider).register(
        owner,
        () async {
          await followChanges.cancel();
          await blockChanges.cancel();
          await blockStates.cancel();
          await source.close();
        },
      );
      ref.onDispose(
        () => runProviderDetached(
          close(),
          'close chat mentions',
          logName: 'ChatMentions',
        ),
      );
      return source;
    });
