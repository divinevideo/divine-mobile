// ABOUTME: Staff collection links must address the exact local edition.
// ABOUTME: Covers clock boundaries and fail-closed configuration.

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/features/six_at_six/six_at_six.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/universal_link_resolver.dart';

void main() {
  group(SixAtSix, () {
    const edition = SixAtSix(date: '2027-01-01', tabId: 'ft_a1b2c3d4');
    final start = DateTime(2027, 1, 1, 18);
    final uri = Uri.parse('https://divine.video/six/2027-01-01');

    test('in-app and incoming links use the build binding', () {
      const active = SixAtSix.current;
      final expected = active.start == null
          ? null
          : RoutePaths.exploreFeaturedCampaign(active.tabId);
      final link = active.start == null
          ? uri
          : uri.replace(path: '/six/${active.date}');
      withClock(Clock.fixed(active.start ?? start), () {
        expect(universalLinkToRouterPath(link), expected);
        expect(divineUrlToPushRoute(link), expected);
      });
    });

    test('local edition lasts until the next 6pm', () {
      expect(edition.isOpen(DateTime(2027, 1, 1, 17, 59)), isFalse);
      expect(edition.isOpen(start), isTrue);
      expect(edition.isOpen(DateTime(2027, 1, 2, 17, 59)), isTrue);
      expect(edition.isOpen(DateTime(2027, 1, 2, 18)), isFalse);
    });

    test('link targets only the approved featured feed during its window', () {
      expect(
        edition.route(uri, start),
        RoutePaths.exploreFeaturedCampaign(edition.tabId),
      );
      expect(edition.route(uri, DateTime(2027, 1, 3)), isNull);
      for (final other in [
        uri.replace(host: 'elsewhere.example'),
        uri.replace(scheme: 'http'),
        uri.replace(path: '/six/2027-01-02'),
        uri.replace(path: '/six/2027-01-01/more'),
        uri.replace(userInfo: 'staff'),
        uri.replace(port: 8000),
      ]) {
        expect(edition.route(other, start), isNull);
      }
    });

    test('disabled, malformed and normalized dates cannot select a feed', () {
      for (final invalid in [
        const SixAtSix(date: '', tabId: 'ft_a1b2c3d4'),
        const SixAtSix(date: '2027-02-29', tabId: 'ft_a1b2c3d4'),
        const SixAtSix(date: '2027-01-01', tabId: 'other'),
      ]) {
        expect(invalid.start, isNull);
        expect(invalid.route(uri, start), isNull);
      }
    });
  });
}
