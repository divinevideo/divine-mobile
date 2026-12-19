// ABOUTME: Reports a feed item to the desktop stage while it is the current
// ABOUTME: one, with the blocs it keeps, so the panel beside it can follow

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/blocs/video_save/video_save_cubit.dart';
import 'package:openvine/providers/repository_providers.dart';

/// Keeps the current item attached across a narrow window without exposing
/// desktop actions or intercepting the compact feed's own controls.
class SuspendedDesktopStage extends InheritedWidget {
  const SuspendedDesktopStage({
    required this.stage,
    required this.holdsViewer,
    required super.child,
    super.key,
  });

  final DesktopStageCubit stage;

  /// The current item's Comments tab is still mounted. Advancing to
  /// another video would discard the draft, even while it is hidden.
  final bool holdsViewer;

  static SuspendedDesktopStage? maybeOf(
    BuildContext context, {
    bool listen = true,
  }) => listen
      ? context.dependOnInheritedWidgetOfExactType<SuspendedDesktopStage>()
      : context.getInheritedWidgetOfExactType<SuspendedDesktopStage>();

  @override
  bool updateShouldNotify(SuspendedDesktopStage oldWidget) =>
      stage != oldWidget.stage || holdsViewer != oldWidget.holdsViewer;
}

/// Tells the [DesktopStageCubit] above it, when there is one, that [video]
/// is the feed's current video, handing over the [VideoInteractionsBloc] and
/// [VideoLoopsCubit] this feed item provides, and a [VideoSaveCubit] it keeps
/// for as long as the video is on the stage, which has no Save button of its
/// own to keep one.
///
/// Sits below those providers in every feed item. A feed that is not on a
/// desktop stage has no cubit above it, and this does nothing.
class DesktopStageItemReporter extends ConsumerStatefulWidget {
  const DesktopStageItemReporter({
    required this.video,
    required this.isActive,
    required this.child,
    super.key,
  });

  final VideoEvent video;

  /// Whether this item is the current page of the feed.
  final bool isActive;

  final Widget child;

  @override
  ConsumerState<DesktopStageItemReporter> createState() =>
      _DesktopStageItemReporterState();
}

class _DesktopStageItemReporterState
    extends ConsumerState<DesktopStageItemReporter> {
  DesktopStageCubit? _stage;

  /// What this item last put on the stage, or null while it is not on it.
  DesktopStageItem? _reported;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stage =
        context.read<DesktopStageCubit?>() ??
        SuspendedDesktopStage.maybeOf(context)?.stage;
    if (!identical(stage, _stage)) {
      _withdraw();
      _stage = stage;
    }
    _sync();
  }

  @override
  void didUpdateWidget(DesktopStageItemReporter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.video.id != widget.video.id) {
      _withdraw();
    } else if (!identical(oldWidget.video, widget.video)) {
      // Two videos with one id compare equal, so only identity tells that
      // the feed filled in more of this one.
      _refresh();
    }
    _sync();
  }

  @override
  void dispose() {
    _withdraw();
    super.dispose();
  }

  /// Reports this item when it became current, and withdraws it when it
  /// stopped being current.
  void _sync() {
    final stage = _stage;
    if (stage == null) return;
    if (!widget.isActive) {
      _withdraw();
      return;
    }
    if (_reported != null) return;
    final item = DesktopStageItem(
      video: widget.video,
      interactions: context.read<VideoInteractionsBloc>(),
      loopCounts: context.read<VideoLoopsCubit?>(),
      saves: VideoSaveCubit(
        video: widget.video,
        bookmarksRepository: ref.read(bookmarksRepositoryProvider),
      ),
    );
    _reported = item;
    // After the frame: the panel listens to the cubit and would be marked
    // dirty while this item builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (identical(_reported, item)) stage.itemActivated(item);
    });
  }

  /// Hands the stage the newer data the feed has for the video it shows,
  /// such as a title or proof tags that arrived after it went on. The item
  /// keeps its blocs and its stay, so the panel keeps its place.
  void _refresh() {
    final stage = _stage;
    final current = _reported;
    if (stage == null || current == null) return;
    final item = current.withVideo(widget.video);
    _reported = item;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (identical(_reported, item)) stage.itemActivated(item);
    });
  }

  void _withdraw() {
    final stage = _stage;
    final item = _reported;
    _reported = null;
    if (stage == null || item == null) return;
    // After the frame too, so the item that takes this one's place has
    // reported itself and the panel never shows an empty stage in between.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      stage.itemDeactivated(item);
      item.saves?.close().ignore();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_stage != null) {
      // Rebuilt with the Nostr client, for instance on an account switch:
      // saves must not go through a disposed repository.
      ref.listen(bookmarksRepositoryProvider, (_, _) {
        _withdraw();
        _sync();
      });
    }
    return widget.child;
  }
}
