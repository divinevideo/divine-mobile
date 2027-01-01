// ABOUTME: Scrim-30 capsule with the feed playback toggles
// ABOUTME: (compilations / mute / closed-captions / reactions). Rendered both
// ABOUTME: as the body of the top-bar settings popover and above the play
// ABOUTME: affordance in the paused-video overlay. Compilations, captions
// ABOUTME: and reactions confirm their new state in a snackbar.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/feed_reactions/feed_reactions_cubit.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/subtitle_providers.dart';
import 'package:openvine/screens/feed/feed_auto_advance_cubit.dart';
import 'package:openvine/ui/desktop/desktop_tooltip.dart';
import 'package:openvine/ui/feed_keyboard_shortcuts.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_shortcuts.dart';
import 'package:openvine/widgets/media_chrome_backdrop.dart';
import 'package:openvine/widgets/video_feed_item/feed_settings_menu_motion.dart';
import 'package:unified_logger/unified_logger.dart';

/// Scrim-30 backdrop-blurred capsule housing the playback toggles:
/// auto-advance ("compilations"), audio mute, closed-captions, and reactions.
///
/// All are feed-wide controls; captions and reactions persist a global
/// preference.
class FeedPlaybackTogglesPill extends StatelessWidget {
  const FeedPlaybackTogglesPill({
    super.key,
    this.onAutoAdvanceToggled,
    this.allowAutoAdvanceWithReducedMotion = false,
    this.reveal = kAlwaysCompleteAnimation,
  });

  /// Unrolls the pill from its trailing end while this runs from 0 to 1, as
  /// [FeedSettingsMenuMotion] describes. Shown in full by default.
  final Animation<double> reveal;

  /// Whether to offer the Auto toggle under reduced motion. Pass `true` only
  /// where Auto cuts to the next video instead of animating a page swipe.
  final bool allowAutoAdvanceWithReducedMotion;

  /// Called after auto-advance is turned on so the host surface can dismiss.
  /// Turning it off leaves the top-bar popover open for other settings.
  ///
  /// Resuming playback is not this callback's job. The feed does that from
  /// the cubit state, whether or not a host passes one.
  final VoidCallback? onAutoAdvanceToggled;

  @override
  Widget build(BuildContext context) {
    final chromeForeground = MediaChromeBackdrop.foregroundOf(context);
    final background = MediaChromeBackdrop.backgroundOf(context);
    final toggles = [
      _PlaybackModeToggle(
        foregroundColor: chromeForeground,
        onAutoAdvanceToggled: onAutoAdvanceToggled,
        allowAutoAdvanceWithReducedMotion: allowAutoAdvanceWithReducedMotion,
      ),
      _AudioToggle(foregroundColor: chromeForeground),
      _CaptionsToggle(foregroundColor: chromeForeground),
      _ReactionsToggle(foregroundColor: chromeForeground),
    ];
    return AnimatedBuilder(
      animation: reveal,
      builder: (context, child) {
        // Fades the colors rather than the pill: inside an Opacity layer the
        // backdrop blur has no video to blur.
        final opacity = FeedSettingsMenuMotion.opacity(reveal.value);
        return MediaChromeBackdrop(
          color: background.fadedBy(opacity),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: VineTheme.scrim15.fadedBy(opacity)),
          boxShadow: [
            BoxShadow(
              color: VineTheme.shadow25.fadedBy(opacity),
              blurRadius: 4,
            ),
          ],
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            widthFactor: FeedSettingsMenuMotion.widthFactor(reveal.value),
            heightFactor: 1,
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            for (final (index, toggle) in toggles.indexed)
              _ToggleReveal(
                reveal: reveal,
                order: toggles.length - 1 - index,
                child: toggle,
              ),
          ],
        ),
      ),
    );
  }
}

extension on Color {
  Color fadedBy(double opacity) => withValues(alpha: a * opacity);
}

/// Pops a toggle into the pill as number [order] while the pill unrolls.
class _ToggleReveal extends StatelessWidget {
  const _ToggleReveal({
    required this.reveal,
    required this.order,
    required this.child,
  });

  final Animation<double> reveal;
  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: reveal,
    builder: (context, child) => Opacity(
      opacity: FeedSettingsMenuMotion.toggleOpacity(reveal.value, order),
      child: Transform.scale(
        scale: FeedSettingsMenuMotion.toggleScale(reveal.value, order),
        child: child,
      ),
    ),
    child: child,
  );
}

