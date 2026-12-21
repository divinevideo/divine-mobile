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
/// sheet on top of the first. The form grows the sheet to its largest size,
/// since its name field raises the keyboard at once.
Future<VideoSeriesPicked?> showVideoSeriesPickerSheet(
  BuildContext context, {
  required VideoSeriesPickerCubit cubit,
  required VideoSeriesSelection? current,
  List<String> postTags = const [],
  bool isScheduled = false,
}) async {
  cubit.sheetOpened(current, isScheduled: isScheduled);
  final form = NewVideoSeriesFormCubit(tags: postTags);
  final sheetSize = DraggableScrollableController();
  try {
    return await context.showVideoPausingVineBottomSheet<VideoSeriesPicked>(
      title: const _SheetTitle(),
      headerPadding: listInfoSheetHeaderPadding,
      leading: const _LeadingButton(),
      trailing: const _TrailingButton(),
      draggableController: sheetSize,
      contentWrapper: (_, sheet) => MultiBlocProvider(
        providers: [
          BlocProvider<VideoSeriesPickerCubit>.value(value: cubit),
          BlocProvider<NewVideoSeriesFormCubit>.value(value: form),
        ],
        child: BlocListener<VideoSeriesPickerCubit, VideoSeriesPickerState>(
          listenWhen: (previous, current) =>
              previous.page != current.page &&
              current.page == VideoSeriesPickerPage.newSeries,
          listener: (_, _) => _growForForm(sheetSize),
          child: _BackToSeriesOnPop(child: sheet),
        ),
      ),
      buildScrollBody: (scrollController) =>
          _SheetPages(scrollController: scrollController),
    );
  } finally {
    await form.close();
    sheetSize.dispose();
  }
}

/// How much of the screen the sheet takes on the New series form: its
/// largest size. The keyboard covers the lower part of the screen, so a
/// smaller sheet would leave the form under it.
const double _formSize = 0.9;

/// Grows the sheet for the form. It runs as the form is asked for, while the
/// list that keeps the sheet's controller attached is still on screen: once
/// the form replaces it, nothing can resize the sheet.
void _growForForm(DraggableScrollableController sheetSize) {
  if (sheetSize.isAttached && sheetSize.size < _formSize) {
    sheetSize.jumpTo(_formSize);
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

/// The header's leading button: closes the sheet from the list of series,
/// and goes back to that list from the New series form.
class _LeadingButton extends StatelessWidget {
  const _LeadingButton();

  @override
  Widget build(BuildContext context) {
    final page = context.select(
      (VideoSeriesPickerCubit cubit) => cubit.state.page,
    );
    return switch (page) {
      VideoSeriesPickerPage.series => DivineIconButton(
        icon: DivineIconName.x,
        type: DivineIconButtonType.secondary,
        size: DivineIconButtonSize.small,
        semanticLabel: context.l10n.commonClose,
        onPressed: () => context.popModalIfMounted(),
      ),
      VideoSeriesPickerPage.newSeries => DivineIconButton(
        icon: DivineIconName.caretLeft,
        type: DivineIconButtonType.secondary,
        size: DivineIconButtonSize.small,
        semanticLabel: context.l10n.commonBack,
        onPressed: () =>
            context.read<VideoSeriesPickerCubit>().newSeriesClosed(),
      ),
    };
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
/// than closing the sheet.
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
      canPop: !onForm,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.read<VideoSeriesPickerCubit>().newSeriesClosed();
      },
      child: child,
    );
  }
}

/// The sheet's two pages, at the sheet's full height.
class _SheetPages extends StatelessWidget {
  const _SheetPages({required this.scrollController});

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final page = context.select(
      (VideoSeriesPickerCubit cubit) => cubit.state.page,
    );
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      child: switch (page) {
        // Only the list drags the sheet: the two pages overlap while one
        // fades into the other, and a scroll controller serves one view.
        VideoSeriesPickerPage.series => _SeriesPage(
          key: const ValueKey(VideoSeriesPickerPage.series),
          scrollController: scrollController,
        ),
        // The form ends at the keyboard rather than running behind it, so
        // the field being typed in is scrolled into view above it.
        VideoSeriesPickerPage.newSeries => Padding(
          key: const ValueKey(VideoSeriesPickerPage.newSeries),
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: NewVideoSeriesForm(
            footer:
                context.read<VideoSeriesPickerCubit>().publishedEpisode == null
                ? null
                : Text(
                    context.l10n.librarySeriesVisibility,
                    style: VineTheme.bodyMediumFont(
                      color: context.vineColors.onSurfaceVariant,
                    ),
                  ),
          ),
        ),
      },
    );
  }
}

/// The list of series, with New series pinned at the bottom.
class _SeriesPage extends StatelessWidget {
  const _SeriesPage({required this.scrollController, super.key});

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
