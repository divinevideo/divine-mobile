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
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/media_chrome_backdrop.dart';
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
    this.onInteraction,
    this.allowAutoAdvanceWithReducedMotion = false,
  });

  /// Whether to offer the Auto toggle under reduced motion. Pass `true` only
  /// where Auto cuts to the next video instead of animating a page swipe.
  final bool allowAutoAdvanceWithReducedMotion;

  /// Reports an explicit activation of any of the toggles.
  final VoidCallback? onInteraction;

  /// Called after auto-advance is turned on so the host surface can dismiss.
  /// Turning it off leaves the top-bar popover open for other settings.
  ///
  /// Resuming playback is not this callback's job. The feed does that from
  /// the cubit state, whether or not a host passes one.
  final VoidCallback? onAutoAdvanceToggled;

  @override
  Widget build(BuildContext context) {
    final chromeForeground = MediaChromeBackdrop.foregroundOf(context);
    return MediaChromeBackdrop(
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: VineTheme.scrim15),
      boxShadow: const [BoxShadow(color: VineTheme.shadow25, blurRadius: 4)],
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            _PlaybackModeToggle(
              foregroundColor: chromeForeground,
              onAutoAdvanceToggled: onAutoAdvanceToggled,
              onInteraction: onInteraction,
              allowAutoAdvanceWithReducedMotion:
                  allowAutoAdvanceWithReducedMotion,
            ),
            _AudioToggle(
              foregroundColor: chromeForeground,
              onInteraction: onInteraction,
            ),
            _CaptionsToggle(
              foregroundColor: chromeForeground,
              onInteraction: onInteraction,
            ),
            _ReactionsToggle(
              foregroundColor: chromeForeground,
              onInteraction: onInteraction,
            ),
          ],
        ),
      ),
    );
  }
}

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
    required this.onInteraction,
    required this.allowAutoAdvanceWithReducedMotion,
    this.onAutoAdvanceToggled,
  });

  final Color foregroundColor;
  final VoidCallback? onInteraction;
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
          semanticLabel: enabled
              ? context.l10n.videoActionDisableAutoAdvance
              : context.l10n.videoActionEnableAutoAdvance,
          onTap: () {
            onInteraction?.call();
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
            // tap, so their icon never shows it.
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
            color: foregroundColor,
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
    required this.onInteraction,
  });

  final VoidCallback? onInteraction;

  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final isMuted = context.select((VideoVolumeCubit c) => c.state.volume == 0);
    return _PopoverToggle(
      isOn: isMuted,
      semanticLabel: isMuted
          ? context.l10n.videoPlayerUnmute
          : context.l10n.videoPlayerMute,
      onTap: () {
        onInteraction?.call();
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
        color: foregroundColor,
      ),
    );
  }
}

/// Closed-captions toggle. Active state means subtitles are visible.
/// Confirms its new state in a snackbar.
class _CaptionsToggle extends ConsumerWidget {
  const _CaptionsToggle({
    required this.foregroundColor,
    required this.onInteraction,
  });

  final VoidCallback? onInteraction;

  final Color foregroundColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(subtitleVisibilityProvider);
    return _PopoverToggle(
      isOn: enabled,
      semanticLabel: enabled
          ? context.l10n.videoSettingsCaptionsDisable
          : context.l10n.videoSettingsCaptionsEnable,
      onTap: () {
        onInteraction?.call();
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
        color: foregroundColor,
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
    required this.onInteraction,
  });

  final VoidCallback? onInteraction;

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
          semanticLabel: enabled
              ? context.l10n.videoSettingsReactionsDisable
              : context.l10n.videoSettingsReactionsEnable,
          onTap: () {
            onInteraction?.call();
            runDetached(
              cubit.toggle(),
              'persist feed reactions preference',
              logName: 'FeedPlaybackTogglesPill',
              category: LogCategory.ui,
            );
            _showToggleFeedback(
              context,
              enabled
                  ? context.l10n.videoSettingsReactionsOff
                  : context.l10n.videoSettingsReactionsOn,
            );
          },
          child: DivineIcon(
            icon: enabled
                ? DivineIconName.chatCircleFill
                : DivineIconName.chatCircle,
            color: foregroundColor,
          ),
        );
      },
    );
  }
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
  });

  final bool isOn;
  final VoidCallback onTap;
  final Widget child;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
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
