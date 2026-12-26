// ABOUTME: Lets a creator drag the episodes of their series into order, take
// ABOUTME: some out and add others, and saves it all at once (#11408).

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/manage_series_episodes/manage_series_episodes_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/video_address_lookup.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/list_video_order.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

const String _logName = 'ManageSeriesEpisodesScreen';

/// The list that arranges the episodes of a series the signed-in creator
/// owns. Pops with true once an arrangement was saved.
class ManageSeriesEpisodesScreen extends ConsumerWidget {
  const ManageSeriesEpisodesScreen({
    required this.ownerPubkey,
    required this.listId,
    super.key,
  });

  /// GoRouter name for this route.
  static const routeName = 'seriesManageEpisodes';

  /// The signed-in account's pubkey, as lowercase hex.
  final String ownerPubkey;

  /// The series' d-tag.
  final String listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A link can open this address without the button the flag hides.
    final enabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.manageSeriesEpisodes),
    );
    final lists = ref.watch(curatedListsStateProvider);
    final service = ref.read(curatedListsStateProvider.notifier).service;
    final series = service?.getListById('$ownerPubkey:$listId');
    if (!enabled ||
        service == null ||
        series == null ||
        !series.isSeries ||
        !service.isOwnedList(series.authorScopedId)) {
      return Scaffold(
        backgroundColor: context.vineColors.nav,
        appBar: DiVineAppBar(
          title: context.l10n.seriesManageEpisodesTitle,
          showBackButton: true,
          backButtonSemanticLabel: context.l10n.commonBack,
          onBackPressed: context.safePop,
        ),
        body: Center(
          child: enabled && lists.isLoading
              ? const BrandedLoadingIndicator()
              : Text(
                  context.l10n.routeInvalidListId,
                  style: VineTheme.bodyLargeFont(
                    color: context.vineColors.onSurfaceVariant,
                  ),
                ),
        ),
      );
    }
    return BlocProvider<ManageSeriesEpisodesCubit>(
      key: ValueKey((service, series.authorScopedId)),
      create: (_) => ManageSeriesEpisodesCubit(
        service: service,
        seriesId: series.authorScopedId,
        resolveVideoAddresses: (eventIds) => lookUpVideoAddresses(
          ref.read(videosRepositoryProvider),
          eventIds,
        ),
      ),
      child: ManageSeriesEpisodesView(
        // A private series seals its episodes, so none can be added to it.
        onAddEpisodes: series.isPublic && ref.watch(canPostIntoSeriesProvider)
            ? (context) => AddSeriesEpisodesRouteData(
                pubkey: ownerPubkey,
                listId: listId,
              ).push<int>(context)
            : null,
      ),
    );
  }
}

/// The list, over the nearest [ManageSeriesEpisodesCubit].
class ManageSeriesEpisodesView extends ConsumerStatefulWidget {
  @visibleForTesting
  const ManageSeriesEpisodesView({required this.onAddEpisodes, super.key});

  /// Opens the picker that adds published videos and answers how many it
  /// added, or null for a series that takes none.
  final Future<int?> Function(BuildContext context)? onAddEpisodes;

  @override
  ConsumerState<ManageSeriesEpisodesView> createState() =>
      _ManageSeriesEpisodesViewState();
}

