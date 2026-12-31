// ABOUTME: Top-app-bar settings menu for the home video feed.
// ABOUTME: Renders the More icon button and the playback-controls popover
// ABOUTME: that toggles auto-advance, audio mute, and closed captions.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/owner_video_actions/owner_video_actions_cubit.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/creator_delete_enforcement_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/utils/delete_result_localization.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/owner_video_cleanup_feedback.dart';
import 'package:openvine/widgets/owner_video_delete_confirmation_dialog.dart';
import 'package:openvine/widgets/series/add_published_video_to_series.dart';
import 'package:openvine/widgets/video_feed_item/feed_playback_toggles_pill.dart';
import 'package:openvine/widgets/video_feed_item/feed_settings_menu_motion.dart';

/// More icon button + playback-controls popover for feed surfaces.
///
/// Renders a 40 px scrim-15 [DivineIconButton] (48 px tap target). Used on
/// the home feed's top bar (as the trailing sibling of the feed-mode
/// selector) and on the fullscreen video screen (as a `customActions`
/// entry on its [DiVineAppBar]). Tapping opens a popover anchored 16 px
/// below the button's bottom end corner with the scrim-toggled controls:
/// playback mode (auto-advance), audio mute, closed captions, and reactions.
/// It rolls out of the button and back into it (see [FeedSettingsMenuMotion]).
///
/// The popover content is the shared [FeedPlaybackTogglesPill] widget.
/// Pass [video] only on surfaces that should expose owner actions.
class FeedSettingsMenu extends ConsumerStatefulWidget {
  const FeedSettingsMenu({
    super.key,
    this.video,
    this.onOpenChanged,
    this.allowAutoAdvanceWithReducedMotion = false,
  });

  final VideoEvent? video;

  /// See [FeedPlaybackTogglesPill.allowAutoAdvanceWithReducedMotion].
  final bool allowAutoAdvanceWithReducedMotion;

  /// Called with true when the popover opens and false when it closes.
  final ValueChanged<bool>? onOpenChanged;

  @override
  ConsumerState<FeedSettingsMenu> createState() => _FeedSettingsMenuState();
}

