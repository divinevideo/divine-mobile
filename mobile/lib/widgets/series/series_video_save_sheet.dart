// ABOUTME: Sheets that save a creator's series to the gallery as one video:
// ABOUTME: the choice of watermark or the editor, the progress, its outcome.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_video_save/series_video_save_cubit.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/series_video_save_provider.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/share_sheet.dart';
import 'package:openvine/utils/watermark_text_resolver.dart';
import 'package:openvine/widgets/list_owner_action_tile.dart';
import 'package:openvine/widgets/retry_after_settings_on_resume.dart';
import 'package:openvine/widgets/series/series_video_edit_sheet.dart';
import 'package:openvine/widgets/series/series_video_parts.dart';

const _logName = 'SeriesVideoSaveSheet';

/// What the one video of a series can become.
enum _SeriesVideoAction { save, saveWithWatermark, edit }

/// What the creator chose, with the episodes on offer at that moment.
typedef _SeriesVideoChoice = ({
  List<VideoEvent> episodes,
  _SeriesVideoAction action,
});

/// Lets the creator save their [series] to the gallery as one video, with or
/// without the Divine watermark, and shows the progress until it is there.
/// They can also open that video in the editor first, which saves it itself.
///
/// [listId] is the id the series' videos are read under.
Future<void> showSeriesVideoSaveSheet(
  BuildContext context,
  WidgetRef ref, {
  required CuratedList series,
  required String listId,
}) async {
  final choice = await VineBottomSheet.show<_SeriesVideoChoice>(
    context: context,
    scrollable: false,
    contentTitle: context.l10n.seriesSaveVideoAction,
    children: [
      _SeriesVideoOptions(
        listId: listId,
        episodeCount: series.seriesEpisodes.length,
      ),
    ],
  );
  if (choice == null || !context.mounted) return;
  if (choice.action == _SeriesVideoAction.edit) {
    return openSeriesInVideoEditor(
      context,
      ref,
      episodes: choice.episodes,
      title: series.name,
    );
  }
  await VineBottomSheet.show<void>(
    context: context,
    scrollable: false,
    showHeader: false,
    // A stray swipe or tap would throw away a save that takes a while. Its
    // Cancel button and the system's back gesture still stop it.
    isDismissible: false,
    enableDrag: false,
    children: [
      _SeriesVideoSaveSheet(
        episodes: choice.episodes,
        withWatermark: choice.action == _SeriesVideoAction.saveWithWatermark,
      ),
    ],
  );
}

/// Offers the series with and without the watermark and in the editor, and
/// says so when some of its episodes are not available.
class _SeriesVideoOptions extends ConsumerWidget {
  const _SeriesVideoOptions({required this.listId, required this.episodeCount});

  final String listId;
  final int episodeCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // Watched, because episodes can still be loading when the sheet opens.
    final loaded = ref.watch(curatedListVideoEventsProvider(listId)).value;
    final episodes = loaded ?? const <VideoEvent>[];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            switch (loaded?.length) {
              null => l10n.commonLoading,
              final available when available < episodeCount =>
                l10n.seriesSaveVideoMissingEpisodes(
                  formattedEpisodeCount(l10n, available),
                  formattedEpisodeCount(l10n, episodeCount),
                ),
              _ => l10n.seriesSaveVideoBody,
            },
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.secondaryText,
            ),
          ),
        ),
        ListOwnerActionTile<_SeriesVideoChoice>(
          identifier: 'series_save_video_option',
          label: l10n.shareSheetSaveToGallery,
          icon: DivineIconName.downloadSimple,
          enabled: episodes.isNotEmpty,
          action: (episodes: episodes, action: _SeriesVideoAction.save),
        ),
        ListOwnerActionTile<_SeriesVideoChoice>(
          identifier: 'series_save_video_watermark_option',
          label: l10n.shareSheetSaveWithWatermark,
          icon: DivineIconName.downloadSimple,
          enabled: episodes.isNotEmpty,
          action: (
            episodes: episodes,
            action: _SeriesVideoAction.saveWithWatermark,
          ),
        ),
        ListOwnerActionTile<_SeriesVideoChoice>(
          identifier: 'series_edit_video_option',
          label: l10n.seriesEditVideoAction,
          icon: DivineIconName.pencilSimple,
          enabled: episodes.isNotEmpty,
          action: (episodes: episodes, action: _SeriesVideoAction.edit),
        ),
      ],
    );
  }
}

/// Reads providers through its own `ref`, not the opener's, so the save does
/// not depend on the series page staying mounted.
class _SeriesVideoSaveSheet extends ConsumerWidget {
  const _SeriesVideoSaveSheet({
    required this.episodes,
    required this.withWatermark,
  });

  final List<VideoEvent> episodes;
  final bool withWatermark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BlocProvider(
      create: (_) {
        // Every episode is by the series' creator.
        final creator = episodes.first;
        final cubit = SeriesVideoSaveCubit(
          // Not account-scoped, so it stays valid while the sheet is open.
          service: ref.read(seriesVideoSaveServiceProvider),
          episodes: episodes,
          readWatermarkText: withWatermark
              ? () => resolveCreatorWatermarkText(
                  profileReader: ref.read(profileReadRepositoryProvider),
                  pubkey: creator.pubkey,
                  fallbackAuthorName: creator.displayAuthorName,
                )
              : null,
        );
        _startDetached(cubit);
        return cubit;
      },
      child: SeriesVideoSaveView(episodeCount: episodes.length),
    );
  }
}

void _startDetached(SeriesVideoSaveCubit cubit) => runDetached(
  cubit.start(),
  'save a series as one video',
  logName: _logName,
  category: LogCategory.ui,
);