class _ManageSeriesEpisodesViewState
    extends ConsumerState<ManageSeriesEpisodesView> {
  /// The episodes' videos. Kept while added ones load, so the rows already on
  /// screen do not go blank.
  List<VideoEvent> _videos = const [];

  /// The row being dragged, until the list has taken its move in.
  final _drag = ValueNotifier<_Drag?>(null);

  /// What was asked for while a row was held or still settling.
  VoidCallback? _afterDrop;

  @override
  void initState() {
    super.initState();
    _drag.addListener(_onDragChanged);
  }

  @override
  void dispose() {
    _drag.dispose();
    super.dispose();
  }

  void _onDragChanged() {
    if (_drag.value != null) return;
    final action = _afterDrop;
    _afterDrop = null;
    action?.call();
  }

  /// Runs [action] once no row is held or still settling, so it counts the
  /// move under way.
  void _whenDropped(VoidCallback action) {
    if (_drag.value == null) {
      action();
    } else {
      _afterDrop = action;
    }
  }

  @override
  Widget build(BuildContext context) {
    final (saved, saving, hasChanges) = context.select(
      (ManageSeriesEpisodesCubit cubit) => (
        cubit.state.saved,
        cubit.state.isSaving,
        cubit.state.hasChanges,
      ),
    );
    final seriesId = context.read<ManageSeriesEpisodesCubit>().seriesId;
    final loaded = ref.watch(
      storedListVideoEventsByIdsProvider(seriesId, saved),
    );
    if (loaded.value case final videos?) _videos = videos;
    final settled =
        loaded.hasError || ref.watch(videoEventsByIdsSettledProvider(saved));
    final onAddEpisodes = widget.onAddEpisodes;

    return BlocListener<ManageSeriesEpisodesCubit, ManageSeriesEpisodesState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStatusChanged,
      child: ValueListenableBuilder<_Drag?>(
        valueListenable: _drag,
        builder: (context, drag, child) => PopScope<bool>(
          canPop: !saving && !hasChanges && drag == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _whenDropped(_close);
          },
          child: child!,
        ),
        child: Scaffold(
          backgroundColor: context.vineColors.nav,
          appBar: DiVineAppBar(
            title: context.l10n.seriesManageEpisodesTitle,
            leadingIcon: SvgIconSource(DivineIconName.x.assetPath),
            leadingActionSemanticLabel: context.l10n.commonClose,
            onLeadingPressed: () => _whenDropped(_close),
            customActions: [
              _SaveButton(
                saving: saving,
                onPressed: () => _whenDropped(_save),
              ),
            ],
          ),
          body: AbsorbPointer(
            absorbing: saving,
            child: _EpisodeList(videos: _videos, settled: settled, drag: _drag),
          ),
          bottomNavigationBar: onAddEpisodes == null
              ? null
              : SafeArea(
                  minimum: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: DivineButton(
                    label: context.l10n.seriesAddEpisodesAction,
                    type: DivineButtonType.secondary,
                    leadingIcon: DivineIconName.plus,
                    expanded: true,
                    onPressed: saving
                        ? null
                        : () => _addEpisodes(onAddEpisodes),
                  ),
                ),
        ),
      ),
    );
  }

  void _onStatusChanged(BuildContext context, ManageSeriesEpisodesState state) {
    switch (state.status) {
      case ManageSeriesEpisodesStatus.editing ||
          ManageSeriesEpisodesStatus.saving:
        break;
      case ManageSeriesEpisodesStatus.success:
        context.safePop(result: true);
      case ManageSeriesEpisodesStatus.failure:
        _showMessage(context.l10n.seriesManageEpisodesFailure, error: true);
    }
  }

  Future<void> _addEpisodes(
    Future<int?> Function(BuildContext context) open,
  ) async {
    final added = await open(context);
    if (!mounted) return;
    context.read<ManageSeriesEpisodesCubit>().refresh();
    if (added == null) return;
    _showMessage(context.l10n.seriesAddEpisodesSuccess(added));
  }

  void _showMessage(String message, {bool error = false}) {
    announceDetached(
      context,
      message,
      description: 'announce a change to the series',
      logName: _logName,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(DivineSnackbarContainer.snackBar(message, error: error));
  }

  void _save() {
    final cubit = context.read<ManageSeriesEpisodesCubit>();
    if (!cubit.state.hasChanges) {
      context.safePop();
      return;
    }
    runDetached(
      cubit.save(_videos),
      'save the episodes of a series',
      logName: _logName,
      category: LogCategory.ui,
    );
  }

  /// Leaves, asking first when that would lose changes.
  void _close() {
    final cubit = context.read<ManageSeriesEpisodesCubit>();
    if (cubit.state.isSaving) return;
    if (!cubit.state.hasChanges) {
      context.safePop();
      return;
    }
    runDetached(
      _confirmLeave(cubit),
      'confirm leaving unsaved episodes',
      logName: _logName,
      category: LogCategory.ui,
    );
  }

  Future<void> _confirmLeave(ManageSeriesEpisodesCubit cubit) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context, rootNavigator: true);
    final choice = await VineBottomSheetPrompt.show<_LeaveChoice>(
      context: context,
      sticker: .alert,
      title: l10n.profileSetupUnsavedChangesTitle,
      subtitle: l10n.profileSetupUnsavedChangesSubtitle,
      primaryButtonText: l10n.profileSetupUnsavedChangesSaveButton,
      onPrimaryPressed: () => navigator.pop(_LeaveChoice.save),
      secondaryButtonText: l10n.profileSetupUnsavedChangesDiscardButton,
      onSecondaryPressed: () => navigator.pop(_LeaveChoice.discard),
      tertiaryButtonText: l10n.profileSetupUnsavedChangesKeepButton,
      onTertiaryPressed: navigator.pop,
    );
    if (!mounted || cubit.isClosed) return;
    switch (choice) {
      case _LeaveChoice.save:
        await cubit.save(_videos);
      case _LeaveChoice.discard:
        context.safePop();
      case null:
        break;
    }
  }
}

