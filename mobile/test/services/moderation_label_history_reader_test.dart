// ABOUTME: Tests history coverage with explicit per-relay network evidence.
// ABOUTME: Unreachable timestamp buckets preserve warnings without enabling previews.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:openvine/services/moderation_label_history_reader.dart';

const _relayA = 'wss://a.example';
const _relayB = 'wss://b.example';
const _relayC = 'wss://c.example';

class _Event extends Fake implements Event {
  _Event(this.id, this.createdAt);
  @override
  final String id;
  @override
  final int createdAt;
}

QueryRelaySummary _summary(
  String url,
  List<Event> events, {
  bool capped = false,
  bool finish = false,
  bool authRestricted = false,
}) => QueryRelaySummary(
  url: url,
  oldestCreatedAt: events
      .map((event) => event.createdAt)
      .reduce(
        (a, b) => a < b ? a : b,
      ),
  capped: capped,
  boundaryComplete: finish,
  authRestricted: authRestricted,
);

QueryResult _page(
  List<Event> events, {
  bool capped = false,
  bool finish = false,
  List<QueryRelaySummary>? relays,
  List<String> sentTo = const [_relayA],
  List<String> cappedWithoutEvents = const [],
  List<String> authRestrictedRelays = const [],
  int unsent = 0,
  int unanswered = 0,
  int? answered,
  Map<String, String> refused = const {},
}) => QueryResult(
  events: events,
  endedBy: QueryEnd.complete,
  answeredNetworkRelayCount: answered ?? sentTo.length,
  unsentNetworkRelayCount: unsent,
  unansweredRelayCount: unanswered,
  closedRelayReasons: refused,
  possiblyCapped: capped,
  confirmedExhaustive: finish,
  relays:
      relays ??
      [
        if (events.isNotEmpty)
          _summary(_relayA, events, capped: capped, finish: finish),
      ],
  sentTo: sentTo,
  cappedWithoutEvents: cappedWithoutEvents,
  authRestrictedRelays: authRestrictedRelays,
);

