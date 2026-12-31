// ABOUTME: The Series field of a new post: which of the creator's series it
// ABOUTME: goes out in, and the episode it becomes if it goes out now (#8105).

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_picker/video_series_picker_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/curated_list_editor_session_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/video_metadata/series_picker/show_video_series_picker_sheet.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_selection_tile.dart';

/// The Series field of a new post. Tapping it opens the sheet that picks one
/// of the creator's series, "No series", or a new one. Picking a series
/// fills in the tags it gives every new episode.
///
/// A 60s recording always goes out in a new series, one episode per part,
/// so for one the field only names that series.
class VideoMetadataSeriesSelector extends ConsumerWidget {
  /// Creates the Series field, for part [seriesPartIndex] of a 60s
  /// recording.
  const VideoMetadataSeriesSelector({this.seriesPartIndex = 0, super.key});

  /// The part of a 60s recording the form edits, whose episode the field
  /// shows.
  final int seriesPartIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watching the lists also keeps them loaded while the post is written,
    // so a series is ready to add the post to once it goes out.
    ref.watch(
      curatedListsStateProvider.select(
        (lists) => lists.hasValue && !lists.isLoading && !lists.hasError,
      ),
    );
    final session = ref.watch(curatedListEditorSessionProvider);
    // Keyed on the account's service, not on its lists being loaded: the
    // cubit follows the service as they load, and a new cubit would close
    // the one an open sheet is using.
    final service = session.service;
    final owner = session.currentOwnerPubkey;
    final postsAsSeries = ref.watch(
      clipManagerProvider.select((state) => state.postsAsSeries),
    );
    return BlocProvider<VideoSeriesPickerCubit>(
      key: ValueKey((service, owner)),
      create: (_) => VideoSeriesPickerCubit(
        service: service,
        ownerPubkey: owner,
      ),
      child: postsAsSeries
          ? _NewSeriesTile(seriesPartIndex: seriesPartIndex)
          : const _SeriesTile(),
    );
  }
}

/// The Series field of a 60s recording: the new series its parts go out in,
/// named after part 1's title until the creator names it, and the episode
/// the open part becomes.
///
/// Once an earlier try at posting created the series, the field only shows
/// it: its episodes go on in that series, and naming it again would start
/// another.
class _NewSeriesTile extends ConsumerWidget {
  const _NewSeriesTile({required this.seriesPartIndex});

  final int seriesPartIndex;

  Future<void> _name(
    BuildContext context,
    WidgetRef ref,
    NewVideoSeries series,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final notifier = ref.read(videoEditorProvider.notifier);
    final current = ref.read(videoEditorProvider).seriesSelection;
    final picked = await showVideoSeriesPickerSheet(
      context,
      cubit: context.read<VideoSeriesPickerCubit>(),
      current: current,
      newSeries: series,
      // Preserve saved defaults even when the tags field is hidden.
      postTags: current is NewVideoSeries ? current.tags : _episodeTags(ref),
    );
    if (picked == null || !context.mounted) return;
    final selection = picked.selection;
    if (current is NewVideoSeries &&
        selection is NewVideoSeries &&
        listEquals(current.tags, selection.tags)) {
      // A rename must not reapply defaults the creator removed from the post.
      notifier.setSeriesSelection(selection);
      return;
    }
    await notifier.pickSeries(selection);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selection = ref.watch(
      videoEditorProvider.select((state) => state.seriesSelection),
    );
    final title = ref.watch(videoEditorProvider.select((state) => state.title));
    final series = switch (selection) {
      final NewVideoSeries series => series,
      // Created by an earlier try at posting the recording.
      ExistingVideoSeries(:final name) => NewVideoSeries(
        name: name ?? l10n.videoMetadataSeriesUnnamed,
      ),
      null => NewVideoSeries.forRecording(
        title,
        untitled: l10n.videoSeriesNewSeries,
      ),
    };
    final episode = NumberFormat.decimalPattern(
      l10n.localeName,
    ).format(seriesPartIndex + 1);
    return VideoMetadataSelectionTile(
      icon: .queue,
      onTap: selection is ExistingVideoSeries
          ? null
          : () => _name(context, ref, series),
      semanticsLabel: l10n.videoMetadataSelectSeriesSemanticLabel,
      labelText: l10n.videoMetadataSeriesLabel,
      value: l10n.videoMetadataSeriesValue(series.name, episode),
    );
  }
}

/// Seed a new series with the creator's own post tags.
List<String> _episodeTags(WidgetRef ref) {
  if (!ref.read(isFeatureEnabledProvider(FeatureFlag.seriesEpisodeTags))) {
    return const [];
  }
  final post = ref.read(videoEditorProvider);
  // A series tag also in the caption is now the creator's own.
  return [...post.tags.difference(post.inheritedOnlyTags)];
}

class _SeriesTile extends ConsumerWidget {
  const _SeriesTile();

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final notifier = ref.read(videoEditorProvider.notifier);
    final post = ref.read(videoEditorProvider);
    final picked = await showVideoSeriesPickerSheet(
      context,
      cubit: context.read<VideoSeriesPickerCubit>(),
      current: post.seriesSelection,
      postTags: _episodeTags(ref),
      isScheduled: post.scheduledAt != null,
    );
    if (picked == null || !context.mounted) return;
    await notifier.pickSeries(picked.selection);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selection = ref.watch(
      videoEditorProvider.select((state) => state.seriesSelection),
    );
    final isScheduled = ref.watch(
      videoEditorProvider.select((state) => state.scheduledAt != null),
    );
    final postAs = context.select(
      (VideoSeriesPickerCubit cubit) => cubit.state.postAs(selection),
    );
    final value = switch (postAs) {
      null => l10n.videoMetadataSeriesNone,
      // Other posts can join the series before a scheduled one goes live, so
      // any number would be a guess.
      (:final name, episode: _) when isScheduled =>
        name ?? l10n.videoMetadataSeriesUnnamed,
      (:final name, :final episode) => l10n.videoMetadataSeriesValue(
        name ?? l10n.videoMetadataSeriesUnnamed,
        NumberFormat.decimalPattern(l10n.localeName).format(episode),
      ),
    };
    return VideoMetadataSelectionTile(
      icon: .queue,
      onTap: () => _pick(context, ref),
      semanticsLabel: l10n.videoMetadataSelectSeriesSemanticLabel,
      labelText: l10n.videoMetadataSeriesLabel,
      value: value,
    );
  }
}
