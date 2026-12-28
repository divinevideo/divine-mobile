import 'dart:ui' show Rect;

import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:openvine/utils/share_sheet.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:url_launcher/url_launcher.dart';

typedef ExternalUriLauncher = Future<bool> Function(Uri uri);
typedef AndroidIntentFactory = AndroidIntent Function({
  required String action,
  required String data,
});
typedef ShareTextLauncher = Future<void> Function(
  String text, {
  String? subject,
  Rect? sharePositionOrigin,
});

String _buildFallbackShareText({
  required String toEmail,
  required String subject,
  required String body,
}) {
  return 'To: $toEmail\n'
      'Subject: $subject\n\n'
      '$body';
}

/// Launches a support email compose flow with platform-appropriate handoff.
///
/// On Android, this opens the `mailto:` URI with `ACTION_SENDTO`. On other
/// platforms, it launches the URI directly. If no mail client is available, it
/// falls back to the native share sheet.
class SupportEmailComposer {
  SupportEmailComposer({
    Future<bool> Function(Uri uri)? externalUriLauncher,
    AndroidIntentFactory? androidIntentFactory,
    ShareTextLauncher? shareTextLauncher,
  }) : _externalUriLauncher =
           externalUriLauncher ??
           ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication)),
       _androidIntentFactory = androidIntentFactory ?? AndroidIntent.new,
       _shareTextLauncher =
           shareTextLauncher ??
           ((text, {subject, sharePositionOrigin}) async {
             await showShareSheetAtOrigin(
               ShareParams(text: text, subject: subject),
               sharePositionOrigin: sharePositionOrigin,
             );
           });

  final ExternalUriLauncher _externalUriLauncher;
  final AndroidIntentFactory _androidIntentFactory;
  final ShareTextLauncher _shareTextLauncher;

  /// [sharePositionOrigin] anchors the iOS share-sheet popover used as the
  /// fallback when no mail client handles the `mailto:` URI. iPad idiom
  /// rejects the share without it, so widget-layer callers resolve it with
  /// `shareAnchorForContext` before calling.
  Future<void> compose({
    required String toEmail,
    required String subject,
    required String body,
    Rect? sharePositionOrigin,
  }) async {
    final encodedSubject = Uri.encodeComponent(subject);
    final encodedBody = Uri.encodeComponent(body);
    final mailtoUri = Uri.parse(
      'mailto:$toEmail?subject=$encodedSubject&body=$encodedBody',
    );

    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        // Not launchChooser: Android opens a chooser even when no app can take
        // the email, so the share sheet below would never be offered.
        await _androidIntentFactory(
          action: 'android.intent.action.SENDTO',
          data: mailtoUri.toString(),
        ).launch();
        return;
      }

      final launched = await _externalUriLauncher(mailtoUri);
      if (launched) return;

      Log.warning(
        'Support email compose returned false, falling back to share sheet',
        name: 'SupportEmailComposer',
        category: LogCategory.ui,
      );
    } catch (error) {
      Log.warning(
        'Support email compose failed: $error. Falling back to share sheet',
        name: 'SupportEmailComposer',
        category: LogCategory.ui,
      );
    }

    await _shareTextLauncher(
      _buildFallbackShareText(toEmail: toEmail, subject: subject, body: body),
      subject: subject,
      sharePositionOrigin: sharePositionOrigin,
    );
  }
}
