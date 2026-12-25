// ABOUTME: Visible read and dismissal controls for a message request.
// ABOUTME: Shares the same repository-backed actions as the inbox list.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/dm/conversation_actions/conversation_actions_cubit.dart';
import 'package:openvine/blocs/dm/dm_dismissal.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/screens/inbox/inbox_page.dart';

/// Actions for one person's conversation, available without accepting a request.
class ConversationTriageBar extends ConsumerWidget {
  const ConversationTriageBar({
    required this.conversationId,
    this.participantPubkeys = const [],
    this.isRead = false,
    this.onMarkedRead,
    super.key,
  });

  final String conversationId;
  final List<String> participantPubkeys;

  /// Whether the viewer has read the conversation, which a Divine Moderation
  /// notice needs before it can be dismissed.
  final bool isRead;

  /// Called once the conversation is marked as read here.
  final VoidCallback? onMarkedRead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(dmRepositoryProvider);
    final blocklist = ref.watch(contentBlocklistRepositoryProvider);
    final owner = ref.watch(authServiceProvider).currentPublicKeyHex ?? '';
    return BlocProvider(
      key: ValueKey((conversationId, repository, blocklist, owner)),
      create: (_) => ConversationActionsCubit(
        dmRepository: repository,
        contentBlocklistRepository: blocklist,
        currentUserPubkey: owner,
      ),
      child: _TriageActions(
        conversationId: conversationId,
        participantPubkeys: participantPubkeys,
        isRead: isRead,
        onMarkedRead: onMarkedRead,
      ),
    );
  }
}

class _TriageActions extends ConsumerWidget {
  const _TriageActions({
    required this.conversationId,
    required this.participantPubkeys,
    required this.isRead,
    required this.onMarkedRead,
  });

  final String conversationId;
  final List<String> participantPubkeys;
  final bool isRead;
  final VoidCallback? onMarkedRead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final processing = context.select(
      (ConversationActionsCubit cubit) =>
          cubit.state.status == ConversationActionsStatus.processing,
    );
    final cubit = context.read<ConversationActionsCubit>();
    final canDismiss =
        participantPubkeys.isNotEmpty &&
        canDismissDm(
          isModerationChat: cubit.isThreadProtected(participantPubkeys),
          isRead: isRead,
          isDmRestricted: () => ref.watch(isDmRestrictedProvider),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      // Full width, so a button that wraps centers instead of hugging the left.
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            DivineButton(
              label: context.l10n.inboxThreadMarkRead,
              type: DivineButtonType.secondary,
              size: DivineButtonSize.small,
              leadingIcon: DivineIconName.checks,
              onPressed: processing
                  ? null
                  : () async {
                      final success = await cubit.markAsRead(conversationId);
                      if (!context.mounted) return;
                      if (success) onMarkedRead?.call();
                      ScaffoldMessenger.of(context).showSnackBar(
                        DivineSnackbarContainer.snackBar(
                          success
                              ? context.l10n.inboxThreadMarkedRead
                              : context.l10n.commonSomethingWentWrong,
                          error: !success,
                        ),
                      );
                    },
            ),
            if (canDismiss)
              DivineButton(
                label: context.l10n.inboxRequestDismiss,
                type: DivineButtonType.secondary,
                size: DivineButtonSize.small,
                onPressed: processing
                    ? null
                    : () async {
                        final success = await cubit.setDismissed(
                          conversationId,
                          dismissed: true,
                        );
                        if (!context.mounted) return;
                        if (success) {
                          context.safePop(fallback: InboxPage.path);
                        } else {
                          _showError(context);
                        }
                      },
              ),
          ],
        ),
      ),
    );
  }

  void _showError(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        context.l10n.commonSomethingWentWrong,
        error: true,
      ),
    );
  }
}