/// The same four toggles laid out for the desktop stage: side by side in the
/// bar over the video, each with a short label under its icon instead of
/// behind the More button.
///
/// Over the stage, so its colors are fixed, like the rest of the chrome over
/// media: an on toggle has a green icon and a white label.
class FeedPlaybackToggleBar extends StatelessWidget {
  const FeedPlaybackToggleBar({
    this.onAutoAdvanceToggled,
    super.key,
  });

  /// See [FeedPlaybackTogglesPill.onAutoAdvanceToggled].
  final VoidCallback? onAutoAdvanceToggled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Flexible(
          child: _PlaybackModeToggle(
            foregroundColor: VineTheme.onSurfaceVariant,
            onAutoAdvanceToggled: onAutoAdvanceToggled,
            allowAutoAdvanceWithReducedMotion: false,
            label: l10n.desktopToggleAutoAdvance,
          ),
        ),
        Flexible(
          child: _AudioToggle(
            foregroundColor: VineTheme.onSurfaceVariant,
            label: l10n.menuBarMute,
          ),
        ),
        Flexible(
          child: _CaptionsToggle(
            foregroundColor: VineTheme.onSurfaceVariant,
            label: l10n.videoEditorCaptionsLabel,
          ),
        ),
        Flexible(
          child: _ReactionsToggle(
            foregroundColor: VineTheme.onSurfaceVariant,
            label: l10n.desktopToggleReactions,
          ),
        ),
      ],
    );
  }
}

/// The color of a toggle's icon: [foregroundColor] in the pill, and green
/// for an on toggle under a [label], as in the bar over the desktop stage.
Color _toggleIconColor({
  required Color foregroundColor,
  required bool isOn,
  required String? label,
}) => label != null && isOn ? VineTheme.vineGreen : foregroundColor;

/// Auto-advance ("compilations") toggle. Confirms its new state in a
/// snackbar. Hidden when the OS-level
/// reduced-motion preference is set and Auto would animate between pages.
/// Also hidden when no [FeedAutoAdvanceCubit] is provided
/// in the surrounding scope, so the pill can be rendered in any
/// surface without requiring callers to wire up the cubit when they
/// don't use auto-advance.
///
/// Turning it on turns reactions off: they hold the viewer on each video, so
/// Auto would read as on without ever advancing.
class _PlaybackModeToggle extends StatelessWidget {
  const _PlaybackModeToggle({
    required this.foregroundColor,
    required this.allowAutoAdvanceWithReducedMotion,
    this.onAutoAdvanceToggled,
    this.label,
  });

  /// Shown under the icon in the bar over the desktop stage; null in the
  /// pill.
  final String? label;

  final Color foregroundColor;
  final VoidCallback? onAutoAdvanceToggled;
  final bool allowAutoAdvanceWithReducedMotion;

  @override
  Widget build(BuildContext context) {
    if (!allowAutoAdvanceWithReducedMotion &&
        MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    final cubit = _maybeReadFeedAutoAdvanceCubit(context);
    if (cubit == null) return const SizedBox.shrink();

    return BlocSelector<FeedAutoAdvanceCubit, FeedAutoAdvanceState, bool>(
      bloc: cubit,
      selector: (state) => state.enabled,
      builder: (context, enabled) {
        return _PopoverToggle(
          isOn: enabled,
          label: label,
          semanticLabel: enabled
              ? context.l10n.videoActionDisableAutoAdvance
              : context.l10n.videoActionEnableAutoAdvance,
          onTap: () {
            cubit.toggle();
            if (!cubit.state.isEffectivelyActive) {
              cubit.clearPendingPaginationAdvance();
            }
            final reactions = context.read<FeedReactionsCubit?>();
            final turnsReactionsOff =
                cubit.state.enabled && reactions != null && reactions.state;
            if (turnsReactionsOff) {
              runDetached(
                reactions.setEnabled(enabled: false),
                'turn feed reactions off for auto-advance',
                logName: 'FeedPlaybackTogglesPill',
                category: LogCategory.ui,
              );
            }
            // The snackbar is a live region, so it carries the screen-reader
            // announcement on its own — no separate `announceDetached`, which
            // would make a reader speak twice with two different strings.
            // It also names reactions going off: the popover closes on this
            // tap, so their icon shows it only for a moment.
            _showToggleFeedback(
              context,
              [
                if (cubit.state.enabled)
                  context.l10n.videoSettingsAutoAdvanceOn
                else
                  context.l10n.videoSettingsAutoAdvanceOff,
                if (turnsReactionsOff) context.l10n.videoSettingsReactionsOff,
              ].join(' · '),
              duration: turnsReactionsOff
                  ? _FeedPlaybackToggles.twoChangesFeedbackDuration
                  : _FeedPlaybackToggles.feedbackDuration,
            );
            if (cubit.state.enabled) {
              onAutoAdvanceToggled?.call();
            }
          },
          child: DivineIcon(
            icon: enabled
                ? DivineIconName.playbackModeOn
                : DivineIconName.playbackModeOff,
            color: _toggleIconColor(
              foregroundColor: foregroundColor,
              isOn: enabled,
              label: label,
            ),
          ),
        );
      },
    );
  }
}

/// Audio mute toggle. Drives [VideoVolumeCubit] directly.
class _AudioToggle extends StatelessWidget {
  const _AudioToggle({
    required this.foregroundColor,
    this.label,
  });

