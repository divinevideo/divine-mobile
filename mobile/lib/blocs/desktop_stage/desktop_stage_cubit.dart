// ABOUTME: What the panel beside the desktop stage shows: which of its tabs,
// ABOUTME: and for which of the feed's videos

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/blocs/video_save/video_save_cubit.dart';

/// The tabs of the panel beside the desktop stage.
enum DesktopStageTab {
  /// The video's title, description, counts, tags, sound and verification.
  about,

  /// The video's comments.
  comments,

  /// Who made the video: their bio, counts and latest loops.
  creator,
}

/// The video on the stage, with the blocs its feed item already keeps for
/// it. The panel reads its counts from them and writes through them, so the
/// panel and the actions beside the video never disagree.
///
/// Compared by identity: a feed item that is built again is another item.
/// Newer data for the same video arrives as [withVideo], which keeps the
/// [stay].
@immutable
class DesktopStageItem {
  DesktopStageItem({
    required this.video,
    required this.interactions,
    this.loopCounts,
    this.saves,
  }) : stay = Object();

  const DesktopStageItem._({
    required this.video,
    required this.interactions,
    required this.loopCounts,
    required this.saves,
    required this.stay,
  });

  final VideoEvent video;

  /// The likes, comments and reposts of [video], owned by its feed item.
  final VideoInteractionsBloc interactions;

  /// The loops of [video], owned by its feed item; null where it counts none.
  final VideoLoopsCubit? loopCounts;

  /// Whether [video] is in the viewer's saved videos, and the way to change
  /// it. Closed when its feed item leaves the stage.
  final VideoSaveCubit? saves;

  /// One feed item's time on the stage. [withVideo] keeps it, so the panel
  /// keeps what the viewer was doing; an item reported anew has another.
  final Object stay;

  /// This item with newer data for its video, such as a title or proof tags
  /// that arrived after it went on the stage.
  DesktopStageItem withVideo(VideoEvent video) => DesktopStageItem._(
    video: video,
    interactions: interactions,
    loopCounts: loopCounts,
    saves: saves,
    stay: stay,
  );

  /// Whether [other] is this item during the same [stay] on the stage.
  bool isSameStayAs(DesktopStageItem? other) =>
      other != null && identical(other.stay, stay);
}

class DesktopStageState extends Equatable {
  const DesktopStageState({this.tab = DesktopStageTab.about, this.item});

  /// The tab the panel shows.
  final DesktopStageTab tab;

  /// The video on the stage, or null while the feed shows none.
  final DesktopStageItem? item;

  @override
  List<Object?> get props => [tab, item];
}

/// Follows the video on the desktop stage and the tab its panel shows.
///
/// The feed item that becomes current reports itself with [itemActivated];
/// the panel and the actions beside the video pick the tab with [showTab].
class DesktopStageCubit extends Cubit<DesktopStageState> {
  DesktopStageCubit() : super(const DesktopStageState());

  /// Shows [tab] in the panel.
  void showTab(DesktopStageTab tab) {
    if (isClosed || state.tab == tab) return;
    emit(DesktopStageState(tab: tab, item: state.item));
  }

  /// Puts [item] on the stage: its feed item became the current one, or has
  /// newer data for the video already there ([DesktopStageItem.withVideo]).
  void itemActivated(DesktopStageItem item) {
    if (isClosed || identical(state.item, item)) return;
    emit(DesktopStageState(tab: state.tab, item: item));
  }

  /// Takes [item] off the stage: its feed item stopped being current or was
  /// disposed. Ignored once another item has taken its place.
  void itemDeactivated(DesktopStageItem item) {
    if (isClosed || !item.isSameStayAs(state.item)) return;
    emit(DesktopStageState(tab: state.tab));
  }
}
