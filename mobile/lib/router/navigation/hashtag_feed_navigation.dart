// ABOUTME: Opens a hashtag feed from a tapped hashtag and logs a failed push

import 'package:flutter/widgets.dart';
import 'package:openvine/router/routes/search_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Pushes the feed for [tag].
///
/// A failed push is logged under [logName] as "Failed to [description]".
void openHashtagFeed(
  BuildContext context,
  String tag, {
  required String logName,
  String description = 'open hashtag feed',
}) {
  runDetached(
    HashtagRouteData(tag: tag).push<void>(context),
    description,
    logName: logName,
    category: LogCategory.ui,
  );
}
