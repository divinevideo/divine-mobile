// ABOUTME: Opens a hashtag feed, at most one page per frame and only from the
// ABOUTME: page on top, so a quick second tap cannot stack a copy (#9980)

import 'package:flutter/widgets.dart';
import 'package:openvine/router/navigation/link_navigation.dart';
import 'package:openvine/router/routes/search_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Pushes the feed for [tag] if [claimLinkNavigation] allows it.
///
/// A failed push is logged under [logName] as "Failed to [description]".
void openHashtagFeed(
  BuildContext context,
  String tag, {
  required String logName,
  String description = 'open hashtag feed',
}) {
  if (!claimLinkNavigation(context)) return;
  runDetached(
    HashtagRouteData(tag: tag).push<void>(context),
    description,
    logName: logName,
    category: LogCategory.ui,
  );
}
