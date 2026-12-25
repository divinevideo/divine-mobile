part of 'share_action_button.dart';

// ---------------------------------------------------------------------------
// "More actions" horizontal row
// ---------------------------------------------------------------------------

class _MoreActionsSection extends ConsumerWidget {
  const _MoreActionsSection({
    required this.video,
    required this.isOwnContent,
    required this.onSaveWithWatermark,
    required this.onAddToList,
    required this.onCopyLink,
    required this.onShareVia,
    required this.onCrosspostShown,
    this.isDeletePending = false,
    this.onEditVideo,
    this.onDeleteVideo,
    this.onSaveOriginal,
    this.onShareToInstagramStories,
    this.onCrosspost,
    this.asTiles = false,
  });

  final VideoEvent video;
  final bool isOwnContent;
  final bool isDeletePending;
  final Future<void> Function()? onSaveOriginal;
  final Future<void> Function() onSaveWithWatermark;
  final Future<void> Function() onAddToList;
  final VoidCallback onCopyLink;
  final VoidCallback onShareVia;
  final Future<void> Function()? onShareToInstagramStories;
  final Future<void> Function()? onEditVideo;
  final Future<void> Function()? onDeleteVideo;
  final Future<void> Function()? onCrosspost;
  final VoidCallback onCrosspostShown;

  /// Whether to lay the actions out as the desktop dialog's tiles, which
  /// lead with the ways to share and leave Save to the video's own menu,
  /// rather than as the sheet's row.
  final bool asTiles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showDebugTools = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.debugTools),
    );

    final contentActions = context.read<VideoContentActionsBloc>();
    // Whether the bookmark toggle is mid-flight (#7073).
    final isSavePending = context.select(
      (VideoContentActionsBloc bloc) => bloc.state.isSaving,
    );
    final isImporting = context.select(
      (VideoContentActionsBloc bloc) => bloc.state.isImportingClip,
    );
    final isSaved = context.select(
      (VideoContentActionsBloc bloc) =>
          bloc.state.bookmarkStatus == VideoBookmarkStatus.saved,
    );

    final l10n = context.l10n;
    final ownerActions = [
      if (onEditVideo case final onEdit?)
        editOwnerVideoActionItem(context, onEdit: onEdit),
      if (onDeleteVideo case final onDelete?)
        deleteOwnerVideoActionItem(
          context,
          onDelete: onDelete,
          isDeletePending: isDeletePending,
        ),
    ];
    final downloads = [
      if (onSaveOriginal != null)
        VideoActionRowItem(
          icon: DivineIconName.downloadSimple,
          label: l10n.shareSheetSaveToGallery,
          onTap: () => onSaveOriginal!.call(),
        ),
      VideoActionRowItem(
        icon: DivineIconName.downloadSimple,
        label: isOwnContent
            ? l10n.shareSheetSaveWithWatermark
            : l10n.shareSheetSaveVideo,
        onTap: onSaveWithWatermark,
      ),
    ];
    final addToClips = addToClipsActionItem(
      context,
      video: video,
      isOwnContent: isOwnContent,
    );
    final crosspost = onCrosspost == null
        ? null
        : VideoActionRowItem(
            icon: DivineIconName.arrowsClockwise,
            label: l10n.shareSheetCrosspost,
            onTap: () => unawaited(onCrosspost!.call()),
            onShown: onCrosspostShown,
          );
    final addToList = addToListActionItem(context, onAddToList: onAddToList);
    final copyLink = VideoActionRowItem(
      icon: DivineIconName.linkSimple,
      label: asTiles ? l10n.desktopCopyLink : l10n.shareSheetCopy,
      onTap: onCopyLink,
    );
    final shareVia = VideoActionRowItem(
      icon: DivineIconName.shareFat,
      label: l10n.shareSheetShareVia,
      onTap: onShareVia,
    );
    final instagramStories = switch (onShareToInstagramStories) {
      null => null,
      final onShare => VideoActionRowItem(
        icon: DivineIconName.instagramLogo,
        label: l10n.shareSheetInstagramStories,
        onTap: () => _runShareDetached(
          onShare(),
          'open Instagram Stories share sheet',
        ),
      ),
    };
    final debugTools = [
      if (showDebugTools) ...[
        copyEventJsonActionItem(context, bloc: contentActions),
        copyEventIdActionItem(context, bloc: contentActions),
      ],
    ];
    final isLocked = isDeletePending || isSavePending || isImporting;

    if (asTiles) {
      return _ShareTiles(
        isLocked: isLocked,
        actions: [
          copyLink,
          addToList,
          if (addToClips != null)
            VideoActionRowItem(
              icon: DivineIconName.downloadSimple,
              label: l10n.desktopShareSaveToLibrary,
              onTap: addToClips.onTap,
              isPending: addToClips.isPending,
            ),
          shareVia,
          ...downloads,
          ?crosspost,
          ?instagramStories,
          ...ownerActions,
          ...debugTools,
        ],
      );
    }

    final actions = <VideoActionRowItem>[
      ...ownerActions,
      saveVideoActionItem(
        context,
        bloc: contentActions,
        isSaved: isSaved,
        isPending: isSavePending,
      ),
      ...downloads,
      ?addToClips,
      ?crosspost,
      addToList,
      copyLink,
      shareVia,
      ?instagramStories,
      ...debugTools,
    ];

    return VideoActionRow(
      title: l10n.shareSheetMoreActions,
      actions: actions,
      isLocked: isLocked,
    );
  }
}
