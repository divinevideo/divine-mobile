// ABOUTME: The Series field of a new post: which of the creator's series it
// ABOUTME: goes out in, and the episode it becomes if it goes out now (#8105).

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_picker/video_series_picker_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/curated_list_editor_session_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/video_metadata/series_picker/show_video_series_picker_sheet.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_selection_tile.dart';

/// The Series field of a new post. Tapping it opens the sheet that picks one
/// of the creator's series, "No series", or a new one. Picking a series
/// fills in the tags it gives every new episode.
class VideoMetadataSeriesSelector extends ConsumerWidget {
  /// Creates the Series field.
  const VideoMetadataSeriesSelector({super.key});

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
    return BlocProvider<VideoSeriesPickerCubit>(
      key: ValueKey((service, owner)),
      create: (_) => VideoSeriesPickerCubit(
        service: service,
        ownerPubkey: owner,
      ),
      child: const _SeriesTile(),
    );
  }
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
      // A series tag also in the caption is now the creator's own.
      postTags:
          ref.read(isFeatureEnabledProvider(FeatureFlag.seriesEpisodeTags))
          ? [...post.tags.difference(post.inheritedOnlyTags)]
          : const [],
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
      onTap: () => _pick(context, ref),
      semanticsLabel: l10n.videoMetadataSelectSeriesSemanticLabel,
      labelText: l10n.videoMetadataSeriesLabel,
      value: value,
    );
  }
}
