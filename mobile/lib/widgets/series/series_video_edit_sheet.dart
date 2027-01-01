// ABOUTME: Opens a creator's series in the video editor as one video: a sheet
// ABOUTME: shows the episodes being prepared, then the editor takes over.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_video_edit/series_video_edit_cubit.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/series_video_save_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/video_editor/video_editor_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/watermark_text_resolver.dart';
import 'package:openvine/widgets/series/series_video_parts.dart';

const _logName = 'SeriesVideoEditSheet';

/// Prepares [episodes], in the order given, and opens them in the video
/// editor as one video named [title].
///
/// Completes when the editor is closed again. A series the creator only
/// looked at leaves no draft behind.
Future<void> openSeriesInVideoEditor(
  BuildContext context,
  WidgetRef ref, {
  required List<VideoEvent> episodes,
  required String title,
}) async {
  // Read before the first wait: the series page may be gone after it.
  final service = ref.read(seriesVideoEditServiceProvider);
  final publisher = ref.read(videoPublishProvider.notifier);
  final editor = ref.read(videoEditorProvider.notifier);

  final draftId = await VineBottomSheet.show<String>(
    context: context,
    scrollable: false,
    showHeader: false,
    // A stray swipe or tap would throw away the downloads. The Cancel button
    // and the system's back gesture still stop them.
    isDismissible: false,
    enableDrag: false,
    children: [_SeriesVideoEditSheet(episodes: episodes, title: title)],
  );
  if (draftId == null) return;

  await publisher.clearAll(keepAutosavedDraft: true);
  if (!context.mounted) {
    await service.discardIfUntouched(draftId);
    return;
  }
  await VideoEditorDraftRouteData(
    draftId: draftId,
    from: VideoEditorScreen.libraryOrigin,
  ).push<void>(context);
  // The draft on disk tells an edited series from an untouched one, so an
  // edit made right before closing has to be in it.
  await editor.settleAutosaves();
  await publisher.clearAll(keepAutosavedDraft: true);
  await service.discardIfUntouched(draftId);
}

/// Reads providers through its own `ref`, not the opener's, so the work does
/// not depend on the series page staying mounted.
class _SeriesVideoEditSheet extends ConsumerWidget {
  const _SeriesVideoEditSheet({required this.episodes, required this.title});

  final List<VideoEvent> episodes;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BlocProvider(
      create: (_) {
        // Every episode is by the series' creator.
        final creator = episodes.first;
        final cubit = SeriesVideoEditCubit(
          // One series is prepared for the account that opened the sheet, and
          // an account switch closes it.
          service: ref.read(seriesVideoEditServiceProvider),
          episodes: episodes,
          title: title,
          readWatermarkText: () => resolveCreatorWatermarkText(
            profileReader: ref.read(profileReadRepositoryProvider),
            pubkey: creator.pubkey,
            fallbackAuthorName: creator.displayAuthorName,
          ),
        );
        _startDetached(cubit);
        return cubit;
      },
      child: SeriesVideoEditView(episodeCount: episodes.length),
    );
  }
}

void _startDetached(SeriesVideoEditCubit cubit) => runDetached(
  cubit.start(),
  'prepare a series for the editor',
  logName: _logName,
  category: LogCategory.ui,
);

/// The sheet's content: how far the preparation is, or why it failed. Pops
/// with the id of the draft once that is ready.
class SeriesVideoEditView extends StatelessWidget {
  /// Creates a [SeriesVideoEditView] for a video of [episodeCount] episodes.
  @visibleForTesting
  const SeriesVideoEditView({required this.episodeCount, super.key});

  /// How many episodes the video is made of.
  final int episodeCount;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // A closing sheet stays mounted while it slides away. Cancelling here
      // stops the work when it starts to close, not when it has left the tree.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) context.read<SeriesVideoEditCubit>().cancel();
      },
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: BlocConsumer<SeriesVideoEditCubit, SeriesVideoEditState>(
          listenWhen: (previous, current) =>
              previous.status != current.status &&
              current.status == SeriesVideoEditStatus.ready,
          listener: (context, state) =>
              context.popModalIfMounted(state.draftId),
          // A cancelled sheet is on its way out and keeps its last frame.
          buildWhen: (_, current) =>
              current.status != SeriesVideoEditStatus.cancelled,
          builder: (context, state) => switch (state.status) {
            SeriesVideoEditStatus.downloadFailed => _Failure(
              message: context.l10n.seriesSaveVideoDownloadFailed,
            ),
            SeriesVideoEditStatus.failed => _Failure(
              message: context.l10n.seriesEditVideoFailed,
            ),
            _ => _Preparation(state: state, episodeCount: episodeCount),
          },
        ),
      ),
    );
  }
}

class _Preparation extends StatelessWidget {
  const _Preparation({required this.state, required this.episodeCount});

  final SeriesVideoEditState state;
  final int episodeCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDownloading = state.status == SeriesVideoEditStatus.downloading;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        SeriesVideoProgress(
          title: isDownloading
              ? l10n.seriesSaveVideoDownloading(
                  formattedEpisodeCount(l10n, state.downloadedCount),
                  formattedEpisodeCount(l10n, episodeCount),
                )
              : l10n.seriesEditVideoPreparing,
          value:
              (isDownloading ? state.downloadedCount : state.preparedCount) /
              episodeCount,
        ),
        DivineButton(
          label: l10n.commonCancel,
          type: DivineButtonType.secondary,
          expanded: true,
          onPressed: state.isRunning ? () => context.popModalIfMounted() : null,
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
          onPressed: () => _startDetached(context.read<SeriesVideoEditCubit>()),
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
