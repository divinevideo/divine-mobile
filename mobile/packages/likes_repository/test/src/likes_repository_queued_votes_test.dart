// ABOUTME: Regression tests for #10922: the vote totals and the viewer's own
// ABOUTME: vote include a like or unlike the offline queue still holds, read
// ABOUTME: through an in-memory relay behind a mocked NostrClient.

import 'dart:async';

import 'package:likes_repository/likes_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:test/test.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _Storage extends Mock implements LikesLocalStorage {}

String _hex(String suffix) => suffix.codeUnits
    .map((c) => c.toRadixString(16).padLeft(2, '0'))
    .join()
    .padLeft(64, '0');

final String _me = _hex('me');
final String _other = _hex('other');
final String _author = _hex('author');
final String _comment = _hex('comment');
final String _otherComment = _hex('comment2');

/// A relay held in memory, reached through a mocked [NostrClient].
class _Relay {
  _Relay(this.client) {
    when(() => client.publicKey).thenReturn(_me);
    when(() => client.hasKeys).thenReturn(true);
    when(client.resolvePublicKey).thenAnswer((_) async => _me);
    when(
      () => client.subscribe(
        any(),
        subscriptionId: any(named: 'subscriptionId'),
      ),
    ).thenAnswer((_) => const Stream.empty());
    when(() => client.unsubscribe(any())).thenAnswer((_) async {});
    when(() => client.queryEvents(any())).thenAnswer(
      (invocation) async =>
          _matching(invocation.positionalArguments.first as List),
    );
    when(
      () => client.readEvents(
        any(),
        requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        timeout: any(named: 'timeout'),
      ),
    ).thenAnswer(
      (invocation) async => QueryResult(
        events: _matching(invocation.positionalArguments.first as List),
        endedBy: checksAreConclusive ? QueryEnd.complete : QueryEnd.deadline,
        answeredNetworkRelayCount: checksAreConclusive ? 1 : 0,
      ),
    );
    when(() => client.countEvents(any())).thenAnswer(
      (invocation) async => CountResult(
        isComplete: true,
        count: _matching(invocation.positionalArguments.first as List).length,
      ),
    );
    when(() => client.deleteEvent(any())).thenAnswer((invocation) async {
      final deletion = Event(_me, EventKind.eventDeletion, [
        ['e', invocation.positionalArguments.first as String],
      ], '');
      events.add(deletion);
      deletions++;
      return deletion;
    });
    when(
      () => client.sendLike(
        any(),
        content: any(named: 'content'),
        addressableId: any(named: 'addressableId'),
        targetAuthorPubkey: any(named: 'targetAuthorPubkey'),
        targetKind: any(named: 'targetKind'),
      ),
    ).thenAnswer(
      (invocation) async => vote(
        _me,
        invocation.positionalArguments.first as String,
        content: invocation.namedArguments[#content] as String? ?? '+',
      ),
    );
  }

  List<Event> _matching(List<dynamic> filters) => [
    for (final event in events)
      if (filters.cast<Filter>().any((f) => _matches(f, event))) event,
  ];

  final _MockNostrClient client;
  final List<Event> events = <Event>[];

  /// Whether a read that must prove its answer ends complete.
  bool checksAreConclusive = true;

  /// Kind 5 deletions published through the client.
  int deletions = 0;
  var _createdAt = 1700000000;

  Event vote(
    String pubkey,
    String target, {
    String content = '+',
    String? coordinate,
  }) {
    final reaction = Event(
      pubkey,
      EventKind.reaction,
      [
        ['e', target],
        if (coordinate != null) ['a', coordinate],
        ['p', _author],
        ['k', '${EventKind.comment}'],
      ],
      content,
      createdAt: _createdAt++,
    );
    events.add(reaction);
    return reaction;
  }

  static bool _matches(Filter filter, Event event) {
    final kinds = filter.kinds;
    if (kinds != null && !kinds.contains(event.kind)) return false;
    final authors = filter.authors;
    if (authors != null && !authors.contains(event.pubkey)) return false;
    final e = filter.e;
    if (e != null) {
      final tagged = event.tags
          .where((t) => t.length > 1 && t[0] == 'e')
          .map((t) => t[1]);
      if (!tagged.any(e.contains)) return false;
    }
    final a = filter.a;
    if (a != null) {
      final tagged = event.tags
          .where((t) => t.length > 1 && t[0] == 'a')
          .map((t) => t[1]);
      if (!tagged.any(a.contains)) return false;
    }
    return true;
  }
}

void main() {
  group('LikesRepository with queued votes (#10922)', () {
    late _Relay relay;
    late List<QueuedLikeAction> queue;
    late LikesRepository repository;

    setUpAll(() {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(Duration.zero);
    });

    setUp(() {
      relay = _Relay(_MockNostrClient());
      queue = [];
      repository = LikesRepository(
        nostrClient: relay.client,
        queuedLikeActions: () async => queue,
      );
    });

    tearDown(() => repository.dispose());

    group('getVoteCounts', () {
      test('counts a like the queue holds and the relay has not', () async {
        relay.vote(_other, _comment);
        queue.add((eventId: _comment, isLike: true));

        final counts = await repository.getVoteCounts([_comment]);

        expect(counts.upvotes[_comment], equals(2));
      });

      test('control: counts only the relay with nothing queued', () async {
        relay.vote(_other, _comment);

        final counts = await repository.getVoteCounts([_comment]);

        expect(counts.upvotes[_comment], equals(1));
      });

      test('counts a queued like once when the relay already has it', () async {
        // The publish landed without its OK reaching the client, so the
        // queue still holds the like the relay already counts.
        relay
          ..vote(_other, _comment)
          ..vote(_me, _comment);
        queue.add((eventId: _comment, isLike: true));

        final counts = await repository.getVoteCounts([_comment]);

        expect(counts.upvotes[_comment], equals(2));
      });

      test('leaves out a published like whose unlike is queued', () async {
        relay
          ..vote(_other, _comment)
          ..vote(_me, _comment);
        queue.add((eventId: _comment, isLike: false));

        final counts = await repository.getVoteCounts([_comment]);

        expect(counts.upvotes[_comment], equals(1));
      });

      test('a queued unlike leaves a downvote counted', () async {
        relay.vote(_me, _comment, content: '-');
        queue.add((eventId: _comment, isLike: false));

        final counts = await repository.getVoteCounts([_comment]);

        expect(counts.downvotes[_comment], equals(1));
        expect(counts.upvotes[_comment], equals(0));
      });

      test("a queued like replaces the viewer's downvote", () async {
        relay.vote(_me, _comment, content: '-');
        queue.add((eventId: _comment, isLike: true));

        final counts = await repository.getVoteCounts([_comment]);

        expect(counts.upvotes[_comment], equals(1));
        expect(counts.downvotes[_comment], equals(0));
      });

      test('the newest queued action for a target decides it', () async {
        // A like still replaying when an unlike was queued: the queue only
        // cancels a like that is still waiting, so both rows exist.
        relay.vote(_other, _comment);
        queue.addAll([
          (eventId: _comment, isLike: true),
          (eventId: _comment, isLike: false),
        ]);

        final counts = await repository.getVoteCounts([_comment]);

        expect(counts.upvotes[_comment], equals(1));
      });

      test('ignores queued votes on targets it was not asked about', () async {
        queue.add((eventId: _otherComment, isLike: true));

        final counts = await repository.getVoteCounts([_comment]);

        expect(counts.upvotes, equals({_comment: 0}));
      });

      test('counts the relay alone when the queue cannot be read', () async {
        relay.vote(_other, _comment);
        repository.dispose();
        repository = LikesRepository(
          nostrClient: relay.client,
          queuedLikeActions: () async => throw Exception('database closed'),
        );

        final counts = await repository.getVoteCounts([_comment]);

        expect(counts.upvotes[_comment], equals(1));
      });

      test('leaves a target unknown when its vote read did not finish, '
          'whatever the queue holds (#10996)', () async {
        relay
          ..vote(_other, _comment)
          ..checksAreConclusive = false;
        queue.add((eventId: _comment, isLike: true));

        final counts = await repository.getVoteCounts([_comment]);

        expect(counts.upvotes, isNot(contains(_comment)));
        expect(counts.downvotes, isNot(contains(_comment)));
      });
    });

    group('getVoteCountCorrections', () {
      test('clean REST targets need no aggregate relay reads', () async {
        relay.vote(_other, _comment);
        final corrections = await repository.getVoteCountCorrections([
          _comment,
        ]);
        expect(corrections.upvotes, isEmpty);
        expect(corrections.downvotes, isEmpty);
        verifyNever(
          () => relay.client.readEvents(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        );
      });

      for (final scenario in [
        (name: 'queued like', own: null, like: true, up: 2, down: 0),
        (name: 'queued unlike', own: '+', like: false, up: 1, down: 0),
        (
          name: 'published but queued like',
          own: '+',
          like: true,
          up: 2,
          down: 0,
        ),
        (name: 'replace downvote', own: '-', like: true, up: 2, down: 0),
        (name: 'unlike keeps downvote', own: '-', like: false, up: 1, down: 1),
      ]) {
        test('corrects only the dirty target: ${scenario.name}', () async {
          relay.vote(_other, _comment);
          if (scenario.own != null) {
            relay.vote(_me, _comment, content: scenario.own!);
          }
          queue.add((eventId: _comment, isLike: scenario.like));
          final counts = await repository.getVoteCountCorrections([
            _comment,
            _otherComment,
          ]);
          expect(counts.upvotes, {_comment: scenario.up});
          expect(counts.downvotes, {_comment: scenario.down});
          final reads = verify(
            () => relay.client.readEvents(
              captureAny(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              timeout: any(named: 'timeout'),
            ),
          ).captured.cast<List<Filter>>();
          for (final filter in reads.expand((filters) => filters)) {
            if (filter.kinds?.contains(EventKind.reaction) ?? false) {
              expect(filter.e, isNot(contains(_otherComment)));
            }
          }
        });
      }

      test(
        'uses the newest queued intent rather than applying two deltas',
        () async {
          relay.vote(_other, _comment);
          queue.addAll([
            (eventId: _comment, isLike: true),
            (eventId: _comment, isLike: false),
          ]);
          final counts = await repository.getVoteCountCorrections([_comment]);
          expect(counts.upvotes, {_comment: 1});
        },
      );

      test(
        'refreshes a completed local unlike after its queue is gone',
        () async {
          relay.vote(_other, _comment);
          await repository.likeEvent(eventId: _comment, authorPubkey: _author);
          await repository.unlikeEvent(_comment);
          expect(queue, isEmpty);
          final counts = await repository.getVoteCountCorrections([_comment]);
          expect(counts.upvotes, {_comment: 1});
          expect(counts.downvotes, {_comment: 0});
        },
      );

      test(
        'an unresolved dirty read cannot replace a REST total with zero',
        () async {
          queue.add((eventId: _comment, isLike: true));
          relay.checksAreConclusive = false;
          final counts = await repository.getVoteCountCorrections([_comment]);
          expect(counts.upvotes, isEmpty);
          expect(counts.downvotes, isEmpty);
        },
      );
    });

    group('local hydration for REST correction', () {
      late _Storage storage;

      setUp(() {
        storage = _Storage();
        when(storage.getAllLikeRecords).thenAnswer((_) async => []);
        when(
          () => storage.saveLikeRecordsBatch(any()),
        ).thenAnswer((_) async {});
        when(storage.clearAll).thenAnswer((_) async {});
        when(
          () => storage.deleteLikeRecord(any()),
        ).thenAnswer((_) async => true);
        repository.dispose();
        repository = LikesRepository(
          nostrClient: relay.client,
          localStorage: storage,
          queuedLikeActions: () async => queue,
        );
      });

      LikeRecord ownRecord(Event event) => LikeRecord(
        targetEventId: _comment,
        reactionEventId: event.id,
        createdAt: DateTime.fromMillisecondsSinceEpoch(event.createdAt * 1000),
      );

      Completer<List<LikeRecord>> heldStorage() {
        final held = Completer<List<LikeRecord>>();
        addTearDown(() {
          if (!held.isCompleted) held.complete([]);
        });
        return held;
      }

      test(
        'joins the local snapshot, not the detached startup future',
        () async {
          relay.vote(_other, _comment);
          final own = relay.vote(_me, _comment);
          final records = heldStorage();
          var reads = 0;
          when(storage.getAllLikeRecords).thenAnswer((_) {
            reads++;
            return records.future;
          });
          final startup = repository.initialize();
          var settled = false;
          final correction = repository
              .getVoteCountCorrections([_comment])
              .whenComplete(() => settled = true);
          await pumpEventQueue();
          expect(settled, isFalse);
          expect(
            reads,
            1,
            reason: 'The detached startup and correction share one local read',
          );
          records.complete([ownRecord(own)]);
          final counts = await correction;
          expect(counts.upvotes, {_comment: 2});
          await startup;
        },
      );

      test(
        'starts only local hydration when initialize has not started',
        () async {
          relay.vote(_other, _comment);
          final own = relay.vote(_me, _comment);
          final records = heldStorage();
          when(storage.getAllLikeRecords).thenAnswer((_) => records.future);
          var settled = false;
          final correction = repository
              .getVoteCountCorrections([_comment])
              .whenComplete(() => settled = true);
          await pumpEventQueue();
          expect(settled, isFalse);
          records.complete([ownRecord(own)]);
          expect((await correction).upvotes, {_comment: 2});
          verifyNever(
            () => relay.client.subscribe(
              any(),
              subscriptionId: any(named: 'subscriptionId'),
            ),
          );
        },
      );

      test(
        'clean corrections do not wait for startup relay reconciliation',
        () async {
          final remote = Completer<QueryResult>();
          addTearDown(() {
            if (!remote.isCompleted) {
              remote.complete(
                const QueryResult(
                  events: [],
                  endedBy: QueryEnd.complete,
                  answeredNetworkRelayCount: 1,
                ),
              );
            }
          });
          var remoteStarted = false;
          when(
            () => relay.client.readEvents(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer((invocation) {
            final filters =
                invocation.positionalArguments.first as List<Filter>;
            expect(
              filters.single.e,
              isNull,
              reason: 'A clean target makes no aggregate target read',
            );
            remoteStarted = true;
            return remote.future;
          });
          final startup = repository.initialize();
          await pumpEventQueue();
          expect(remoteStarted, isTrue);
          var settled = false;
          final correction = repository
              .getVoteCountCorrections([_comment])
              .whenComplete(() => settled = true);
          await pumpEventQueue();
          expect(settled, isTrue);
          expect((await correction).upvotes, isEmpty);
          remote.complete(
            const QueryResult(
              events: [],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 1,
            ),
          );
          await startup;
        },
      );

      test(
        'a delayed startup reload cannot restore a completed local unlike',
        () async {
          final own = relay.vote(_me, _comment);
          final records = heldStorage();
          final remote = Completer<QueryResult>();
          addTearDown(() {
            if (!remote.isCompleted) {
              remote.complete(
                const QueryResult(
                  events: [],
                  endedBy: QueryEnd.complete,
                  answeredNetworkRelayCount: 1,
                ),
              );
            }
          });
          var reads = 0;
          when(storage.getAllLikeRecords).thenAnswer(
            (_) =>
                ++reads == 2 ? records.future : Future.value([ownRecord(own)]),
          );
          when(
            () => relay.client.readEvents(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer((call) async {
            final filters = call.positionalArguments.first as List<Filter>;
            if (filters.single.kinds?.contains(EventKind.reaction) == true &&
                filters.single.e == null &&
                filters.single.a == null) {
              return remote.future;
            }
            return QueryResult(
              events: relay._matching(filters),
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 1,
            );
          });
          final startup = repository.initialize();
          await pumpEventQueue();
          expect(reads, 2);
          await repository.executeUnlikeAction(_comment);
          expect(await repository.getLikeRecord(_comment), isNull);
          records.complete([ownRecord(own)]);
          await pumpEventQueue();
          expect(
            await repository.getLikeRecord(_comment),
            isNull,
            reason: 'A disk snapshot read before the local unlike is older',
          );
          remote.complete(
            const QueryResult(
              events: [],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 1,
            ),
          );
          await startup;
        },
      );

      test(
        'dispose cancels hydration and fences delayed stored records',
        () async {
          final own = relay.vote(_me, _comment);
          final records = heldStorage();
          when(storage.getAllLikeRecords).thenAnswer((_) => records.future);
          final startup = repository.initialize();
          final correction = repository.getVoteCountCorrections([_comment]);
          await pumpEventQueue();
          repository.dispose();
          var settled = false;
          final cancelled = correction.whenComplete(() => settled = true);
          await pumpEventQueue();
          expect(settled, isTrue);
          expect((await cancelled).upvotes, isEmpty);
          records.complete([ownRecord(own)]);
          await startup;
          expect(await repository.getLikeRecord(_comment), isNull);
          verifyNever(
            () => relay.client.subscribe(
              any(),
              subscriptionId: any(named: 'subscriptionId'),
            ),
          );
        },
      );

      test(
        'successful clear cancels the old local snapshot without restoring it',
        () async {
          final own = relay.vote(_me, _comment);
          final records = heldStorage();
          var reads = 0;
          when(
            storage.getAllLikeRecords,
          ).thenAnswer((_) => ++reads == 1 ? records.future : Future.value([]));
          final startup = repository.initialize();
          final correction = repository.getVoteCountCorrections([_comment]);
          await pumpEventQueue();
          await repository.clearCache();
          var settled = false;
          final cancelled = correction.whenComplete(() => settled = true);
          await pumpEventQueue();
          expect(settled, isTrue);
          expect((await cancelled).upvotes, isEmpty);
          records.complete([ownRecord(own)]);
          await startup;
          expect(
            (await repository.getVoteCountCorrections([_comment])).upvotes,
            isEmpty,
          );
          verifyNever(
            () => relay.client.subscribe(
              any(),
              subscriptionId: any(named: 'subscriptionId'),
            ),
          );
        },
      );

      test('failed clear leaves the pending hydration usable', () async {
        final own = relay.vote(_me, _comment);
        final records = heldStorage();
        when(storage.getAllLikeRecords).thenAnswer((_) => records.future);
        when(storage.clearAll).thenThrow(Exception('synthetic clear failure'));
        var settled = false;
        final correction = repository
            .getVoteCountCorrections([_comment])
            .whenComplete(() => settled = true);
        await pumpEventQueue();
        await expectLater(repository.clearCache(), throwsException);
        expect(settled, isFalse);
        records.complete([ownRecord(own)]);
        expect((await correction).upvotes, {_comment: 1});
      });

      test(
        'storage failure uses aggregate counts '
        'and a later local read can recover',
        () async {
          relay
            ..vote(_other, _comment)
            ..vote(_me, _comment);
          var reads = 0;
          when(storage.getAllLikeRecords).thenAnswer((_) async {
            if (++reads == 1) throw Exception('synthetic storage unavailable');
            return [];
          });
          expect(
            (await repository.getVoteCountCorrections([_comment])).upvotes,
            {_comment: 2},
          );
          clearInteractions(relay.client);
          expect(
            (await repository.getVoteCountCorrections([_comment])).upvotes,
            isEmpty,
          );
          expect(reads, 2);
          verifyNever(
            () => relay.client.readEvents(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              timeout: any(named: 'timeout'),
            ),
          );
        },
      );

      for (final dispose in [false, true]) {
        test(
          'late startup sync storage cannot restore records: dispose $dispose',
          () async {
            final own = relay.vote(_me, _comment);
            final records = heldStorage();
            var reads = 0;
            when(storage.getAllLikeRecords).thenAnswer(
              (_) => ++reads == 2 ? records.future : Future.value([]),
            );
            final startup = repository.initialize();
            await pumpEventQueue();
            expect(reads, 2);
            if (dispose) {
              repository.dispose();
            } else {
              await repository.clearCache();
            }
            records.complete([ownRecord(own)]);
            await startup;
            if (dispose) {
              expect(await repository.getLikeRecord(_comment), isNull);
            } else {
              expect(
                (await repository.getVoteCountCorrections([_comment])).upvotes,
                isEmpty,
              );
            }
          },
        );
      }

      test(
        'local hydration cannot add an old like after a new downvote',
        () async {
          final records = heldStorage();
          var reads = 0;
          when(storage.getAllLikeRecords).thenAnswer((_) async {
            if (++reads <= 2) throw Exception('synthetic storage unavailable');
            return records.future;
          });
          await repository.initialize();
          final correction = repository.getVoteCountCorrections([_comment]);
          await pumpEventQueue();
          await repository.downvoteEvent(
            eventId: _comment,
            authorPubkey: _author,
          );
          records.complete([
            LikeRecord(
              targetEventId: _comment,
              reactionEventId: _hex('old-upvote'),
              createdAt: DateTime.utc(2020),
            ),
          ]);
          final counts = await correction;
          expect(counts.downvotes, {_comment: 1});
          expect(counts.upvotes, {_comment: 0});
          expect(await repository.getLikeRecord(_comment), isNull);
          expect(await repository.getDownvoteRecord(_comment), isNotNull);
        },
      );

      test('hydration retry preserves a known downvote index', () async {
        relay.vote(_me, _comment, content: '-');
        final records = heldStorage();
        var reads = 0;
        when(storage.getAllLikeRecords).thenAnswer((_) async {
          if (++reads <= 2) throw Exception('synthetic storage unavailable');
          return records.future;
        });
        await repository.initialize();
        expect(await repository.getDownvoteRecord(_comment), isNotNull);
        var settled = false;
        final correction = repository
            .getVoteCountCorrections([_comment])
            .whenComplete(() => settled = true);
        await pumpEventQueue();
        expect(settled, isFalse);
        records.complete([]);
        final counts = await correction;
        expect(counts.downvotes, {_comment: 1});
        expect(counts.upvotes, {_comment: 0});
      });

      test(
        'dispose cancels a queued-intent read '
        'without launching a later aggregate',
        () async {
          final actions = Completer<List<QueuedLikeAction>>();
          addTearDown(() {
            if (!actions.isCompleted) actions.complete([]);
          });
          repository.dispose();
          repository = LikesRepository(
            nostrClient: relay.client,
            localStorage: storage,
            queuedLikeActions: () => actions.future,
          );
          var settled = false;
          final correction = repository
              .getVoteCountCorrections([_comment])
              .whenComplete(() => settled = true);
          await pumpEventQueue();
          repository.dispose();
          await pumpEventQueue();
          expect(settled, isTrue);
          expect((await correction).upvotes, isEmpty);
          actions.complete([(eventId: _comment, isLike: true)]);
          await pumpEventQueue();
          verifyNever(
            () => relay.client.readEvents(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              timeout: any(named: 'timeout'),
            ),
          );
        },
      );
    });

    group('getUserVoteStatuses', () {
      test("reports a queued like as the viewer's upvote", () async {
        queue.add((eventId: _comment, isLike: true));

        final statuses = await repository.getUserVoteStatuses([_comment]);

        expect(statuses.upvotedIds, equals({_comment}));
      });

      test('control: no upvote with nothing queued or published', () async {
        final statuses = await repository.getUserVoteStatuses([_comment]);

        expect(statuses.upvotedIds, isEmpty);
      });

      test('drops a published like whose unlike is queued', () async {
        relay.vote(_me, _comment);
        queue.add((eventId: _comment, isLike: false));

        final statuses = await repository.getUserVoteStatuses([_comment]);

        expect(statuses.upvotedIds, isEmpty);
      });

      test("a queued like replaces the viewer's downvote", () async {
        relay.vote(_me, _comment, content: '-');
        queue.add((eventId: _comment, isLike: true));

        final statuses = await repository.getUserVoteStatuses([_comment]);

        expect(statuses.upvotedIds, equals({_comment}));
        expect(statuses.downvotedIds, isEmpty);
      });
    });

    group('when the queue gives up', () {
      late bool online;

      setUp(() {
        online = true;
        repository.dispose();
        repository = LikesRepository(
          nostrClient: relay.client,
          isOnline: () => online,
          queueOfflineAction:
              ({
                required isLike,
                required eventId,
                required authorPubkey,
                addressableId,
                targetKind,
              }) async {},
        );
      });

      Future<void> like() =>
          repository.likeEvent(eventId: _comment, authorPubkey: _author);

      group('abandonLikeAction', () {
        test('takes back a like that never reached the relays', () async {
          online = false;
          await like();
          expect(await repository.isLiked(_comment), isTrue);

          await repository.abandonLikeAction(_comment);

          expect(await repository.isLiked(_comment), isFalse);
          expect(await repository.getLikedEventIds(), isEmpty);
        });

        test('control: keeps a like that was published', () async {
          await like();

          await repository.abandonLikeAction(_comment);

          expect(await repository.isLiked(_comment), isTrue);
        });
      });

      group('abandonUnlikeAction', () {
        test('restores a like whose unlike never reached the relays', () async {
          await like();
          online = false;
          await repository.unlikeEvent(_comment);
          expect(await repository.isLiked(_comment), isFalse);

          await repository.abandonUnlikeAction(_comment);

          expect(await repository.isLiked(_comment), isTrue);
        });

        test(
          'control: leaves it unliked when the relays hold no like',
          () async {
            online = false;
            await like();
            await repository.unlikeEvent(_comment);

            await repository.abandonUnlikeAction(_comment);

            expect(await repository.isLiked(_comment), isFalse);
          },
        );
      });
    });

    group('executeUnlikeAction for an unlike queued offline', () {
      late bool online;
      late List<({String eventId, bool isLike, String? addressableId})> queued;
      final coordinate = '${EventKind.videoVertical}:$_author:clip';

      setUp(() {
        online = true;
        queued = [];
        repository.dispose();
        repository = LikesRepository(
          nostrClient: relay.client,
          isOnline: () => online,
          queueOfflineAction:
              ({
                required isLike,
                required eventId,
                required authorPubkey,
                addressableId,
                targetKind,
              }) async => queued.add((
                eventId: eventId,
                isLike: isLike,
                addressableId: addressableId,
              )),
        );
      });

      Future<void> likeThenUnlikeOffline({String? addressableId}) async {
        await repository.likeEvent(
          eventId: _comment,
          authorPubkey: _author,
          addressableId: addressableId,
        );
        online = false;
        await repository.unlikeEvent(_comment, addressableId: addressableId);
        online = true;
      }

      test('deletes the like this device already removed', () async {
        await likeThenUnlikeOffline();
        expect(queued.single.isLike, isFalse);

        await repository.executeUnlikeAction(_comment);

        expect(relay.deletions, equals(1));
        final counts = await repository.getVoteCounts([_comment]);
        expect(counts.upvotes[_comment], equals(0));
      });

      test('leaves the like count where the unlike put it', () async {
        relay.vote(_other, _comment);
        expect(await repository.getLikeCount(_comment), equals(1));
        await likeThenUnlikeOffline();
        expect(await repository.getLikeCount(_comment), equals(1));

        await repository.executeUnlikeAction(_comment);

        expect(relay.deletions, equals(1));
        expect(await repository.getLikeCount(_comment), equals(1));
      });

      test('control: deletes nothing when the relays hold no like', () async {
        await repository.executeUnlikeAction(_comment);

        expect(relay.deletions, equals(0));
      });

      test('throws so the queue retries when the relays cannot tell', () async {
        await likeThenUnlikeOffline();
        relay.checksAreConclusive = false;

        await expectLater(
          repository.executeUnlikeAction(_comment),
          throwsA(isA<UnlikeFailedException>()),
        );
        expect(relay.deletions, equals(0));
      });

      test(
        'throws so the queue retries when no key can ask the relays',
        () async {
          await likeThenUnlikeOffline();
          // A signer that cannot answer leaves the client without a key.
          when(relay.client.resolvePublicKey).thenAnswer((_) async => null);

          await expectLater(
            repository.executeUnlikeAction(_comment),
            throwsA(isA<UnlikeFailedException>()),
          );
          expect(relay.deletions, equals(0));
        },
      );

      test('finds the like on an edited target by its coordinate', () async {
        // The like names the revision before the edit, so only the
        // coordinate reaches it.
        relay.vote(_me, _hex('clip-v1'), coordinate: coordinate);

        await repository.executeUnlikeAction(
          _comment,
          addressableId: coordinate,
        );

        expect(relay.deletions, equals(1));
      });

      group('queues the unlike with the target coordinate', () {
        Future<void> like() => repository.likeEvent(
          eventId: _comment,
          authorPubkey: _author,
          addressableId: coordinate,
        );

        void expectQueuedUnlike() => expect(
          queued.last,
          equals((eventId: _comment, isLike: false, addressableId: coordinate)),
        );

        test('when the device is offline', () async {
          await likeThenUnlikeOffline(addressableId: coordinate);

          expect(queued.single.addressableId, equals(coordinate));
        });

        test('when the deletion is not published', () async {
          await like();
          when(
            () => relay.client.deleteEvent(any()),
          ).thenAnswer((_) async => null);

          await repository.unlikeEvent(_comment, addressableId: coordinate);

          expectQueuedUnlike();
        });

        test('when a relay refuses the deletion', () async {
          await like();
          when(() => relay.client.deleteEvent(any())).thenThrow(
            SocialPublishException(
              SocialPublishResult(
                status: SocialPublishStatus.rejected,
                event: Event(_me, EventKind.eventDeletion, const [], ''),
              ),
            ),
          );

          await repository.unlikeEvent(_comment, addressableId: coordinate);

          expectQueuedUnlike();
        });

        test('while the like is still queued', () async {
          online = false;
          await like();
          online = true;

          await repository.unlikeEvent(_comment, addressableId: coordinate);

          expectQueuedUnlike();
        });
      });
    });
  });
}