class _FeedSettingsMenuState extends ConsumerState<FeedSettingsMenu>
    with SingleTickerProviderStateMixin {
  final OverlayPortalController _controller = OverlayPortalController();
  final LayerLink _link = LayerLink();
  late final OwnerVideoActionsCubit _ownerVideoActionsCubit;
  late final AnimationController _reveal;

  /// Whether the menu is open. Turns false as soon as it starts to close,
  /// while [_controller] keeps showing it until [_reveal] has run back.
  final ValueNotifier<bool> _isShowing = ValueNotifier(false);

  /// The video the menu was opened for. The menu is drawn for it until it has
  /// closed, so it keeps its shape when the feed moves on.
  VideoEvent? _menuVideo;

  /// [_menuVideo] while the feed still shows it, so no action reaches a video
  /// that was replaced.
  VideoEvent? get _actionVideo =>
      _menuVideo?.id == widget.video?.id ? _menuVideo : null;

  @override
  void initState() {
    super.initState();
    _reveal = AnimationController(
      vsync: this,
      duration: FeedSettingsMenuMotion.openDuration,
      reverseDuration: FeedSettingsMenuMotion.closeDuration,
    )..addStatusListener(_onRevealStatusChanged);
    _ownerVideoActionsCubit = OwnerVideoActionsCubit(
      contentDeletionService: () =>
          ref.read(contentDeletionServiceProvider.future),
      videoEventService: () => ref.read(videoEventServiceProvider),
      enforcementRepository: () =>
          ref.read(creatorDeleteEnforcementRepositoryProvider),
    );
  }

  @override
  void didUpdateWidget(FeedSettingsMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isShowing.value || oldWidget.video?.id == widget.video?.id) return;
    // The source can replace an episode without a swipe. Close its menu after
    // the rebuild, and invalidate its actions immediately.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _actionVideo == null) _close();
    });
  }

  @override
  void dispose() {
    final onOpenChanged = widget.onOpenChanged;
    if (_isShowing.value && onOpenChanged != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onOpenChanged(false));
    }
    unawaited(_ownerVideoActionsCubit.close());
    _reveal.dispose();
    _isShowing.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_isShowing.value) {
      _close();
      return;
    }
    _menuVideo = widget.video;
    _controller.show();
    _isShowing.value = true;
    if (context.reduceMotion) {
      _reveal.value = 1;
    } else {
      _reveal.forward();
    }
    widget.onOpenChanged?.call(true);
  }

  void _close() {
    if (!_isShowing.value) return;
    _isShowing.value = false;
    if (context.reduceMotion) {
      _reveal.value = 0;
    } else {
      _reveal.reverse();
    }
    widget.onOpenChanged?.call(false);
  }

  void _onRevealStatusChanged(AnimationStatus status) {
    if (!status.isDismissed) return;
    _controller.hide();
    _menuVideo = null;
  }

  bool get _isOwnVideo {
    final video = _menuVideo;
    if (video == null) return false;
    final currentUserPubkey = ref
        .watch(authServiceProvider)
        .currentPublicKeyHex;
    return currentUserPubkey != null && currentUserPubkey == video.pubkey;
  }

  bool _addingToSeries = false;

  void _addToSeries() {
    final video = _actionVideo;
    if (_addingToSeries ||
        video == null ||
        _ownerVideoActionsCubit.isDeleteInProgress(video.id)) {
      return;
    }
    _close();
    setState(() => _addingToSeries = true);
    runDetached(
      addPublishedVideoToSeries(
        context,
        video,
        isCurrentVideo: () =>
            widget.video?.addressableId == video.addressableId,
      ).whenComplete(() {
        if (mounted) setState(() => _addingToSeries = false);
      }),
      'add published video to series',
      logName: 'FeedSettingsMenu',
      category: LogCategory.ui,
    );
  }

  void _editVideo() {
    final video = _actionVideo;
    if (video == null) return;
    if (_ownerVideoActionsCubit.isDeleteInProgress(video.id)) return;
    _close();
    runDetached(
      VideoMetadataEditRouteData(
        videoId: video.id,
        $extra: video,
      ).push<void>(context),
      'open video metadata editor',
      logName: 'FeedSettingsMenu',
      category: LogCategory.ui,
    );
  }

  Future<void> _confirmDeleteVideo() async {
    final video = _actionVideo;
    if (video == null) return;

    final confirmed = await showOwnerVideoDeleteConfirmationDialog(context);
    if (confirmed && mounted) {
      await _deleteVideo(video);
    }
  }

  Future<void> _deleteVideo(VideoEvent video) async {
    final ownerVideoActionsCubit = _ownerVideoActionsCubit;
    final start = await ownerVideoActionsCubit.deleteVideo(video);
    if (start == OwnerVideoDeleteStart.busy) return;

    if (!mounted) return;

    final operation = ownerVideoActionsCubit.state.forVideo(video.id);
    if (operation.deleteStatus == OwnerVideoDeleteStatus.success) {
      showOwnerVideoCleanupCompletion(
        context,
        ownerVideoActionsCubit,
        video.id,
      );
      final messenger = ScaffoldMessenger.of(context);
      final snackBar = DivineSnackbarContainer.snackBar(
        localizedOwnerVideoDeleteSuccessMessage(context, operation),
        error: operation.cleanupStatus == OwnerVideoCleanupStatus.failed,
      );
      _close();
      messenger.showSnackBar(snackBar);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(
          operation.deleteResult == null
              ? context.l10n.shareMenuDeleteFailedGeneric
              : localizedDeleteFailureMessage(context, operation.deleteResult!),
          error: true,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _controller,
        overlayChildBuilder: (_) => BlocProvider.value(
          value: _ownerVideoActionsCubit,
          child: BlocBuilder<OwnerVideoActionsCubit, OwnerVideoActionsState>(
            builder: (context, state) {
              final video = _menuVideo;
              final operation = state.forVideo(video?.id ?? '');
              final isOwnVideo = _isOwnVideo;
              final canAddToSeries =
                  isOwnVideo &&
                  video != null &&
                  video.referenceKind ==
                      NIP71VideoKinds.addressableShortVideo &&
                  video.hasAddressableDTag &&
                  !video.isVideoReply &&
                  ref.watch(canPostIntoSeriesProvider);
              return _FeedSettingsOverlay(
                link: _link,
                isOpen: _isShowing,
                reveal: _reveal,
                onClose: _close,
                allowAutoAdvanceWithReducedMotion:
                    widget.allowAutoAdvanceWithReducedMotion,
                isOwnVideo: isOwnVideo,
                isAddingToSeries: _addingToSeries,
                onAddToSeries: canAddToSeries ? _addToSeries : null,
                isDeleting:
                    operation.deleteStatus == OwnerVideoDeleteStatus.deleting ||
                    operation.cleanupStatus ==
                        OwnerVideoCleanupStatus.inProgress,
                onEditVideo: _editVideo,
                onDeleteVideo: _confirmDeleteVideo,
              );
            },
          ),
        ),
        child: ValueListenableBuilder<bool>(
          valueListenable: _isShowing,
          builder: (context, isShowing, _) => DivineIconButton(
            icon: isShowing
                ? DivineIconName.x
                : DivineIconName.slidersHorizontal,
            size: DivineIconButtonSize.small,
            type: DivineIconButtonType.ghostOverMedia,
            iconSwapTransition: DivineIconSwap.popTransition,
            semanticLabel: isShowing
                ? context.l10n.videoSettingsMenuClose
                : context.l10n.videoSettingsMenuOpen,
            onPressed: _toggle,
          ),
        ),
      ),
    );
  }
}

