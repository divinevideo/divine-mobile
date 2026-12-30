// ABOUTME: One of the account's hidden videos, shown to its owner alone.
// ABOUTME: Makes the video public again, or deletes it for good.

import 'package:count_formatter/count_formatter.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/owner_video_actions/owner_video_actions_cubit.dart';
import 'package:openvine/blocs/private_video/private_video_cubit.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/creator_delete_enforcement_providers.dart';
import 'package:openvine/providers/private_videos_providers.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/router/route_error_screen.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/owner_media_player.dart';
import 'package:openvine/widgets/owner_video_actions_sheet.dart';
import 'package:openvine/widgets/owner_video_delete_confirmation_dialog.dart';
import 'package:unified_logger/unified_logger.dart';

class PrivateVideoPage extends ConsumerWidget {
  const PrivateVideoPage({required this.dTag, this.prefetched, super.key});

  static const String path = RoutePaths.privateVideo;
  static const routeName = 'private-video';

  final String dTag;
  final PrivateVideo? prefetched;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(privateVideosRepositoryProvider);
    if (repository == null) {
      return RouteErrorScreen(message: context.l10n.routeInvalidVideoId);
    }
    return MultiBlocProvider(
      key: ValueKey(repository),
      providers: [
        BlocProvider(
          create: (_) {
            final cubit = PrivateVideoCubit(
              repository: repository,
              videoEventService: () => ref.read(videoEventServiceProvider),
              dTag: dTag,
              prefetched: prefetched,
            );
            runDetached(
              cubit.load(),
              'load private video',
              logName: 'PrivateVideoPage',
              category: LogCategory.video,
            );
            return cubit;
          },
        ),
        BlocProvider(
          create: (_) => OwnerVideoActionsCubit(
            contentDeletionService: () =>
                ref.read(contentDeletionServiceProvider.future),
            videoEventService: () => ref.read(videoEventServiceProvider),
            enforcementRepository: () =>
                ref.read(creatorDeleteEnforcementRepositoryProvider),
          ),
        ),
      ],
      child: _LoadOnSignerChange(
        child: PrivateVideoView(onDeleted: repository.notifyDeleted),
      ),
    );
  }
}

/// A remote signer can come online after the page was opened from a link, and
/// the video could not be read until then.
class _LoadOnSignerChange extends ConsumerWidget {
  const _LoadOnSignerChange({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(currentAuthRpcCapabilityProvider, (_, _) {
      runDetached(
        context.read<PrivateVideoCubit>().load(),
        'load private video after a signer change',
        logName: 'PrivateVideoPage',
        category: LogCategory.video,
      );
    });
    return child;
  }
}

class PrivateVideoView extends StatelessWidget {
  @visibleForTesting
  const PrivateVideoView({required this.onDeleted, super.key});

  /// Runs after the video was deleted.
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isBusy = context.select(
      (PrivateVideoCubit cubit) => cubit.state.isBusy,
    );
    return PopScope(
      canPop: !isBusy,
      child: Scaffold(
        backgroundColor: context.vineColors.surface,
        appBar: DiVineAppBar(
          title: l10n.profilePrivateLabel,
          leadingIcon: SvgIconSource(DivineIconName.caretLeft.assetPath),
          leadingActionSemanticLabel: l10n.commonBack,
          onLeadingPressed: () {
            if (!isBusy) _leavePrivateVideoPage(context);
          },
        ),
        body: SafeArea(
          child: BlocConsumer<PrivateVideoCubit, PrivateVideoState>(
            listenWhen: (previous, current) =>
                previous.status != current.status,
            listener: _onStateChanged,
            builder: (context, state) {
              final entry = state.entry;
              if (entry != null) {
                return _Content(
                  entry: entry,
                  status: state.status,
                  onDeleted: onDeleted,
                );
              }
              return switch (state.status) {
                PrivateVideoStatus.notFound => _Message(
                  l10n.privateVideoNotFound,
                ),
                PrivateVideoStatus.loadFailure => _Message(
                  l10n.profilePrivateLoadFailed,
                  onRetry: context.read<PrivateVideoCubit>().load,
                ),
                _ => const Center(child: DivineCircularProgressIndicator()),
              };
            },
          ),
        ),
      ),
    );
  }

