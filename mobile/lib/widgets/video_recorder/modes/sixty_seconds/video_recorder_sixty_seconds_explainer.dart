import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/config/screenshot_mode.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_recorder/remote_record_pause.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Explains the 60s mode the first time this device opens it: the take is
/// cut into parts of at most 6.3 s that post in order as a series, and the
/// cuts can be moved or added in the editor.
abstract final class VideoRecorderSixtySecondsExplainer {
  /// Set once the explanation was shown on this device.
  static const shownPrefsKey = 'sixty_seconds_explained';

  /// The key above belongs to this device, not to an account: someone who
  /// switches accounts has already read it.
  static const List<String> deviceScopedPrefsKeys = [shownPrefsKey];

  /// Shows the explanation over the recorder of [bloc], unless this device
  /// has seen it or screenshots are being captured.
  static Future<void> maybeShow(
    BuildContext context, {
    required SharedPreferences prefs,
    required VideoRecorderBloc bloc,
  }) async {
    if (ScreenshotMode.enabled) return;
    if (prefs.getBool(shownPrefsKey) ?? false) return;
    await prefs.setBool(shownPrefsKey, true);
    if (!context.mounted) return;

    final navigator = Navigator.of(context);
    await showWithRemoteRecordPaused(
      bloc,
      () => VineBottomSheetPrompt.show<void>(
        context: context,
        sticker: .storyboard,
        title: context.l10n.videoRecorderSixtySecondsTitle,
        subtitle: context.l10n.videoRecorderSixtySecondsSubtitle,
        secondaryButtonText: context.l10n.videoRecorderWhySixSecondsButton,
        onSecondaryPressed: navigator.pop,
      ),
    );
  }
}
