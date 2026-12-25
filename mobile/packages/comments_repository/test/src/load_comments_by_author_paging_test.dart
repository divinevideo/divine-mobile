// ABOUTME: Pages through one author's comments with a real NostrClient, on
// ABOUTME: relays that are slow, stop early, or hold different comments.

import 'dart:async';

import 'package:comments_repository/comments_repository.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:test/test.dart';

import '../helpers/in_memory_relay.dart';
import '../helpers/relay_fixtures.dart';

const _pageSize = 5;

/// More pages than any list here needs, so one that never ends still fails.
const _maxPages = 20;

void main() {
  group(CommentsRepository, () {
    group('loadCommentsByAuthor', () {
      late TestCommenter author;
      late List<Event> comments;

      setUp(() {
        author = TestCommenter();
        final video = TestVideo();
        comments = [
          for (var i = 0; i < 12; i++)
            author.comment(
              video,
              'comment $i',
              createdAt: 1700000000 - i * 60,
            ),
        ];
      });

      InMemoryRelay relayWith(Iterable<Event> events) {
        final relay = InMemoryRelay();
        events.forEach(relay.publish);
        return relay;
      }

      Future<CommentsRepository> repositoryOn(
        List<InMemoryRelay> relays,
      ) async {
        final client = await connectToAll(relays);
        addTearDown(client.dispose);
        return CommentsRepository(nostrClient: client);
      }

      Future<AuthorCommentsPage> loadPage(
        CommentsRepository repository, {
        DateTime? before,
      }) => repository.loadCommentsByAuthor(
        authorPubkey: author.pubkey,
        limit: _pageSize,
        before: before,
      );

      /// The ids of every comment the pages list, up to where they end.
      ///
      /// Asks again for a page that a relay did not finish, as the Comments
      /// tab does: once, unless the same relays left the one before unfinished.
      /// Both tries of a page then count for where the list goes on.
      Future<List<String>> loadAll(CommentsRepository repository) async {
        final ids = <String>{};
        DateTime? before;
        DateTime? firstTry;
        var unanswered = 0;
        var answering = <String>{};
        for (var i = 0; i < _maxPages; i++) {
          final page = await loadPage(repository, before: before);
          ids.addAll(page.comments.map((comment) => comment.id));
          if (!page.hasMore) return ids.toList();
          final isSecondTry = unanswered == 1 && !page.relaysAnswered;
          if (page.relaysAnswered) {
            unanswered = 0;
          } else if (!isSecondTry &&
              !page.answeringRelays.containsAll(answering)) {
            unanswered = 1;
          } else {
            unanswered++;
          }
          answering = {if (isSecondTry) ...answering, ...page.answeringRelays};
          if (unanswered == 1) {
            firstTry = page.nextCursor;
            continue;
          }
          var next = page.nextCursor;
          if (isSecondTry &&
              firstTry != null &&
              (next == null || firstTry.isAfter(next))) {
            next = firstTry;
          }
          before = next?.subtract(const Duration(seconds: 1));
        }
        fail('The list never ended');
      }

      List<String> idsOf(Iterable<Event> events) => [
        for (final event in events) event.id,
      ];

      test('lists every comment after a relay cut an answer off', () async {
        final relay = relayWith(comments)..cutOffNextAnswerAfter = 2;

        final ids = await loadAll(await repositoryOn([relay]));

        expect(ids, equals(idsOf(comments)));
      });

      test('goes on when a relay sends fewer than asked for', () async {
        final relay = relayWith(comments)..maxEventsPerRequest = 3;

        final ids = await loadAll(await repositoryOn([relay]));

        expect(ids, equals(idsOf(comments)));
      });

      test("does not skip to another relay's older comments", () async {
        final main = relayWith(comments.take(11))..maxEventsPerRequest = 3;
        final other = relayWith([comments.last]);

        final ids = await loadAll(await repositoryOn([main, other]));

        expect(ids, unorderedEquals(idsOf(comments)));
      });

      test('lists every comment when relays hold different ones', () async {
        bool isEven(Event event) => comments.indexOf(event).isEven;
        final one = relayWith(comments.where(isEven));
        final other = relayWith(comments.where((event) => !isEven(event)));

        final ids = await loadAll(await repositoryOn([one, other]));

        expect(ids, equals(idsOf(comments)));
      });

      test(
        'does not skip what a relay cut off before any comment holds',
        () async {
          final main = relayWith(comments.take(11))..cutOffNextAnswerAfter = 0;
          final other = relayWith([comments.last]);

          final ids = await loadAll(await repositoryOn([main, other]));

          expect(ids, unorderedEquals(idsOf(comments)));
        },
      );

      test('waits for a slow relay when a faster one has nothing', () async {
        final answer = Completer<void>();
        final slow = relayWith(comments)..hold = answer.future;
        final repository = await repositoryOn([slow, relayWith(const [])]);

        // Past the moment a read that does not wait for every relay ends.
        Timer(RelayPool.querySettleWindow * 1.5, answer.complete);
        final page = await loadPage(repository);

        expect(
          page.comments.map((comment) => comment.id),
          equals(idsOf(comments.take(_pageSize))),
        );
      });

      test('ends at once when the relay has no comments', () async {
        final page = await loadPage(await repositoryOn([relayWith(const [])]));

        expect(page.comments, isEmpty);
        expect(page.hasMore, isFalse);
      });

      test('fails when a relay is cut off before any comment', () async {
        final relay = relayWith(comments)..cutOffNextAnswerAfter = 0;
        final repository = await repositoryOn([relay]);

        await expectLater(
          loadPage(repository),
          throwsA(isA<LoadCommentsByAuthorFailedException>()),
        );
      });

      test('fails when a relay is cut off and another has nothing', () async {
        final cutOff = relayWith(comments)..cutOffNextAnswerAfter = 0;
        final repository = await repositoryOn([cutOff, relayWith(const [])]);

        await expectLater(
          loadPage(repository),
          throwsA(isA<LoadCommentsByAuthorFailedException>()),
        );
      });
    });
  });
}
