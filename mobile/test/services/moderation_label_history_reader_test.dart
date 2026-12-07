// ABOUTME: Tests history coverage with explicit network cap evidence.
// ABOUTME: A full timestamp bucket preserves partial warnings but never proves completeness.
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:openvine/services/moderation_label_history_reader.dart';

class _Event extends Fake implements Event {
  _Event(this.id, this.createdAt);
  @override
  final String id;
  @override
  final int createdAt;
}

void main() {
  group('ModerationLabelHistoryReader.read', () {
    final pubkey = '11' * 32;
    QueryResult page(List<Event> events, {bool capped = false}) => QueryResult(
      events: events,
      endedBy: QueryEnd.complete,
      answeredNetworkRelayCount: 1,
      possiblyCapped: capped,
    );
    test(
      'a relay cap smaller than the requested page is not a short-page proof',
      () async {
        final a = _Event('aa' * 32, 3);
        final b = _Event('bb' * 32, 2);
        final c = _Event('cc' * 32, 1);
        final cursors = <int?>[];
        final reader = ModerationLabelHistoryReader(
          pageSize: 500,
          maxPages: 10,
          budget: const Duration(seconds: 5),
          readPage: (filters) async {
            final until = filters.single.until;
            cursors.add(until);
            return until == null
                ? page([a, b], capped: true)
                : until == 2
                ? page([b, c], capped: true)
                : page([c]);
          },
        );
        final result = await reader.read(pubkey, isCurrent: () => true);
        expect(cursors, [null, 2, 1]);
        expect(result.events.map((e) => e.id), [a.id, b.id, c.id]);
        expect(result.stop, LabelerHistoryStop.complete);
        expect(result.completeForPreview, isTrue);
      },
    );
    test(
      'an unpageable second keeps partial warnings and records the gap',
      () async {
        final a = _Event('aa' * 32, 2);
        final b = _Event('bb' * 32, 2);
        final c = _Event('cc' * 32, 1);
        final reader = ModerationLabelHistoryReader(
          pageSize: 2,
          maxPages: 10,
          budget: const Duration(seconds: 5),
          readPage: (filters) async =>
              filters.single.until == 1 ? page([c]) : page([a, b]),
        );
        final result = await reader.read(pubkey, isCurrent: () => true);
        expect(result.events, [a, b, c]);
        expect(result.stop, LabelerHistoryStop.complete);
        expect(result.completeForPreview, isFalse);
      },
    );
    test('a full exhaustive page still pages, because the client trims merged '
        'results to the filter limit', () async {
      final a = _Event('aa' * 32, 3);
      final b = _Event('bb' * 32, 2);
      final c = _Event('cc' * 32, 1);
      final cursors = <int?>[];
      QueryResult exhaustive(List<Event> events) => QueryResult(
        events: events,
        endedBy: QueryEnd.complete,
        answeredNetworkRelayCount: 1,
        confirmedExhaustive: true,
      );
      final reader = ModerationLabelHistoryReader(
        pageSize: 2,
        maxPages: 10,
        budget: const Duration(seconds: 5),
        readPage: (filters) async {
          final until = filters.single.until;
          cursors.add(until);
          return until == null
              ? exhaustive([a, b])
              : until == 2
              ? exhaustive([b, c])
              : exhaustive([c]);
        },
      );
      final result = await reader.read(pubkey, isCurrent: () => true);
      expect(cursors, [null, 2, 1]);
      expect(result.events.map((e) => e.id), [a.id, b.id, c.id]);
      expect(result.stop, LabelerHistoryStop.complete);
      expect(result.completeForPreview, isTrue);
    });

    test('an exhaustive short page ends the history', () async {
      var reads = 0;
      final reader = ModerationLabelHistoryReader(
        pageSize: 2,
        maxPages: 10,
        budget: const Duration(seconds: 5),
        readPage: (_) async {
          reads++;
          return QueryResult(
            events: [_Event('aa' * 32, 2)],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
            confirmedExhaustive: true,
          );
        },
      );
      final result = await reader.read(pubkey, isCurrent: () => true);
      expect(reads, 1);
      expect(result.stop, LabelerHistoryStop.complete);
      expect(result.completeForPreview, isTrue);
    });

    test(
      'a silent, unsent or capped-empty relay never establishes empty history',
      () async {
        for (final result in [
          const QueryResult(events: [], endedBy: QueryEnd.deadline),
          const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
            unsentNetworkRelayCount: 1,
          ),
          page([], capped: true),
        ]) {
          final reader = ModerationLabelHistoryReader(
            pageSize: 2,
            maxPages: 10,
            budget: const Duration(seconds: 5),
            readPage: (_) async => result,
          );
          expect(
            (await reader.read(pubkey, isCurrent: () => true)).stop,
            LabelerHistoryStop.incomplete,
          );
        }
      },
    );
  });
}
