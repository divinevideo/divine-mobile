// ABOUTME: Explains why a feed is empty when all its videos were hidden.
// ABOUTME: Opens the relevant settings without changing the viewer's choices.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:videos_repository/videos_repository.dart';

/// Explains why every video of an empty feed was hidden, with a link to each
/// setting that can bring them back.
class FilteredFeedNotice extends StatelessWidget {
  const FilteredFeedNotice({
    required this.reasons,
    this.onRetry,
    this.onSettingsClosed,
    this.isLoading = false,
    this.compact = false,
    super.key,
  });

  final Set<FeedHiddenReason> reasons;
  final bool compact;
  final VoidCallback? onRetry;
  final VoidCallback? onSettingsClosed;

  /// Whether the feed is asking for videos, which Retry shows as progress.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        primary: false,
        padding: EdgeInsets.symmetric(
          vertical: compact ? 12 : 76,
          horizontal: 24,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!compact) ...[
                ExcludeSemantics(
                  child: DivineIcon(
                    icon: DivineIconName.filmSlate,
                    color: context.vineColors.mutedText,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Text(
                l10n.feedFilteredTitle,
                style: VineTheme.titleLargeFont(
                  color: context.vineColors.primaryText,
                ),
                textAlign: TextAlign.center,
              ),
              for (final reason in FeedHiddenReason.values)
                if (reasons.contains(reason))
                  _Explanation(
                    reason: reason,
                    onSettingsClosed: onSettingsClosed ?? onRetry,
                  ),
              if (onRetry != null) ...[
                const SizedBox(height: 12),
                DivineButton(
                  label: l10n.feedRetry,
                  type: DivineButtonType.secondary,
                  expanded: true,
                  isLoading: isLoading,
                  onPressed: onRetry,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation({required this.reason, required this.onSettingsClosed});

  final FeedHiddenReason reason;
  final VoidCallback? onSettingsClosed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (message, setting) = switch (reason) {
      FeedHiddenReason.camera => (
        l10n.feedHiddenCamera,
        SettingsSearchItem.safetySettingsShowVerifiedOnly,
      ),
      FeedHiddenReason.hosting => (
        l10n.feedHiddenHost,
        SettingsSearchItem.safetySettingsShowDivineHostedOnly,
      ),
      FeedHiddenReason.content => (
        l10n.feedHiddenLabels,
        SettingsSearchItem.contentPreferencesContentFilters,
      ),
      FeedHiddenReason.shape => (
        l10n.feedHiddenShape,
        SettingsSearchItem.generalSettingsVideoShapeSquareOnly,
      ),
      FeedHiddenReason.blocked => (
        l10n.feedHiddenBlocked,
        SettingsSearchItem.safetySettingsBlockedUsers,
      ),
      FeedHiddenReason.unavailable => (l10n.feedHiddenUnavailable, null),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 20),
        Text(
          message,
          style: VineTheme.bodyLargeFont(
            color: context.vineColors.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        if (setting != null) ...[
          const SizedBox(height: 12),
          // DivineButton is its own node, so an unmerged hint names nothing.
          MergeSemantics(
            child: Semantics(
              hint: setting.title(l10n),
              child: DivineButton(
                label: l10n.feedReviewSettings,
                expanded: true,
                onPressed: () async {
                  await context.push<void>(setting.location);
                  if (context.mounted) onSettingsClosed?.call();
                },
              ),
            ),
          ),
        ],
      ],
    );
  }
}
