// ABOUTME: Opens a URL in another app and reports failure the same way on
// ABOUTME: every platform.

import 'package:flutter/services.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [uri] in another app, or returns `false` when nothing could open it.
///
/// Use this instead of [launchUrl] wherever a failed launch should tell the
/// user something: on Android [launchUrl] throws when no app handles the link,
/// so code that only checks its result stays silent there.
Future<bool> launchExternalUrl(
  Uri uri, {
  LaunchMode mode = LaunchMode.externalApplication,
}) async {
  try {
    return await launchUrl(uri, mode: mode);
  } on PlatformException catch (e) {
    Log.warning(
      'No app opened a ${uri.scheme} link: ${e.code}',
      name: 'launchExternalUrl',
      category: LogCategory.ui,
    );
    return false;
  }
}
