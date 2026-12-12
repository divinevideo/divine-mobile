// ABOUTME: The switch that makes a series play as one video, its episodes
// ABOUTME: running into each other, shared by the new-series and edit forms.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';

/// Switches a series between playing as one video and one episode at a time.
///
/// Sheets paint their surface with a ColoredBox that would hide the tile's
/// ink, so the tile brings its own transparent [Material].
class ContinuousPlaybackSwitchTile extends StatelessWidget {
  /// Creates the switch, showing [value].
  const ContinuousPlaybackSwitchTile({
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// Whether the series plays as one video.
  final bool value;

  /// Called with the new choice, or null while it cannot change.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      type: MaterialType.transparency,
      child: DivineSwitchTile(
        title: l10n.videoSeriesContinuousLabel,
        subtitle: value
            ? l10n.videoSeriesContinuousOnSubtitle
            : l10n.videoSeriesContinuousOffSubtitle,
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