enum _LeaveChoice { save, discard }

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.saving, required this.onPressed});

  final bool saving;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 48,
    child: Center(
      child: saving
          ? const SizedBox.square(
              dimension: 24,
              child: DivineCircularProgressIndicator(strokeWidth: 2),
            )
          : DivineIconButton(
              icon: DivineIconName.check,
              size: DivineIconButtonSize.small,
              showShadow: false,
              semanticLabel: context.l10n.profileSetupUnsavedChangesSaveButton,
              onPressed: onPressed,
            ),
    ),
  );
}

/// The rows, whose numbers follow the dragged one as it moves.
class _EpisodeList extends StatefulWidget {
  const _EpisodeList({
    required this.videos,
    required this.settled,
    required this.drag,
  });

  final List<VideoEvent> videos;

  /// Whether an episode without a video is known to have none to show.
  final bool settled;

  /// Set from the moment a row is picked up until its move is taken in.
  final ValueNotifier<_Drag?> drag;

  @override
  State<_EpisodeList> createState() => _EpisodeListState();
}

/// The row being dragged: where it was, and where it would land now.
typedef _Drag = ({int from, int to});

class _EpisodeListState extends State<_EpisodeList> {
  final _scrollController = ScrollController();
  ValueNotifier<_Drag?> get _drag => widget.drag;

  /// The pointer that went down last while no row was held, so the one that
  /// holds a row.
  int? _pointer;

  /// The pointer and the scroll offset when it went down, and the pointer
  /// now: how far the dragged row has moved over the list.
  double _downY = 0;
  double _downOffset = 0;
  double _pointerY = 0;
  double _rowExtent = _EpisodeRow.minHeight;

