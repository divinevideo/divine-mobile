// ABOUTME: Opens a small set of current Following posts in the existing pager.
// ABOUTME: A visit saves only its start time and can be reset from the menu.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' show MaterialLocalizations;
import 'package:models/models.dart';
import 'package:openvine/blocs/video_feed/video_feed_bloc.dart';
import 'package:openvine/features/social_return/social_return.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/pause_aware_modals.dart';

class _VisitCubit extends Cubit<int?> {
  _VisitCubit(this.visits, this.owner) : super(null);

  final FollowingVisits visits;
  final String owner;

  Future<void> start() async {
    final previous = await visits.start(
      owner,
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
    if (!isClosed) emit(previous);
  }

  Future<void> reset() async {
    emit(null);
    await visits.reset(owner);
  }
}

class FollowingCatchUp extends StatelessWidget {
  const FollowingCatchUp({
    required this.owner,
    required this.visits,
    required this.hidden,
    required this.open,
    super.key,
  });

  final String owner;
  final FollowingVisits visits;
  final bool Function(VideoEvent) hidden;
  final ValueChanged<int> open;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(owner),
    create: (_) {
      final cubit = _VisitCubit(visits, owner);
      runDetached(
        cubit.start(),
        'start Following visit',
        logName: 'FollowingCatchUp',
        category: LogCategory.ui,
      );
      return cubit;
    },
    child: BlocBuilder<_VisitCubit, int?>(
      builder: (context, previous) {
        if (previous == null) return const SizedBox.shrink();
        return DivineIconButton(
          icon: DivineIconName.clockCountdown,
          size: DivineIconButtonSize.small,
          type: DivineIconButtonType.ghostOverMedia,
          semanticLabel: context.l10n.feedFollowingCatchUp,
          onPressed: () => runDetached(
            _show(context, previous),
            'open Following catch-up',
            logName: 'FollowingCatchUp',
            category: LogCategory.ui,
          ),
        );
      },
    ),
  );

  Future<void> _show(BuildContext context, int previous) async {
    final feed = context.read<VideoFeedBloc>();
    final cubit = context.read<_VisitCubit>();
    final l10n = context.l10n;
    Map<String, int> eligible() {
      final state = feed.state;
      if (state.source.type != VideoFeedSourceType.following ||
          state.status != VideoFeedStatus.success) {
        return {};
      }
      final videos = state.videos;
      final indices = followingIndices(
        videos,
        previous: previous,
        now: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        hidden: hidden,
      );
      return {for (final i in indices) videos[i].id: i};
    }

    final videos = eligible();
    final numbers = MaterialLocalizations.of(context);
    final selected = await context.showVideoPausingSelectionMenu(
      title: Text(
        videos.isEmpty ? l10n.feedFollowingCaughtUp : l10n.feedFollowingCatchUp,
      ),
      options: [
        for (final (index, id) in videos.keys.indexed)
          VineBottomSheetSelectionOptionData(
            label: l10n.feedFollowingCatchUpVideo(
              numbers.formatDecimal(index + 1),
            ),
            value: id,
          ),
        VineBottomSheetSelectionOptionData(
          label: l10n.feedFollowingReset,
          value: 'reset',
        ),
      ],
    );
    if (selected == null ||
        !context.mounted ||
        cubit.isClosed ||
        feed.isClosed ||
        cubit.state != previous) {
      return;
    }
    if (selected == 'reset') return cubit.reset();
    if (!videos.containsKey(selected)) return;
    final index = eligible()[selected];
    if (index != null) open(index);
  }
}
