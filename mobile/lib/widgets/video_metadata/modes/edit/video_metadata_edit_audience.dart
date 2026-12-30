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
class VideoMetadataEditAudience extends ConsumerStatefulWidget {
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
  ConsumerState<VideoMetadataEditAudience> createState() =>
      _VideoMetadataEditAudienceState();
}

class _VideoMetadataEditAudienceState
    extends ConsumerState<VideoMetadataEditAudience> {
  PrivateVideosRepository? _repository;
  HideVideoCubit? _cubit;

  void _syncCubit(PrivateVideosRepository? repository) {
    final eligible = repository != null && repository.canHide(widget.video)
        ? repository
        : null;
    // Never tear down a cubit with a hide in flight or a completed hide
    // awaiting file-retry confirmation if the provider rebuilds (for example
    // on an auth capability refresh).
    final status = _cubit?.state.status;
    if (status == HideVideoStatus.hiding || status == HideVideoStatus.hidden) {
      return;
    }
    if (identical(_repository, eligible) &&
        (eligible == null) == (_cubit == null)) {
      return;
    }
    final oldCubit = _cubit;
    _repository = eligible;
    _cubit = eligible == null
        ? null
        : HideVideoCubit(
            repository: eligible,
            videoEventService: () => ref.read(videoEventServiceProvider),
          );
    if (oldCubit != null) {
      runDetached(
        oldCubit.close(),
        'close replaced hide video cubit',
        logName: 'VideoMetadataEditAudience',
        category: LogCategory.ui,
      );
    }
  }

  @override
  void dispose() {
    final cubit = _cubit;
    final wasHiding = cubit?.state.status == HideVideoStatus.hiding;
    _cubit = null;
    if (cubit != null) {
      runDetached(
        cubit.close(),
        'close hide video cubit',
        logName: 'VideoMetadataEditAudience',
        category: LogCategory.ui,
      );
    }
    if (wasHiding) {
      final callback = widget.onHidingChanged;
      if (callback != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => callback(false));
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(privateVideosRepositoryProvider);
    _syncCubit(repository);
    final cubit = _cubit;
    if (cubit == null) {
      return const SizedBox.shrink();
    }
    return BlocProvider<HideVideoCubit>.value(
      value: cubit,
      child: VideoMetadataEditAudienceView(
        video: widget.video,
        onHidingChanged: widget.onHidingChanged,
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
          PrivateVideoFailure.notFullyHidden ||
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
