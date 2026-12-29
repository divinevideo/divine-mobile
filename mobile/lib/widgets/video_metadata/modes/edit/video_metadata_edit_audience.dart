// ABOUTME: Who can see a posted video, on the screen that edits it.
// ABOUTME: Only me hides the post on Divine and closes the edit screen.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/hide_video/hide_video_cubit.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/private_videos_providers.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// The Audience switch of a posted video.
///
/// Takes no space while the account cannot hide [video].
class VideoMetadataEditAudience extends ConsumerWidget {
  const VideoMetadataEditAudience({
    required this.video,
    this.onHidingChanged,
    super.key,
  });

  final VideoEvent video;

  /// Called when a hide request starts or finishes so the enclosing edit
  /// screen can block navigation and competing actions until the result is
  /// shown.
  final ValueChanged<bool>? onHidingChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(privateVideosRepositoryProvider);
    if (repository == null || !repository.canHide(video)) {
      return const SizedBox.shrink();
    }
    return BlocProvider(
      key: ValueKey(repository),
      create: (_) => HideVideoCubit(
        repository: repository,
        videoEventService: () => ref.read(videoEventServiceProvider),
      ),
      child: VideoMetadataEditAudienceView(
        video: video,
        onHidingChanged: onHidingChanged,
      ),
    );
  }
}

/// The switch itself, and what follows from it.
class VideoMetadataEditAudienceView extends StatelessWidget {
  @visibleForTesting
  const VideoMetadataEditAudienceView({
    required this.video,
    this.onHidingChanged,
    super.key,
  });

  final VideoEvent video;
  final ValueChanged<bool>? onHidingChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<HideVideoCubit, HideVideoState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStateChanged,
      builder: (context, state) {
        final onlyMe =
            state.status == HideVideoStatus.hiding ||
            state.status == HideVideoStatus.hidden;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 8,
            children: [
              Text(
                l10n.videoAudienceLabel,
                style: VineTheme.titleSmallFont(
                  color: context.vineColors.onSurface,
                ),
              ),
              Semantics(
                identifier: SemanticIds.editVideoAudience,
                child: DivineSegmentedControl<bool>(
                  semanticLabel: l10n.videoAudienceLabel,
                  segments: [
                    DivineSegment(
                      value: false,
                      label: l10n.videoAudienceEveryone,
                    ),
                    DivineSegment(value: true, label: l10n.videoAudienceOnlyMe),
                  ],
                  selected: onlyMe,
                  onChanged: onlyMe
                      ? null
                      : (value) {
                          if (!value) return;
                          runDetached(
                            _confirmAndHide(context),
                            'hide posted video',
                            logName: 'VideoMetadataEditAudience',
                            category: LogCategory.ui,
                          );
                        },
                ),
              ),
              if (state.status == HideVideoStatus.hiding)
                const DivineLinearProgressIndicator(),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmAndHide(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<HideVideoCubit>();
    final navigator = Navigator.of(context, rootNavigator: true);
    final confirmed = await VineBottomSheetPrompt.show<bool>(
      context: context,
      sticker: DivineStickerName.skeletonKey,
      title: l10n.privateVideoHideTitle,
      subtitle: l10n.privateVideoHideMessage,
      primaryButtonText: l10n.privateVideoHideConfirm,
      onPrimaryPressed: () => navigator.pop(true),
      secondaryButtonText: l10n.shareMenuCancel,
      onSecondaryPressed: () => navigator.pop(false),
    );
    if (confirmed != true) return;
    await cubit.hide(video);
  }

  void _onStateChanged(BuildContext context, HideVideoState state) {
    onHidingChanged?.call(state.status == HideVideoStatus.hiding);
    switch (state.status) {
      case HideVideoStatus.idle || HideVideoStatus.hiding:
        return;
      case HideVideoStatus.failure:
        _showFailure(context, state.failure);
      case HideVideoStatus.hidden:
        if (state.filesAccess == HiddenFilesAccess.notSwitched) {
          runDetached(
            _offerFilesRetry(context),
            'offer to hide the video file again',
            logName: 'VideoMetadataEditAudience',
            category: LogCategory.ui,
          );
        } else {
          _leave(context, state.filesAccess);
        }
    }
  }

  void _showFailure(BuildContext context, PrivateVideoFailure? failure) {
    final l10n = context.l10n;
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        switch (failure) {
          PrivateVideoFailure.limitReached => l10n.privateVideoLimitReached,
          PrivateVideoFailure.notFound => l10n.privateVideoNotOnDivine,
          PrivateVideoFailure.filesLeftOpen ||
          PrivateVideoFailure.unavailable ||
          null => l10n.privateVideoChangeFailed,
        },
        error: true,
      ),
    );
  }

  /// The post is hidden, but anyone with the link can still open its file.
  Future<void> _offerFilesRetry(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<HideVideoCubit>();
    final navigator = Navigator.of(context, rootNavigator: true);
    final retry = await VineBottomSheetPrompt.show<bool>(
      context: context,
      sticker: DivineStickerName.alert,
      title: l10n.privateVideoFileOpenTitle,
      subtitle: l10n.privateVideoFileOpenMessage,
      primaryButtonText: l10n.commonRetry,
      onPrimaryPressed: () => navigator.pop(true),
      secondaryButtonText: l10n.commonNotNow,
      onSecondaryPressed: () => navigator.pop(false),
    );
    if (retry ?? false) {
      await cubit.retryHideFiles(video);
    } else if (context.mounted) {
      _leave(context, HiddenFilesAccess.linkStillWorks);
    }
  }

  void _leave(BuildContext context, HiddenFilesAccess? access) {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final snackBar = DivineSnackbarContainer.snackBar(
      access == HiddenFilesAccess.linkStillWorks
          ? l10n.privateVideoHiddenLinkWorks
          : l10n.privateVideoHidden,
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RoutePaths.root);
    }
    messenger.showSnackBar(snackBar);
  }
}
