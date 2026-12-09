// ABOUTME: Regression test for #10922: the feed's top comment ranks with the
// ABOUTME: viewer's queued vote, as the comments sheet does. Drives the cubit
// ABOUTME: over a real LikesRepository and an in-memory relay.

import 'dart:async';

import 'package:comments_repository/comments_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:likes_repository/likes_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/comments/comment_reactions/comment_reactions_bloc.dart';
import 'package:openvine/blocs/feed_top_comment/feed_top_comment_cubit.dart';
import 'package:openvine/services/auth_service.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _Storage extends Mock implements LikesLocalStorage {}

class _Auth extends Mock implements AuthService {}

class _Blocks extends Mock implements ContentBlocklistRepository {}

class _MockCommentsRepository extends Mock implements CommentsRepository {}

class _MockCommentModerationRepository extends Mock
    implements CommentModerationRepository {}

String _hex(String suffix) => suffix.codeUnits
    .map((c) => c.toRadixString(16).padLeft(2, '0'))
    .join()
    .padLeft(64, '0');

final String _me = _hex('me');
final String _other = _hex('other');
final String _creator = _hex('creator');
final String _root = _hex('root');
final String _newer = _hex('newer');
final String _older = _hex('older');
final DateTime _now = DateTime(2026, 11, 13, 12);

Comment _comment(String id, {required Duration age}) => Comment(
  id: id,
  content: 'hello',
  authorPubkey: _other,
  createdAt: _now.subtract(age),
  rootEventId: _root,
  rootAuthorPubkey: _creator,
);

Event _upvote(String pubkey, String target, {String content = '+'}) => Event(
  pubkey,
  EventKind.reaction,
  [
    ['e', target],
  ],
  content,
  createdAt: 1700000000,
);

bool _matches(Filter filter, Event event) {
  final kinds = filter.kinds;
  if (kinds != null && !kinds.contains(event.kind)) return false;
  final e = filter.e;
  if (e == null) return true;
  return event.tags.any((t) => t.length > 1 && t[0] == 'e' && e.contains(t[1]));
}