  @override
  void initState() {
    super.initState();
    // The list scrolls by itself while a row is held at its edge.
    _scrollController.addListener(_updateDrag);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _updateDrag() {
    final drag = _drag.value;
    if (drag == null) return;
    final moved = _pointerY - _downY + _scrollController.offset - _downOffset;
    final last =
        context.read<ManageSeriesEpisodesCubit>().state.episodes.length - 1;
    final to = (drag.from + moved / _rowExtent).round().clamp(0, last);
    if (to == drag.to) return;
    _drag.value = (from: drag.from, to: to);
    runDetached(
      HapticFeedback.selectionClick(),
      'tick as an episode changes place',
      logName: _logName,
      category: LogCategory.ui,
    );
  }

  /// Takes [episode] out once the creator confirms. [number] is its number on
  /// screen.
  Future<void> _confirmRemove(
    ManageSeriesEpisodesCubit cubit,
    String episode,
    String number,
  ) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context, rootNavigator: true);
    final confirmed = await VineBottomSheetPrompt.show<bool>(
      context: context,
      sticker: .videoClapBoard,
      title: l10n.seriesRemoveEpisodeConfirmTitle(number),
      subtitle: l10n.seriesRemoveEpisodeConfirmBody,
      primaryButtonText: l10n.seriesRemoveEpisodeConfirmButton,
      onPrimaryPressed: () => navigator.pop(true),
      secondaryButtonText: l10n.commonCancel,
      onSecondaryPressed: navigator.pop,
    );
    if (confirmed != true || cubit.isClosed) return;
    cubit.remove(episode);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ManageSeriesEpisodesCubit>();
    final episodes = context.select(
      (ManageSeriesEpisodesCubit cubit) => cubit.state.episodes,
    );
    if (episodes.isEmpty) {
      return Center(
        child: Text(
          context.l10n.seriesManageEpisodesEmpty,
          style: VineTheme.bodyLargeFont(
            color: context.vineColors.onSurfaceVariant,
          ),
        ),
      );
    }
    _rowExtent = _EpisodeRow.heightOf(context);
    final byEpisode = ListVideoOrder.videosByEpisode(widget.videos);
    return BlocListener<ManageSeriesEpisodesCubit, ManageSeriesEpisodesState>(
      // The list lets go of a held row when its rows become more or fewer.
      listenWhen: (previous, current) =>
          previous.episodes.length != current.episodes.length,
      listener: (_, _) => _drag.value = null,
      child: Listener(
        onPointerDown: (event) {
          if (_drag.value != null) return;
          _pointer = event.pointer;
          _downY = _pointerY = event.position.dy;
          _downOffset = _scrollController.offset;
        },
        onPointerMove: (event) {
          if (event.pointer != _pointer) return;
          _pointerY = event.position.dy;
          _updateDrag();
        },
        // The list puts the row back without saying so.
        onPointerCancel: (event) {
          if (event.pointer == _pointer) _drag.value = null;
        },
        child: ReorderableListView.builder(
          scrollController: _scrollController,
          buildDefaultDragHandles: false,
          itemExtent: _rowExtent,
          padding: EdgeInsets.only(
            bottom: 8 + MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: episodes.length,
          onReorderStart: (index) => _drag.value = (from: index, to: index),
          // The row settles into place before [onReorderItem], which a row
          // dropped where it was never reaches. [index] counts the row itself,
          // so the place after it is its own too.
          onReorderEnd: (index) {
            final from = _drag.value?.from;
            if (index == from || index - 1 == from) _drag.value = null;
          },
          onReorderItem: (from, to) {
            cubit.move(from, to);
            _drag.value = null;
          },
          proxyDecorator: (child, _, animation) =>
              _DraggedRow(animation: animation, child: child),
          itemBuilder: (context, index) {
            final episode = episodes[index];
            return _EpisodeRow(
              key: ValueKey(episode),
              index: index,
              drag: _drag,
              video: byEpisode[episode],
              settled: widget.settled,
              onRemove: (number) => runDetached(
                _confirmRemove(cubit, episode, number),
                'confirm taking an episode out',
                logName: _logName,
                category: LogCategory.ui,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The row under the finger: raised off the list and slightly tilted.
class _DraggedRow extends StatelessWidget {
  const _DraggedRow({required this.animation, required this.child});

  static const double _inset = 8;
  static const double _tilt = 0.026;

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tilts = !MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final lift = Curves.easeOut.transform(animation.value);
        return Transform.rotate(
          angle: tilts ? _tilt * lift : 0,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: _inset * lift),
            child: Material(
              color: Color.lerp(
                context.vineColors.nav,
                context.vineColors.surfaceContainer,
                lift,
              ),
              borderRadius: BorderRadius.circular(16),
              elevation: 12 * lift,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _EpisodeRow extends StatelessWidget {
  const _EpisodeRow({
    required this.index,
    required this.drag,
    required this.video,
    required this.settled,
    required this.onRemove,
    super.key,
  });

  static const double minHeight = 80;
  static const double _titleHeight = 20;
  static const double _metaHeight = 16;
  static const double _textGap = 4;
  static const double _textMargin = 20;

  /// Every row's height, which the dragged row's place is worked out from:
  /// the design's, or more when the text is larger.
  static double heightOf(BuildContext context) {
    final text = MediaQuery.textScalerOf(
      context,
    ).scale(_titleHeight + _metaHeight);
    final height = text + _textGap + 2 * _textMargin;
    return height < minHeight ? minHeight : height;
  }

  final int index;
  final ValueNotifier<_Drag?> drag;

  /// The episode's video, or null while it loads or when it is gone.
  final VideoEvent? video;
  final bool settled;

  /// Takes the episode out, given its number on screen.
  final ValueChanged<String> onRemove;

  /// The row's episode number while [drag] is under way.
  int _numberIn(_Drag? drag) {
    if (drag == null) return index + 1;
    final (:from, :to) = drag;
    if (index == from) return to + 1;
    if (index > from && index <= to) return index;
    if (index < from && index >= to) return index + 2;
    return index + 1;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<_Drag?>(
      valueListenable: drag,
      builder: (context, drag, _) {
        final number = NumberFormat.decimalPattern(
          context.l10n.localeName,
        ).format(_numberIn(drag));
        return Row(
          children: [
            // The list gives the row itself the actions that move it up and
            // down, so a screen reader has no use for the handle.
            ExcludeSemantics(
              child: ReorderableDragStartListener(
                // Flutter cancels an unfinished drop on the next handle
                // press, even if the second pointer never starts a drag.
                enabled: drag == null,
                index: index,
                child: const _DragHandle(),
              ),
            ),
            Expanded(
              child: _EpisodeInfo(
                number: number,
                video: video,
                settled: settled,
              ),
            ),
            _RemoveButton(
              number: number,
              onPressed: () => onRemove(number),
            ),
          ],
        );
      },
    );
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) => ColoredBox(
    // A painted box, so the whole target takes the pointer.
    color: VineTheme.transparent,
    child: SizedBox(
      width: 48,
      height: double.infinity,
      child: Center(
        child: DivineIcon(
          icon: DivineIconName.dotsSixVertical,
          color: context.vineColors.onSurfaceVariant,
        ),
      ),
    ),
  );
}

class _EpisodeInfo extends StatelessWidget {
  const _EpisodeInfo({
    required this.number,
    required this.video,
    required this.settled,
  });

  final String number;
  final VideoEvent? video;
  final bool settled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final video = this.video;
    final name = video?.displayTitle?.trim() ?? '';
    final meta = video == null
        ? (settled ? l10n.curatedListVideoNotAvailable : '')
        : l10n.seriesEpisodePosted(_postedOn(l10n.localeName, video));
    return Row(
      spacing: 12,
      children: [
        Semantics(
          label: l10n.videoSeriesEpisodeBadgeSemanticLabel(number),
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 24),
            child: Text(
              number,
              textAlign: TextAlign.center,
              style: VineTheme.labelLargeFont(color: colors.onSurfaceVariant),
            ),
          ),
        ),
        _Thumbnail(url: video?.thumbnailUrl),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                name.isEmpty
                    ? l10n.videoSeriesEpisodeBadgeSemanticLabel(number)
                    : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                semanticsLabel: name.isEmpty ? '' : null,
                style: VineTheme.titleSmallFont(color: colors.onSurface),
              ),
              Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: VineTheme.bodySmallFont(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The day [video] came out; its year only when it is not this one.
  static String _postedOn(String locale, VideoEvent video) {
    final date = video.timestamp.toLocal();
    return date.year == DateTime.now().year
        ? DateFormat.MMMd(locale).format(date)
        : DateFormat.yMMMd(locale).format(date);
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.url});

  /// Decodes thumbnails near their drawn size at 3x.
  static const _cacheWidth = 120;

  final String? url;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 40,
          height: 71,
          child: ColoredBox(
            color: context.vineColors.containerLow,
            child: url == null || url.isEmpty
                ? null
                : VineCachedImage(imageUrl: url, memCacheWidth: _cacheWidth),
          ),
        ),
      ),
    );
  }
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.number, required this.onPressed});

  final String number;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    // Its own node: merged into the row, a tap on the row would remove it.
    container: true,
    button: true,
    label: context.l10n.seriesRemoveEpisodeSemanticLabel(number),
    excludeSemantics: true,
    onTap: onPressed,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: SizedBox(
        width: 52,
        height: double.infinity,
        child: Center(
          child: DivineIcon(
            icon: DivineIconName.x,
            size: 20,
            color: context.vineColors.onSurfaceVariant,
          ),
        ),
      ),
    ),
  );
}