  /// Shown under the icon in the bar over the desktop stage; null in the
  /// pill.
  final String? label;

  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final isMuted = context.select((VideoVolumeCubit c) => c.state.volume == 0);
    return _PopoverToggle(
      isOn: isMuted,
      label: label,
      shortcut: FeedShortcutKeys.toggleMute,
      semanticLabel: isMuted
          ? context.l10n.videoPlayerUnmute
          : context.l10n.videoPlayerMute,
      onTap: () {
        context.read<VideoVolumeCubit>().onPlaybackVolumeChanged(
          isMuted ? 1 : 0,
        );
        announceDetached(
          context,
          isMuted
              ? context.l10n.videoPlayerUnmute
              : context.l10n.videoPlayerMute,
          description: 'announce mute toggle',
          logName: 'FeedPlaybackTogglesPill',
        );
      },
      child: DivineIcon(
        icon: isMuted
            ? DivineIconName.speakerSimpleSlash
            : DivineIconName.speakerSimpleHigh,
        color: _toggleIconColor(
          foregroundColor: foregroundColor,
          isOn: isMuted,
          label: label,
        ),
      ),
    );
  }
}

/// Closed-captions toggle. Active state means subtitles are visible.
/// Confirms its new state in a snackbar.
class _CaptionsToggle extends ConsumerWidget {
  const _CaptionsToggle({
    required this.foregroundColor,
    this.label,
  });

  /// Shown under the icon in the bar over the desktop stage; null in the
  /// pill.
  final String? label;

  final Color foregroundColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(subtitleVisibilityProvider);
    return _PopoverToggle(
      isOn: enabled,
      label: label,
      semanticLabel: enabled
          ? context.l10n.videoSettingsCaptionsDisable
          : context.l10n.videoSettingsCaptionsEnable,
      onTap: () {
        runDetached(
          ref.read(subtitleVisibilityProvider.notifier).setEnabled(!enabled),
          'persist global captions preference',
          logName: 'FeedPlaybackTogglesPill',
          category: LogCategory.ui,
        );
        _showToggleFeedback(
          context,
          enabled
              ? context.l10n.videoSettingsCaptionsOff
              : context.l10n.videoSettingsCaptionsOn,
        );
      },
      child: DivineIcon(
        icon: enabled
            ? DivineIconName.closedCaptioningFill
            : DivineIconName.closedCaptioning,
        color: _toggleIconColor(
          foregroundColor: foregroundColor,
          isOn: enabled,
          label: label,
        ),
      ),
    );
  }
}

/// "Show reactions" toggle. Active state means the feed shows each video's
/// top comment after its first loop. Confirms its new state in a snackbar.
/// Hidden when no [FeedReactionsCubit] is provided, like the auto-advance
/// toggle without its cubit.
class _ReactionsToggle extends StatelessWidget {
  const _ReactionsToggle({
    required this.foregroundColor,
    this.label,
  });

  /// Shown under the icon in the bar over the desktop stage; null in the
  /// pill.
  final String? label;

  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FeedReactionsCubit?>();
    if (cubit == null) return const SizedBox.shrink();

