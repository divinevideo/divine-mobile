// ABOUTME: Loops, Likes, Following and Followers in one row with dividers.
// ABOUTME: Shared by the profile header and the profile card.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/widgets/profile/profile_followers_stat.dart';
import 'package:openvine/widgets/profile/profile_following_stat.dart';
import 'package:openvine/widgets/profile/profile_stats_row_widget.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Stats row displaying Followers, Following, Likes, and Loops with dividers.
///
/// Shows a skeleton for up to [_ProfileHeaderStatsRowState._skeletonTimeout] while
/// stats are being fetched. After the timeout the row keeps its columns
/// visible but renders a `—` placeholder for each count, rather than
/// shimmering indefinitely or collapsing the row (which would shift the
/// surrounding profile layout).
///
/// Whether Loops is shown is the viewer's choice ([StatsVisibilityPreferences]
/// `showTotalLoops`, on by default), applied to every profile including the
/// viewer's own. While stats load the column is reserved; a visitor's profile
/// whose total then arrives as zero drops it, so the row can lose a column.
class ProfileHeaderStatsRow extends ConsumerStatefulWidget {
  /// Creates the stats row for the account at [userIdHex].
  ///
  /// For another user's profile an `OthersFollowersBloc` must be above it.
  const ProfileHeaderStatsRow({
    required this.userIdHex,
    required this.displayName,
    required this.isOwnProfile,
    this.profileStats,
    super.key,
  });

  /// Hex pubkey of the account.
  final String userIdHex;

  /// Whether the signed-in viewer owns this profile.
  ///
  /// Owners get the tap-through to the creator dashboard when the Loops column
  /// is visible; visibility itself is governed by the viewer's stats choice.
  final bool isOwnProfile;

  /// Title of the followers and following screens.
  final String? displayName;

  /// The counts, or null while they load.
  final ProfileStats? profileStats;

  @override
  ConsumerState<ProfileHeaderStatsRow> createState() =>
      _ProfileHeaderStatsRowState();
}

class _ProfileHeaderStatsRowState extends ConsumerState<ProfileHeaderStatsRow> {
  static const _skeletonTimeout = Duration(seconds: 7);

  /// Two-digit placeholder painted behind the Skeletonizer shimmer while the
  /// real stats load. The number itself is never visible — it only sets the
  /// width of the skeleton bar.
  static const _skeletonPlaceholderCount = 99;

  Timer? _timer;
  bool _timeoutExpired = false;

  @override
  void initState() {
    super.initState();
    if (widget.profileStats == null) {
      _timer = Timer(_skeletonTimeout, () {
        if (mounted) setState(() => _timeoutExpired = true);
      });
    }
  }

  @override
  void didUpdateWidget(ProfileHeaderStatsRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userIdHex != widget.userIdHex) {
      _timer?.cancel();
      _timer = null;
      _timeoutExpired = false;
      if (widget.profileStats == null) {
        _timer = Timer(_skeletonTimeout, () {
          if (mounted) setState(() => _timeoutExpired = true);
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final statsVisibility = ref.watch(statsVisibilityPreferencesProvider);

    return ListenableBuilder(
      listenable: statsVisibility,
      builder: (context, _) {
        final isLoading = widget.profileStats == null;

        final hasLikes = widget.profileStats?.totalLikes != null;
        final totalViews = widget.profileStats?.totalViews;
        // The viewer controls whether totals appear. Keep a known zero hidden
        // on visitor profiles so new creators do not get a public "0 loops"
        // label; creators can still see their own zero as before.
        final showLoopsColumn =
            statsVisibility.showTotalLoops &&
            (isLoading ||
                (totalViews != null &&
                    (widget.isOwnProfile || totalViews > 0)));

        final l10n = context.l10n;
        final columns = <Widget>[
          if (showLoopsColumn)
            ProfileStatColumn(
              count: isLoading ? _skeletonPlaceholderCount : totalViews!,
              label: l10n.profileLoopsLabel,
              isLoading: isLoading && _timeoutExpired,
              // Loops is the owner's own reach figure, so it is where a creator
              // looks first for the detail behind it. Visitors get no tap: the
              // dashboard is the owner's, and Settings keeps its own entry.
              onTap: widget.isOwnProfile && !isLoading
                  ? () => context.push(RoutePaths.creatorAnalytics)
                  : null,
            ),
          if (hasLikes || isLoading)
            ProfileStatColumn(
              count: isLoading
                  ? _skeletonPlaceholderCount
                  : widget.profileStats!.totalLikes,
              label: l10n.profileLikesLabel,
              isLoading: isLoading && _timeoutExpired,
            ),
          // Followers / Following always render: the BLoC-backed columns own
          // their own loading state, and a null cached count means "not known
          // yet" rather than zero.
          if (isLoading)
            ProfileStatColumn(
              count: _skeletonPlaceholderCount,
              label: l10n.profileFollowingLabel,
              isLoading: _timeoutExpired,
              onTap: () => FollowingRouteData(
                pubkey: widget.userIdHex,
              ).push<void>(context),
            )
          else
            ProfileFollowingStat(
              pubkey: widget.userIdHex,
              displayName: widget.displayName,
              isOwnProfile: widget.isOwnProfile,
              initialCount: widget.profileStats!.following,
            ),
          if (isLoading)
            ProfileStatColumn(
              count: _skeletonPlaceholderCount,
              label: l10n.profileFollowersLabel,
              isLoading: _timeoutExpired,
              onTap: () => FollowersRouteData(
                pubkey: widget.userIdHex,
              ).push<void>(context),
            )
          else
            ProfileFollowersStat(
              pubkey: widget.userIdHex,
              displayName: widget.displayName,
              isOwnProfile: widget.isOwnProfile,
              initialCount: widget.profileStats!.followers,
            ),
        ];

        return Skeletonizer(
          enabled: isLoading && !_timeoutExpired,
          enableSwitchAnimation: true,
          effect: vineSkeletonEffectOf(context),
          child: Semantics(
            identifier: SemanticIds.profileStatsRow,
            child: Row(
              children: [
                for (int i = 0; i < columns.length; i++) ...[
                  if (i > 0) const _StatDivider(),
                  Expanded(child: columns[i]),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Vertical divider between stat columns.
class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 2,
      height: 44,
      child: ColoredBox(color: context.vineColors.outlineMuted),
    );
  }
}
