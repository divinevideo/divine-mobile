// ABOUTME: Adds a video from its owner's menu to an existing or new series.
// ABOUTME: Confirms moves before publishing even the new series itself.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_episode_picker/series_episode_picker_cubit.dart';
import 'package:openvine/blocs/video_series_picker/video_series_picker_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/curated_list_editor_session_provider.dart';
import 'package:openvine/providers/overlay_visibility_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/widgets/series/confirm_episode_move.dart';
import 'package:openvine/widgets/video_metadata/series_picker/show_video_series_picker_sheet.dart';
import 'package:unified_logger/unified_logger.dart';

/// Pick a destination and add [video] using the same guarded move as the
/// multi-video picker. Keep the account's lists alive until publication ends.
Future<void> addPublishedVideoToSeries(
  BuildContext context,
  VideoEvent video, {
  required bool Function() isCurrentVideo,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final session = container.read(curatedListEditorSessionProvider);
  final episode = video.addressableId;
  bool canPost() =>
      session.currentOwnerPubkey == video.pubkey &&
      container.read(canPostIntoSeriesProvider);
  if (episode == null || !canPost()) return;

  // The feed reuses the menu across videos. Loading lists can outlive
  // either this video or the route where the creator opened the menu.
  bool stillShowing() =>
      isCurrentVideo() && ModalRoute.isCurrentOf(context) == true;

  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  void report(String message, {bool error = true}) {
    if (messenger.mounted && session.currentOwnerPubkey == video.pubkey) {
      messenger.showSnackBar(
        DivineSnackbarContainer.snackBar(message, error: error),
      );
    }
  }

  final lists = container.listen(curatedListsStateProvider, (_, _) {});
  final overlay = container.read(overlayVisibilityProvider.notifier);
  final owner = Object();
  // Hold playback across the transition from the picker to the move prompt.
  overlay.setBottomSheetOpenForOwner(owner, isOpen: true);
  try {
    await container.read(curatedListsStateProvider.future);
    if (!context.mounted || !stillShowing() || !canPost()) return;
    final service = session.service;
    if (service == null || !service.isCurrentSession) {
      report(l10n.listErrorLoading);
      return;
    }
    final picker = VideoSeriesPickerCubit(
      service: service,
      ownerPubkey: video.pubkey,
      publishedEpisode: episode,
    );
    final VideoSeriesSelection? selection;
    CuratedList? destination;
    try {
      final picked = await showVideoSeriesPickerSheet(
        context,
        cubit: picker,
        current: null,
      );
      selection = picked?.selection;
      if (selection case ExistingVideoSeries(:final coordinate)) {
        destination = picker.state.seriesAt(coordinate);
      }
    } finally {
      await picker.close();
    }
    if (selection == null ||
        !context.mounted ||
        !stillShowing() ||
        !canPost() ||
        !service.isCurrentSession) {
      return;
    }
    if (selection is ExistingVideoSeries && destination == null) {
      report(l10n.seriesAddEpisodesFailure(1));
      return;
    }
    final sources = SeriesEpisodePickerCubit.seriesContaining(
      video,
      service.lists,
    )..remove(destination?.authorScopedId);
    if (sources.isNotEmpty) {
      if (!await confirmEpisodeMove(context, 1) ||
          !context.mounted ||
          !stillShowing() ||
          !canPost() ||
          !service.isCurrentSession) {
        return;
      }
    }

    if (overlay.isMounted) {
      overlay.setBottomSheetOpenForOwner(owner, isOpen: false);
    }
    if (selection case NewVideoSeries(:final name, :final description)) {
      final result = await service.createSeries(name, description: description);
      if (result is! SeriesCreated) {
        report(l10n.videoSeriesNotCreated);
        return;
      }
      destination = result.series;
    }
    if (!service.isCurrentSession || !canPost()) return;
    if (destination == null ||
        destination.pubkey != video.pubkey ||
        !destination.isSeries ||
        !destination.isPublic ||
        !service.isOwnedList(destination.authorScopedId)) {
      report(l10n.seriesAddEpisodesFailure(1));
      return;
    }
    final episodes = SeriesEpisodePickerCubit(
      service: service,
      tagPublisher: container.read(videoSeriesTagPublisherProvider),
      seriesId: destination.authorScopedId,
    )..toggle(video);
    try {
      await episodes.addSelected(
        confirmedMoves: {if (sources.isNotEmpty) episode: sources},
      );
      if (episodes.state.status == SeriesEpisodePickerStatus.success) {
        report(l10n.seriesAddEpisodesSuccess(1), error: false);
      } else {
        report(l10n.seriesAddEpisodesFailure(1));
      }
    } finally {
      await episodes.close();
    }
  } on Object catch (error, stackTrace) {
    Log.error(
      'Could not add video to series',
      name: 'FeedSettingsMenu',
      category: LogCategory.ui,
      error: error,
      stackTrace: stackTrace,
    );
    report(l10n.seriesAddEpisodesFailure(1));
  } finally {
    if (overlay.isMounted) {
      overlay.setBottomSheetOpenForOwner(owner, isOpen: false);
    }
    lists.close();
  }
}
