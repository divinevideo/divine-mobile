// ABOUTME: Tests the calendar event an RSVP sticker publishes: its tags and the
// ABOUTME: address viewers answer it at.

import 'package:rsvp_repository/rsvp_repository.dart';
import 'package:test/test.dart';

void main() {
  group(CalendarEvent, () {
    final pubkey = 'a' * 64;
    final event = CalendarEvent(
      id: 'skate-1',
      title: 'Skate session',
      // 2026-12-05 14:00 UTC.
      start: DateTime.utc(2026, 12, 5, 14),
    );

    group('toTags', () {
      test('carries the id, title, start and the day it starts on', () {
        expect(event.toTags(), [
          ['d', 'skate-1'],
          ['title', 'Skate session'],
          ['start', '1796479200'],
          ['D', '${1796479200 ~/ 86400}'],
        ]);
      });

      test('writes a local start in UTC seconds', () {
        final local = CalendarEvent(
          id: 'x',
          title: 'x',
          start: DateTime.utc(2026, 12, 5, 14).toLocal(),
        );

        expect(local.startSeconds, equals(1796479200));
        expect(
          local,
          equals(CalendarEvent(id: 'x', title: 'x', start: event.start)),
        );
      });
    });

    group('addressOf', () {
      test('names the kind, the publisher and the id', () {
        expect(event.addressOf(pubkey), equals('31923:$pubkey:skate-1'));
      });
    });

    group('idOfAddress', () {
      test('reads the id of a calendar event address', () {
        expect(
          CalendarEvent.idOfAddress('31923:$pubkey:a:b'),
          equals('a:b'),
        );
      });

      test('reads no id from another kind or an empty id', () {
        expect(CalendarEvent.idOfAddress('34236:$pubkey:x'), isNull);
        expect(CalendarEvent.idOfAddress('31923:$pubkey:'), isNull);
        expect(CalendarEvent.idOfAddress('31923'), isNull);
      });
    });

    group('pubkeyOfAddress', () {
      test('reads the publisher of a calendar event address', () {
        expect(
          CalendarEvent.pubkeyOfAddress('31923:$pubkey:x'),
          equals(pubkey),
        );
      });

      test('reads no publisher from an address without one', () {
        expect(CalendarEvent.pubkeyOfAddress('31923::x'), isNull);
        expect(CalendarEvent.pubkeyOfAddress('1:$pubkey:x'), isNull);
      });
    });
  });

  group(RsvpStatus, () {
    test('parses the statuses NIP-52 names, and nothing else', () {
      expect(RsvpStatus.parse('accepted'), equals(RsvpStatus.accepted));
      expect(RsvpStatus.parse('tentative'), equals(RsvpStatus.tentative));
      expect(RsvpStatus.parse('maybe'), isNull);
      expect(RsvpStatus.parse(null), isNull);
    });
  });
}