  void _onStateChanged(BuildContext context, PrivateVideoState state) {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (state.status == PrivateVideoStatus.publishFailure) {
      messenger.showSnackBar(
        DivineSnackbarContainer.snackBar(
          l10n.privateVideoChangeFailed,
          error: true,
        ),
      );
    } else if (state.status == PrivateVideoStatus.notFullyHidden) {
      runDetached(
        _offerLockFilesRetry(context),
        'offer to lock the video file again',
        logName: 'PrivateVideoPage',
        category: LogCategory.ui,
      );
    } else if (state.status == PrivateVideoStatus.deleteFailure) {
      messenger.showSnackBar(
        DivineSnackbarContainer.snackBar(
          l10n.shareMenuDeleteFailedGeneric,
          error: true,
        ),
      );
    } else if (state.status == PrivateVideoStatus.public) {
      final snackBar = DivineSnackbarContainer.snackBar(
        state.entry?.wasPosted ?? true
            ? l10n.privateVideoPublicAgain
            : l10n.uploadPublishedCountMessage(1),
      );
      _leavePrivateVideoPage(context);
      messenger.showSnackBar(snackBar);
    } else if (state.status == PrivateVideoStatus.deleted) {
      final snackBar = DivineSnackbarContainer.snackBar(
        l10n.shareMenuDeleteCleanupConfirmed,
      );
      _leavePrivateVideoPage(context);
      messenger.showSnackBar(snackBar);
    } else if (state.status == PrivateVideoStatus.deleteAsPosted) {
      runDetached(
        deleteOwnerVideo(
          context: context,
          video: state.entry!.video,
          cubit: context.read<OwnerVideoActionsCubit>(),
          onDeleted: () => _onPostDeleted(context, onDeleted),
        ),
        'delete a private video that went public',
        logName: 'PrivateVideoPage',
        category: LogCategory.ui,
      );
    }
  }

  Future<void> _offerLockFilesRetry(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<PrivateVideoCubit>();
    final navigator = Navigator.of(context, rootNavigator: true);
    final retry = await VineBottomSheetPrompt.show<bool>(
      context: context,
      sticker: DivineStickerName.alert,
      title: l10n.privateVideoNotFullyHiddenTitle,
      subtitle: l10n.privateVideoNotFullyHiddenMessage,
      primaryButtonText: l10n.commonRetry,
      onPrimaryPressed: () => navigator.pop(true),
      secondaryButtonText: l10n.commonNotNow,
      onSecondaryPressed: () => navigator.pop(false),
    );
    if (retry ?? false) await cubit.lockFiles();
  }
}

class _Message extends StatelessWidget {
  const _Message(this.message, {this.onRetry});

