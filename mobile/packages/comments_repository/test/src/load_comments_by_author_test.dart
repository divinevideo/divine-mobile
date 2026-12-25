import 'package:comments_repository/comments_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:test/test.dart';

import '../helpers/relay_pages.dart';

class _MockApi extends Mock implements FunnelcakeApiClient {}

class _MockNostrClient extends Mock implements NostrClient {}

/// Kind 1111 is the NIP-22 comment kind.
const int _commentKind = EventKind.comment;

/// Example kind for a video event (Kind 34236 for NIP-71).
const int _testRootEventKind = EventKind.videoVertical;

void main() {
  group('loadCommentsByAuthor', () {
    late _MockNostrClient mockNostrClient;
    late CommentsRepository repository;

    const testAuthorPubkey =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const testRootEventId =
        'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
    const testRootAuthorPubkey =
        'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

    setUpAll(() {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(Duration.zero);
      registerFallbackValue(ProfileActivity.comments);
    });

    setUp(() {
      mockNostrClient = _MockNostrClient();
      when(() => mockNostrClient.publicKey).thenReturn(testAuthorPubkey);
      repository = CommentsRepository(nostrClient: mockNostrClient);
    });

    Future<QueryResult> readAnyPage() => mockNostrClient.readEvents(
      any(),
      timeout: any(named: 'timeout'),
      requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
      silentRelayTimeout: any(named: 'silentRelayTimeout'),
    );

    void stubRead(QueryResult read) {
      when(readAnyPage).thenAnswer((_) async => read);
      when(
        () =>
            mockNostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
      ).thenAnswer((_) async => []);
    }

    List<Filter> requestedFilters() =>
        verify(
              () => mockNostrClient.readEvents(
                captureAny(),
                timeout: any(named: 'timeout'),
                requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
                silentRelayTimeout: any(named: 'silentRelayTimeout'),
              ),
            ).captured.single
            as List<Filter>;

    test('reads mixed pages through REST without a relay round trip', () async {
      when(() => mockNostrClient.publicKey).thenReturn(testRootAuthorPubkey);
      final api = _MockApi();
      final repo = CommentsRepository(
        nostrClient: mockNostrClient,
        funnelcakeApiClient: api,
      );
      final event = _createCommentEvent(
        id: 'reply',
        content: 'A reply',
        pubkey: testAuthorPubkey,
        rootEventId: testRootEventId,
        rootAuthorPubkey: testRootAuthorPubkey,
        rootEventKind: _testRootEventKind,
        createdAt: 100,
      );
      when(
        () => api.getProfileActivity(
          testAuthorPubkey,
          ProfileActivity.comments,
          limit: 50,
        ),
      ).thenAnswer(
        (_) async => ProfileActivityPage(events: [event], nextCursor: 'next'),
      );
      final page = await repo.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
        includeVideoReplies: true,
      );
      expect(page.comments.single.content, 'A reply');
      expect(page.hasMore, isTrue);
      expect(page.activityCursor, 'next');
      expect(page.requiresDeletionCheck, isTrue);
      when(
        () => api.getProfileActivity(
          testAuthorPubkey,
          ProfileActivity.comments,
          limit: 50,
          cursor: 'next',
        ),
      ).thenAnswer((_) async => const ProfileActivityPage(events: []));
      final last = await repo.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
        includeVideoReplies: true,
        activityCursor: page.activityCursor,
        before: DateTime.fromMillisecondsSinceEpoch(99000),
      );
      expect(last.hasMore, isFalse);
      expect(last.visibilityDenied, isFalse);
      when(
        () => api.getProfileActivity(
          testAuthorPubkey,
          ProfileActivity.comments,
          limit: 50,
          cursor: 'next',
        ),
      ).thenAnswer((_) async => const ProfileActivityPage.denied());
      final denied = await repo.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
        includeVideoReplies: true,
        activityCursor: page.activityCursor,
      );
      expect(denied.visibilityDenied, isTrue);
      expect(denied.hasMore, isFalse);
      verifyNever(readAnyPage);
    });

    test(
      'keeps the signed-in author on local cache and relay reads',
      () async {
        final api = _MockApi();
        final repo = CommentsRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: api,
        );
        final ownEvent = _createCommentEvent(
          id: 'fresh-own-comment',
          content: 'Just posted',
          pubkey: testAuthorPubkey,
          rootEventId: testRootEventId,
          rootAuthorPubkey: testRootAuthorPubkey,
          rootEventKind: _testRootEventKind,
          createdAt: 200,
        );
        stubRead(relayRead([ownEvent]));

        final page = await repo.loadCommentsByAuthor(
          authorPubkey: testAuthorPubkey,
          includeVideoReplies: true,
        );

        expect(page.comments.single.id, 'fresh-own-comment');
        expect(page.requiresDeletionCheck, isFalse);
        verifyNever(
          () => api.getProfileActivity(
            any(),
            any(),
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
          ),
        );
      },
    );

    test(
      'keeps the signed-in author off the index when client key cache is empty',
      () async {
        when(() => mockNostrClient.publicKey).thenReturn('');
        final api = _MockApi();
        final repo = CommentsRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: api,
          viewerPubkey: () => testAuthorPubkey,
        );
        final ownEvent = _createCommentEvent(
          id: 'early-own-comment',
          content: 'Cached before signer init',
          pubkey: testAuthorPubkey,
          rootEventId: testRootEventId,
          rootAuthorPubkey: testRootAuthorPubkey,
          rootEventKind: _testRootEventKind,
          createdAt: 201,
        );
        stubRead(relayRead([ownEvent]));

        final page = await repo.loadCommentsByAuthor(
          authorPubkey: testAuthorPubkey,
          includeVideoReplies: true,
        );

        expect(page.comments.single.id, 'early-own-comment');
        expect(page.requiresDeletionCheck, isFalse);
        verifyNever(
          () => api.getProfileActivity(
            any(),
            any(),
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
          ),
        );
      },
    );

    test(
      'uses the timestamp on a relay fallback from an index cursor',
      () async {
        when(() => mockNostrClient.publicKey).thenReturn(testRootAuthorPubkey);
        final api = _MockApi();
        final repo = CommentsRepository(
          nostrClient: mockNostrClient,
          funnelcakeApiClient: api,
        );
        when(
          () => api.getProfileActivity(
            testAuthorPubkey,
            ProfileActivity.comments,
            limit: 50,
            cursor: 'next',
          ),
        ).thenThrow(const FunnelcakeException('route unavailable'));
        stubRead(relayRead([]));
        final page = await repo.loadCommentsByAuthor(
          authorPubkey: testAuthorPubkey,
          includeVideoReplies: true,
          activityCursor: 'next',
          before: DateTime.fromMillisecondsSinceEpoch(99000),
        );
        expect(page.hasMore, isFalse);
        final filter = requestedFilters().single;
        expect(filter.until, 99);
        expect(filter.kinds, [1111, 34236]);
      },
    );

    test('returns empty list when no comments found', () async {
      stubRead(relayRead([]));

      final result = (await repository.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
      )).comments;

      expect(result, isEmpty);
    });

    test('queries text comments only by default', () async {
      stubRead(relayRead([]));

      await repository.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
        limit: 25,
      );

      final filters = requestedFilters();
      expect(filters, hasLength(1));
      expect(filters.first.kinds, equals(const [_commentKind]));
      expect(filters.first.authors, contains(testAuthorPubkey));
      expect(filters.first.limit, equals(25));
      expect(filters.first.until, isNull);
    });

    test('includes video replies when includeVideoReplies is true', () async {
      stubRead(relayRead([]));

      await repository.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
        includeVideoReplies: true,
      );

      final filters = requestedFilters();
      expect(filters.first.kinds, contains(_commentKind));
      expect(filters.first.kinds, contains(EventKind.videoVertical));
    });

    test('applies pagination cursor via until parameter', () async {
      stubRead(relayRead([]));

      final before = DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000);
      await repository.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
        before: before,
      );

      final filters = requestedFilters();
      expect(filters.first.until, equals(1700000000));
    });

    test('returns text comments with correct fields', () async {
      final event = _createCommentEvent(
        id: 'comment1',
        content: 'Great video!',
        pubkey: testAuthorPubkey,
        rootEventId: testRootEventId,
        rootAuthorPubkey: testRootAuthorPubkey,
        rootEventKind: _testRootEventKind,
        createdAt: 1700000000,
      );

      stubRead(relayRead([event]));

      final result = (await repository.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
        includeVideoReplies: true,
      )).comments;

      expect(result, hasLength(1));
      expect(result.first.content, equals('Great video!'));
      expect(result.first.authorPubkey, equals(testAuthorPubkey));
      expect(result.first.rootEventId, equals(testRootEventId));
      expect(result.first.hasVideo, isFalse);
    });

    test('returns video comments with imeta fields', () async {
      final event = _createCommentEvent(
        id: 'video_comment1',
        content: 'Check this out https://example.com/reply.mp4',
        pubkey: testAuthorPubkey,
        rootEventId: testRootEventId,
        rootAuthorPubkey: testRootAuthorPubkey,
        rootEventKind: _testRootEventKind,
        createdAt: 1700000000,
        imetaEntries: [
          'url https://example.com/reply.mp4',
          'm video/mp4',
          'dim 720x1280',
          'image https://example.com/thumb.jpg',
          'blurhash LEHV6nWB2yk8',
          'duration 6',
        ],
      );

      stubRead(relayRead([event]));

      final result = (await repository.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
        includeVideoReplies: true,
      )).comments;

      expect(result, hasLength(1));
      expect(result.first.hasVideo, isTrue);
      expect(
        result.first.videoUrl,
        equals('https://example.com/reply.mp4'),
      );
      expect(
        result.first.thumbnailUrl,
        equals('https://example.com/thumb.jpg'),
      );
      expect(result.first.videoDimensions, equals('720x1280'));
      expect(result.first.videoDuration, equals(6));
      expect(result.first.videoBlurhash, equals('LEHV6nWB2yk8'));
    });

    test(
      'returns mixed text and video comments sorted newest first',
      () async {
        final textComment = _createCommentEvent(
          id: 'text1',
          content: 'Text comment',
          pubkey: testAuthorPubkey,
          rootEventId: testRootEventId,
          rootAuthorPubkey: testRootAuthorPubkey,
          rootEventKind: _testRootEventKind,
          createdAt: 1700000000,
        );

        final videoComment = _createCommentEvent(
          id: 'video1',
          content: 'Video reply',
          pubkey: testAuthorPubkey,
          rootEventId: testRootEventId,
          rootAuthorPubkey: testRootAuthorPubkey,
          rootEventKind: _testRootEventKind,
          createdAt: 1700001000,
          imetaEntries: [
            'url https://example.com/reply.mp4',
            'm video/mp4',
          ],
        );

        final olderTextComment = _createCommentEvent(
          id: 'text2',
          content: 'Older comment',
          pubkey: testAuthorPubkey,
          rootEventId: testRootEventId,
          rootAuthorPubkey: testRootAuthorPubkey,
          rootEventKind: _testRootEventKind,
          createdAt: 1699999000,
        );

        stubRead(relayRead([olderTextComment, videoComment, textComment]));

        final result = (await repository.loadCommentsByAuthor(
          authorPubkey: testAuthorPubkey,
          includeVideoReplies: true,
        )).comments;

        expect(result, hasLength(3));
        // Newest first
        expect(result[0].id, equals('video1'));
        expect(result[1].id, equals('text1'));
        expect(result[2].id, equals('text2'));
      },
    );

    test('skips malformed events missing E tag', () async {
      // Event with K tag but no E tag
      final malformedEvent = Event(
        testAuthorPubkey,
        _commentKind,
        <List<String>>[
          ['K', _testRootEventKind.toString()],
        ],
        'Missing E tag',
        createdAt: 1700000000,
      )..id = 'malformed1';

      final validEvent = _createCommentEvent(
        id: 'valid1',
        content: 'Valid comment',
        pubkey: testAuthorPubkey,
        rootEventId: testRootEventId,
        rootAuthorPubkey: testRootAuthorPubkey,
        rootEventKind: _testRootEventKind,
        createdAt: 1700000000,
      );

      stubRead(relayRead([malformedEvent, validEvent]));

      final result = (await repository.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
      )).comments;

      expect(result, hasLength(1));
      expect(result.first.id, equals('valid1'));
    });

    test('skips malformed events missing K tag', () async {
      // Event with E tag but no K tag
      final malformedEvent = Event(
        testAuthorPubkey,
        _commentKind,
        <List<String>>[
          ['E', testRootEventId, '', testRootAuthorPubkey],
        ],
        'Missing K tag',
        createdAt: 1700000000,
      )..id = 'malformed2';

      stubRead(relayRead([malformedEvent]));

      final result = (await repository.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
      )).comments;

      expect(result, isEmpty);
    });

    test('skips events with no tags at all', () async {
      final malformedEvent = Event(
        testAuthorPubkey,
        _commentKind,
        <List<String>>[],
        'No tags',
        createdAt: 1700000000,
      )..id = 'malformed3';

      stubRead(relayRead([malformedEvent]));

      final result = (await repository.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
      )).comments;

      expect(result, isEmpty);
    });

    test(
      'throws LoadCommentsByAuthorFailedException on query failure',
      () async {
        when(readAnyPage).thenThrow(Exception('Network error'));

        expect(
          () => repository.loadCommentsByAuthor(
            authorPubkey: testAuthorPubkey,
          ),
          throwsA(isA<LoadCommentsByAuthorFailedException>()),
        );
      },
    );

    test('gives up on a silent relay well before the page itself ends, but '
        'not while one still authenticates', () async {
      stubRead(relayRead([]));

      await repository.loadCommentsByAuthor(authorPubkey: testAuthorPubkey);

      final [Duration cap, Duration silence] = verify(
        () => mockNostrClient.readEvents(
          any(),
          timeout: captureAny(named: 'timeout'),
          requireAllRelaysSettled: true,
          silentRelayTimeout: captureAny(named: 'silentRelayTimeout'),
        ),
      ).captured;
      expect(silence, greaterThan(RelayPool.authHandshakeWindow));
      expect(silence, lessThan(cap));
    });

    test('gives the newest page less time than older ones, because a profile '
        'refresh waits for it', () async {
      stubRead(relayRead([]));

      await repository.loadCommentsByAuthor(authorPubkey: testAuthorPubkey);
      await repository.loadCommentsByAuthor(
        authorPubkey: testAuthorPubkey,
        before: DateTime.fromMillisecondsSinceEpoch(1000 * 1000),
      );

      final [Duration newest, Duration older] = verify(
        () => mockNostrClient.readEvents(
          any(),
          timeout: captureAny(named: 'timeout'),
          requireAllRelaysSettled: true,
          silentRelayTimeout: any(named: 'silentRelayTimeout'),
        ),
      ).captured;
      expect(newest, lessThan(older));
    });

    group('nextCursor', () {
      Event commentAt(int createdAt) => _createCommentEvent(
        id: 'comment$createdAt',
        content: 'comment',
        pubkey: testAuthorPubkey,
        rootEventId: testRootEventId,
        rootAuthorPubkey: testRootAuthorPubkey,
        rootEventKind: _testRootEventKind,
        createdAt: createdAt,
      );

      DateTime at(int seconds) =>
          DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);

      Future<AuthorCommentsPage> loadPage({DateTime? before}) => repository
          .loadCommentsByAuthor(authorPubkey: testAuthorPubkey, before: before);

      test('is null once every relay finished with nothing older', () async {
        stubRead(relayRead([]));

        final page = await loadPage(before: at(1000));

        expect(page.hasMore, isFalse);
      });

      test('follows a finished page shorter than the limit', () async {
        stubRead(relayRead([commentAt(3000), commentAt(2000)]));

        final page = await loadPage();

        expect(page.nextCursor, equals(at(2000)));
        expect(page.relaysAnswered, isTrue);
      });

      test('follows what arrived before a relay was cut off', () async {
        stubRead(
          relayRead(
            [commentAt(3000), commentAt(2000)],
            endedBy: QueryEnd.deadline,
            answered: 0,
          ),
        );

        final page = await loadPage();

        expect(page.comments, hasLength(2));
        expect(page.nextCursor, equals(at(2000)));
        expect(page.relaysAnswered, isFalse);
      });

      test('follows a cut-off page that held only videos', () async {
        final video = Event(
          testAuthorPubkey,
          EventKind.videoVertical,
          const [],
          '',
          createdAt: 2000,
        );
        stubRead(relayRead([video], endedBy: QueryEnd.deadline, answered: 0));

        final page = await repository.loadCommentsByAuthor(
          authorPubkey: testAuthorPubkey,
          includeVideoReplies: true,
        );

        expect(page.comments, isEmpty);
        expect(page.nextCursor, equals(at(2000)));
      });

      test('marks a page unanswered when a relay could not be asked', () async {
        stubRead(relayRead([commentAt(3000)], unsent: 1));

        final page = await loadPage();

        expect(page.nextCursor, equals(at(3000)));
        expect(page.relaysAnswered, isFalse);
      });

      test('names the relays that finished the page', () async {
        stubRead(
          QueryResult(
            events: [commentAt(3000)],
            endedBy: QueryEnd.deadline,
            answeredNetworkRelayCount: 1,
            answeredRelays: const ['wss://one.test'],
          ),
        );

        final page = await loadPage();

        expect(page.answeringRelays, equals({'wss://one.test'}));
      });

      test('does not end on an empty answer that held comments back', () async {
        stubRead(
          const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
            answeredRelays: ['wss://one.test'],
            moreRelays: ['wss://one.test'],
          ),
        );

        await expectLater(
          loadPage(before: at(1000)),
          throwsA(isA<LoadCommentsByAuthorFailedException>()),
        );
      });

      test('fails when a relay spent its answer on events nobody asked '
          'for', () async {
        stubRead(
          const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
            answeredRelays: ['wss://one.test'],
            cappedWithoutEvents: ['wss://one.test'],
          ),
        );

        await expectLater(
          loadPage(before: at(1000)),
          throwsA(isA<LoadCommentsByAuthorFailedException>()),
        );
      });

      test('does not end when an empty answer asks for a login', () async {
        stubRead(
          const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 2,
            answeredRelays: ['wss://one.test', 'wss://two.test'],
            authRestrictedRelays: ['wss://one.test'],
            cappedWithoutEvents: ['wss://one.test'],
          ),
        );

        final page = await loadPage(before: at(1000));

        expect(page.hasMore, isTrue);
        expect(page.answeringRelays, equals({'wss://two.test'}));
      });

      test(
        'fails when the only answer is empty and asks for a login',
        () async {
          stubRead(
            const QueryResult(
              events: [],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 1,
              answeredRelays: ['wss://one.test'],
              authRestrictedRelays: ['wss://one.test'],
            ),
          );

          await expectLater(
            loadPage(),
            throwsA(isA<LoadCommentsByAuthorFailedException>()),
          );
        },
      );

      test('asks again when some comments need a login', () async {
        stubRead(
          QueryResult(
            events: [commentAt(900)],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
            answeredRelays: const ['wss://one.test'],
            relays: const [
              QueryRelaySummary(
                url: 'wss://one.test',
                oldestCreatedAt: 900,
                capped: true,
                authRestricted: true,
              ),
            ],
            authRestrictedRelays: const ['wss://one.test'],
          ),
        );

        final page = await loadPage(before: at(1000));

        expect(page.comments, hasLength(1));
        expect(page.relaysAnswered, isFalse);
        expect(page.answeringRelays, isEmpty);
      });

      test('ends when a relay refuses for good and another answers', () async {
        stubRead(
          const QueryResult(
            events: [],
            endedBy: QueryEnd.relayClosed,
            answeredNetworkRelayCount: 1,
            closedRelayReasons: {'wss://one.test': 'restricted'},
          ),
        );

        final page = await loadPage(before: at(1000));

        expect(page.hasMore, isFalse);
      });
    });

    group('when no relay sent a comment and the read did not finish', () {
      final saved = _createCommentEvent(
        id: 'saved',
        content: 'saved',
        pubkey: testAuthorPubkey,
        rootEventId: testRootEventId,
        rootAuthorPubkey: testRootAuthorPubkey,
        rootEventKind: _testRootEventKind,
      );

      test('returns the saved comments and keeps its place', () async {
        stubRead(
          relayRead(
            [saved],
            cached: true,
            endedBy: QueryEnd.noRelay,
            answered: 0,
          ),
        );

        final page = await repository.loadCommentsByAuthor(
          authorPubkey: testAuthorPubkey,
        );

        expect(page.comments.map((comment) => comment.id), equals(['saved']));
        expect(page.hasMore, isTrue);
        expect(page.nextCursor, isNull);
      });

      test(
        'keeps its place after saved comments while a relay cannot be asked',
        () async {
          stubRead(relayRead([saved], cached: true, unsent: 1));

          final page = await repository.loadCommentsByAuthor(
            authorPubkey: testAuthorPubkey,
          );

          expect(page.comments, hasLength(1));
          expect(page.hasMore, isTrue);
          expect(page.nextCursor, isNull);
        },
      );

      test('throws when only a cache relay answered', () async {
        stubRead(relayRead([], answered: 0));

        await expectLater(
          repository.loadCommentsByAuthor(authorPubkey: testAuthorPubkey),
          throwsA(isA<LoadCommentsByAuthorFailedException>()),
        );
      });

      test('throws with no saved comment to return', () async {
        stubRead(relayRead([], endedBy: QueryEnd.deadline, answered: 0));

        await expectLater(
          repository.loadCommentsByAuthor(authorPubkey: testAuthorPubkey),
          throwsA(isA<LoadCommentsByAuthorFailedException>()),
        );
      });

      test('throws while a slower relay still owes its answer', () async {
        stubRead(relayRead([], endedBy: QueryEnd.deadline));

        await expectLater(
          repository.loadCommentsByAuthor(authorPubkey: testAuthorPubkey),
          throwsA(isA<LoadCommentsByAuthorFailedException>()),
        );
      });

      test('throws when every relay refuses', () async {
        stubRead(
          const QueryResult(
            events: [],
            endedBy: QueryEnd.relayClosed,
            rateLimitedRelayCount: 1,
            closedRelayReasons: {'wss://one.test': 'rate-limited'},
          ),
        );

        await expectLater(
          repository.loadCommentsByAuthor(authorPubkey: testAuthorPubkey),
          throwsA(isA<LoadCommentsByAuthorFailedException>()),
        );
      });

      test(
        'throws when a relay stays silent and another wants a login',
        () async {
          stubRead(
            const QueryResult(
              events: [],
              endedBy: QueryEnd.deadline,
              answeredNetworkRelayCount: 1,
              unansweredRelayCount: 1,
              closedRelayReasons: {'wss://one.test': 'auth-required'},
            ),
          );

          await expectLater(
            repository.loadCommentsByAuthor(authorPubkey: testAuthorPubkey),
            throwsA(isA<LoadCommentsByAuthorFailedException>()),
          );
        },
      );

      for (final (reason, endedBy) in const [
        // A read that is cut off does not name a relay that dropped.
        ('rate-limited', QueryEnd.deadline),
        ('auth-required', QueryEnd.socketDropped),
      ]) {
        test(
          'throws when a relay drops and another refuses: $reason',
          () async {
            stubRead(
              QueryResult(
                events: const [],
                endedBy: endedBy,
                answeredNetworkRelayCount: 1,
                answeredRelays: const ['wss://two.test'],
                rateLimitedRelayCount: reason == 'rate-limited' ? 1 : 0,
                closedRelayReasons: {'wss://one.test': reason},
              ),
            );

            await expectLater(
              repository.loadCommentsByAuthor(authorPubkey: testAuthorPubkey),
              throwsA(isA<LoadCommentsByAuthorFailedException>()),
            );
          },
        );
      }

      for (final (reason, endedBy) in const [
        ('rate-limited', QueryEnd.relayClosed),
        ('auth-required', QueryEnd.relayClosed),
        ('other', QueryEnd.relayClosed),
        // A login that never completes holds the read until it is cut off.
        ('auth-required', QueryEnd.deadline),
        ('restricted', QueryEnd.deadline),
      ]) {
        test(
          'does not end a list while a relay refuses for now: '
          '$reason, ${endedBy.name}',
          () async {
            stubRead(
              QueryResult(
                events: const [],
                endedBy: endedBy,
                answeredNetworkRelayCount: 1,
                answeredRelays: const ['wss://two.test'],
                rateLimitedRelayCount: reason == 'rate-limited' ? 1 : 0,
                closedRelayReasons: {'wss://one.test': reason},
              ),
            );

            final page = await repository.loadCommentsByAuthor(
              authorPubkey: testAuthorPubkey,
            );

            expect(page.comments, isEmpty);
            expect(page.hasMore, isTrue);
          },
        );
      }

      test('does not end a list while a relay cannot be asked', () async {
        stubRead(relayRead([], unsent: 1));

        final page = await repository.loadCommentsByAuthor(
          authorPubkey: testAuthorPubkey,
        );

        expect(page.comments, isEmpty);
        expect(page.hasMore, isTrue);
      });

      test('goes on after a full page of saved comments', () async {
        stubRead(
          relayRead(
            [saved],
            cached: true,
            endedBy: QueryEnd.noRelay,
            answered: 0,
          ),
        );

        final page = await repository.loadCommentsByAuthor(
          authorPubkey: testAuthorPubkey,
          limit: 1,
        );

        expect(page.relaysAnswered, isFalse);
        expect(
          page.nextCursor?.millisecondsSinceEpoch,
          equals(saved.createdAt * 1000),
        );
      });
    });
  });
}

/// Helper to create a NIP-22 comment event for testing.
Event _createCommentEvent({
  required String id,
  required String content,
  required String pubkey,
  required String rootEventId,
  required String rootAuthorPubkey,
  required int rootEventKind,
  String? replyToEventId,
  String? replyToAuthorPubkey,
  List<String>? imetaEntries,
  int createdAt = 1000,
}) {
  final tags = <List<String>>[
    ['E', rootEventId, '', rootAuthorPubkey],
    ['K', rootEventKind.toString()],
    ['P', rootAuthorPubkey],
    if (replyToEventId != null && replyToAuthorPubkey != null) ...[
      ['e', replyToEventId, '', replyToAuthorPubkey],
      ['k', _commentKind.toString()],
      ['p', replyToAuthorPubkey],
    ] else ...[
      ['e', rootEventId, '', rootAuthorPubkey],
      ['k', rootEventKind.toString()],
      ['p', rootAuthorPubkey],
    ],
    if (imetaEntries != null) ['imeta', ...imetaEntries],
  ];

  return Event(pubkey, _commentKind, tags, content, createdAt: createdAt)
    ..id = id;
}
