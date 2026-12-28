// ABOUTME: Wires account-scoped Direct / Rooms navigation into Messages.
// ABOUTME: Keeps public Rooms behind build, account and messaging restrictions.

import 'package:concord_repository/concord_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/chat/public_room_notice_cubit.dart';
import 'package:openvine/blocs/messages/messages_navigation_cubit.dart';
import 'package:openvine/blocs/rooms/rooms_cubit.dart';
import 'package:openvine/features/chat/chat_mention_providers.dart';
import 'package:openvine/features/chat/room_activity_provider.dart';
import 'package:openvine/features/chat/room_author_profile.dart';
import 'package:openvine/features/chat/room_catalog_provider.dart';
import 'package:openvine/features/chat/rooms_view.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/screens/inbox/messages/messages_home_view.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/email_confirmation/email_confirmation_gate.dart';
import 'package:unified_logger/unified_logger.dart';

class MessagesHomePage extends ConsumerWidget {
  const MessagesHomePage({
    required this.direct,
    this.visible = true,
    super.key,
  });
  final bool visible;
  final Widget direct;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(currentAuthStateProvider);
    final auth = ref.watch(authServiceProvider);
    final account = auth.isAuthenticated ? auth.currentPublicKeyHex : null;
    final enabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.concordChat),
    );
    final restricted = ref.watch(isDmRestrictedProvider);
    // Do not instantiate chat state or new navigation when Rooms is disabled.
    // Only Direct is locked behind email confirmation; Rooms are not DMs.
    final gatedDirect = EmailConfirmationGate(child: direct);
    if (!enabled || restricted || account == null || account.isEmpty) {
      return gatedDirect;
    }
    final preferences = ref.watch(messagesPreferenceServiceProvider);
    return BlocProvider(
      key: ValueKey((account, preferences)),
      create: (_) => MessagesNavigationCubit(
        account: account,
        preferences: preferences,
      ),
      child: BlocBuilder<MessagesNavigationCubit, MessagesSection>(
        builder: (context, section) => _MessagesContent(
          direct: gatedDirect,
          active: visible && section == MessagesSection.rooms,
        ),
      ),
    );
  }
}

// Keep Direct mounted while swapping the Rooms listener. The inactive
// cubit has no repository, subscriptions or timers.
final ProviderFamily<RoomsCubit, bool> _roomsCubitProvider = Provider
    .autoDispose
    .family<RoomsCubit, bool>(
      (ref, active) {
        final activity = active
            ? ref.watch(roomActivityRepositoryProvider)
            : null;
        final cubit = RoomsCubit(activity);
        if (activity != null) {
          ref.watch(chatMentionRepositoryProvider);
          runDetached(
            cubit.start(),
            'start room activity',
            logName: 'MessagesHomePage',
            category: LogCategory.ui,
          );
        }
        ref.onDispose(
          () => runDetached(
            cubit.close(),
            'close room activity listener',
            logName: 'MessagesHomePage',
            category: LogCategory.ui,
          ),
        );
        return cubit;
      },
    );

class _MessagesContent extends ConsumerWidget {
  const _MessagesContent({required this.direct, required this.active});
  final Widget direct;
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cubit = ref.watch(_roomsCubitProvider(active));
    return BlocBuilder<RoomsCubit, Map<String, RoomActivitySummary>>(
      bloc: cubit,
      builder: (context, summaries) => MessagesHomeView(
        direct: direct,
        roomsUnreadCount: summaries.values.totalUnread,
        roomsUnreadLimited: summaries.values.totalUnreadLimited,
        rooms: active
            ? _RoomsContent(
                summaries: summaries,
                onRetry: () => runDetached(
                  cubit.start(),
                  'retry room activity',
                  logName: 'MessagesHomePage',
                  category: LogCategory.ui,
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}

class _RoomsContent extends ConsumerWidget {
  const _RoomsContent({required this.summaries, required this.onRetry});
  final Map<String, RoomActivitySummary> summaries;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogState = ref.watch(concordRoomCatalogProvider);
    final catalog = resolveConcordCatalog(catalogState);
    if (catalog?.isReal ?? false) ref.watch(roomAuthorProfileReadProvider);
    // A configured invite that has not resolved never shows POC rooms.
    return catalog == null
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (catalogState.isLoading)
                  const DivineCircularProgressIndicator()
                else ...[
                  Text(context.l10n.dmConversationLoadError),
                  DivineButton(
                    onPressed: () => ref.invalidate(concordRoomCatalogProvider),
                    label: context.l10n.commonRetry,
                    type: DivineButtonType.link,
                  ),
                ],
              ],
            ),
          )
        : _Rooms(
            // The two notices are remembered apart.
            key: ValueKey(catalog.isReal),
            catalog: catalog,
            summaries: summaries,
            onRetry: onRetry,
          );
  }
}

class _Rooms extends ConsumerWidget {
  const _Rooms({
    required this.catalog,
    required this.summaries,
    required this.onRetry,
    super.key,
  });
  final ConcordRoomCatalog catalog;
  final Map<String, RoomActivitySummary> summaries;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTest = !catalog.isReal;
    return BlocProvider(
      create: (_) => PublicRoomNoticeCubit(
        // Stable for the life of the app.
        sharedPreferences: ref.read(sharedPreferencesProvider),
        isTest: isTest,
      ),
      child: BlocBuilder<PublicRoomNoticeCubit, bool>(
        builder: (context, noticeDismissed) => RoomsView(
          isTest: isTest,
          onNoticeDismissed: noticeDismissed
              ? null
              : () => runDetached(
                  context.read<PublicRoomNoticeCubit>().dismiss(),
                  'remember closed public room notice',
                  logName: 'MessagesHomePage',
                  category: LogCategory.ui,
                ),
          communities: catalog.communities,
          activity: summaries,
          channelIdFor: (_, channel) => catalog.channelId(channel),
          onRetry: onRetry,
          onRoomSelected: (community, channel) => runDetached(
            context.pushNamed<void>(
              'chat',
              queryParameters: {
                'community': community,
                'channel': channel,
              },
            ),
            'open community room',
            logName: 'MessagesHomePage',
            category: LogCategory.ui,
          ),
        ),
      ),
    );
  }
}