  final String message;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    final onRetry = this.onRetry;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: VineTheme.bodyLargeFont(
                color: context.vineColors.secondaryText,
              ),
            ),
            if (onRetry != null)
              DivineButton(
                label: context.l10n.commonRetry,
                type: DivineButtonType.secondary,
                onPressed: () => runDetached(
                  onRetry(),
                  'retry private video',
                  logName: 'PrivateVideoPage',
                  category: LogCategory.ui,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.entry,
    required this.status,
    required this.onDeleted,
  });

  final PrivateVideo entry;
  final PrivateVideoStatus status;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = entry.video.title?.trim() ?? '';
    final othersMaySee =
        status == PrivateVideoStatus.notFullyHidden ||
        status == PrivateVideoStatus.deleteAsPosted;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          if (!othersMaySee)
            DivineInfoCard(
              message: l10n.privateVideoNotice,
              icon: DivineIconName.lockSimple,
              compact: true,
            )
          else
            DivineInfoCard(
              message: l10n.privateVideoNotFullyHiddenMessage,
              icon: DivineIconName.warning,
              tone: DivineInfoCardTone.warning,
              compact: true,
            ),
          Expanded(child: OwnerMediaPlayer(video: entry.video)),
          if (title.isNotEmpty)
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: VineTheme.titleMediumFont(
                color: context.vineColors.primaryText,
              ),
            ),
          if (entry.wasPosted) _Stats(entry: entry),
          _Actions(entry: entry, status: status, onDeleted: onDeleted),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.entry});

  final PrivateVideo entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = VineTheme.bodyMediumFont(
      color: context.vineColors.secondaryText,
    );
    return Wrap(
      spacing: 12,
      children: [
        Text(
          l10n.listLoopsCount(
            entry.loops,
            CountFormatter.formatCompact(entry.loops),
          ),
          style: style,
        ),
        Text(
          l10n.metadataStatsLineWithoutVideoLoops(
            CountFormatter.formatCompact(entry.likes),
            CountFormatter.formatCompact(entry.comments),
            CountFormatter.formatCompact(entry.reposts),
          ),
          style: style,
        ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.entry,
    required this.status,
    required this.onDeleted,
  });

  final PrivateVideo entry;
  final PrivateVideoStatus status;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDeleting =
        status == PrivateVideoStatus.deleting ||
        context.select(
          (OwnerVideoActionsCubit cubit) =>
              cubit.state.forVideo(entry.video.id).deleteStatus ==
              OwnerVideoDeleteStatus.deleting,
        );
    final isPublishing = status == PrivateVideoStatus.publishing;
    final isBusy =
        isPublishing || isDeleting || status == PrivateVideoStatus.lockingFiles;
    return Row(
      crossAxisAlignment: .end,
      spacing: 10,
      children: [
        Expanded(
          child: DivineButton(
            label: l10n.shareMenuDeleteVideo,
            type: DivineButtonType.error,
            isLoading: isDeleting,
            semanticIdentifier: SemanticIds.privateVideoDeleteButton,
            onPressed: isBusy
                ? null
                : () => _run(context, _delete, 'delete private video'),
          ),
        ),
        Expanded(
          child: DivineButton(
            label: l10n.privateVideoShowConfirm,
            isLoading: isPublishing,
            semanticIdentifier: SemanticIds.privateVideoMakePublicButton,
            onPressed: isBusy
                ? null
                : () => _run(context, _makePublic, 'make video public'),
          ),
        ),
      ],
    );
  }

  void _run(
    BuildContext context,
    Future<void> Function(BuildContext) action,
    String description,
  ) => runDetached(
    action(context),
    description,
    logName: 'PrivateVideoPage',
    category: LogCategory.ui,
  );

  Future<void> _makePublic(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<PrivateVideoCubit>();
    final navigator = Navigator.of(context, rootNavigator: true);
    final confirmed = await VineBottomSheetPrompt.show<bool>(
      context: context,
      sticker: DivineStickerName.skeletonKey,
      title: l10n.privateVideoShowTitle,
      subtitle: entry.wasPosted
          ? l10n.privateVideoShowMessage
          : l10n.privateVideoPostMessage,
      primaryButtonText: l10n.privateVideoShowConfirm,
      onPrimaryPressed: () => navigator.pop(true),
      secondaryButtonText: l10n.shareMenuCancel,
      onSecondaryPressed: () => navigator.pop(false),
    );
    if (confirmed ?? false) await cubit.makePublic();
  }

  Future<void> _delete(BuildContext context) async {
    if (entry.wasPosted) {
      return confirmAndDeleteOwnerVideo(
        context: context,
        video: entry.video,
        cubit: context.read<OwnerVideoActionsCubit>(),
        onDeleted: () => _onPostDeleted(context, onDeleted),
      );
    }
    final cubit = context.read<PrivateVideoCubit>();
    final isConfirmed = await showOwnerVideoDeleteConfirmationDialog(
      context,
      message: context.l10n.libraryDeleteClipsWarning,
    );
    if (isConfirmed) {
      await cubit.deleteUnposted();
    }
  }
}

Future<void> _onPostDeleted(BuildContext context, VoidCallback notify) async {
  notify();
  if (context.mounted) _leavePrivateVideoPage(context);
}

void _leavePrivateVideoPage(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(RoutePaths.root);
  }
}