    return BlocBuilder<FeedReactionsCubit, bool>(
      bloc: cubit,
      builder: (context, enabled) {
        return _PopoverToggle(
          isOn: enabled,
          label: label,
          shortcut: DesktopStageShortcuts.toggleReactions,
          semanticLabel: enabled
              ? context.l10n.videoSettingsReactionsDisable
              : context.l10n.videoSettingsReactionsEnable,
          onTap: () {
            toggleFeedReactions(context, cubit);
          },
          child: DivineIcon(
            icon: enabled
                ? DivineIconName.chatCircleFill
                : DivineIconName.chatCircle,
            color: _toggleIconColor(
              foregroundColor: foregroundColor,
              isOn: enabled,
              label: label,
            ),
          ),
        );
      },
    );
  }
}

/// Turns Reactions mode on or off through [cubit] and confirms the new state
/// in a snackbar.
void toggleFeedReactions(BuildContext context, FeedReactionsCubit cubit) {
  final wasOn = cubit.state;
  runDetached(
    cubit.toggle(),
    'persist feed reactions preference',
    logName: 'FeedPlaybackTogglesPill',
    category: LogCategory.ui,
  );
  _showToggleFeedback(
    context,
    wasOn
        ? context.l10n.videoSettingsReactionsOff
        : context.l10n.videoSettingsReactionsOn,
  );
}

/// 48 px touch target wrapping a 12 px-padded scrim button (40 px
/// visible at 20 px radius). Background flips between scrim-15 (off)
/// and scrim-50 (on).
class _PopoverToggle extends StatelessWidget {
  const _PopoverToggle({
    required this.isOn,
    required this.onTap,
    required this.child,
    required this.semanticLabel,
    this.label,
    this.shortcut,
  });

  final bool isOn;
  final VoidCallback onTap;
  final Widget child;
  final String semanticLabel;

  /// When set, the toggle is drawn for the bar over the desktop stage: the
  /// icon over this label, both brighter while the toggle is on.
  final String? label;

  /// The key that does the same on the desktop stage, which the toggle's
  /// tooltip there shows.
  final SingleActivator? shortcut;

  @override
  Widget build(BuildContext context) {
    final label = this.label;
    if (label != null) {
      final toggle = Semantics(
        button: true,
        toggled: isOn,
        label: semanticLabel,
        container: true,
        excludeSemantics: true,
        onTap: onTap,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  SizedBox.square(dimension: 24, child: child),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VineTheme.labelSmallFont(
                      color: isOn
                          ? VineTheme.whiteText
                          : VineTheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      // Keep the full label available when the bar has to shorten it.
      return DesktopTooltip(
        label: label,
        shortcut: shortcut,
        side: DesktopTooltipSide.below,
        child: toggle,
      );
    }
    final bg = isOn ? VineTheme.scrim50 : VineTheme.scrim15;
    return Semantics(
      button: true,
      toggled: isOn,
      label: semanticLabel,
      container: true,
      explicitChildNodes: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox.square(dimension: 24, child: child),
          ),
        ),
      ),
    );
  }
}

FeedAutoAdvanceCubit? _maybeReadFeedAutoAdvanceCubit(BuildContext context) =>
    context.read<FeedAutoAdvanceCubit?>();

/// Confirms a toggle's new state in a snackbar.
///
/// The icons alone don't say what auto-advance, captions and reactions
/// actually do, and unlike mute none has an immediately perceivable effect,
/// so the banner names the state the tap just produced. Any banner still on
/// screen is replaced rather than queued, so rapid toggling always shows the
/// current state.
///
/// Uses `removeCurrentSnackBar` rather than `hideCurrentSnackBar`: hiding only
/// *starts* the exit animation, and the entry leaves `ScaffoldMessenger`'s
/// queue when that animation reports `dismissed`, so the banner shown next
/// lands behind the departing one. Removing drops it in the same frame, which
/// is what makes this a replace instead of a queue.
void _showToggleFeedback(
  BuildContext context,
  String message, {
  Duration duration = _FeedPlaybackToggles.feedbackDuration,
}) {
  ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(
      DivineSnackbarContainer.snackBar(
        message,
        duration: duration,
      ),
    );
}

abstract class _FeedPlaybackToggles {
  /// Long enough to read two words, short enough not to sit over the video.
  static const feedbackDuration = Duration(seconds: 2);

  /// For a banner that names two changes.
  static const twoChangesFeedbackDuration = Duration(seconds: 3);
}
