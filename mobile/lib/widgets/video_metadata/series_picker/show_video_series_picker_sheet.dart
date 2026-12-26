// ABOUTME: The "Add to series" sheet a new post's Series field opens: the
// ABOUTME: creator's series and "No series", then a page that names a new one.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_series_picker/new_video_series_form_cubit.dart';
import 'package:openvine/blocs/video_series_picker/video_series_picker_cubit.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_check_button.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_sheet_layout.dart';
import 'package:openvine/widgets/list_picker_row.dart';
import 'package:openvine/widgets/video_metadata/series_picker/new_video_series_form.dart';

/// What the creator confirmed on the series sheet.
final class VideoSeriesPicked {
  const VideoSeriesPicked(this.selection);

  /// The series the post goes out in; null for none.
  final VideoSeriesSelection? selection;
}

/// Shows the sheet that picks the series a new post goes out in, starting at
/// [current]. Returns the pick once a page's check is tapped (the form's
/// check needs a name), and null when the sheet is closed without one.
///
/// A new series named on the sheet gives its episodes [postTags], the post's
/// own tags, until the creator changes them.
///
/// [isScheduled] says the post has a post time: the sheet then leaves out
/// which episode it would become, since other posts can join first.
///
/// The sheet has two pages: the creator's series, and the form that names a
/// new one. Both share the sheet, so New series does not stack a second
/// sheet on top of the first.
///
/// With [newSeries] the post can only go out in a new series, as a 60s
/// recording does: the sheet shows only the form, filled in from
/// [newSeries], and leaving the form closes the sheet.
Future<VideoSeriesPicked?> showVideoSeriesPickerSheet(
  BuildContext context, {
  required VideoSeriesPickerCubit cubit,
  required VideoSeriesSelection? current,
  List<String> postTags = const [],
  bool isScheduled = false,
  NewVideoSeries? newSeries,
}) async {
  cubit.sheetOpened(current, isScheduled: isScheduled);
  if (newSeries != null) cubit.newSeriesOpened();
  final form = NewVideoSeriesFormCubit(
    name: newSeries?.name ?? '',
    description: newSeries?.description ?? '',
    tags: postTags,
  );
  final size = DraggableScrollableController();
  final formOnly = newSeries != null;
  try {
    return await context.showVideoPausingVineBottomSheet<VideoSeriesPicked>(
      title: const _SheetTitle(),
      headerPadding: listInfoSheetHeaderPadding,
      leading: const _LeadingButton(),
      trailing: const _TrailingButton(),
      // The form alone sizes the sheet to itself, as the list info sheets do.
      scrollable: !formOnly,
      expanded: false,
      isScrollControlled: true,
      draggableController: formOnly ? null : size,
      minChildSize: _closingSheetSize,
      contentWrapper: (_, sheet) => MultiBlocProvider(
        providers: [
          BlocProvider<VideoSeriesPickerCubit>.value(value: cubit),
          BlocProvider<NewVideoSeriesFormCubit>.value(value: form),
        ],
        child: _NewSeriesOnly(
          enabled: formOnly,
          child: _BackToSeriesOnPop(
            child: formOnly
                ? sheet
                : _KeepsListHeight(size: size, child: sheet),
          ),
        ),
      ),
      body: formOnly ? const NewVideoSeriesForm.forPicker() : null,
      buildScrollBody: formOnly
          ? null
          : (scrollController) =>
                _SheetPages(scrollController: scrollController, size: size),
    );
  } finally {
    size.dispose();
    await form.close();
  }
}

/// The sheet's smallest size, at which it closes.
///
/// Lower than the sheet's default, so the New series form can fit the sheet
/// to itself on a tall screen without closing it.
const double _closingSheetSize = 0.15;

/// The size at which a drag down closes the list, the sheet's usual minimum.
/// Only the New series form may be shorter.
const double _closingListSheetSize = 0.3;

/// The smallest the New series form makes the sheet, kept clear of
/// [_closingSheetSize].
const double _smallestFormSheetSize = 0.2;

