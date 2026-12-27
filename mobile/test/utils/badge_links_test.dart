import 'package:badge_repository/badge_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/screens/badges/badge_award_screen.dart';
import 'package:openvine/screens/badges/badge_detail_screen.dart';
import 'package:openvine/screens/badges/badge_editor_screen.dart';
import 'package:openvine/screens/badges/badge_videos_screen.dart';
import 'package:openvine/utils/badge_links.dart';

void main() {
  final issuer = '2'.padLeft(64, '0');
  final identifiers = [
    'a' * 255,
    'a' * 256,
    '界' * 85,
    '界' * 86,
    '${'a' * 256}:/?# ',
  ];
  group('badgeShareReference', () {
    for (final identifier in identifiers) {
      test(
        'sharing preserves the full ${identifier.length}-character badge',
        () {
          final coordinate = BadgeCoordinate(
            pubkey: issuer,
            identifier: identifier,
          );
          final shared = badgeShareReference(coordinate);
          if (identifier == 'a' * 255 || identifier == '界' * 85) {
            final uri = Uri.parse(shared);
            expect(uri.host, 'badges.divine.video');
            expect(
              BadgeCoordinate.fromNaddr(uri.pathSegments.last)?.identifier,
              identifier,
            );
          } else {
            expect(shared, '30009:$issuer:$identifier');
          }
        },
      );
    }
  });
  group('badgeRouteReference', () {
    for (final identifier in identifiers) {
      for (final entry in <String, String Function(BadgeCoordinate)>{
        'detail': BadgeDetailScreen.pathFor,
        'videos': BadgeVideosScreen.pathFor,
        'edit': BadgeEditorScreen.editPathFor,
        'award': BadgeAwardScreen.pathFor,
      }.entries) {
        test(
          '${entry.key} preserves the full ${identifier.length}-character coordinate',
          () {
            final coordinate = BadgeCoordinate(
              pubkey: issuer,
              identifier: identifier,
            );
            final route = Uri.parse(entry.value(coordinate));
            final decoded = BadgeCoordinate.tryParse(route.pathSegments[2]);
            expect(decoded?.identifier, identifier);
            expect(decoded?.pubkey, issuer);
          },
        );
      }
    }
  });
  group('badgeSeriesReference', () {
    final curatorA = 'a'.padLeft(64, '0');
    final curatorB = 'b'.padLeft(64, '0');

    Nip58BadgeDefinition makeDefinition(List<List<String>> tags) {
      return Nip58BadgeDefinition(
        event: Event.fromJson({
          'id': '1'.padLeft(64, '0'),
          'pubkey': issuer,
          'created_at': 1000,
          'kind': 30009,
          'tags': tags,
          'content': '',
          'sig': '',
        }),
        coordinate: '30009:$issuer:diviner-of-the-week',
        dTag: 'diviner-of-the-week',
        name: 'Diviner of the Week',
      );
    }

    test('prefers a series-marked kind-30005 a tag over other lists', () {
      final def = makeDefinition([
        ['a', '30005:$curatorA:other-list', 'wss://relay.divine.video'],
        [
          'a',
          '30005:${curatorB.toUpperCase()}:diviner-of-the-week',
          'wss://relay.divine.video',
          'series',
        ],
      ]);

      final series = badgeSeriesReference(def);
      expect(series, isNotNull);
      expect(series!.pubkey, curatorB);
      expect(series.listId, 'diviner-of-the-week');
    });

    test('falls back to the first valid kind-30005 tag', () {
      final def = makeDefinition([
        ['a', '30005:$curatorA:diviner-of-the-day'],
      ]);

      final series = badgeSeriesReference(def);
      expect(series?.pubkey, curatorA);
      expect(series?.listId, 'diviner-of-the-day');
    });

    test('skips series IDs that the router removes from the path', () {
      for (final id in ['.', '..']) {
        final def = makeDefinition([
          ['a', '30005:$curatorA:highlights'],
          ['a', '30005:$curatorB:$id', '', 'series'],
        ]);

        expect(badgeSeriesReference(def)?.listId, 'highlights');
      }
    });

    test(
      'ignores non-30005 tags, malformed pubkeys, and empty identifiers',
      () {
        expect(badgeSeriesReference(null), isNull);
        expect(
          badgeSeriesReference(
            makeDefinition([
              ['a', '30009:$curatorA:diviner-of-the-day'],
              ['a', '30005:not-hex:diviner-of-the-day', '', 'series'],
              ['a', '30005:$curatorA:'],
            ]),
          ),
          isNull,
        );
      },
    );
  });
}
