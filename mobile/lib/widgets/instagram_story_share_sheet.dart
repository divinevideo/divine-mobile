// ABOUTME: Progress bottom sheet for sharing a video to Instagram Stories.
// ABOUTME: Shows downloading -> watermarking -> opening, then closes itself.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/instagram_story_share/instagram_story_share_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/instagram_story_share_providers.dart';
import 'package:openvine/providers/watermark_download_provider.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/pause_aware_modals.dart';

/// Shares [video] to Instagram Stories, showing progress while its
/// watermarked copy is prepared.
///
/// The sheet closes itself once Instagram has been asked to open. Dismissing
/// it earlier cancels the share.
Future<void> showInstagramStoryShareSheet({
  required BuildContext context,
  required VideoEvent video,
  required String watermarkText,
}) {
  return context.showVideoPausingVineBottomSheet<void>(
    scrollable: false,
    expanded: false,
    showHeader: false,
    children: [
      _InstagramStoryShareSheet(video: video, watermarkText: watermarkText),
    ],
  );
}

/// Reads providers through its own `ref`, not the opener's: the share sheet
/// pops before this one is shown, so the opener can unmount while it is open.
class _InstagramStoryShareSheet extends ConsumerWidget {
  const _InstagramStoryShareSheet({
    required this.video,
    required this.watermarkText,
  });

  final VideoEvent video;
  final String watermarkText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BlocProvider(
      create: (_) {
        final cubit = InstagramStoryShareCubit(
          // Neither is account-scoped, so both stay valid while the sheet
          // is open.
          watermarkDownloadService: ref.read(watermarkDownloadServiceProvider),
          instagramStoryShareService: ref.read(
            instagramStoryShareServiceProvider,
          ),
          video: video,
          watermarkText: watermarkText,
        );
        runDetached(
          cubit.start(),
          'share video to Instagram Stories',
          logName: 'InstagramStoryShareSheet',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: const InstagramStoryShareView(),
    );
  }
}

/// The sheet's content: progress while the share is under way, a message
/// when it fails.
class InstagramStoryShareView extends StatelessWidget {
  @visibleForTesting
  const InstagramStoryShareView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<InstagramStoryShareCubit, InstagramStoryShareState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == InstagramStoryShareStatus.opened,
      listener: (context, _) => Navigator.of(context).pop(),
      builder: (context, state) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: state.status == InstagramStoryShareStatus.failure
            ? const _Failure()
            : _Progress(status: state.status),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.status});

  final InstagramStoryShareStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (title, description) = switch (status) {
      InstagramStoryShareStatus.downloading => (
        l10n.watermarkDownloadStageDownloading,
        l10n.watermarkDownloadStageDownloadingDesc,
      ),
      InstagramStoryShareStatus.watermarking => (
        l10n.watermarkDownloadStageWatermarking,
        l10n.watermarkDownloadStageWatermarkingDesc,
      ),
      InstagramStoryShareStatus.opening ||
      InstagramStoryShareStatus.opened ||
      InstagramStoryShareStatus.failure => (
        l10n.instagramStoryShareOpening,
        null,
      ),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox.square(
            dimension: 32,
            child: DivineCircularProgressIndicator(
              strokeWidth: 3,
              color: context.vineColors.accentPositive,
            ),
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            title,
            style: VineTheme.titleMediumFont(
              color: context.vineColors.primaryText,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        if (description != null)
          Text(
            description,
            style: VineTheme.bodySmallFont(
              color: context.vineColors.secondaryText,
            ),
            textAlign: TextAlign.center,
          ),
      ],
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        ExcludeSemantics(
          child: DivineIcon(
            icon: DivineIconName.warningCircle,
            color: context.vineColors.onErrorContainer,
            size: 48,
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            l10n.instagramStoryShareFailed,
            style: VineTheme.titleMediumFont(
              color: context.vineColors.primaryText,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        DivineButton(
          label: l10n.watermarkDownloadDismiss,
          type: DivineButtonType.secondary,
          expanded: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