/// Puts the sheet back to the height the list had once it turns from the
/// New series form back to the list, since the form fits the sheet to
/// itself. Also closes the sheet when the list is dragged down to
/// [_closingListSheetSize].
class _KeepsListHeight extends StatefulWidget {
  const _KeepsListHeight({required this.size, required this.child});

  final DraggableScrollableController size;
  final Widget child;

  @override
  State<_KeepsListHeight> createState() => _KeepsListHeightState();
}

class _KeepsListHeightState extends State<_KeepsListHeight> {
  /// The sheet's size when the form opened.
  double? _listSize;

  /// The sheet's size at its last change, to tell a drag down from the list
  /// growing back after a shorter form.
  double? _lastExtent;

  bool _closeLowList(DraggableScrollableNotification notification) {
    final extent = notification.extent;
    final shrinking = extent < (_lastExtent ?? notification.initialExtent);
    _lastExtent = extent;
    if (!shrinking || extent > _closingListSheetSize) return false;
    final onList =
        context.read<VideoSeriesPickerCubit>().state.page ==
        VideoSeriesPickerPage.series;
    if (onList && context.popModalIfMounted()) {
      // Ends a flick here: the sheet's controller is disposed as it closes.
      widget.size.jumpTo(extent);
    }
    return false;
  }

  void _pageChanged(BuildContext context, VideoSeriesPickerState state) {
    final size = widget.size;
    if (!size.isAttached) return;
    switch (state.page) {
      case VideoSeriesPickerPage.newSeries:
        _listSize = size.size;
      case VideoSeriesPickerPage.series:
        final listSize = _listSize;
        if (listSize == null) return;
        if (MediaQuery.disableAnimationsOf(context)) {
          size.jumpTo(listSize);
        } else {
          runDetached(
            size.animateTo(
              listSize,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
            ),
            'restore the series list height',
            logName: 'VideoSeriesPickerSheet',
            category: LogCategory.video,
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<VideoSeriesPickerCubit, VideoSeriesPickerState>(
      listenWhen: (previous, current) => previous.page != current.page,
      listener: _pageChanged,
      child: NotificationListener<DraggableScrollableNotification>(
        onNotification: _closeLowList,
        child: widget.child,
      ),
    );
  }
}

/// The header's title: the sheet's own, or New series on the form.
class _SheetTitle extends StatelessWidget {
  const _SheetTitle();

  @override
  Widget build(BuildContext context) {
    final page = context.select(
      (VideoSeriesPickerCubit cubit) => cubit.state.page,
    );
    return Text(switch (page) {
      VideoSeriesPickerPage.series => context.l10n.videoSeriesPickerTitle,
      VideoSeriesPickerPage.newSeries => context.l10n.videoSeriesNewSeries,
    });
  }
}

/// Whether the sheet only names a new series, with no list of series to go
/// back to.
class _NewSeriesOnly extends InheritedWidget {
  const _NewSeriesOnly({required this.enabled, required super.child});

  final bool enabled;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_NewSeriesOnly>()?.enabled ??
      false;

  @override
  bool updateShouldNotify(_NewSeriesOnly oldWidget) =>
      enabled != oldWidget.enabled;
}

/// The header's leading button: closes the sheet from the list of series,
/// and goes back to that list from the New series form, unless the form is
/// all the sheet shows.
class _LeadingButton extends StatelessWidget {
  const _LeadingButton();

  @override
  Widget build(BuildContext context) {
    final onForm = context.select(
      (VideoSeriesPickerCubit cubit) =>
          cubit.state.page == VideoSeriesPickerPage.newSeries,
    );
    if (!onForm || _NewSeriesOnly.of(context)) {
      return DivineIconButton(
        icon: DivineIconName.x,
        type: DivineIconButtonType.secondary,
        size: DivineIconButtonSize.small,
        semanticLabel: context.l10n.commonClose,
        onPressed: () => context.popModalIfMounted(),
      );
    }
    return DivineIconButton(
      icon: DivineIconName.caretLeft,
      type: DivineIconButtonType.secondary,
      size: DivineIconButtonSize.small,
      semanticLabel: context.l10n.commonBack,
      onPressed: () => context.read<VideoSeriesPickerCubit>().newSeriesClosed(),
    );
  }
}

/// The header's check for the page showing.
class _TrailingButton extends StatelessWidget {
  const _TrailingButton();

  @override
  Widget build(BuildContext context) {
    final page = context.select(
      (VideoSeriesPickerCubit cubit) => cubit.state.page,
    );
    return switch (page) {
      VideoSeriesPickerPage.series => const _ConfirmButton(),
      VideoSeriesPickerPage.newSeries => const _CreateButton(),
    };
  }
}

/// Confirms the pick made on the list of series.
class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton();

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<VideoSeriesPickerCubit>();
    final pick = cubit.state.pick;
    return ListInfoCheckButton(
      semanticLabel: context.l10n.listDone,
      isSaving: false,
      onPressed: pick == null && cubit.publishedEpisode != null
          ? null
          : () => context.popModalIfMounted(VideoSeriesPicked(pick)),
    );
  }
}

/// Picks the series the New series form names, once it has a name. Nothing
/// is created until the caller confirms the action.
class _CreateButton extends StatelessWidget {
  const _CreateButton();

