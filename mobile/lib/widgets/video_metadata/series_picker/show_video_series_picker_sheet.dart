// ABOUTME: The "Add to series" sheet a new post's Series field opens: the
// ABOUTME: creator's series, "No series", and a button to start a new one.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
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
import 'package:openvine/widgets/video_metadata/series_picker/new_video_series_sheet.dart';

/// What the creator confirmed on the series sheet.
final class VideoSeriesPicked {
  const VideoSeriesPicked(this.selection);

  /// The series the post goes out in; null for none.
  final VideoSeriesSelection? selection;
}

/// Shows the sheet that picks the series a new post goes out in, starting at
/// [current]. Returns the pick once its check is tapped, or once a new series
/// is named, and null when the sheet is closed without one.
Future<VideoSeriesPicked?> showVideoSeriesPickerSheet(
  BuildContext context, {
  required VideoSeriesPickerCubit cubit,
  required VideoSeriesSelection? current,
}) {
  cubit.sheetOpened(current);
  final bodyKey = GlobalKey();
  return context.showVideoPausingVineBottomSheet<VideoSeriesPicked>(
    title: Text(context.l10n.videoSeriesPickerTitle),
    headerPadding: listInfoSheetHeaderPadding,
    headerLeadingAction: DivineIconButton(
      icon: DivineIconName.x,
      type: DivineIconButtonType.secondary,
      size: DivineIconButtonSize.small,
      semanticLabel: context.l10n.commonClose,
      // The body's context belongs to the sheet's own route, so the pop is
      // skipped once that route is already on its way out.
      onPressed: () => bodyKey.currentContext?.popModalIfMounted(),
    ),
    trailing: const _ConfirmButton(),
    contentWrapper: (_, sheet) =>
        BlocProvider<VideoSeriesPickerCubit>.value(value: cubit, child: sheet),
    buildScrollBody: (scrollController) =>
        _SeriesRows(key: bodyKey, scrollController: scrollController),
    bottomInput: const _NewSeriesButton(),
  );
}

/// The header's check: confirms the pick.
class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton();

  @override
  Widget build(BuildContext context) {
    return ListInfoCheckButton(
      semanticLabel: context.l10n.listDone,
      isSaving: false,
      onPressed: () => context.popModalIfMounted(
        VideoSeriesPicked(context.read<VideoSeriesPickerCubit>().state.pick),
      ),
    );
  }
}

/// Opens the New series form and confirms the series it names.
class _NewSeriesButton extends StatelessWidget {
  const _NewSeriesButton();

  Future<void> _create(BuildContext context) async {
    final created = await showNewVideoSeriesSheet(context);
    if (created == null || !context.mounted) return;
    context.popModalIfMounted(VideoSeriesPicked(created));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: DivineButton(
        label: context.l10n.videoSeriesNewSeries,
        type: DivineButtonType.secondary,
        leadingIcon: DivineIconName.plus,
        expanded: true,
        onPressed: () => runDetached(
          _create(context),
          'open the New series form',
          logName: 'VideoSeriesPickerSheet',
          category: LogCategory.ui,
        ),
      ),
    );
  }
}

class _SeriesRows extends ConsumerWidget {
  const _SeriesRows({required this.scrollController, super.key});

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final series = context.select(
      (VideoSeriesPickerCubit cubit) => cubit.state.series,
    );
    final pick = context.select(
      (VideoSeriesPickerCubit cubit) => cubit.state.pick,
    );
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
              thumbnailUrls: thumbnailsById[list.authorScopedId] ?? const [],
              thumbnailsPending: hydration.isLoading,
            ),
          _NoSeriesRow(isSelected: pick == null),
        ],
      ),
    );
  }
}

/// One of the creator's series, with how many episodes it has and which one
/// the post becomes.
class _SeriesRow extends StatelessWidget {
  const _SeriesRow({
    required this.series,
    required this.thumbnailUrls,
    required this.thumbnailsPending,
  });

  final CuratedList series;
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
    final number = NumberFormat.decimalPattern(l10n.localeName);
    final next = number.format(VideoSeriesPickerState.nextEpisodeIn(series));
    final episodes = l10n.videoSeriesPickerEpisodeCount(
      series.seriesEpisodes.length,
    );
    return ListPickerRow(
      media: DivineListMedia.videos(
        thumbnailUrls: thumbnailUrls,
        videoCount: series.videoEventIds.length,
        pending: thumbnailsPending,
        showCount: false,
      ),
      title: series.name,
      // Which episode the post becomes is the point of the row, so it wraps
      // rather than being cut short beside the list's media.
      metaMaxLines: 2,
      meta: isSelected
          ? '$episodes · ${l10n.videoSeriesPickerBecomesEpisode(next)}'
          : '$episodes · ${l10n.videoSeriesPickerWouldBeEpisode(next)}',
      isSelected: isSelected,
      onTap: () => context.read<VideoSeriesPickerCubit>().picked(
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
    final first = NumberFormat.decimalPattern(l10n.localeName).format(1);
    return ListPickerRow(
      media: const DivineListMedia.videos(
        thumbnailUrls: [],
        videoCount: 0,
        showCount: false,
      ),
      title: requested.name,
      metaMaxLines: 2,
      meta:
          '${l10n.videoSeriesNewSeries} · '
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