void main() {
  group('$FeedTopCommentCubit with a queued vote (#10922)', () {
    late List<Event> relay;
    late List<QueuedLikeAction> queue;
    late LikesRepository likes;
    late _MockNostrClient client;
    late _MockCommentsRepository comments;
    late _MockCommentModerationRepository moderation;
    late Map<String, int> restUp;
    late Map<String, int> restDown;

    setUpAll(() {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(Duration.zero);
    });

    setUp(() {
      client = _MockNostrClient();
      restUp = {};
      restDown = {};
      List<Event> matching(Invocation invocation) {
        final filters = invocation.positionalArguments.first as List;
        return [
          for (final event in relay)
            if (filters.cast<Filter>().any((f) => _matches(f, event))) event,
        ];
      }

      when(() => client.publicKey).thenReturn(_me);
      when(client.resolvePublicKey).thenAnswer((_) async => _me);
      when(
        () => client.queryEvents(any()),
      ).thenAnswer((invocation) async => matching(invocation));
      // The vote reads (#10996), each one the relay finished answering.
      when(
        () => client.readEvents(
          any(),
          timeout: any(named: 'timeout'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (invocation) async => QueryResult(
          events: matching(invocation),
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );
      // Both comments hold one vote, so the newer one is on top.
      relay = [_upvote(_other, _newer), _upvote(_other, _older)];
      queue = [];
      likes = LikesRepository(
        nostrClient: client,
        queuedLikeActions: () async => queue,
      );

      comments = _MockCommentsRepository();
      when(
        () => comments.loadComments(
          rootEventId: any(named: 'rootEventId'),
          rootEventKind: any(named: 'rootEventKind'),
          rootAddressableId: any(named: 'rootAddressableId'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer(
        (_) async => CommentThread(
          rootEventId: _root,
          comments: [
            _comment(
              _newer,
              age: const Duration(hours: 1),
            ).copyWith(upvotes: restUp[_newer], downvotes: restDown[_newer]),
            _comment(
              _older,
              age: const Duration(hours: 2),
            ).copyWith(upvotes: restUp[_older], downvotes: restDown[_older]),
          ],
        ),
      );
      when(
        () => comments.findAuthorDeletedComments(any()),
      ).thenAnswer((_) async => <String>{});
      moderation = _MockCommentModerationRepository();
    });

    tearDown(() => likes.dispose());

    Future<String?> topCommentId() async {
      final cubit = FeedTopCommentCubit(
        commentsRepository: comments,
        likesRepository: likes,
        commentModerationRepository: moderation,
        rootEventId: _root,
        rootEventKind: EventKind.videoVertical,
        rootAuthorPubkey: _creator,
        loopCompletions: const Stream.empty(),
        viewerPubkey: _me,
        now: () => _now,
      );
      addTearDown(cubit.close);
      await cubit.load();
      return cubit.state.topComment?.id;
    }

    test(
      'stored vote is corrected while startup hydration is pending',
      () async {
        final own = _upvote(_me, _older);
        relay.add(own);
        restUp = {_newer: 1, _older: 1};
        restDown = {_newer: 0, _older: 0};
        final storage = _Storage();
        final stored = Completer<List<LikeRecord>>();
        addTearDown(() {
          if (!stored.isCompleted) stored.complete([]);
        });
        when(storage.getAllLikeRecords).thenAnswer((_) => stored.future);
        when(() => storage.saveLikeRecordsBatch(any()))
            .thenAnswer((_) async {});
        when(
          () => client.subscribe(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
          ),
        ).thenAnswer((_) => const Stream.empty());
        when(() => client.unsubscribe(any())).thenAnswer((_) async {});
        likes.dispose();
        likes = LikesRepository(
          nostrClient: client,
          localStorage: storage,
          queuedLikeActions: () async => queue,
        );
        restUp = {};
        restDown = {};
        expect(
          await topCommentId(),
          _older,
          reason: 'Control: missing seeds use relay totals correctly',
        );
        restUp = {_newer: 1, _older: 1};
        restDown = {_newer: 0, _older: 0};
        final startup = likes.initialize();
        final topWhileHydrating = topCommentId();
        await pumpEventQueue();
        stored.complete([
          LikeRecord(
            targetEventId: _older,
            reactionEventId: own.id,
            createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
          ),
        ]);
        await startup;
        final after = await topCommentId();
        expect(
          after,
          _older,
          reason: 'Control: hydrated record corrects the REST tie',
        );
        expect(
          await topWhileHydrating,
          _older,
          reason: 'A stored own vote must not be mistaken for a clean REST target during hydration',
        );
      },
    );

    test('control: the newer comment wins a tie', () async {
      expect(await topCommentId(), equals(_newer));
    });

    test('a queued like corrects REST totals before feed ranking', () async {
      restUp = {_newer: 1, _older: 1};
      restDown = {_newer: 0, _older: 0};
      queue.add((eventId: _older, isLike: true));
      expect(await topCommentId(), _older);
    });

    test('a queued unlike corrects REST totals before feed ranking', () async {
      relay.add(_upvote(_me, _older));
      restUp = {_newer: 1, _older: 2};
      restDown = {_newer: 0, _older: 0};
      queue.add((eventId: _older, isLike: false));
      expect(await topCommentId(), _newer);
    });

    for (final scenario in [
      (
        name: 'queued like',
        own: null,
        like: true,
        restUp: 1,
        restDown: 0,
        up: 2,
        down: 0,
      ),
      (
        name: 'queued unlike',
        own: '+',
        like: false,
        restUp: 2,
        restDown: 0,
        up: 1,
        down: 0,
      ),
      (
        name: 'already published',
        own: '+',
        like: true,
        restUp: 2,
        restDown: 0,
        up: 2,
        down: 0,
      ),
      (
        name: 'replace downvote',
        own: '-',
        like: true,
        restUp: 1,
        restDown: 1,
        up: 2,
        down: 0,
      ),
    ]) {
      test('the sheet corrects REST totals: ${scenario.name}', () async {
        if (scenario.own != null) {
          relay.add(_upvote(_me, _older, content: scenario.own!));
        }
        queue.add((eventId: _older, isLike: scenario.like));
        final auth = _Auth();
        when(() => auth.isAuthenticated).thenReturn(true);
        when(() => auth.currentPublicKeyHex).thenReturn(_me);
        final bloc = CommentReactionsBloc(
          authService: auth,
          likesRepository: likes,
          commentsRepository: comments,
          contentBlocklistRepository: _Blocks(),
          rootEventId: _root,
        );
        addTearDown(bloc.close);
        bloc.add(
          CommentVoteCountsFetchRequested(
            [_older],
            initialUpvoteCounts: {_older: scenario.restUp},
            initialDownvoteCounts: {_older: scenario.restDown},
          ),
        );
        await pumpEventQueue();
        expect(bloc.state.commentUpvoteCounts[_older], scenario.up);
        expect(bloc.state.commentDownvoteCounts[_older], scenario.down);
        expect(bloc.state.upvotedCommentIds.contains(_older), scenario.like);
      });
    }

    test('a queued like lifts the older comment to the top', () async {
      queue.add((eventId: _older, isLike: true));

      expect(await topCommentId(), equals(_older));
    });
  });
}