/// Overlay rendered while the popover is open or closing: a full-screen tap
/// catcher that dismisses the popover, plus the popover itself anchored 16 px
/// below the trigger button's bottom end corner, so it opens into the screen
/// in either reading direction.
class _FeedSettingsOverlay extends StatelessWidget {
  const _FeedSettingsOverlay({
    required this.link,
    required this.isOpen,
    required this.reveal,
    required this.onClose,
    required this.allowAutoAdvanceWithReducedMotion,
    required this.isOwnVideo,
    required this.isDeleting,
    required this.isAddingToSeries,
    required this.onAddToSeries,
    required this.onEditVideo,
    required this.onDeleteVideo,
  });

  final LayerLink link;

  /// False while the popover closes: it is still drawn, but taps go through it
  /// and screen readers no longer find it.
  final ValueListenable<bool> isOpen;

  /// See [FeedSettingsMenuMotion].
  final Animation<double> reveal;
  final VoidCallback onClose;
  final bool allowAutoAdvanceWithReducedMotion;
  final bool isOwnVideo;
  final bool isDeleting;
  final bool isAddingToSeries;
  final VoidCallback? onAddToSeries;
  final VoidCallback onEditVideo;
  final VoidCallback onDeleteVideo;

  @override
  Widget build(BuildContext context) {
    final textDirection = Directionality.of(context);
    // Wrap the *entire* overlay in a [TextFieldTapRegion]. While the
    // popover is open, every tap inside it — the pill (toggling
    // mute / captions / ...), the empty backdrop (which fires
    // [onClose] to dismiss the popover), and the area behind the
    // popover's X-button trigger in the app bar that the backdrop
    // catcher overlays — is treated as part of the focused
    // TextField's tap-region group. That keeps the inline comment
    // composer's keyboard up while the user adjusts playback, and
    // lets them close the popover (via X or backdrop tap) without
    // also losing the keyboard.
    return TextFieldTapRegion(
      child: ValueListenableBuilder<bool>(
        valueListenable: isOpen,
        builder: (context, isOpen, child) => IgnorePointer(
          ignoring: !isOpen,
          child: ExcludeSemantics(excluding: !isOpen, child: child),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
              ),
            ),
            CompositedTransformFollower(
              link: link,
              targetAnchor: AlignmentDirectional.bottomEnd.resolve(
                textDirection,
              ),
              followerAnchor: AlignmentDirectional.topEnd.resolve(
                textDirection,
              ),
              offset: const Offset(0, 16),
              child: _RevealFromButton(
                reveal: reveal,
                child: Material(
                  color: VineTheme.transparent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isOwnVideo) ...[
                        AnimatedBuilder(
                          animation: reveal,
                          builder: (context, child) => Opacity(
                            opacity: FeedSettingsMenuMotion.opacity(
                              reveal.value,
                            ),
                            child: child,
                          ),
                          child: _OwnerVideoActionsPill(
                            isAddingToSeries: isAddingToSeries,
                            onAddToSeries: onAddToSeries,
                            onEditVideo: onEditVideo,
                            onDeleteVideo: onDeleteVideo,
                            isDeleting: isDeleting,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      FeedPlaybackTogglesPill(
                        reveal: reveal,
                        onAutoAdvanceToggled: onClose,
                        allowAutoAdvanceWithReducedMotion:
                            allowAutoAdvanceWithReducedMotion,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Drops [child] out of the trigger button above its top end corner, and
/// draws it back in as [reveal] runs back to 0.
class _RevealFromButton extends StatelessWidget {
  const _RevealFromButton({required this.reveal, required this.child});

  final Animation<double> reveal;
  final Widget child;

  static const double _buttonCenter = kMinInteractiveDimension / 2;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return AnimatedBuilder(
      animation: reveal,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -FeedSettingsMenuMotion.lift(reveal.value)),
        child: Transform.scale(
          scale: FeedSettingsMenuMotion.scale(reveal.value),
          alignment: AlignmentDirectional.topEnd,
          origin: Offset(isRtl ? _buttonCenter : -_buttonCenter, 0),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _OwnerVideoActionsPill extends StatelessWidget {
  const _OwnerVideoActionsPill({
    required this.isAddingToSeries,
    required this.onAddToSeries,
    required this.onEditVideo,
    required this.onDeleteVideo,
    required this.isDeleting,
  });

  final bool isAddingToSeries;
  final VoidCallback? onAddToSeries;
  final VoidCallback onEditVideo;
  final VoidCallback onDeleteVideo;
  final bool isDeleting;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: VineTheme.scrim30,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: VineTheme.scrim15),
        boxShadow: const [BoxShadow(color: VineTheme.shadow25, blurRadius: 4)],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          alignment: WrapAlignment.end,
          runSpacing: 8,
          spacing: 8,
          children: [
            _OwnerVideoAction(
              icon: DivineIconName.pencilSimpleLine,
              label: context.l10n.shareMenuEditVideo,
              onTap: onEditVideo,
              isDisabled: isDeleting || isAddingToSeries,
            ),
            if (onAddToSeries case final add?)
              _OwnerVideoAction(
                icon: DivineIconName.listNumbers,
                label: context.l10n.videoSeriesPickerTitle,
                onTap: add,
                isBusy: isAddingToSeries,
                isDisabled: isDeleting,
              ),
            _OwnerVideoAction(
              icon: DivineIconName.trash,
              label: context.l10n.shareMenuDeleteVideo,
              onTap: onDeleteVideo,
              isDestructive: true,
              isBusy: isDeleting,
              isDisabled: isAddingToSeries,
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerVideoAction extends StatelessWidget {
  const _OwnerVideoAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
    this.isBusy = false,
    this.isDisabled = false,
  });

  final DivineIconName icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;
  final bool isBusy;
  final bool isDisabled;

  @override
  Widget build(BuildContext context) {
    final color = isDisabled
        ? context.vineColors.secondaryText
        : isDestructive
        ? VineTheme.error
        : context.vineColors.onSurface;
    return Semantics(
      button: true,
      enabled: !isBusy && !isDisabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isBusy || isDisabled ? null : onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: VineTheme.scrim15,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (isBusy)
                  const SizedBox.square(
                    dimension: 18,
                    child: DivineCircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  DivineIcon(icon: icon, color: color, size: 18),
                Flexible(
                  child: Text(
                    label,
                    style: VineTheme.labelSmallFont(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
