// ABOUTME: Captions editor panel while there is no cue list to show yet.
// ABOUTME: Covers the running transcription and its empty and failed results.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/caption_generation_outcome.dart';
import 'package:openvine/widgets/video_editor/captions_editor/captions_listening_animation.dart';

/// Shown while the clips are being transcribed.
class CaptionsGeneratingView extends StatelessWidget {
  /// Creates the view.
  const CaptionsGeneratingView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _StatusMessage(
      // Above the middle, where the result puts its message over the button.
      padding: const EdgeInsets.fromLTRB(32, 32, 32, 112),
      illustration: const FittedBox(
        fit: .scaleDown,
        child: CaptionsListeningAnimation(),
      ),
      title: l10n.videoEditorCaptionsGeneratingTitle,
      subtitle: l10n.videoEditorCaptionsGeneratingSubtitle,
    );
  }
}

/// What a transcription without captions came to: [failure] is why it failed,
/// or null when it heard no speech.
String captionsFallbackTitle(
  AppLocalizations l10n,
  CaptionGenerationFailure? failure,
) => switch (failure) {
  null => l10n.videoEditorCaptionsNoSpeechTitle,
  .recognizerUnavailable => l10n.videoEditorCaptionsUnavailableTitle,
  .notAuthorized => l10n.videoEditorCaptionsNotAuthorizedTitle,
  .unsupportedAudio || .failed => l10n.videoEditorCaptionsFailedTitle,
};

/// Shown when transcription found no speech or failed: says what happened and
/// offers to write the captions by hand.
class CaptionsFallbackView extends StatelessWidget {
  /// Creates the view.
  const CaptionsFallbackView({
    required this.failure,
    required this.onStartEmpty,
    super.key,
  });

  /// Why transcription failed, or null when it heard no speech.
  final CaptionGenerationFailure? failure;

  /// Starts an empty caption list for the user to fill.
  final VoidCallback onStartEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (DivineStickerName sticker, subtitle) = switch (failure) {
      null => (
        .headphones,
        l10n.videoEditorCaptionsNoSpeechSubtitle,
      ),
      .recognizerUnavailable => (
        .oldFashionMic,
        l10n.videoEditorCaptionsUnavailableSubtitle,
      ),
      .notAuthorized => (
        .padlock,
        l10n.videoEditorCaptionsNotAuthorizedSubtitle,
      ),
      .unsupportedAudio || .failed => (
        .alert,
        l10n.videoEditorCaptionsFailedSubtitle,
      ),
    };
    return _FadeSlideIn(
      child: Column(
        children: [
          Expanded(
            child: _StatusMessage(
              illustration: ExcludeSemantics(
                child: DivineSticker(sticker: sticker),
              ),
              title: captionsFallbackTitle(l10n, failure),
              subtitle: subtitle,
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: DivineButton(
                label: l10n.videoEditorCaptionsStartEmptyButton,
                expanded: true,
                onPressed: onStartEmpty,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// An [illustration] over a headline and a sentence, centered in the panel.
/// Scrolls when large text needs more height than the panel has.
class _StatusMessage extends StatelessWidget {
  const _StatusMessage({
    required this.illustration,
    required this.title,
    required this.subtitle,
    this.padding = const EdgeInsets.all(32),
  });

  final EdgeInsets padding;
  final Widget illustration;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: padding,
            child: Column(
              mainAxisAlignment: .center,
              children: [
                illustration,
                const SizedBox(height: 32),
                DivineWordFitText(
                  title,
                  textAlign: .center,
                  style: VineTheme.headlineSmallFont(
                    color: context.vineColors.primaryText,
                  ),
                ),
                const SizedBox(height: 8),
                DivineWordFitText(
                  subtitle,
                  textAlign: .center,
                  style: VineTheme.bodyLargeFont(
                    color: context.vineColors.onSurfaceVariant,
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

/// Eases its [child] in once, so the result does not snap in over the
/// listening animation. Instant with reduced motion.
class _FadeSlideIn extends StatelessWidget {
  const _FadeSlideIn({required this.child});

  static const double _slideDistance = 16;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 320).autoReduceMotion(context),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, _slideDistance * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
