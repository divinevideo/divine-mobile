// ABOUTME: The banner above a series' episode strip that offers to start the
// ABOUTME: series from episode 1 to a viewer who landed on a later one.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/series_episode_strip/series_episode_strip_cubit.dart';
import 'package:openvine/l10n/l10n.dart';

/// Offers to start the series from its first episode, while the nearest
/// [SeriesEpisodeStripCubit] holds a start nudge.
///
/// Meant for an overlay: it follows [link], placed [gap] above the top of
/// the widget that carries the link, and is as wide as the screen less
/// [sideMargin] on each side. Shows nothing while there is no nudge.
class SeriesStartNudge extends StatelessWidget {
  /// Creates a [SeriesStartNudge].
  const SeriesStartNudge({required this.link, required this.onJump, super.key});

  /// Links the banner to the top of the episode strip.
  final LayerLink link;

  /// Moves the player to a page.
  final ValueChanged<int> onJump;

  /// Space between the banner and the top of the strip.
  static const double gap = 16;

  /// Space between the banner and each side of the screen.
  static const double sideMargin = 22;

  @override
  Widget build(BuildContext context) {
    final episode = context.select(
      (SeriesEpisodeStripCubit cubit) => cubit.state.startNudgeEpisode,
    );
    final firstPage = context.select(
      (SeriesEpisodeStripCubit cubit) => cubit.state.slots.isEmpty
          ? null
          : cubit.state.slots.first.playerIndex,
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    // The follower takes the banner's own size, so its bottom edge is the
    // banner's and sits [gap] above the strip.
    return Align(
      alignment: Alignment.topLeft,
      child: CompositedTransformFollower(
        link: link,
        showWhenUnlinked: false,
        followerAnchor: Alignment.bottomLeft,
        offset: const Offset(0, -gap),
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width,
          // Lets the banner, which centres itself, take only its own height.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                child: episode == null || firstPage == null
                    ? const SizedBox.shrink()
                    : _Banner(
                        key: ValueKey(episode),
                        episode: episode,
                        onStart: () {
                          context
                              .read<SeriesEpisodeStripCubit>()
                              .dismissStartNudge();
                          onJump(firstPage);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.episode, required this.onStart, super.key});

  final int episode;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final format = NumberFormat.decimalPattern(l10n.localeName);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SeriesStartNudge.sideMargin,
      ),
      child: Semantics(
        liveRegion: true,
        child: DivineSnackbarContainer(
          label: l10n.seriesStartNudgeMessage(format.format(episode)),
          actionLabel: l10n.seriesStartNudgeAction(format.format(1)),
          onActionPressed: onStart,
        ),
      ),
    );
  }
}
