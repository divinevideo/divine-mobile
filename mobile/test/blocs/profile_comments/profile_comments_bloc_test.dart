import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:comments_repository/comments_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show ReadScope;
import 'package:openvine/blocs/profile_comments/profile_comments_bloc.dart';

class _MockCommentsRepository extends Mock implements CommentsRepository {}

const _testAuthorPubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _testRootEventId =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _testRootAuthorPubkey =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

void main() {
  group(ProfileCommentsBloc, () {
    late _MockCommentsRepository mockCommentsRepository;

    setUp(() {
      mockCommentsRepository = _MockCommentsRepository();
    });

    ProfileCommentsBloc createBloc() => ProfileCommentsBloc(
      commentsRepository: mockCommentsRepository,
      targetUserPubkey: _testAuthorPubkey,
    );

    Comment createTextComment({
      required String id,
      required int createdAtSeconds,
    }) => Comment(
      id: id,
      content: 'Text comment $id',
      authorPubkey: _testAuthorPubkey,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtSeconds * 1000),
      rootEventId: _testRootEventId,
      rootAuthorPubkey: _testRootAuthorPubkey,
    );

    Comment createVideoComment({
      required String id,
      required int createdAtSeconds,
    }) => Comment(
      id: id,
      content: 'Video reply $id',
      authorPubkey: _testAuthorPubkey,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtSeconds * 1000),
      rootEventId: _testRootEventId,
      rootAuthorPubkey: _testRootAuthorPubkey,
      videoUrl: 'https://example.com/$id.mp4',
      thumbnailUrl: 'https://example.com/$id-thumb.jpg',
    );

    group(ProfileCommentsState, () {
      test('has correct initial state', () async {
        final bloc = createBloc();
        expect(bloc.state.status, equals(ProfileCommentsStatus.initial));
        expect(bloc.state.videoReplies, isEmpty);
        expect(bloc.state.textComments, isEmpty);
        expect(bloc.state.isLoadingMore, isFalse);
        expect(bloc.state.hasMoreContent, isTrue);
        expect(bloc.state.paginationCursor, isNull);
        expect(bloc.state.totalCount, equals(0));
        await bloc.close();
      });

      test('copyWith preserves existing values', () {
        const state = ProfileCommentsState();
        final updated = state.copyWith(status: ProfileCommentsStatus.success);
        expect(updated.status, equals(ProfileCommentsStatus.success));
        expect(updated.videoReplies, isEmpty);
        expect(updated.textComments, isEmpty);
      });

      test('isLoaded returns true when status is success', () {
        final state = const ProfileCommentsState().copyWith(
          status: ProfileCommentsStatus.success,
        );
        expect(state.isLoaded, isTrue);
        expect(state.isLoading, isFalse);
      });

      test('isLoading returns true when status is loading', () {
        final state = const ProfileCommentsState().copyWith(
          status: ProfileCommentsStatus.loading,
        );
        expect(state.isLoading, isTrue);
        expect(state.isLoaded, isFalse);
      });

      test('totalCount returns sum of video and text comments', () {
        final state = ProfileCommentsState(
          videoReplies: [createVideoComment(id: 'v1', createdAtSeconds: 1000)],
          textComments: [
            createTextComment(id: 't1', createdAtSeconds: 1000),
            createTextComment(id: 't2', createdAtSeconds: 1001),
          ],
        );
        expect(state.totalCount, equals(3));
      });
    });

    group('indexed deletion checks', () {
      test('shows both pages before checking their author deletions', () async {
        final first = createTextComment(id: 'first', createdAtSeconds: 100);
        final second = createVideoComment(id: 'second', createdAtSeconds: 99);
        final kept = createTextComment(id: 'kept', createdAtSeconds: 98);
        final firstCheck = Completer<Set<String>>();
        final secondCheck = Completer<Set<String>>();
        when(
          () => mockCommentsRepository.loadCommentsByAuthor(
            authorPubkey: _testAuthorPubkey,
            includeVideoReplies: true,
          ),
        ).thenAnswer(
          (_) async => AuthorCommentsPage(
            comments: [first],
            nextCursor: first.createdAt,
            activityCursor: 'next',
            requiresDeletionCheck: true,
          ),
        );
        when(
          () => mockCommentsRepository.loadCommentsByAuthor(
            authorPubkey: _testAuthorPubkey,
            includeVideoReplies: true,
            before: second.createdAt,
            activityCursor: 'next',
          ),
        ).thenAnswer(
          (_) async => AuthorCommentsPage(
            comments: [second, kept],
            requiresDeletionCheck: true,
          ),
        );
        when(() => mockCommentsRepository.findAuthorDeletedComments([first]))
            .thenAnswer((_) => firstCheck.future);
        when(
          () =>
              mockCommentsRepository.findAuthorDeletedComments([second, kept]),
        ).thenAnswer((_) => secondCheck.future);
        final bloc = createBloc();
        addTearDown(bloc.close);
        final synced = Completer<void>();
        bloc.add(ProfileCommentsSyncRequested(completer: synced));
        await synced.future;
        expect(bloc.state.textComments, [first]);
        final loaded = bloc.stream.firstWhere((s) => s.totalCount == 3);
        bloc.add(const ProfileCommentsLoadMoreRequested());
        expect((await loaded).videoReplies, [second]);
        final removedSecond = bloc.stream.firstWhere((s) => s.totalCount == 2);
        secondCheck.complete({'second'});
        expect((await removedSecond).textComments, [first, kept]);
        final removedFirst = bloc.stream.firstWhere((s) => s.totalCount == 1);
        firstCheck.complete({'first'});
        expect((await removedFirst).textComments, [kept]);
        expect(bloc.state.hasMoreContent, isFalse);
      });
    });

    group('ProfileCommentsSyncRequested', () {
      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'emits [loading, success] with split video/text comments',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              includeVideoReplies: true,
            ),
          ).thenAnswer(
            (_) async => AuthorCommentsPage(
              comments: [
                createVideoComment(id: 'v1', createdAtSeconds: 1700001000),
                createTextComment(id: 't1', createdAtSeconds: 1700000500),
                createTextComment(id: 't2', createdAtSeconds: 1700000000),
              ],
            ),
          );
          return createBloc();
        },
        act: (bloc) => bloc.add(const ProfileCommentsSyncRequested()),
        expect: () => [
          isA<ProfileCommentsState>().having(
            (s) => s.status,
            'status',
            ProfileCommentsStatus.loading,
          ),
          isA<ProfileCommentsState>()
              .having((s) => s.status, 'status', ProfileCommentsStatus.success)
              .having((s) => s.videoReplies.length, 'videoReplies.length', 1)
              .having((s) => s.textComments.length, 'textComments.length', 2)
              .having((s) => s.hasMoreContent, 'hasMoreContent', isFalse),
        ],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'emits [loading, success] with empty lists when no comments',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              includeVideoReplies: true,
            ),
          ).thenAnswer((_) async => const AuthorCommentsPage(comments: []));
          return createBloc();
        },
        act: (bloc) => bloc.add(const ProfileCommentsSyncRequested()),
        expect: () => [
          isA<ProfileCommentsState>().having(
            (s) => s.status,
            'status',
            ProfileCommentsStatus.loading,
          ),
          isA<ProfileCommentsState>()
              .having((s) => s.status, 'status', ProfileCommentsStatus.success)
              .having((s) => s.videoReplies, 'videoReplies', isEmpty)
              .having((s) => s.textComments, 'textComments', isEmpty),
        ],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'emits [loading, failure] on repository error',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              includeVideoReplies: true,
            ),
          ).thenThrow(
            const LoadCommentsByAuthorFailedException('Network error'),
          );
          return createBloc();
        },
        act: (bloc) => bloc.add(const ProfileCommentsSyncRequested()),
        expect: () => [
          isA<ProfileCommentsState>().having(
            (s) => s.status,
            'status',
            ProfileCommentsStatus.loading,
          ),
          isA<ProfileCommentsState>().having(
            (s) => s.status,
            'status',
            ProfileCommentsStatus.failure,
          ),
        ],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'keeps paging from the repository cursor when deleted comments '
        'shortened the page',
        build: () {
          // A full page from the relay with one comment its author deleted.
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              includeVideoReplies: true,
            ),
          ).thenAnswer(
            (_) async => AuthorCommentsPage(
              comments: List.generate(
                49,
                (i) => createTextComment(
                  id: 'c$i',
                  createdAtSeconds: 1700000000 - i,
                ),
              ),
              nextCursor: DateTime.fromMillisecondsSinceEpoch(
                1699999900 * 1000,
              ),
            ),
          );
          return createBloc();
        },
        act: (bloc) => bloc.add(const ProfileCommentsSyncRequested()),
        expect: () => [
          isA<ProfileCommentsState>().having(
            (s) => s.status,
            'status',
            ProfileCommentsStatus.loading,
          ),
          isA<ProfileCommentsState>()
              .having((s) => s.hasMoreContent, 'hasMoreContent', isTrue)
              .having(
                (s) => s.paginationCursor,
                'paginationCursor',
                DateTime.fromMillisecondsSinceEpoch(1699999900 * 1000),
              ),
        ],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'starts over from the newest comment when a refresh brought only '
        'saved ones',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              includeVideoReplies: true,
            ),
          ).thenAnswer(
            (_) async => AuthorCommentsPage(
              comments: [
                createTextComment(id: 't1', createdAtSeconds: 1700000500),
              ],
              relaysAnswered: false,
            ),
          );
          return createBloc();
        },
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          paginationCursor: DateTime.fromMillisecondsSinceEpoch(
            1600000000 * 1000,
          ),
        ),
        act: (bloc) => bloc.add(const ProfileCommentsSyncRequested()),
        skip: 1,
        expect: () => [
          isA<ProfileCommentsState>()
              .having((s) => s.textComments, 'textComments', hasLength(1))
              .having((s) => s.hasMoreContent, 'hasMoreContent', isTrue)
              .having((s) => s.paginationCursor, 'paginationCursor', isNull),
        ],
      );

      test('counts an unanswered first page anew after each refresh', () async {
        when(
          () => mockCommentsRepository.loadCommentsByAuthor(
            authorPubkey: any(named: 'authorPubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
            includeVideoReplies: true,
          ),
        ).thenAnswer(
          (_) async => AuthorCommentsPage(
            comments: [
              createTextComment(id: 'old', createdAtSeconds: 1600000000),
            ],
            nextCursor: DateTime.fromMillisecondsSinceEpoch(
              1600000000 * 1000,
            ),
            relaysAnswered: false,
          ),
        );
        final bloc = createBloc();
        addTearDown(bloc.close);
        final unansweredPages = <int>[];
        final subscription = bloc.stream.listen(
          (state) => unansweredPages.add(state.unansweredPages),
        );
        addTearDown(subscription.cancel);

        for (var i = 0; i < 2; i++) {
          bloc.add(const ProfileCommentsSyncRequested());
          await pumpEventQueue();

          expect(bloc.state.textComments, hasLength(1));
          expect(bloc.state.paginationCursor, isNull);
        }
        expect(unansweredPages, equals([0, 1, 0, 1]));
      });

      test('a sync arriving while another is in flight still runs', () async {
        final inFlight = Completer<AuthorCommentsPage>();
        var calls = 0;
        when(
          () => mockCommentsRepository.loadCommentsByAuthor(
            authorPubkey: any(named: 'authorPubkey'),
            limit: any(named: 'limit'),
            includeVideoReplies: true,
          ),
        ).thenAnswer((_) {
          calls++;
          return calls == 1
              ? inFlight.future
              : Future.value(const AuthorCommentsPage(comments: []));
        });
        final bloc = createBloc();
        addTearDown(bloc.close);

        final firstSync = Completer<void>();
        bloc.add(ProfileCommentsSyncRequested(completer: firstSync));
        await bloc.stream.firstWhere(
          (state) => state.status == ProfileCommentsStatus.loading,
        );

        // This one used to hit the in-handler "already loading" guard and
        // return without doing anything — including without completing.
        final secondSync = Completer<void>();
        bloc.add(ProfileCommentsSyncRequested(completer: secondSync));
        inFlight.complete(const AuthorCommentsPage(comments: []));

        await Future.wait([firstSync.future, secondSync.future]).timeout(
          const Duration(seconds: 1),
          onTimeout: () => fail(
            'a sync dispatched during an in-flight sync never completed — '
            'pull-to-refresh would spin forever',
          ),
        );
        expect(calls, 2);
      });
    });

    group('ProfileCommentsLoadMoreRequested', () {
      final seedVideoReplies = [
        createVideoComment(id: 'v1', createdAtSeconds: 1700001000),
      ];
      final seedTextComments = [
        createTextComment(id: 't1', createdAtSeconds: 1700000500),
        createTextComment(id: 't2', createdAtSeconds: 1700000000),
      ];
      final seedCursor = DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000);

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'discards an older page after a public refresh removes all activity',
        build: createBloc,
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          textComments: seedTextComments,
          paginationCursor: seedCursor,
          activityCursor: 'tie',
        ),
        act: (bloc) async {
          final page = Completer<AuthorCommentsPage>();
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: _testAuthorPubkey,
              before: seedCursor.subtract(const Duration(seconds: 1)),
              activityCursor: 'tie',
              includeVideoReplies: true,
            ),
          ).thenAnswer((_) => page.future);
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: _testAuthorPubkey,
              includeVideoReplies: true,
            ),
          ).thenAnswer((_) async => const AuthorCommentsPage(comments: []));
          bloc.add(const ProfileCommentsLoadMoreRequested());
          await bloc.stream.firstWhere((s) => s.isLoadingMore);
          final refreshed = Completer<void>();
          bloc.add(ProfileCommentsSyncRequested(completer: refreshed));
          await refreshed.future;
          expect(bloc.state.totalCount, 0);
          page.complete(
            AuthorCommentsPage(
              comments: seedVideoReplies,
              nextCursor: seedCursor,
              activityCursor: 'stale',
            ),
          );
        },
        verify: (bloc) {
          expect(bloc.state.totalCount, 0);
          expect(bloc.state.activityCursor, isNull);
          expect(bloc.state.isLoadingMore, isFalse);
          expect(bloc.state.hasMoreContent, isFalse);
        },
      );

      for (final denied in [false, true]) {
        blocTest<ProfileCommentsBloc, ProfileCommentsState>(
          'clears prior activity only on visibility denial (denied = $denied)',
          build: () {
            when(
              () => mockCommentsRepository.loadCommentsByAuthor(
                authorPubkey: _testAuthorPubkey,
                before: seedCursor.subtract(const Duration(seconds: 1)),
                activityCursor: 'tie',
                includeVideoReplies: true,
              ),
            ).thenAnswer(
              (_) async => AuthorCommentsPage(
                comments: const [],
                visibilityDenied: denied,
              ),
            );
            return createBloc();
          },
          seed: () => ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            textComments: seedTextComments,
            videoReplies: seedVideoReplies,
            paginationCursor: seedCursor,
            activityCursor: 'tie',
          ),
          act: (bloc) => bloc.add(const ProfileCommentsLoadMoreRequested()),
          verify: (bloc) {
            expect(bloc.state.totalCount, denied ? 0 : 3);
            expect(bloc.state.activityCursor, isNull);
            expect(bloc.state.paginationCursor, isNull);
            expect(bloc.state.isLoadingMore, isFalse);
            expect(bloc.state.hasMoreContent, isFalse);
          },
        );
      }

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'continues same-second replies and clears the index cursor on relay fallback',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: _testAuthorPubkey,
              before: seedCursor.subtract(const Duration(seconds: 1)),
              activityCursor: 'tie',
              includeVideoReplies: true,
            ),
          ).thenAnswer(
            (_) async => AuthorCommentsPage(
              comments: [
                createTextComment(id: 't3', createdAtSeconds: 1700000000),
              ],
              nextCursor: seedCursor,
              activityCursor: 'tie2',
            ),
          );
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: _testAuthorPubkey,
              before: seedCursor.subtract(const Duration(seconds: 1)),
              activityCursor: 'tie2',
              includeVideoReplies: true,
            ),
          ).thenAnswer(
            (_) async => AuthorCommentsPage(
              comments: [
                createTextComment(id: 't4', createdAtSeconds: 1699999990),
              ],
              nextCursor: seedCursor.subtract(const Duration(seconds: 10)),
            ),
          );
          return createBloc();
        },
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          textComments: seedTextComments,
          paginationCursor: seedCursor,
          activityCursor: 'tie',
        ),
        act: (bloc) async {
          bloc.add(const ProfileCommentsLoadMoreRequested());
          await bloc.stream.firstWhere((s) => !s.isLoadingMore);
          expect(bloc.state.activityCursor, 'tie2');
          expect(bloc.state.textComments.last.id, 't3');
          bloc.add(const ProfileCommentsLoadMoreRequested());
        },
        verify: (bloc) {
          expect(bloc.state.activityCursor, isNull);
          expect(bloc.state.textComments.last.id, 't4');
          expect(bloc.state.hasMoreContent, isTrue);
        },
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'asks the index again from the same place when it failed over to '
        'relays that did not answer',
        build: () {
          var calls = 0;
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: _testAuthorPubkey,
              before: seedCursor.subtract(const Duration(seconds: 1)),
              activityCursor: 'tie',
              includeVideoReplies: true,
            ),
          ).thenAnswer((_) async {
            calls++;
            if (calls == 1) {
              return AuthorCommentsPage(
                comments: const [],
                nextCursor: seedCursor.subtract(const Duration(days: 1)),
                relaysAnswered: false,
              );
            }
            return AuthorCommentsPage(
              comments: [
                createTextComment(id: 't3', createdAtSeconds: 1700000000),
              ],
              nextCursor: seedCursor,
              activityCursor: 'tie2',
            );
          });
          return createBloc();
        },
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          textComments: seedTextComments,
          paginationCursor: seedCursor,
          activityCursor: 'tie',
          answeringRelays: const {'wss://relay.example'},
        ),
        act: (bloc) async {
          bloc.add(const ProfileCommentsLoadMoreRequested());
          await bloc.stream.firstWhere((s) => !s.isLoadingMore);
          expect(bloc.state.unansweredPages, 1);
          expect(bloc.state.paginationCursor, seedCursor);
          expect(bloc.state.activityCursor, 'tie');
          bloc.add(const ProfileCommentsLoadMoreRequested());
        },
        verify: (bloc) {
          expect(bloc.state.textComments.last.id, 't3');
          expect(bloc.state.activityCursor, 'tie2');
          expect(bloc.state.unansweredPages, 0);
          expect(bloc.state.firstTryCursor, isNull);
        },
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'appends new comments to existing lists',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              includeVideoReplies: true,
            ),
          ).thenAnswer(
            (_) async => AuthorCommentsPage(
              comments: [
                createVideoComment(id: 'v2', createdAtSeconds: 1699999500),
                createTextComment(id: 't3', createdAtSeconds: 1699999000),
              ],
            ),
          );
          return createBloc();
        },
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          videoReplies: seedVideoReplies,
          textComments: seedTextComments,
          paginationCursor: seedCursor,
        ),
        act: (bloc) => bloc.add(const ProfileCommentsLoadMoreRequested()),
        expect: () => [
          isA<ProfileCommentsState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            isTrue,
          ),
          isA<ProfileCommentsState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse)
              .having((s) => s.videoReplies.length, 'videoReplies.length', 2)
              .having((s) => s.textComments.length, 'textComments.length', 3),
        ],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'deduplicates against existing comments',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              includeVideoReplies: true,
            ),
          ).thenAnswer(
            (_) async => AuthorCommentsPage(
              comments: [
                // Duplicate of existing
                createTextComment(id: 't2', createdAtSeconds: 1700000000),
                // New
                createTextComment(id: 't3', createdAtSeconds: 1699999000),
              ],
            ),
          );
          return createBloc();
        },
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          videoReplies: seedVideoReplies,
          textComments: seedTextComments,
          paginationCursor: seedCursor,
        ),
        act: (bloc) => bloc.add(const ProfileCommentsLoadMoreRequested()),
        expect: () => [
          isA<ProfileCommentsState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            isTrue,
          ),
          isA<ProfileCommentsState>()
              .having((s) => s.textComments.length, 'textComments.length', 3)
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse),
        ],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'moves past a page whose comments were all deleted',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              includeVideoReplies: true,
            ),
          ).thenAnswer(
            (_) async => AuthorCommentsPage(
              comments: const [],
              nextCursor: DateTime.fromMillisecondsSinceEpoch(
                1699990000 * 1000,
              ),
            ),
          );
          return createBloc();
        },
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          videoReplies: seedVideoReplies,
          textComments: seedTextComments,
          paginationCursor: seedCursor,
        ),
        act: (bloc) => bloc.add(const ProfileCommentsLoadMoreRequested()),
        expect: () => [
          isA<ProfileCommentsState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            isTrue,
          ),
          isA<ProfileCommentsState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse)
              .having((s) => s.hasMoreContent, 'hasMoreContent', isTrue)
              .having(
                (s) => s.paginationCursor,
                'paginationCursor',
                DateTime.fromMillisecondsSinceEpoch(1699990000 * 1000),
              ),
        ],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'ends the list at a page with nothing older',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              includeVideoReplies: true,
            ),
          ).thenAnswer((_) async => const AuthorCommentsPage(comments: []));
          return createBloc();
        },
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          textComments: seedTextComments,
          paginationCursor: seedCursor,
        ),
        act: (bloc) => bloc.add(const ProfileCommentsLoadMoreRequested()),
        skip: 1,
        expect: () => [
          isA<ProfileCommentsState>()
              .having((s) => s.textComments, 'textComments', hasLength(2))
              .having((s) => s.hasMoreContent, 'hasMoreContent', isFalse),
        ],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'keeps comments newest first when a page overlaps the list',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              includeVideoReplies: true,
            ),
          ).thenAnswer(
            (_) async => AuthorCommentsPage(
              comments: [
                createVideoComment(id: 'v2', createdAtSeconds: 1700002000),
                createTextComment(id: 't3', createdAtSeconds: 1700000200),
              ],
            ),
          );
          return createBloc();
        },
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          videoReplies: seedVideoReplies,
          textComments: seedTextComments,
          paginationCursor: seedCursor,
        ),
        act: (bloc) => bloc.add(const ProfileCommentsLoadMoreRequested()),
        skip: 1,
        expect: () => [
          isA<ProfileCommentsState>()
              .having(
                (s) => s.videoReplies.map((c) => c.id),
                'videoReplies',
                equals(['v2', 'v1']),
              )
              .having(
                (s) => s.textComments.map((c) => c.id),
                'textComments',
                equals(['t1', 't3', 't2']),
              ),
        ],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'keeps its place after a page of only saved comments',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              includeVideoReplies: true,
            ),
          ).thenAnswer(
            (_) async => AuthorCommentsPage(
              comments: [
                createTextComment(id: 't3', createdAtSeconds: 1600000000),
              ],
              relaysAnswered: false,
            ),
          );
          return createBloc();
        },
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          videoReplies: seedVideoReplies,
          textComments: seedTextComments,
          paginationCursor: seedCursor,
        ),
        act: (bloc) => bloc.add(const ProfileCommentsLoadMoreRequested()),
        skip: 1,
        expect: () => [
          isA<ProfileCommentsState>()
              .having((s) => s.textComments, 'textComments', hasLength(3))
              .having((s) => s.hasMoreContent, 'hasMoreContent', isTrue)
              .having(
                (s) => s.paginationCursor,
                'paginationCursor',
                equals(seedCursor),
              ),
        ],
      );

      group('when a relay leaves pages unanswered', () {
        DateTime at(int seconds) =>
            DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

        /// Loads [pages] one after another, the first by a refresh if
        /// [refresh] is set, and returns where each was asked from.
        Future<List<DateTime?>> loadPages(
          List<AuthorCommentsPage> pages, {
          bool refresh = false,
        }) async {
          final asked = <DateTime?>[];
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              includeVideoReplies: true,
            ),
          ).thenAnswer((invocation) async {
            asked.add(invocation.namedArguments[#before] as DateTime?);
            return pages[asked.length - 1];
          });
          final bloc = createBloc();
          addTearDown(bloc.close);
          bloc.emit(
            ProfileCommentsState(
              status: ProfileCommentsStatus.success,
              textComments: seedTextComments,
              paginationCursor: at(5001),
            ),
          );
          for (var i = 0; i < pages.length; i++) {
            bloc.add(
              refresh && i == 0
                  ? const ProfileCommentsSyncRequested()
                  : const ProfileCommentsLoadMoreRequested(),
            );
            await pumpEventQueue();
          }
          return asked;
        }

        AuthorCommentsPage page(
          int nextCursor, {
          bool answered = false,
          Set<String> by = const {},
        }) => AuthorCommentsPage(
          comments: const [],
          nextCursor: at(nextCursor),
          relaysAnswered: answered,
          answeringRelays: by,
        );

        test('asks once more, then goes on without the relay', () async {
          final asked = await loadPages([
            page(4001),
            page(4001),
            page(3001),
            page(2001),
          ]);

          expect(asked, equals([at(5000), at(5000), at(4000), at(3000)]));
        });

        test('asks once more for the first page of a refresh', () async {
          final asked = await loadPages(refresh: true, [
            page(4001),
            page(4001, answered: true),
            page(3001, answered: true),
          ]);

          expect(asked, equals([null, null, at(4000)]));
        });

        test('asks once more again after the relay has answered', () async {
          final asked = await loadPages([
            page(1001),
            page(4001, answered: true),
            page(1001),
            page(3001, answered: true),
          ]);

          expect(asked, equals([at(5000), at(5000), at(4000), at(4000)]));
        });

        test('asks once more when another relay stops answering', () async {
          final asked = await loadPages([
            page(4001, by: {'a', 'b'}),
            page(4001, by: {'a', 'b'}),
            page(1001, by: {'a'}),
            page(3001, by: {'a', 'b'}),
            page(2001, by: {'a', 'b'}),
          ]);

          expect(
            asked,
            equals([at(5000), at(5000), at(4000), at(4000), at(3000)]),
          );
        });

        test('goes no further than the relay that answered only the first '
            'try', () async {
          final asked = await loadPages([
            page(4001, by: {'a'}),
            page(1001, by: {'b'}),
            page(3001, by: {'a', 'b'}, answered: true),
            page(2001, by: {'a', 'b'}, answered: true),
          ]);

          expect(asked, equals([at(5000), at(5000), at(4000), at(3000)]));
        });

        test('goes on from the second try when that got less far', () async {
          final asked = await loadPages([
            page(1001, by: {'a'}),
            page(4001, by: {'b'}),
            page(3001, by: {'a', 'b'}, answered: true),
          ]);

          expect(asked, equals([at(5000), at(5000), at(4000)]));
        });

        test(
          'goes on from the second try once every relay answered it',
          () async {
            final asked = await loadPages([
              page(4001, by: {'a'}),
              page(3001, by: {'a', 'b'}, answered: true),
              page(2001, by: {'a', 'b'}, answered: true),
            ]);

            expect(asked, equals([at(5000), at(5000), at(3000)]));
          },
        );

        test('asks once more when a relay that answered only the first try '
            'misses the next page', () async {
          final asked = await loadPages([
            page(4001, by: {'a'}),
            page(1001, by: {'b'}),
            page(1001, by: {'b'}),
            page(3001, by: {'a', 'b'}, answered: true),
          ]);

          expect(asked, equals([at(5000), at(5000), at(4000), at(4000)]));
        });

        test(
          "goes on from the first try's place when the second fails",
          () async {
            final asked = <DateTime?>[];
            when(
              () => mockCommentsRepository.loadCommentsByAuthor(
                authorPubkey: any(named: 'authorPubkey'),
                limit: any(named: 'limit'),
                before: any(named: 'before'),
                includeVideoReplies: true,
              ),
            ).thenAnswer((invocation) async {
              asked.add(invocation.namedArguments[#before] as DateTime?);
              if (asked.length > 1) {
                throw const LoadCommentsByAuthorFailedException('cut off');
              }
              return page(4001, by: {'a'});
            });
            final bloc = createBloc();
            addTearDown(bloc.close);
            bloc.emit(
              ProfileCommentsState(
                status: ProfileCommentsStatus.success,
                paginationCursor: at(5001),
              ),
            );
            Future<void> loadMore() {
              bloc.add(const ProfileCommentsLoadMoreRequested());
              return pumpEventQueue();
            }

            await loadMore();
            await loadMore();
            expect(bloc.state.status, ProfileCommentsStatus.success);
            expect(bloc.state.isLoadingMore, isFalse);
            await loadMore();

            expect(asked, equals([at(5000), at(5000), at(4000)]));
            // Nothing was found there either.
            expect(bloc.state.status, ProfileCommentsStatus.failure);
          },
        );

        test('takes a comment off once a page knows it was deleted', () async {
          final gone = seedTextComments.first;
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              includeVideoReplies: true,
            ),
          ).thenAnswer(
            (_) async => AuthorCommentsPage(
              comments: const [],
              deletedCommentIds: {gone.id},
            ),
          );
          final bloc = createBloc();
          addTearDown(bloc.close);
          bloc.emit(
            ProfileCommentsState(
              status: ProfileCommentsStatus.success,
              textComments: seedTextComments,
              paginationCursor: at(5001),
            ),
          );

          bloc.add(const ProfileCommentsLoadMoreRequested());
          await pumpEventQueue();

          expect(bloc.state.textComments, isNot(contains(gone)));
          expect(
            bloc.state.textComments,
            hasLength(seedTextComments.length - 1),
          );
        });

        for (final (name, firstTry, leftOver) in [
          ('goes on from the first try', at(4001), 1),
          ('has nothing left to show', null, 0),
        ]) {
          test(
            'takes a deleted comment off when the page fails and the list '
            '$name',
            () async {
              final gone = seedTextComments.first;
              when(
                () => mockCommentsRepository.loadCommentsByAuthor(
                  authorPubkey: any(named: 'authorPubkey'),
                  limit: any(named: 'limit'),
                  before: any(named: 'before'),
                  includeVideoReplies: true,
                ),
              ).thenThrow(
                LoadCommentsByAuthorFailedException('cut off', {gone.id}),
              );
              final bloc = createBloc();
              addTearDown(bloc.close);
              bloc.emit(
                ProfileCommentsState(
                  status: ProfileCommentsStatus.success,
                  textComments: seedTextComments.take(1 + leftOver).toList(),
                  paginationCursor: at(5001),
                  unansweredPages: 1,
                  firstTryCursor: firstTry,
                ),
              );

              bloc.add(const ProfileCommentsLoadMoreRequested());
              await pumpEventQueue();

              expect(bloc.state.textComments, hasLength(leftOver));
              expect(bloc.state.textComments, isNot(contains(gone)));
              expect(
                bloc.state.status,
                leftOver == 0
                    ? ProfileCommentsStatus.failure
                    : ProfileCommentsStatus.success,
              );
            },
          );
        }

        test('asks a page twice at most when relays take turns', () async {
          final asked = await loadPages([
            page(4001, by: {'a'}),
            page(4001, by: {'b'}),
            page(3001, by: {'a'}),
            page(3001, by: {'b'}),
            page(2001, by: {'b'}),
          ]);

          expect(
            asked,
            equals([at(5000), at(5000), at(4000), at(4000), at(3000)]),
          );
        });
      });

      test('ends the read still running when it closes', () async {
        ReadScope? scope;
        final answer = Completer<AuthorCommentsPage>();
        when(
          () => mockCommentsRepository.loadCommentsByAuthor(
            authorPubkey: any(named: 'authorPubkey'),
            limit: any(named: 'limit'),
            before: any(named: 'before'),
            includeVideoReplies: true,
          ),
        ).thenAnswer((_) {
          scope = ReadScope.current;
          scope?.onEnd(
            () => answer.complete(const AuthorCommentsPage(comments: [])),
          );
          return answer.future;
        });
        final bloc = createBloc()..add(const ProfileCommentsSyncRequested());
        await pumpEventQueue();
        expect(scope?.isEnded, isFalse);

        await bloc.close();

        expect(scope?.isEnded, isTrue);
      });

      for (final (load, event) in <(String, ProfileCommentsEvent)>[
        ('first load', const ProfileCommentsSyncRequested()),
        ('load of older ones', const ProfileCommentsLoadMoreRequested()),
      ]) {
        blocTest<ProfileCommentsBloc, ProfileCommentsState>(
          'reports no error for a $load that closing cut off',
          setUp: () =>
              when(
                () => mockCommentsRepository.loadCommentsByAuthor(
                  authorPubkey: any(named: 'authorPubkey'),
                  limit: any(named: 'limit'),
                  before: any(named: 'before'),
                  includeVideoReplies: true,
                ),
              ).thenAnswer((_) {
                final answer = Completer<AuthorCommentsPage>();
                ReadScope.current?.onEnd(
                  () => answer.completeError(
                    const LoadCommentsByAuthorFailedException('cut off'),
                  ),
                );
                return answer.future;
              }),
          build: createBloc,
          seed: () => ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            paginationCursor: seedCursor,
          ),
          act: (bloc) async {
            bloc.add(event);
            await pumpEventQueue();
          },
          errors: () => isEmpty,
        );
      }

      group('while the list is refreshed', () {
        late Completer<AuthorCommentsPage> olderPage;
        final refreshedCursor = seedCursor.add(const Duration(seconds: 100));

        setUp(() {
          olderPage = Completer<AuthorCommentsPage>();
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before', that: isNotNull),
              includeVideoReplies: true,
            ),
          ).thenAnswer((_) => olderPage.future);
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              includeVideoReplies: true,
            ),
          ).thenAnswer(
            (_) async => AuthorCommentsPage(
              comments: [
                createTextComment(id: 'new', createdAtSeconds: 1700009000),
              ],
              nextCursor: refreshedCursor,
            ),
          );
        });

        /// Refreshes while an older page is still on its way.
        Future<ProfileCommentsBloc> refreshDuringLoadMore() async {
          final bloc = createBloc();
          addTearDown(bloc.close);
          bloc.emit(
            ProfileCommentsState(
              status: ProfileCommentsStatus.success,
              textComments: seedTextComments,
              paginationCursor: seedCursor,
            ),
          );
          bloc.add(const ProfileCommentsLoadMoreRequested());
          await pumpEventQueue();
          final refreshed = Completer<void>();
          bloc.add(ProfileCommentsSyncRequested(completer: refreshed));
          await refreshed.future;
          await pumpEventQueue();
          return bloc;
        }

        test('can load more again at once', () async {
          final bloc = await refreshDuringLoadMore();

          expect(bloc.state.status, equals(ProfileCommentsStatus.success));
          expect(bloc.state.isLoadingMore, isFalse);
        });

        test('drops the page asked for before', () async {
          final bloc = await refreshDuringLoadMore();

          olderPage.complete(
            AuthorCommentsPage(
              comments: [
                createTextComment(id: 'old', createdAtSeconds: 1600000000),
              ],
            ),
          );
          await pumpEventQueue();

          expect(
            bloc.state.textComments.map((c) => c.id),
            equals(['new']),
          );
          expect(bloc.state.hasMoreContent, isTrue);
          expect(bloc.state.paginationCursor, equals(refreshedCursor));
        });

        test('ignores that the page asked for before failed', () async {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              includeVideoReplies: true,
            ),
          ).thenAnswer((_) async => const AuthorCommentsPage(comments: []));
          final bloc = await refreshDuringLoadMore();

          olderPage.completeError(
            const LoadCommentsByAuthorFailedException('Network error'),
          );
          await pumpEventQueue();

          expect(bloc.state.totalCount, isZero);
          expect(bloc.state.status, equals(ProfileCommentsStatus.success));
        });

        test(
          'drops the page asked for before even when the refresh ends at the '
          'same cursor',
          () async {
            when(
              () => mockCommentsRepository.loadCommentsByAuthor(
                authorPubkey: any(named: 'authorPubkey'),
                limit: any(named: 'limit'),
                includeVideoReplies: true,
              ),
            ).thenAnswer(
              (_) async => AuthorCommentsPage(
                comments: [
                  createTextComment(id: 'new', createdAtSeconds: 1700009000),
                ],
                nextCursor: seedCursor,
              ),
            );
            final bloc = await refreshDuringLoadMore();

            olderPage.complete(
              AuthorCommentsPage(
                comments: [
                  createTextComment(id: 'old', createdAtSeconds: 1600000000),
                ],
                relaysAnswered: false,
              ),
            );
            await pumpEventQueue();

            expect(
              bloc.state.textComments.map((c) => c.id),
              equals(['new']),
            );
            expect(bloc.state.paginationCursor, equals(seedCursor));
            expect(bloc.state.unansweredPages, isZero);
          },
        );

        test(
          'ignores a failed first-page retry when the refresh settles empty',
          () async {
            var calls = 0;
            when(
              () => mockCommentsRepository.loadCommentsByAuthor(
                authorPubkey: any(named: 'authorPubkey'),
                limit: any(named: 'limit'),
                includeVideoReplies: true,
              ),
            ).thenAnswer((_) {
              calls++;
              return calls == 1
                  ? olderPage.future
                  : Future.value(const AuthorCommentsPage(comments: []));
            });
            final bloc = createBloc();
            addTearDown(bloc.close);
            bloc.emit(
              const ProfileCommentsState(
                status: ProfileCommentsStatus.success,
                unansweredPages: 1,
              ),
            );
            bloc.add(const ProfileCommentsLoadMoreRequested());
            await pumpEventQueue();
            expect(calls, equals(1));

            final refreshed = Completer<void>();
            bloc.add(ProfileCommentsSyncRequested(completer: refreshed));
            await refreshed.future;
            await pumpEventQueue();

            olderPage.completeError(
              const LoadCommentsByAuthorFailedException('Network error'),
            );
            await pumpEventQueue();

            expect(bloc.state.totalCount, isZero);
            expect(bloc.state.status, equals(ProfileCommentsStatus.success));
          },
        );
      });

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'fails when a page fails before any comment could be shown',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              includeVideoReplies: true,
            ),
          ).thenThrow(
            const LoadCommentsByAuthorFailedException('Network error'),
          );
          return createBloc();
        },
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          paginationCursor: seedCursor,
        ),
        act: (bloc) => bloc.add(const ProfileCommentsLoadMoreRequested()),
        skip: 1,
        expect: () => [
          isA<ProfileCommentsState>()
              .having((s) => s.status, 'status', ProfileCommentsStatus.failure)
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse),
        ],
        errors: () => [isA<LoadCommentsByAuthorFailedException>()],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'does nothing when not in success state',
        build: createBloc,
        seed: () =>
            const ProfileCommentsState(status: ProfileCommentsStatus.loading),
        act: (bloc) => bloc.add(const ProfileCommentsLoadMoreRequested()),
        expect: () => <ProfileCommentsState>[],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'does nothing when already loading more',
        build: createBloc,
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          videoReplies: seedVideoReplies,
          textComments: seedTextComments,
          isLoadingMore: true,
          paginationCursor: seedCursor,
        ),
        act: (bloc) => bloc.add(const ProfileCommentsLoadMoreRequested()),
        expect: () => <ProfileCommentsState>[],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'does nothing when no more content',
        build: createBloc,
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          videoReplies: seedVideoReplies,
          textComments: seedTextComments,
          hasMoreContent: false,
          paginationCursor: seedCursor,
        ),
        act: (bloc) => bloc.add(const ProfileCommentsLoadMoreRequested()),
        expect: () => <ProfileCommentsState>[],
      );

      blocTest<ProfileCommentsBloc, ProfileCommentsState>(
        'reports a failed page and keeps its place in the list',
        build: () {
          when(
            () => mockCommentsRepository.loadCommentsByAuthor(
              authorPubkey: any(named: 'authorPubkey'),
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              includeVideoReplies: true,
            ),
          ).thenThrow(
            const LoadCommentsByAuthorFailedException('Network error'),
          );
          return createBloc();
        },
        seed: () => ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          videoReplies: seedVideoReplies,
          textComments: seedTextComments,
          paginationCursor: seedCursor,
        ),
        act: (bloc) => bloc.add(const ProfileCommentsLoadMoreRequested()),
        expect: () => [
          isA<ProfileCommentsState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            isTrue,
          ),
          isA<ProfileCommentsState>()
              .having((s) => s.status, 'status', ProfileCommentsStatus.success)
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse)
              .having((s) => s.hasMoreContent, 'hasMoreContent', isTrue)
              .having(
                (s) => s.paginationCursor,
                'paginationCursor',
                equals(seedCursor),
              )
              .having((s) => s.videoReplies.length, 'videoReplies.length', 1)
              .having((s) => s.textComments.length, 'textComments.length', 2),
        ],
        errors: () => [isA<LoadCommentsByAuthorFailedException>()],
      );
    });
  });
}