  @override
  Widget build(BuildContext context) {
    final series = context.select(
      (NewVideoSeriesFormCubit form) => form.series,
    );
    return ListInfoCheckButton(
      semanticLabel: context.l10n.listDone,
      isSaving: false,
      onPressed: series == null
          ? null
          : () => context.popModalIfMounted(VideoSeriesPicked(series)),
    );
  }
}

/// Sends a back gesture on the New series form to the list of series rather
/// than closing the sheet, unless the form is all the sheet shows.
class _BackToSeriesOnPop extends StatelessWidget {
  const _BackToSeriesOnPop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final onForm = context.select(
      (VideoSeriesPickerCubit cubit) =>
          cubit.state.page == VideoSeriesPickerPage.newSeries,
    );
    return PopScope(
      canPop: !onForm || _NewSeriesOnly.of(context),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.read<VideoSeriesPickerCubit>().newSeriesClosed();
      },
      child: child,
    );
  }
}

/// The sheet's two pages, at the sheet's full height.
class _SheetPages extends StatelessWidget {
  const _SheetPages({required this.scrollController, required this.size});

  final ScrollController scrollController;
  final DraggableScrollableController size;

  @override
  Widget build(BuildContext context) {
    final page = context.select(
      (VideoSeriesPickerCubit cubit) => cubit.state.page,
    );
    final onList = page == VideoSeriesPickerPage.series;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Only the list drags the sheet. It stays laid out, hidden, under
        // the form: the sheet can only be resized while something holds
        // its scroll controller, and the list keeps where it was scrolled.
        Visibility(
          visible: onList,
          maintainState: true,
          child: _SeriesPage(scrollController: scrollController),
        ),
        AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          child: onList
              ? const SizedBox.shrink()
              : _FormFittedSheet(
                  key: const ValueKey(VideoSeriesPickerPage.newSeries),
                  size: size,
                ),
        ),
      ],
    );
  }
}

/// The New series form on the sheet that lists the series: keeps the sheet
/// as tall as the form's fields, and the keyboard while it shows, so the
/// fields stay above the keyboard and no gap opens below them once it
/// closes.
class _FormFittedSheet extends StatefulWidget {
  const _FormFittedSheet({required this.size, super.key});

  final DraggableScrollableController size;

  @override
  State<_FormFittedSheet> createState() => _FormFittedSheetState();
}

class _FormFittedSheetState extends State<_FormFittedSheet> {
  final _fields = ScrollController();

  /// The height the sheet gives the form, as of its last layout.
  double _available = 0;

  /// The keyboard and the system bar below the fields.
  double _below = 0;

