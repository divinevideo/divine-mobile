// ABOUTME: Menu widget for the More sheet with profile actions
// ABOUTME: Copy public key, award badge, unfollow, For You, report, and block

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/for_you_creator/for_you_creator_cubit.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/for_you_creator_preferences.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:unified_logger/unified_logger.dart';

/// Menu widget for the More sheet with copy, unfollow, For You, report, and
/// block actions.
class MoreSheetMenu extends StatelessWidget {
  /// Creates a More sheet menu.
  const MoreSheetMenu({
    required this.displayName,
    required this.isFollowing,
    required this.isBlocked,
    required this.onUnfollow,
    this.onCopy,
    this.onBlockTap,
    this.onAddToList,
    this.onReport,
    this.onEmbedCode,
    this.forYouCreator,
    this.onAwardBadge,
    super.key,
  });

  /// The display name of the user.
  final String displayName;

  /// Whether the current user is following this user.
  final bool isFollowing;

  /// Whether this user is blocked.
  final bool isBlocked;

  /// The account whose videos the viewer can choose to see less of in For You.
  ///
  /// When null, the action is hidden: only profile surfaces offer it. It is
  /// also hidden for a blocked account, the moderation account and the viewer.
  final String? forYouCreator;

  /// Called when copy public key is tapped.
  final VoidCallback? onCopy;

  /// Called when unfollow is tapped.
  final VoidCallback onUnfollow;

  /// Called when block/unblock is tapped.
  /// Opens the block/unblock confirmation.
  ///
  /// When null, the action is hidden — the same contract as [onReport]. A
  /// group DM thread passes null: block takes one account and the sheet has no
  /// way to say which of the room's members it would be.
  final VoidCallback? onBlockTap;

  /// Optional callback for the "Add to list" action.
  ///
  /// When null, the action is hidden (used for feature-flag gating).
  final VoidCallback? onAddToList;

  /// Optional callback for the "Report" action.
  ///
  /// When null, the action is hidden (e.g. on own profile, where reporting
  /// yourself is meaningless).
  final VoidCallback? onReport;

  /// Optional callback for the "Get embed code" action.
  /// When null, the action is hidden.
  final VoidCallback? onEmbedCode;

  /// Optional callback for the "Award a badge" action.
  ///
  /// When null, the action is hidden (e.g. on own profile).
  final VoidCallback? onAwardBadge;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      key: const ValueKey('menu'),
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onAddToList != null)
          _MoreSheetMenuItem(
            icon: DivineIconName.listPlus,
            label: l10n.profileAddToListDisplayName(displayName),
            onTap: onAddToList!,
          ),
        if (onCopy != null)
          _MoreSheetMenuItem(
            icon: DivineIconName.copy,
            label: l10n.profileCopyPublicKey,
            onTap: onCopy!,
          ),
        if (onEmbedCode != null)
          _MoreSheetMenuItem(
            icon: DivineIconName.bracketsAngle,
            label: l10n.profileGetEmbedCode,
            onTap: onEmbedCode!,
          ),
        if (onAwardBadge != null)
          _MoreSheetMenuItem(
            icon: DivineIconName.sealCheck,
            label: l10n.profileAwardBadgeDisplayName(displayName),
            onTap: onAwardBadge!,
          ),
        if (isFollowing)
          _MoreSheetMenuItem(
            icon: DivineIconName.userMinus,
            label: l10n.profileUnfollowDisplayName(displayName),
            onTap: onUnfollow,
            semanticIdentifier: SemanticIds.profileUnfollowAction,
          ),
        if (forYouCreator case final creator?
            when !isBlocked &&
                creator.isNotEmpty &&
                !isCurrentModerationAccount(creator))
          _ForYouCreatorAction(creator: creator),
        if (onReport != null)
          _MoreSheetMenuItem(
            icon: DivineIconName.flag,
            label: l10n.profileReportDisplayName(displayName),
            onTap: onReport!,
          ),
        if (onBlockTap != null)
          _MoreSheetMenuItem(
            icon: isBlocked
                ? DivineIconName.prohibitInset
                : DivineIconName.prohibit,
            label: isBlocked
                ? l10n.profileUnblockDisplayName(displayName)
                : l10n.profileBlockDisplayName(displayName),
            onTap: onBlockTap!,
            color: isBlocked ? context.vineColors.onSurface : VineTheme.error,
          ),
      ],
    );
  }
}

class _ForYouCreatorAction extends ConsumerWidget {
  const _ForYouCreatorAction({required this.creator});

  final String creator;

  static String _label(AppLocalizations l10n, {required bool reduced}) =>
      reduced ? l10n.profileRestoreForYou : l10n.profileShowLessForYou;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewer = ref.watch(
      nostrSessionProvider.select((s) => s.signedInPubkey),
    );
    if (viewer == null || viewer.isEmpty || viewer == creator) {
      return const SizedBox.shrink();
    }
    final prefs = ref.watch(sharedPreferencesProvider);
    return BlocProvider(
      key: ValueKey((viewer, creator)),
      create: (_) => ForYouCreatorCubit(
        ForYouCreatorPreferences(prefs, viewer),
        creator,
      ),
      child: BlocConsumer<ForYouCreatorCubit, ForYouCreatorState>(
        listenWhen: (previous, state) => previous.saving && !state.saving,
        listener: (context, state) {
          if (state.failed) {
            ScaffoldMessenger.of(context).showSnackBar(
              DivineSnackbarContainer.snackBar(
                context.l10n.commonSomethingWentWrong,
                error: true,
              ),
            );
            return;
          }
          // A screen reader does not read out the row's new text by itself.
          // That text names the opposite choice, so say the one just made.
          announceDetached(
            context,
            _label(context.l10n, reduced: !state.reduced),
            description: 'announce the saved For You choice',
            logName: 'MoreSheetMenu',
          );
        },
        builder: (context, state) => _MoreSheetMenuItem(
          icon: state.reduced
              ? DivineIconName.arrowCounterClockwise
              : DivineIconName.minus,
          label: _label(context.l10n, reduced: state.reduced),
          onTap: () => runDetached(
            context.read<ForYouCreatorCubit>().toggle(),
            'Save For You creator preference',
            logName: 'MoreSheetMenu',
            category: LogCategory.ui,
          ),
        ),
      ),
    );
  }
}

class _MoreSheetMenuItem extends StatelessWidget {
  const _MoreSheetMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.semanticIdentifier,
  });

  final DivineIconName icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final String? semanticIdentifier;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? context.vineColors.primaryText;
    return Semantics(
      button: true,
      label: label,
      identifier: semanticIdentifier,
      child: InkWell(
        onTap: onTap,
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            child: Row(
              spacing: 16,
              children: [
                DivineIcon(icon: icon, color: effectiveColor),
                // Labels embed a profile's display name, so they can be
                // longer than the sheet is wide; wrap instead of overflowing.
                Flexible(
                  child: Text(
                    label,
                    style: VineTheme.titleMediumFont(color: effectiveColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
