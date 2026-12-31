// ABOUTME: Says what Align loop does and why it has nothing to offer for the
// ABOUTME: current video.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/loop_unavailable_reason.dart';

/// Explains Align loop and why it cannot help with the video as it is now.
Future<void> showLoopUnavailableSheet(
  BuildContext context,
  LoopUnavailableReason reason,
) {
  final l10n = context.l10n;
  // The sheet opens above the tab shell, so that is where it is closed.
  final navigator = Navigator.of(context, rootNavigator: true);
  final maxSeconds =
      VideoEditorConstants.maxDuration.inMilliseconds /
      Duration.millisecondsPerSecond;
  return VineBottomSheetPrompt.show<void>(
    context: context,
    sticker: .videoClapBoard,
    title: reason == .alreadySmooth
        ? l10n.videoEditorLoopAlreadySmooth
        : l10n.videoEditorLoopUnavailableTitle,
    subtitle: l10n.videoEditorLoopUnavailableBody,
    additionalText: switch (reason) {
      .alreadySmooth => null,
      .noMatch => l10n.videoEditorLoopUnavailableNoMatch,
      .unsupported => l10n.videoEditorLoopUnavailableUnsupported,
      .tooLong => l10n.videoEditorLoopUnavailableTooLong(
        NumberFormat(
          '0.#',
          Localizations.localeOf(context).toString(),
        ).format(maxSeconds),
      ),
      .busy => l10n.videoEditorLoopUnavailableBusy,
    },
    primaryButtonText: l10n.commonClose,
    onPrimaryPressed: navigator.pop,
  );
}
