// ABOUTME: The caption pill rendered over video for closed-caption text.
// ABOUTME: Shared by feed playback and the editor's CC preview overlay.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/widgets/media_chrome_backdrop.dart';

/// The rounded scrim pill that renders one caption cue's text over video.
///
/// The scrim-56 tint holds white caption text at 5:1 contrast even over a
/// pure-white frame. Feed cues draw the tint directly over moving frames.
/// The editor preview also blurs the background like the playback toggles.
class CaptionPill extends StatelessWidget {
  /// Creates the pill with the cue [text].
  const CaptionPill({
    required this.text,
    this.label,
    this.blur = true,
    super.key,
  });

  /// The caption text to display.
  final String text;

  /// Optional track attribution, shown separately from the creator's words.
  final String? label;

  /// Disable for feed cues so moving frames only composite the contrast scrim.
  final bool blur;

  @override
  Widget build(BuildContext context) {
    // Display-only: a tap, double-tap or hold on a caption belongs to the
    // video beneath it. Screen readers still read the text.
    return IgnorePointer(
      child: MediaChromeBackdrop(
        blur: blur,
        borderRadius: BorderRadius.circular(12),
        color: VineTheme.scrim56,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (label != null)
                Text(
                  label!,
                  style: VineTheme.captionPillFont(color: VineTheme.whiteText)
                      .copyWith(fontSize: 11),
                ),
              Text(
                text,
                style: VineTheme.captionPillFont(color: VineTheme.whiteText)
                    .copyWith(
                      shadows: const [
                        Shadow(blurRadius: 4, color: VineTheme.shadow25),
                      ],
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