void main() {
  group('ModerationLabelHistoryReader.read', () {
    final pubkey = '11' * 32;

    test(
      'a released preview continuation retains issued rows but starts no page',
      () async {
        var current = true;
        var reads = 0;
        final held = Completer<QueryResult>();
        final warning = _Event('64' * 32, 100);
        final reader = ModerationLabelHistoryReader(
          pageSize: 2,
          maxPages: 10,
          budget: const Duration(seconds: 5),
          readPage: (_) {
            reads++;
            return reads == 1 ? held.future : Future.value(_page([]));
          },
        );
        final result = reader.read(
          pubkey,
          isCurrent: () => true,
          canContinue: () => current,
        );
        expect(reads, 1);
        current = false;
        held.complete(_page([warning], capped: true));
        final stopped = await result;
        expect(reads, 1);
        expect(stopped.stop, LabelerHistoryStop.cancelled);
        expect(stopped.events, [warning]);
        expect(stopped.coveredRelays, isEmpty);
      },
    );

    test('paging auth history never certifies withheld newer warnings', () async {
      final known = _Event('aa' * 32, 100);
      var reads = 0;
      final reader = ModerationLabelHistoryReader(
        pageSize: 500,
        maxPages: 10,
        budget: const Duration(seconds: 5),
        readPage: (_) async {
          reads++;
          // A warning at 150 is withheld by authorization. A later page below
          // 100 could finish but would say nothing about that missing warning.
          return reads == 1
              ? _page(
                  [known],
                  capped: true,
                  relays: [
                    _summary(
                      _relayA,
                      [known],
                      capped: true,
                      authRestricted: true,
                    ),
                  ],
                )
              : _page([], finish: true);
        },
      );
      final result = await reader.read(pubkey, isCurrent: () => true);
      expect(result.stop, LabelerHistoryStop.incomplete);
      expect(result.coveredRelays, isEmpty);
      expect(result.completeForPreview, isFalse);
      expect(result.authRestricted, isTrue);
      expect(result.positiveHistoryComplete, isTrue);
      expect(result.events, [known]);
      expect(reads, 2);
    });

    test('an empty auth relay does not stop healthy positive paging', () async {
      final newest = _Event('aa' * 32, 200);
      final boundary = _Event('bb' * 32, 100);
      final older = _Event('cc' * 32, 50);
      final cursors = <int?>[];
      final reader = ModerationLabelHistoryReader(
        pageSize: 2,
        maxPages: 10,
        budget: const Duration(seconds: 5),
        readPage: (filters) async {
          final until = filters.single.until;
          cursors.add(until);
          final rows = until == null
              ? [newest, boundary]
              : until == 100
              ? [older]
              : <Event>[];
          return _page(
            rows,
            capped: true,
            sentTo: [_relayA, _relayB],
            relays: [
              if (rows.isNotEmpty)
                _summary(
                  _relayB,
                  rows,
                  capped: until == null,
                  finish: until != null,
                ),
            ],
            cappedWithoutEvents: [_relayA],
            authRestrictedRelays: [_relayA],
          );
        },
      );
      final result = await reader.read(pubkey, isCurrent: () => true);
      expect(result.events, [newest, boundary, older]);
      expect(cursors, [null, 100, 50]);
      expect(result.stop, LabelerHistoryStop.incomplete);
      expect(result.authRestricted, isTrue);
      expect(result.completeForPreview, isFalse);
      expect(result.coveredRelays, isEmpty);
    });

    test(
      'auth evidence survives bounds without admitting unfinished positives',
      () async {
        final known = _Event('aa' * 32, 100);
        for (final config in [
          (pages: 1, budget: const Duration(seconds: 5)),
          (pages: 10, budget: Duration.zero),
        ]) {
          var reads = 0;
          final reader = ModerationLabelHistoryReader(
            pageSize: 2,
            maxPages: config.pages,
            budget: config.budget,
            readPage: (_) async {
              reads++;
              return _page(
                [known],
                capped: true,
                sentTo: [_relayA, _relayB],
                authRestrictedRelays: [_relayA],
                cappedWithoutEvents: [_relayA],
                relays: [
                  _summary(_relayB, [known], capped: true),
                ],
              );
            },
          );
          final result = await reader.read(pubkey, isCurrent: () => true);
          expect(reads, 1);
          expect(result.events, [known]);
          expect(result.authRestricted, isTrue);
          expect(result.positiveHistoryComplete, isFalse);
          expect(result.completeForPreview, isFalse);
          expect(result.stop, LabelerHistoryStop.incomplete);
          expect(result.coveredRelays, isEmpty);
        }
      },
    );
    test(
      'a later positive coverage gap cannot be hidden by earlier auth',
      () async {
        final known = _Event('aa' * 32, 100);
        for (final gap in [
          _page([], sentTo: [_relayA, _relayB], refused: {_relayB: 'blocked'}),
          _page([], sentTo: [_relayA]),
          _page([], sentTo: [_relayA, _relayB, _relayC]),
          _page([], sentTo: [_relayA, _relayB], cappedWithoutEvents: [_relayB]),
        ]) {
          var reads = 0;
          final reader = ModerationLabelHistoryReader(
            pageSize: 2,
            maxPages: 10,
            budget: const Duration(seconds: 5),
            readPage: (_) async => ++reads == 1
                ? _page(
                    [known],
                    capped: true,
                    sentTo: [_relayA, _relayB],
                    authRestrictedRelays: [_relayA],
                    cappedWithoutEvents: [_relayA],
                    relays: [
                      _summary(_relayB, [known], capped: true),
                    ],
                  )
                : gap,
          );
          final result = await reader.read(pubkey, isCurrent: () => true);
          expect(reads, 2);
          expect(result.events, [known]);
          expect(result.authRestricted, isTrue);
          expect(result.positiveHistoryComplete, isFalse);
          expect(result.completeForPreview, isFalse);
          expect(result.stop, LabelerHistoryStop.incomplete);
          expect(result.coveredRelays, isEmpty);
        }
      },
    );
    test(
      'released auth traversal cannot continue or certify a new lease',
      () async {
        final held = Completer<QueryResult>();
        final known = _Event('aa' * 32, 100);
        var current = true;
        var reads = 0;
        final reader = ModerationLabelHistoryReader(
          pageSize: 2,
          maxPages: 10,
          budget: const Duration(seconds: 5),
          readPage: (_) {
            reads++;
            return held.future;
          },
        );
        final pending = reader.read(
          pubkey,
          isCurrent: () => true,
          canContinue: () => current,
        );
        current = false;
        held.complete(
          _page(
            [known],
            capped: true,
            sentTo: [_relayA, _relayB],
            authRestrictedRelays: [_relayA],
            cappedWithoutEvents: [_relayA],
            relays: [
              _summary(_relayB, [known], capped: true),
            ],
          ),
        );
        final result = await pending;
        expect(reads, 1);
        expect(result.events, [known]);
        expect(result.authRestricted, isTrue);
        expect(result.positiveHistoryComplete, isFalse);
        expect(result.stop, LabelerHistoryStop.cancelled);
        expect(result.coveredRelays, isEmpty);
      },
    );

    for (final auth in [false, true]) {
      test(
        'empty capped page keeps authorization reason separate: auth=$auth',
        () async {
          final reader = ModerationLabelHistoryReader(
            pageSize: 500,
            maxPages: 10,
            budget: const Duration(seconds: 5),
            readPage: (_) async => _page(
              [],
              capped: true,
              cappedWithoutEvents: [_relayA],
              authRestrictedRelays: [if (auth) _relayA],
            ),
          );
          final result = await reader.read(pubkey, isCurrent: () => true);
          expect(result.stop, LabelerHistoryStop.incomplete);
          expect(result.coveredRelays, isEmpty);
          expect(result.authRestricted, auth);
          if (auth) expect(result.completeForPreview, isFalse);
        },
      );
    }
    test('a slower relay cannot skip a capped relay history', () async {
      final recent = [
        for (final timestamp in [110, 109, 108, 107, 106])
          _Event(timestamp.toRadixString(16).padLeft(64, '0'), timestamp),
      ];
      final old = _Event('ff' * 32, 50);
      final cursors = <int?>[];
      final reader = ModerationLabelHistoryReader(
        pageSize: 500,
        maxPages: 10,
        budget: const Duration(seconds: 5),
        readPage: (filters) async {
          final until = filters.single.until;
          cursors.add(until);
          final fromRecent = recent
              .where((event) => until == null || event.createdAt <= until)
              .take(2)
              .toList();
          final fromOld = [if (until == null || old.createdAt <= until) old];
          final capped = fromRecent.length == 2;
          return _page(
            [...fromRecent, ...fromOld],
            capped: capped,
            sentTo: [_relayA, _relayB],
            relays: [
              if (fromRecent.isNotEmpty)
                _summary(_relayA, fromRecent, capped: capped, finish: !capped),
              if (fromOld.isNotEmpty) _summary(_relayB, fromOld, finish: true),
            ],
          );
        },
      );
      final result = await reader.read(pubkey, isCurrent: () => true);
      expect(cursors, [null, 109, 108, 107, 106, 105, 50, 49]);
      expect(result.events, containsAll([...recent, old]));
      expect(result.events, hasLength(6));
      expect(result.coveredRelays, {_relayA, _relayB});
      expect(result.stop, LabelerHistoryStop.complete);
      expect(result.completeForPreview, isTrue);
    });

    test('an ignored cursor retains warnings and stops incomplete', () async {
      final newer = _Event('aa' * 32, 100);
      final boundary = _Event('bb' * 32, 90);
      final cursors = <int?>[];
      final reader = ModerationLabelHistoryReader(
        pageSize: 2,
        maxPages: 10,
        budget: const Duration(seconds: 5),
        readPage: (filters) async {
          cursors.add(filters.single.until);
          return _page([newer, boundary], capped: true);
        },
      );
      final result = await reader.read(pubkey, isCurrent: () => true);
      expect(cursors, [null, 90]);
      expect(result.events, [newer, boundary]);
      expect(result.coveredRelays, isEmpty);
      expect(result.stop, LabelerHistoryStop.incomplete);
    });

    test(
      'cached timestamps cannot pull the network cursor backwards',
      () async {
        final a = _Event('aa' * 32, 110);
        final b = _Event('bb' * 32, 109);
        final cached = _Event('cc' * 32, 1);
        final cursors = <int?>[];
        final reader = ModerationLabelHistoryReader(
          pageSize: 500,
          maxPages: 10,
          budget: const Duration(seconds: 5),
          readPage: (filters) async {
            cursors.add(filters.single.until);
            return filters.single.until == null
                ? _page(
                    [a, b, cached],
                    capped: true,
                    relays: [
                      _summary(_relayA, [a, b], capped: true),
                    ],
                  )
                : _page([cached], finish: true, relays: []);
          },
        );
        final result = await reader.read(pubkey, isCurrent: () => true);
        expect(cursors, [null, 109]);
        expect(result.events, [a, b, cached]);
        expect(result.stop, LabelerHistoryStop.complete);
        expect(result.completeForPreview, isTrue);
      },
    );

    test(
      'a capped timestamp bucket keeps older warnings and a preview gap',
      () async {
        final a = _Event('aa' * 32, 110);
        final b = _Event('bb' * 32, 110);
        final old = _Event('cc' * 32, 50);
        final cursors = <int?>[];
        final reader = ModerationLabelHistoryReader(
          pageSize: 500,
          maxPages: 10,
          budget: const Duration(seconds: 5),
          readPage: (filters) async {
            final until = filters.single.until;
            cursors.add(until);
            return until == 109
                ? _page(
                    [old],
                    finish: true,
                    sentTo: [_relayA, _relayB],
                    relays: [
                      _summary(_relayB, [old]),
                    ],
                  )
                : _page(
                    [a, b, old],
                    capped: true,
                    sentTo: [_relayA, _relayB],
                    relays: [
                      _summary(_relayA, [a, b], capped: true),
                      _summary(_relayB, [old]),
                    ],
                  );
          },
        );
        final result = await reader.read(pubkey, isCurrent: () => true);
        expect(cursors, [null, 110, 109]);
        expect(result.events, [a, b, old]);
        expect(result.stop, LabelerHistoryStop.complete);
        expect(result.completeForPreview, isFalse);
      },
    );

    test(
      'short plain EOSE pages retain a gap at the repeated boundary',
      () async {
        final a = _Event('aa' * 32, 3);
        final b = _Event('bb' * 32, 2);
        final cursors = <int?>[];
        final reader = ModerationLabelHistoryReader(
          pageSize: 500,
          maxPages: 10,
          budget: const Duration(seconds: 5),
          readPage: (filters) async {
            final until = filters.single.until;
            cursors.add(until);
            return until == null
                ? _page([a, b])
                : until == 2
                ? _page([b])
                : _page([]);
          },
        );
        final result = await reader.read(pubkey, isCurrent: () => true);
        expect(cursors, [null, 2, 1]);
        expect(result.events, [a, b]);
        expect(result.stop, LabelerHistoryStop.complete);
        expect(result.completeForPreview, isFalse);
      },
    );

    test('an explicit finish ends even a full preserved page', () async {
      final events = [_Event('aa' * 32, 2), _Event('bb' * 32, 1)];
      var reads = 0;
      final reader = ModerationLabelHistoryReader(
        pageSize: 2,
        maxPages: 10,
        budget: const Duration(seconds: 5),
        readPage: (_) async {
          reads++;
          return _page(events, finish: true);
        },
      );
      final result = await reader.read(pubkey, isCurrent: () => true);
      expect(reads, 1);
      expect(result.events, events);
      expect(result.stop, LabelerHistoryStop.complete);
      expect(result.completeForPreview, isTrue);
    });

    test(
      'missing network evidence cannot establish history completeness',
      () async {
        final cached = _Event('aa' * 32, 1);
        final outcomes = [
          QueryResult(events: [cached], endedBy: QueryEnd.deadline),
          QueryResult(
            events: [cached],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
            confirmedExhaustive: true,
          ),
          _page([cached], finish: true, unsent: 1),
          _page([cached], finish: true, unanswered: 1),
          _page([cached], finish: true, answered: 0),
          _page([cached], finish: true, refused: {_relayB: 'blocked'}),
          _page(
            [cached],
            finish: true,
            capped: true,
            cappedWithoutEvents: [_relayB],
          ),
          _page([], capped: true, relays: []),
        ];
        for (final outcome in outcomes) {
          final reader = ModerationLabelHistoryReader(
            pageSize: 2,
            maxPages: 10,
            budget: const Duration(seconds: 5),
            readPage: (_) async => outcome,
          );
          final result = await reader.read(pubkey, isCurrent: () => true);
          expect(result.stop, LabelerHistoryStop.incomplete);
          expect(result.coveredRelays, isEmpty);
          expect(result.events, outcome.events);
        }
      },
    );

    test(
      'later relay coverage gaps do not skip timestamps or mark loaded',
      () async {
        final a = _Event('aa' * 32, 110);
        final b = _Event('bb' * 32, 110);
        final outcomes = [
          _page([a, b], capped: true, unsent: 1),
          _page([a, b], capped: true, refused: {_relayB: 'restricted'}),
          _page([a, b], capped: true, sentTo: [_relayB]),
          _page([a, b], capped: true, sentTo: [_relayA, _relayB, _relayC]),
          _page(
            [a, b],
            capped: true,
            cappedWithoutEvents: [_relayB],
          ),
        ];
        for (final outcome in outcomes) {
          final cursors = <int?>[];
          final reader = ModerationLabelHistoryReader(
            pageSize: 2,
            maxPages: 10,
            budget: const Duration(seconds: 5),
            readPage: (filters) async {
              cursors.add(filters.single.until);
              return filters.single.until == null
                  ? _page(
                      [a, b],
                      capped: true,
                      sentTo: [_relayA, _relayB],
                    )
                  : outcome;
            },
          );
          final result = await reader.read(pubkey, isCurrent: () => true);
          expect(cursors, [null, 110]);
          expect(result.events, [a, b]);
          expect(result.stop, LabelerHistoryStop.incomplete);
          expect(result.coveredRelays, isEmpty);
          // A relay participation failure is retryable, never a license to skip
          // the boundary as though saturation were the only coverage gap.
          expect(result.completeForPreview, isTrue);
        }
      },
    );

    test(
      'cancellation stops between pages while retaining received warnings',
      () async {
        final event = _Event('aa' * 32, 2);
        final pending = Completer<QueryResult>();
        var current = true;
        var reads = 0;
        final reader = ModerationLabelHistoryReader(
          pageSize: 2,
          maxPages: 10,
          budget: const Duration(seconds: 5),
          readPage: (_) {
            reads++;
            return pending.future;
          },
        );
        final reading = reader.read(pubkey, isCurrent: () => current);
        current = false;
        pending.complete(_page([event], capped: true));
        final result = await reading;
        expect(reads, 1);
        expect(result.events, [event]);
        expect(result.stop, LabelerHistoryStop.cancelled);
        expect(result.coveredRelays, isEmpty);
      },
    );

    test('page and elapsed budgets keep history retryable', () async {
      final event = _Event('aa' * 32, 2);
      for (final config in [
        (pages: 1, budget: const Duration(seconds: 5)),
        (pages: 10, budget: Duration.zero),
      ]) {
        var reads = 0;
        final reader = ModerationLabelHistoryReader(
          pageSize: 2,
          maxPages: config.pages,
          budget: config.budget,
          readPage: (_) async {
            reads++;
            return _page([event], capped: true);
          },
        );
        final result = await reader.read(pubkey, isCurrent: () => true);
        expect(reads, 1);
        expect(result.events, [event]);
        expect(result.stop, LabelerHistoryStop.incomplete);
        expect(result.coveredRelays, isEmpty);
      }
    });
  });
}