  bool _fitScheduled = false;

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  void _scheduleFit() {
    if (_fitScheduled) return;
    _fitScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fitScheduled = false;
      _fit();
    });
  }

  void _fit() {
    final size = widget.size;
    if (!mounted || !size.isAttached || !_fields.hasClients) return;
    // The form fading out after Back leaves the list its own height.
    final onForm =
        context.read<VideoSeriesPickerCubit>().state.page ==
        VideoSeriesPickerPage.newSeries;
    if (!onForm) return;
    final fields = _fields.position;
    if (!fields.hasViewportDimension || !fields.hasContentDimensions) return;
    final header = size.pixels - _available;
    final fieldsHeight = fields.viewportDimension + fields.maxScrollExtent;
    final wanted = header + fieldsHeight + _below;
    if ((wanted - size.pixels).abs() < 1) return;
    size.jumpTo(size.pixelsToSize(wanted).clamp(_smallestFormSheetSize, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    _below =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.paddingOf(context).bottom;
    // Follows the keyboard as it opens and closes, frame by frame.
    _scheduleFit();
    return LayoutBuilder(
      builder: (context, constraints) {
        _available = constraints.maxHeight;
        _scheduleFit();
        return NotificationListener<ScrollMetricsNotification>(
          // The description grows a line at a time as it is typed.
          onNotification: (_) {
            _scheduleFit();
            return false;
          },
          child: Align(
            alignment: Alignment.topCenter,
            child: SafeArea(
              top: false,
              child: NewVideoSeriesForm.forPicker(
                scrollController: _fields,
                footer:
                    context.read<VideoSeriesPickerCubit>().publishedEpisode ==
                        null
                    ? null
                    : Text(
                        context.l10n.librarySeriesVisibility,
                        style: VineTheme.bodyMediumFont(
                          color: context.vineColors.onSurfaceVariant,
                        ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The list of series, with New series pinned at the bottom.
class _SeriesPage extends StatelessWidget {
  const _SeriesPage({required this.scrollController});

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: _SeriesRows(scrollController: scrollController)),
        // The sheet's own footer would stay on the form too, so the list
        // draws the same divider and footer itself.
        Divider(height: 2, color: context.vineColors.surfaceContainer),
        const VineKeyboardAwareFooter(
          includeSafeArea: true,
          child: _NewSeriesButton(),
        ),
      ],
    );
  }
}

/// Turns the sheet to the New series form.
class _NewSeriesButton extends StatelessWidget {
  const _NewSeriesButton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: DivineButton(
        label: context.l10n.videoSeriesNewSeries,
        type: DivineButtonType.secondary,
        leadingIcon: DivineIconName.plus,
        expanded: true,
        onPressed: () =>
            context.read<VideoSeriesPickerCubit>().newSeriesOpened(),
      ),
    );
  }
}

class _SeriesRows extends ConsumerWidget {
  const _SeriesRows({required this.scrollController});

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final series = context.select(
      (VideoSeriesPickerCubit cubit) => cubit.state.series,
    );
    final pick = context.select(
      (VideoSeriesPickerCubit cubit) => cubit.state.pick,
    );
    final episode = context.read<VideoSeriesPickerCubit>().publishedEpisode;
    // A partially completed move can leave the video in two series. Let the
    // creator choose which one to keep and finish removing it from the other.
    final held = {
      if (episode != null)
        for (final list in series)
          list.authorScopedId: ?list.episodeNumberOf(episode),
    };
    final hydration = ref.watch(myListsWithThumbnailsProvider);
    final thumbnailsById = {
      if (hydration case AsyncData(isLoading: false, :final value))
        for (final list in value)
          if (list.thumbnailUrls.isNotEmpty)
            list.authorScopedId: list.thumbnailUrls,
    };
    // The sheet's own surface sits above the modal's Material, so the rows
    // need a transparent one of their own for their ink to show.
    return Material(
      type: MaterialType.transparency,
      child: ListView(
        controller: scrollController,
        padding: EdgeInsets.zero,
        children: [
          if (pick case final NewVideoSeries requested)
            _RequestedSeriesRow(requested: requested),
          for (final list in series)
            _SeriesRow(
              series: list,
              existingNumber: held[list.authorScopedId],
              canPick:
                  held.length != 1 || !held.containsKey(list.authorScopedId),
              thumbnailUrls: thumbnailsById[list.authorScopedId] ?? const [],
              thumbnailsPending: hydration.isLoading,
            ),
          if (episode == null) _NoSeriesRow(isSelected: pick == null),
        ],
      ),
    );
  }
}

/// One of the creator's series, with how many episodes it has and, unless the
/// post is scheduled, which one it becomes.
class _SeriesRow extends StatelessWidget {
  const _SeriesRow({
    required this.series,
    required this.existingNumber,
    required this.canPick,
    required this.thumbnailUrls,
    required this.thumbnailsPending,
  });

  final CuratedList series;
  final int? existingNumber;
  final bool canPick;
  final List<String> thumbnailUrls;
  final bool thumbnailsPending;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final coordinate = VideoSeriesPickerState.coordinateOf(series);
    final isSelected = context.select(
      (VideoSeriesPickerCubit cubit) => switch (cubit.state.pick) {
        ExistingVideoSeries(coordinate: final picked) => picked == coordinate,
        _ => false,
      },
    );
    final isScheduled = context.select(
      (VideoSeriesPickerCubit cubit) => cubit.state.isScheduled,
    );
    final number = NumberFormat.decimalPattern(l10n.localeName);
    final next = number.format(VideoSeriesPickerState.nextEpisodeIn(series));
    final episodes = l10n.videoSeriesPickerEpisodeCount(
      series.seriesEpisodes.length,
    );
    return ListPickerRow(
      media: DivineListMedia.videos(
        placeholderSeed: series.id,
        thumbnailUrls: thumbnailUrls,
        videoCount: series.videoEventIds.length,
        pending: thumbnailsPending,
        showCount: false,
      ),
      title: series.name,
      // Which episode the post becomes is the point of the row, so it wraps
      // rather than being cut short beside the list's media.
      metaMaxLines: 2,
      meta: existingNumber != null
          ? '$episodes · ${l10n.videoSeriesEpisodeBadge(number.format(existingNumber))}'
          : isScheduled
          ? episodes
          : isSelected
          ? '$episodes · ${l10n.videoSeriesPickerBecomesEpisode(next)}'
          : '$episodes · ${l10n.videoSeriesPickerWouldBeEpisode(next)}',
      isSelected: isSelected,
      onTap: !canPick
          ? null
          : () => context.read<VideoSeriesPickerCubit>().picked(
              ExistingVideoSeries(coordinate, name: series.name),
            ),
    );
  }
}

/// The new series the post asked for, which is created when the post goes
/// out. Shown while it is the pick, so reopening the sheet keeps it.
class _RequestedSeriesRow extends StatelessWidget {
  const _RequestedSeriesRow({required this.requested});

  final NewVideoSeries requested;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isScheduled = context.select(
      (VideoSeriesPickerCubit cubit) => cubit.state.isScheduled,
    );
    final first = NumberFormat.decimalPattern(l10n.localeName).format(1);
    return ListPickerRow(
      media: const DivineListMedia.videos(
        placeholderSeed: '',
        thumbnailUrls: [],
        videoCount: 0,
        showCount: false,
      ),
      title: requested.name,
      metaMaxLines: 2,
      meta: isScheduled
          ? l10n.videoSeriesNewSeries
          : '${l10n.videoSeriesNewSeries} · '
                '${l10n.videoSeriesPickerBecomesEpisode(first)}',
      isSelected: true,
      onTap: () => context.read<VideoSeriesPickerCubit>().picked(requested),
    );
  }
}

/// Posts the video on its own, in no series.
class _NoSeriesRow extends StatelessWidget {
  const _NoSeriesRow({required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Semantics(
      checked: isSelected,
      button: true,
      child: InkWell(
        onTap: () => context.read<VideoSeriesPickerCubit>().picked(null),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.outlineDisabled)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              spacing: 16,
              children: [
                Expanded(
                  child: Text(
                    context.l10n.videoSeriesPickerNoSeries,
                    style: VineTheme.titleMediumFont(color: colors.onSurface),
                  ),
                ),
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: DivineIcon.scaleSize(context, 24),
                    child: isSelected
                        ? DivineIcon(
                            icon: DivineIconName.check,
                            color: colors.accentPositive,
                          )
                        : null,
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
