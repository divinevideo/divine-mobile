// ABOUTME: Videos-tab state for a profile whose videos failed to load, with a
// ABOUTME: retry; the rest of the profile stays on screen around it (#9773).

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/profile/profile_tab_empty_state.dart';
import 'package:unified_logger/unified_logger.dart';

/// Shown in the Videos tab when the profile's videos failed to load and none
/// are cached, so "no videos" and "videos didn't load" never look the same.
///
/// A [ProfileTabEmptyState] with a retry under it, centered in the tab as the
/// design shows. The tab is only the space left under the
/// header: about 165 points on an iPhone 17 without a bio, where the whole
/// block fits in English, and 89 under a NIP-05 and a two-line bio, where
/// Try again needs a scroll. Pull-to-refresh and the automatic retries cover
/// that case.
/// The top padding is smaller than the empty state's 64 because that would
/// push the subtitle below the fold in the short tab too.
class ProfileVideosLoadFailed extends StatefulWidget {
  const ProfileVideosLoadFailed({
    required this.isOwnProfile,
    this.header,
    this.scrollViewKey,
    this.onRetry,
    super.key,
  });

  /// Whether the viewer owns the profile, which picks "your videos" or
  /// "videos" in the title.
  final bool isOwnProfile;

  /// Optional widget rendered above the error state inside the same scroll
  /// view, such as a creator's series shelf.
  final Widget? header;

  /// Passed to the [ProfileTabEmptyState] this builds; see
  /// [ProfileTabEmptyState.scrollViewKey].
  final GlobalKey? scrollViewKey;

  /// Overrides the first-page retry when a later page failed.
  final VoidCallback? onRetry;

  @override
  State<ProfileVideosLoadFailed> createState() =>
      _ProfileVideosLoadFailedState();
}

class _ProfileVideosLoadFailedState extends State<ProfileVideosLoadFailed> {
  @override
  void initState() {
    super.initState();
    // The error replaces the skeleton with no focus change, so a screen reader
    // would otherwise say nothing.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      runDetached(
        SemanticsService.sendAnnouncement(
          View.of(context),
          _title(context),
          Directionality.of(context),
        ),
        'announce the failed profile video load',
        logName: 'ProfileVideosLoadFailed',
        category: LogCategory.ui,
      );
    });
  }

  String _title(BuildContext context) => widget.isOwnProfile
      ? context.l10n.profileVideosLoadFailedTitle
      : context.l10n.profileVideosLoadFailedOtherTitle;

  @override
  Widget build(BuildContext context) {
    final isRetrying = context.select(
      (ProfileFeedCubit cubit) => cubit.state.isRefreshing,
    );
    return ProfileTabEmptyState(
      scrollViewKey: widget.scrollViewKey,
      header: widget.header,
      title: _title(context),
      subtitle: context.l10n.profileVideosLoadFailedSubtitle,
      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
      action: DivineButton(
        label: context.l10n.profileVideosLoadFailedRetry,
        type: DivineButtonType.secondary,
        size: DivineButtonSize.small,
        isLoading: isRetrying,
        onPressed:
            widget.onRetry ??
            () => context.read<ProfileFeedCubit>().add(
              const ProfileFeedRetryRequested(),
            ),
      ),
    );
  }
}
