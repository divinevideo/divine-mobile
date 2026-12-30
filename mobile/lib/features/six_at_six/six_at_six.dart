// ABOUTME: Staff edition binding for one local date and one dedicated tab.
// ABOUTME: Routes only to the existing audience-gated featured feed.

import 'package:openvine/router/route_paths.dart';

/// Both values are required. No edition is selected in a normal build.
class SixAtSix {
  const SixAtSix({required this.date, required this.tabId});

  static const current = SixAtSix(
    date: String.fromEnvironment('DIVINE_SIX_DATE'),
    tabId: String.fromEnvironment('DIVINE_SIX_TAB_ID'),
  );

  final String date;
  final String tabId;

  /// Opening on the viewer's local calendar, rejecting normalized dates.
  DateTime? get start {
    if (!RegExp(r'^ft_[a-z0-9]{8}$').hasMatch(tabId) ||
        !RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$').hasMatch(date)) {
      return null;
    }
    final opening = DateTime.tryParse('${date}T18:00:00');
    if (opening == null || !opening.toIso8601String().startsWith(date)) {
      return null;
    }
    return opening;
  }

  /// Use the next local 6pm even on a daylight saving transition.
  DateTime? get end {
    final opening = start;
    if (opening == null) return null;
    return DateTime(opening.year, opening.month, opening.day + 1, 18);
  }

  bool isOpen(DateTime now) {
    final opening = start;
    return opening != null && !now.isBefore(opening) && now.isBefore(end!);
  }

  /// A URL cannot supply or override the server's featured tab identifier.
  String? route(Uri uri, DateTime now) {
    if (uri.scheme != 'https' ||
        uri.host != 'divine.video' ||
        uri.userInfo.isNotEmpty ||
        uri.hasPort ||
        uri.path != '/six/$date' ||
        !isOpen(now)) {
      return null;
    }
    return RoutePaths.exploreFeaturedCampaign(tabId);
  }
}