/// The progress sheet's content: how far the save is, then its outcome.
class SeriesVideoSaveView extends StatelessWidget {
  /// Creates a [SeriesVideoSaveView] for a video of [episodeCount] episodes.
  @visibleForTesting
  const SeriesVideoSaveView({required this.episodeCount, super.key});

  /// How many episodes the video is joined from.
  final int episodeCount;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // A closing sheet stays mounted while it slides away. Cancelling here
      // stops the save when it starts to close, not when it has left the tree.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) context.read<SeriesVideoSaveCubit>().cancel();
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: BlocBuilder<SeriesVideoSaveCubit, SeriesVideoSaveState>(
          // A cancelled sheet is on its way out and keeps its last frame.
          buildWhen: (_, current) =>
              current.status != SeriesVideoSaveStatus.cancelled,
          builder: (context, state) => switch (state.status) {
            SeriesVideoSaveStatus.downloading ||
            SeriesVideoSaveStatus.joining ||
            SeriesVideoSaveStatus.saving => _Progress(
              state: state,
              episodeCount: episodeCount,
            ),
            SeriesVideoSaveStatus.saved => _Saved(filePath: state.filePath),
            SeriesVideoSaveStatus.permissionDenied => const _PhotosAccess(),
            SeriesVideoSaveStatus.downloadFailed => _Failure(
              message: context.l10n.seriesSaveVideoDownloadFailed,
            ),
            SeriesVideoSaveStatus.failed => _Failure(
              message: context.l10n.seriesSaveVideoFailed,
            ),
            SeriesVideoSaveStatus.cancelled => const SizedBox.shrink(),
          },
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.state, required this.episodeCount});

  final SeriesVideoSaveState state;
  final int episodeCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (title, progress) = switch (state.status) {
      SeriesVideoSaveStatus.downloading => (
        l10n.seriesSaveVideoDownloading(
          formattedEpisodeCount(l10n, state.downloadedCount),
          formattedEpisodeCount(l10n, episodeCount),
        ),
        state.downloadedCount / episodeCount,
      ),
      SeriesVideoSaveStatus.joining => (
        l10n.seriesSaveVideoJoining,
        state.joinProgress,
      ),
      _ => (l10n.saveOriginalSavingToCameraRoll, 1.0),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        SeriesVideoProgress(title: title, value: progress),
        // From here on the video is on its way to the gallery, and nothing
        // can stop it any more.
        DivineButton(
          label: l10n.commonCancel,
          type: DivineButtonType.secondary,
          expanded: true,
          onPressed: state.status == SeriesVideoSaveStatus.saving
              ? null
              : () => context.popModalIfMounted(),
        ),
      ],
    );
  }
}

class _Saved extends StatelessWidget {
  const _Saved({required this.filePath});

  final String? filePath;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final filePath = this.filePath;
    return SeriesVideoOutcome(
      icon: DivineIconName.checkCircle,
      iconColor: context.vineColors.accentPositive,
      title: l10n.saveOriginalSavedToCameraRoll,
      actions: [
        if (filePath != null)
          DivineButton(
            label: l10n.saveOriginalShare,
            leadingIcon: DivineIconName.share,
            expanded: true,
            onPressed: () => runDetached(
              showShareSheet(context, ShareParams(files: [XFile(filePath)])),
              'share a series saved as one video',
              logName: _logName,
              category: LogCategory.ui,
            ),
          ),
        DivineButton(
          label: l10n.saveOriginalDone,
          type: DivineButtonType.secondary,
          expanded: true,
          onPressed: () => context.popModalIfMounted(),
        ),
      ],
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SeriesVideoOutcome(
      icon: DivineIconName.warningCircle,
      iconColor: context.vineColors.onErrorContainer,
      title: message,
      actions: [
        DivineButton(
          label: l10n.commonRetry,
          expanded: true,
          onPressed: () => _startDetached(context.read<SeriesVideoSaveCubit>()),
        ),
        DivineButton(
          label: l10n.commonClose,
          type: DivineButtonType.secondary,
          expanded: true,
          onPressed: () => context.popModalIfMounted(),
        ),
      ],
    );
  }
}

/// Asks for access to the gallery, and saves the video on the way back from
/// Settings.
class _PhotosAccess extends ConsumerStatefulWidget {
  const _PhotosAccess();

  @override
  ConsumerState<_PhotosAccess> createState() => _PhotosAccessState();
}

class _PhotosAccessState extends ConsumerState<_PhotosAccess>
    with RetryAfterSettingsOnResume {
  Future<void> _openSettings() {
    final cubit = context.read<SeriesVideoSaveCubit>();
    return openSettingsAndRetryOnResume(
      openSettings: ref.read(permissionsServiceProvider).openAppSettings,
      retry: cubit.start,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SeriesVideoOutcome(
      icon: DivineIconName.lockSimple,
      iconColor: context.vineColors.accentPositive,
      title: l10n.saveOriginalPhotosAccessNeeded,
      description: l10n.saveOriginalPhotosAccessMessage,
      actions: [
        DivineButton(
          label: l10n.saveOriginalOpenSettings,
          expanded: true,
          onPressed: () => runDetached(
            _openSettings(),
            'open settings for gallery access',
            logName: _logName,
            category: LogCategory.ui,
          ),
        ),
        DivineButton(
          label: l10n.saveOriginalNotNow,
          type: DivineButtonType.secondary,
          expanded: true,
          onPressed: () => context.popModalIfMounted(),
        ),
      ],
    );
  }
}
