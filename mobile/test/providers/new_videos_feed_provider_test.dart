import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/new_videos_feed_provider.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';
import 'package:openvine/repositories/feed_repository_impl.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/stub_video_visibility.dart';
import '../helpers/test_provider_overrides.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _ActiveEnvironment extends CurrentEnvironmentNotifier {
  @override
  EnvironmentConfig build() => EnvironmentConfig.production;

  void switchToLocal() {
    state = const EnvironmentConfig(environment: AppEnvironment.local);
  }
}

/// A repository whose viewer hides nothing.
_MockVideosRepository _repositoryHidingNothing() {
  final repository = _MockVideosRepository();
  stubVideoVisibility(repository);
  return repository;
}

void main() {
  group(NewVideosFeed, () {
    late _MockVideosRepository videosRepository;
    late _MockVideoEventService videoEventService;
    late _MockContentBlocklistRepository blocklistRepository;

    setUp(() {
      videosRepository = _repositoryHidingNothing();
      videoEventService = _MockVideoEventService();
      blocklistRepository = _MockContentBlocklistRepository();

      when(
        () => blocklistRepository.shouldFilterFromFeeds(any()),
      ).thenReturn(false);
    });

    ProviderContainer createContainer({
      bool overrideAppReady = true,
      Override? repositoryOverride,
      Override? environmentOverride,
      NostrClient? nostrClient,
    }) {
      final container = ProviderContainer(
        overrides: [
          ...getStandardTestOverrides(mockNostrService: nostrClient),
          if (overrideAppReady) appReadyProvider.overrideWithValue(true),
          ?environmentOverride,
          repositoryOverride ??
              videosRepositoryProvider.overrideWithValue(videosRepository),
          videoEventServiceProvider.overrideWithValue(videoEventService),
          contentBlocklistRepositoryProvider.overrideWithValue(
            blocklistRepository,
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    /// Stubs the first page (`until` null) and every page after it.
    void stubPages({
      required HomeFeedResult first,
      HomeFeedResult? subsequent,
    }) {
      when(
        () => videosRepository.getNewVideos(
          limit: any(named: 'limit'),
          until: any(named: 'until', that: isNull),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenAnswer((_) async => first);
      when(
        () => videosRepository.getNewVideos(
          limit: any(named: 'limit'),
          until: any(named: 'until', that: isNotNull),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenAnswer((_) async => subsequent ?? const HomeFeedResult(videos: []));
    }

    group('creator limit', () {
      test(
        'keeps only the first two videos per creator in source order',
        () async {
          final videos = _videos(5);
          final repeated = [
            videos[0],
            videos[1],
            videos[2].copyWith(pubkey: videos[0].pubkey),
            videos[3].copyWith(pubkey: videos[0].pubkey),
            videos[4],
          ];
          stubPages(first: HomeFeedResult(videos: repeated, hasMore: true));

          final state = await createContainer().read(
            newVideosFeedProvider(PublicationFeed.latest).future,
          );

          expect(state.videos, [
            repeated[0],
            repeated[1],
            repeated[2],
            repeated[4],
          ]);
          expect(state.hasMoreContent, isTrue);
        },
      );

      test(
        'skips capped pages and advances the raw timestamp cursor',
        () async {
          final videos = _videos(6);
          final author = videos.first.pubkey;
          final first = [videos[0], videos[1].copyWith(pubkey: author)];
          final hidden = [
            videos[2].copyWith(pubkey: author),
            videos[3].copyWith(pubkey: author),
          ];
          when(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer((call) async {
            final until = call.namedArguments[#until];
            if (until == null) {
              return HomeFeedResult(videos: first, hasMore: true);
            }
            if (until == first.last.createdAt) {
              return HomeFeedResult(videos: hidden, hasMore: true);
            }
            if (until == hidden.last.createdAt) {
              return HomeFeedResult(videos: [videos[4]], hasMore: false);
            }
            throw StateError('Unexpected pagination timestamp');
          });
          final container = createContainer();
          await container.read(
            newVideosFeedProvider(PublicationFeed.latest).future,
          );

          await container
              .read(newVideosFeedProvider(PublicationFeed.latest).notifier)
              .loadMore();

          final state = container
              .read(newVideosFeedProvider(PublicationFeed.latest))
              .requireValue;
          expect(state.videos, [...first, videos[4]]);
          expect(state.hasMoreContent, isFalse);
        },
      );

      test('refresh starts a fresh creator allowance', () async {
        final first = _videos(
          3,
          idPrefix: 'old',
        ).map((v) => v.copyWith(pubkey: '1' * 64)).toList();
        final fresh = _videos(
          3,
          idPrefix: 'fresh',
        ).map((v) => v.copyWith(pubkey: '1' * 64)).toList();
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer(
          (call) async => HomeFeedResult(
            videos: call.namedArguments[#skipCache] == true ? fresh : first,
            hasMore: false,
          ),
        );
        final container = createContainer();
        await container.read(
          newVideosFeedProvider(PublicationFeed.latest).future,
        );

        await container
            .read(newVideosFeedProvider(PublicationFeed.latest).notifier)
            .refresh();

        expect(
          container
              .read(newVideosFeedProvider(PublicationFeed.latest))
              .requireValue
              .videos,
          fresh.take(2),
        );
      });
    });

    for (final repeatsCursor in [false, true]) {
      test(
        'capped opaque pages keep advancing: repeated cursor $repeatsCursor',
        () async {
          final videos = _videos(4);
          final author = videos.first.pubkey;
          final first = [videos[0], videos[1].copyWith(pubkey: author)];
          var secondPageRequests = 0;
          when(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer((call) async {
            final cursor = call.namedArguments[#cursor];
            // A walk that never stops would starve the test's timers and hang
            // it, so fail on the first repeated request instead.
            if (cursor == 'page-2' && secondPageRequests++ > 0) {
              throw StateError('page-2 requested twice');
            }
            return switch (cursor) {
              null => HomeFeedResult(
                videos: first,
                hasMore: true,
                paginationCursor: 'page-2',
              ),
              'page-2' => HomeFeedResult(
                videos: [videos[2].copyWith(pubkey: author)],
                hasMore: true,
                paginationCursor: repeatsCursor ? 'page-2' : 'page-3',
              ),
              'page-3' => HomeFeedResult(videos: [videos[3]], hasMore: false),
              _ => throw StateError('Unexpected cursor'),
            };
          });
          final container = createContainer();
          await container.read(
            newVideosFeedProvider(PublicationFeed.latest).future,
          );

          await container
              .read(newVideosFeedProvider(PublicationFeed.latest).notifier)
              .loadMore();

          final state = container
              .read(newVideosFeedProvider(PublicationFeed.latest))
              .requireValue;
          expect(state.videos, repeatsCursor ? first : [...first, videos[3]]);
          expect(state.hasMoreContent, isFalse);
          expect(state.isLoadingMore, isFalse);
          expect(secondPageRequests, equals(1));
        },
      );
    }

    group('build', () {
      test(
        'keeps the cursor when the first page has no visible rows',
        () async {
          stubPages(
            first: const HomeFeedResult(
              videos: [],
              hasMore: true,
              paginationCursor: 'p:next-visible',
              hiddenReasons: {FeedHiddenReason.camera},
            ),
          );
          when(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              cursor: 'p:next-visible',
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: _videos(1), hasMore: false),
          );
          final container = createContainer();
          final first = await container.read(
            newVideosFeedProvider(PublicationFeed.latest).future,
          );
          expect(first.videos, isEmpty);
          expect(first.hiddenReasons, {FeedHiddenReason.camera});
          expect(first.hasMoreContent, isTrue);

          await container
              .read(newVideosFeedProvider(PublicationFeed.latest).notifier)
              .loadMore();

          expect(
            container
                .read(newVideosFeedProvider(PublicationFeed.latest))
                .requireValue
                .videos,
            hasLength(1),
          );
        },
      );

      // The regression: the home feed warms the shared cache with 25 videos,
      // this feed asks for 50 and gets that cached page back. Inferring
      // "no more content" from the short count killed pagination for the
      // rest of the session.
      test(
        'reports more content behind a page shorter than its page size',
        () async {
          stubPages(first: HomeFeedResult(videos: _videos(2), hasMore: true));

          final state = await createContainer().read(
            newVideosFeedProvider(PublicationFeed.latest).future,
          );

          expect(state.videos, hasLength(2));
          expect(state.hasMoreContent, isTrue);
        },
      );

      test(
        'stops paginating when the repository reports no more content',
        () async {
          stubPages(
            first: HomeFeedResult(
              videos: _videos(AppConstants.paginationBatchSize),
              hasMore: false,
            ),
          );

          final state = await createContainer().read(
            newVideosFeedProvider(PublicationFeed.latest).future,
          );

          expect(state.hasMoreContent, isFalse);
        },
      );

      test('re-filters existing videos when appReady is false', () async {
        var hideSecondVideo = false;
        when(
          () => videosRepository.applyContentPreferences(
            any(),
            onHidden: any(named: 'onHidden'),
          ),
        ).thenAnswer((
          invocation,
        ) {
          final videos = List<VideoEvent>.from(
            invocation.positionalArguments.first as List,
          );
          return hideSecondVideo
              ? videos.where((video) => video.id != 'new-1').toList()
              : videos;
        });
        stubPages(first: HomeFeedResult(videos: _videos(2), hasMore: true));
        final container = createContainer(overrideAppReady: false);

        final initial = await container.read(
          newVideosFeedProvider(PublicationFeed.latest).future,
        );
        expect(initial.videos.map((v) => v.id), ['new-0', 'new-1']);

        hideSecondVideo = true;
        container.read(appForegroundProvider.notifier).setForeground(false);
        await container.read(
          newVideosFeedProvider(PublicationFeed.latest).future,
        );

        final backgrounded = container
            .read(newVideosFeedProvider(PublicationFeed.latest))
            .requireValue;
        expect(backgrounded.videos.map((v) => v.id), ['new-0']);
        verify(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
          ),
        ).called(1);
      });
    });

    group('loadMore', () {
      test('ends on an until page that brings no older row', () async {
        final author = _videos(1).single.pubkey;
        final first = [
          for (final video in _videos(3)) video.copyWith(pubkey: author),
        ];
        final sameSecond = _videos(1, idPrefix: 'same').single.copyWith(
          pubkey: author,
          createdAt: first.last.createdAt,
        );
        var untilRequests = 0;
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((call) async {
          final until = call.namedArguments[#until] as int?;
          if (until == null) {
            return HomeFeedResult(videos: first, hasMore: true);
          }
          if (until == first.last.createdAt && untilRequests++ == 0) {
            return HomeFeedResult(videos: [sameSecond], hasMore: true);
          }
          throw StateError('Unexpected request until $until');
        });
        final container = createContainer();
        await container.read(
          newVideosFeedProvider(PublicationFeed.latest).future,
        );

        await container
            .read(newVideosFeedProvider(PublicationFeed.latest).notifier)
            .loadMore();

        final state = container
            .read(newVideosFeedProvider(PublicationFeed.latest))
            .requireValue;
        expect(untilRequests, equals(1));
        expect(state.videos, first.take(2));
        expect(state.hasMoreContent, isFalse);
      });

      test('ignores a late page from before refresh', () async {
        final oldPage = Completer<HomeFeedResult>();
        final oldPageStarted = Completer<void>();
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((call) async {
          if (call.namedArguments[#skipCache] == true) {
            return HomeFeedResult(
              videos: _videos(1, idPrefix: 'fresh'),
              hasMore: true,
              paginationCursor: 'p:fresh',
            );
          }
          if (call.namedArguments[#cursor] == 'p:old') {
            oldPageStarted.complete();
            return oldPage.future;
          }
          if (call.namedArguments[#cursor] == 'p:fresh') {
            return HomeFeedResult(
              videos: _videos(1, idPrefix: 'more'),
              hasMore: false,
            );
          }
          return HomeFeedResult(
            videos: _videos(1),
            hasMore: true,
            paginationCursor: 'p:old',
          );
        });
        final container = createContainer();
        await container.read(
          newVideosFeedProvider(PublicationFeed.latest).future,
        );
        final notifier = container.read(
          newVideosFeedProvider(PublicationFeed.latest).notifier,
        );
        final pending = notifier.loadMore();
        await oldPageStarted.future;
        await notifier.refresh();
        oldPage.complete(
          HomeFeedResult(videos: _videos(1, idPrefix: 'stale'), hasMore: false),
        );
        await pending;

        expect(
          container
              .read(newVideosFeedProvider(PublicationFeed.latest))
              .requireValue
              .videos
              .map((v) => v.id),
          ['fresh-0'],
        );
        await notifier.loadMore();
        expect(
          container
              .read(newVideosFeedProvider(PublicationFeed.latest))
              .requireValue
              .videos
              .map((v) => v.id),
          ['fresh-0', 'more-0'],
        );
      });

      test(
        'refresh replaces the old source cursor before loading more',
        () async {
          final requestedCursors = <String?>[];
          when(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer((call) async {
            final cursor = call.namedArguments[#cursor] as String?;
            requestedCursors.add(cursor);
            if (call.namedArguments[#skipCache] == true) {
              return HomeFeedResult(
                videos: _videos(1, idPrefix: 'fresh'),
                hasMore: true,
                paginationCursor: 'p:fresh',
              );
            }
            if (cursor == 'p:fresh') {
              return HomeFeedResult(
                videos: _videos(1, idPrefix: 'more'),
                hasMore: false,
              );
            }
            return HomeFeedResult(
              videos: _videos(1),
              hasMore: true,
              paginationCursor: 'relay:1000',
            );
          });
          final container = createContainer();
          await container.read(
            newVideosFeedProvider(PublicationFeed.latest).future,
          );
          final notifier = container.read(
            newVideosFeedProvider(PublicationFeed.latest).notifier,
          );

          await notifier.refresh();
          await notifier.loadMore();

          expect(requestedCursors, [null, null, 'p:fresh']);
          expect(
            container
                .read(newVideosFeedProvider(PublicationFeed.latest))
                .requireValue
                .videos
                .map((v) => v.id),
            ['fresh-0', 'more-0'],
          );
        },
      );

      test(
        'advances an empty cursor page and retries failures in place',
        () async {
          final requestedCursors = <String?>[];
          var attempts = 0;
          when(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            requestedCursors.add(cursor);
            if (cursor == null) {
              return HomeFeedResult(
                videos: _videos(1),
                hasMore: true,
                paginationCursor: 'p:second',
              );
            }
            if (cursor == 'p:second') {
              return const HomeFeedResult(
                videos: [],
                hasMore: true,
                paginationCursor: 'p:third',
              );
            }
            if (attempts++ == 0) throw Exception('Temporary network failure');
            return HomeFeedResult(
              videos: _videos(1, idPrefix: 'more'),
              hasMore: false,
            );
          });
          final container = createContainer();
          await container.read(
            newVideosFeedProvider(PublicationFeed.latest).future,
          );
          final notifier = container.read(
            newVideosFeedProvider(PublicationFeed.latest).notifier,
          );

          await notifier.loadMore();
          final failed = container
              .read(newVideosFeedProvider(PublicationFeed.latest))
              .requireValue;
          expect(failed.hasMoreContent, isTrue);
          expect(failed.isLoadingMore, isFalse);
          expect(failed.videos, hasLength(1));
          await notifier.loadMore();

          expect(requestedCursors, [null, 'p:second', 'p:third', 'p:third']);
          final recovered = container
              .read(newVideosFeedProvider(PublicationFeed.latest))
              .requireValue;
          expect(recovered.videos.map((v) => v.id), ['new-0', 'more-0']);
          expect(recovered.hasMoreContent, isFalse);
          expect(recovered.error, isNull);
        },
      );

      test('keeps equal-publication rows across opaque cursor pages', () async {
        const cursor =
            'p:1767225600:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        final first = _videos(1);
        final boundary = _videos(1, idPrefix: 'boundary');
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((invocation) async {
          if (invocation.namedArguments[#cursor] == cursor) {
            return HomeFeedResult(videos: boundary, hasMore: false);
          }
          if (invocation.namedArguments[#until] != null) {
            return const HomeFeedResult(videos: [], hasMore: false);
          }
          return HomeFeedResult(
            videos: first,
            hasMore: true,
            paginationCursor: cursor,
          );
        });
        final container = createContainer();
        final initial = await container.read(
          newVideosFeedProvider(PublicationFeed.latest).future,
        );
        expect(initial.videos.map((video) => video.id), ['new-0']);

        await container
            .read(newVideosFeedProvider(PublicationFeed.latest).notifier)
            .loadMore();

        final page = container
            .read(newVideosFeedProvider(PublicationFeed.latest))
            .requireValue;
        expect(page.videos.map((video) => video.id), ['new-0', 'boundary-0']);
        expect(page.hasMoreContent, isFalse);
      });

      test(
        'keeps paginating on the flag rather than the returned count',
        () async {
          stubPages(
            first: HomeFeedResult(videos: _videos(2), hasMore: true),
            subsequent: HomeFeedResult(
              videos: _videos(2, idPrefix: 'more'),
              hasMore: true,
            ),
          );
          final container = createContainer();
          await container.read(
            newVideosFeedProvider(PublicationFeed.latest).future,
          );

          await container
              .read(newVideosFeedProvider(PublicationFeed.latest).notifier)
              .loadMore();

          final state = container
              .read(newVideosFeedProvider(PublicationFeed.latest))
              .requireValue;
          expect(state.videos, hasLength(4));
          expect(state.hasMoreContent, isTrue);
        },
      );

      test(
        'stops a duplicate-only cursor cycle at the first revisit',
        () async {
          final requests = <String?>[];
          final first = _videos(1);
          when(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer((call) async {
            final cursor = call.namedArguments[#cursor] as String?;
            requests.add(cursor);
            return HomeFeedResult(
              videos: first,
              hasMore: true,
              paginationCursor: cursor == 'second' ? 'third' : 'second',
            );
          });
          final container = createContainer();
          final feed = newVideosFeedProvider(PublicationFeed.latest);
          await container.read(feed.future);
          await container.read(feed.notifier).loadMore();

          expect(requests, [null, 'second', 'third']);
          final state = container.read(feed).requireValue;
          expect(state.videos, first);
          expect(state.hasMoreContent, isFalse);
          expect(state.isLoadingMore, isFalse);
        },
      );

      test('ends after a run of pages with nothing new to show', () async {
        var continuations = 0;
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((invocation) async {
          if (invocation.namedArguments[#cursor] == null) {
            return HomeFeedResult(
              videos: _videos(1),
              hasMore: true,
              paginationCursor: 'p:0',
            );
          }
          // Every later page is emptied by the filters, yet claims more.
          continuations++;
          return HomeFeedResult(
            videos: const [],
            hasMore: true,
            paginationCursor: 'p:$continuations',
          );
        });
        final container = createContainer();
        await container.read(
          newVideosFeedProvider(PublicationFeed.latest).future,
        );

        await container
            .read(newVideosFeedProvider(PublicationFeed.latest).notifier)
            .loadMore();

        expect(continuations, equals(maxSeenOnlyFeedPages));
        expect(
          container
              .read(newVideosFeedProvider(PublicationFeed.latest))
              .requireValue
              .hasMoreContent,
          isFalse,
        );
      });

      test('stops when the repository reports the source ran dry', () async {
        stubPages(
          first: HomeFeedResult(videos: _videos(2), hasMore: true),
          subsequent: HomeFeedResult(
            videos: _videos(2, idPrefix: 'more'),
            hasMore: false,
          ),
        );
        final container = createContainer();
        await container.read(
          newVideosFeedProvider(PublicationFeed.latest).future,
        );

        await container
            .read(newVideosFeedProvider(PublicationFeed.latest).notifier)
            .loadMore();

        expect(
          container
              .read(newVideosFeedProvider(PublicationFeed.latest))
              .requireValue
              .hasMoreContent,
          isFalse,
        );
      });

      for (final fails in [false, true]) {
        test(
          'keeps page-1 enrichment that arrives before page 2 '
          '${fails ? 'fails' : 'loads'}',
          () async {
            final first = _videos(1).single;
            final nextPage = Completer<HomeFeedResult>();
            when(
              () => videosRepository.getNewVideos(
                limit: any(named: 'limit'),
                until: any(named: 'until'),
                cursor: any(named: 'cursor'),
                skipCache: any(named: 'skipCache'),
              ),
            ).thenAnswer((call) async {
              if (call.namedArguments[#cursor] != null) return nextPage.future;
              return HomeFeedResult(
                videos: [first],
                hasMore: true,
                paginationCursor: 'next-page',
              );
            });
            final relayEvents = Completer<List<Event>>();
            final nostrClient = _MockNostrClient();
            when(
              () => nostrClient.queryEvents(any()),
            ).thenAnswer((_) => relayEvents.future);
            final container = createContainer(nostrClient: nostrClient);
            final provider = newVideosFeedProvider(PublicationFeed.latest);
            await container.read(provider.future);

            final loading = container.read(provider.notifier).loadMore();
            await pumpEventQueue();
            relayEvents.complete([
              Event(
                first.pubkey,
                EventKind.videoVertical,
                [
                  ['d', 'first'],
                  ['url', first.videoUrl!],
                  ['title', 'Relay title'],
                ],
                '',
                createdAt: first.createdAt,
              )..id = first.id,
            ]);
            await pumpEventQueue();
            expect(
              container.read(provider).requireValue.videos.single.title,
              equals('Relay title'),
            );

            if (fails) {
              nextPage.completeError(Exception('offline'));
            } else {
              nextPage.complete(
                HomeFeedResult(videos: _videos(1, idPrefix: 'next')),
              );
            }
            await loading;

            final state = container.read(provider).requireValue;
            expect(state.error, fails ? isNotNull : isNull);
            expect(state.videos, hasLength(fails ? 1 : 2));
            expect(state.videos.first.title, equals('Relay title'));
          },
        );
      }

      test('drops a page that lands while a reload is pending', () async {
        stubPages(
          first: HomeFeedResult(videos: _videos(1), hasMore: true),
        );
        final oldPage = Completer<HomeFeedResult>();
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until', that: isNotNull),
          ),
        ).thenAnswer((_) => oldPage.future);
        final replacement = _repositoryHidingNothing();
        when(
          () => replacement.getNewVideos(limit: any(named: 'limit')),
        ).thenAnswer((_) => Completer<HomeFeedResult>().future);
        final repositories = [videosRepository, replacement];
        final container = createContainer(
          repositoryOverride: videosRepositoryProvider.overrideWith(
            (_) => repositories.removeAt(0),
          ),
        );
        final provider = newVideosFeedProvider(PublicationFeed.latest);
        await container.read(provider.future);
        final loading = container.read(provider.notifier).loadMore();
        await pumpEventQueue();

        container.invalidate(videosRepositoryProvider);
        oldPage.complete(HomeFeedResult(videos: _videos(1, idPrefix: 'old')));
        await loading;

        final state = container.read(provider);
        expect(state.isLoading, isTrue);
        expect(state.value?.videos.map((v) => v.id), ['new-0']);
      });
    });

    group('newCreators', () {
      void stubNewCreators({
        required HomeFeedResult first,
        HomeFeedResult? next,
      }) {
        when(
          () => videosRepository.getNewCreatorVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor', that: isNull),
          ),
        ).thenAnswer((_) async => first);
        when(
          () => videosRepository.getNewCreatorVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor', that: isNotNull),
          ),
        ).thenAnswer((_) async => next ?? const HomeFeedResult(videos: []));
      }

      test('reads new-creator videos, not the Latest source', () async {
        stubNewCreators(
          first: HomeFeedResult(videos: _videos(2, idPrefix: 'debut')),
        );

        final state = await createContainer().read(
          newVideosFeedProvider(PublicationFeed.newCreators).future,
        );

        expect(state.videos.map((v) => v.id), ['debut-0', 'debut-1']);
        verifyNever(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            skipCache: any(named: 'skipCache'),
          ),
        );
      });

      test('pages with the server cursor', () async {
        stubNewCreators(
          first: HomeFeedResult(
            videos: _videos(2, idPrefix: 'debut'),
            hasMore: true,
            paginationCursor: 'p:page-2',
          ),
          next: HomeFeedResult(
            videos: _videos(1, idPrefix: 'later'),
            hasMore: false,
          ),
        );
        final container = createContainer();
        final provider = newVideosFeedProvider(PublicationFeed.newCreators);
        await container.read(provider.future);

        await container.read(provider.notifier).loadMore();

        final state = container.read(provider).requireValue;
        expect(state.videos, hasLength(3));
        expect(state.hasMoreContent, isFalse);
        verify(
          () => videosRepository.getNewCreatorVideos(
            limit: any(named: 'limit'),
            cursor: 'p:page-2',
          ),
        ).called(1);
      });

      test('keeps the loaded feed and cursor when refresh fails', () async {
        stubNewCreators(
          first: HomeFeedResult(
            videos: _videos(1, idPrefix: 'debut'),
            hasMore: true,
            paginationCursor: 'p:original',
          ),
          next: HomeFeedResult(videos: _videos(1, idPrefix: 'more')),
        );
        final container = createContainer();
        final provider = newVideosFeedProvider(PublicationFeed.newCreators);
        await container.read(provider.future);
        when(
          () => videosRepository.getNewCreatorVideos(
            limit: any(named: 'limit'),
          ),
        ).thenThrow(Exception('offline'));

        await container.read(provider.notifier).refresh();

        final stale = container.read(provider).requireValue;
        expect(stale.videos.map((video) => video.id), ['debut-0']);
        expect(stale.error, contains('offline'));
        await container.read(provider.notifier).loadMore();
        expect(
          container.read(provider).requireValue.videos.map((video) => video.id),
          ['debut-0', 'more-0'],
        );
        verify(
          () => videosRepository.getNewCreatorVideos(
            limit: any(named: 'limit'),
            cursor: 'p:original',
          ),
        ).called(1);
      });

      test('still reports an error when retrying an unavailable API', () async {
        when(
          () => videosRepository.getNewCreatorVideos(
            limit: any(named: 'limit'),
          ),
        ).thenThrow(Exception('offline'));
        final container = createContainer();
        final provider = newVideosFeedProvider(PublicationFeed.newCreators);
        expect(
          (await container.read(provider.future)).error,
          contains('offline'),
        );

        await container.read(provider.notifier).refresh();

        final failed = container.read(provider).requireValue;
        expect(failed.error, contains('offline'));
        expect(failed.isRefreshing, isFalse);
      });

      test(
        'starts a new page window when its video repository changes',
        () async {
          stubNewCreators(
            first: HomeFeedResult(
              videos: _videos(1, idPrefix: 'production'),
              hasMore: true,
              paginationCursor: 'p:production',
            ),
          );
          final oldPage = Completer<HomeFeedResult>();
          final oldPageStarted = Completer<void>();
          when(
            () => videosRepository.getNewCreatorVideos(
              limit: any(named: 'limit'),
              cursor: 'p:production',
            ),
          ).thenAnswer((_) {
            oldPageStarted.complete();
            return oldPage.future;
          });
          final localRepository = _repositoryHidingNothing();
          final localFirst = Completer<HomeFeedResult>();
          when(
            () =>
                localRepository.getNewCreatorVideos(limit: any(named: 'limit')),
          ).thenAnswer((_) => localFirst.future);
          when(
            () => localRepository.getNewCreatorVideos(
              limit: any(named: 'limit'),
              cursor: 'p:local',
            ),
          ).thenAnswer(
            (_) async =>
                HomeFeedResult(videos: _videos(1, idPrefix: 'local-more')),
          );
          final environment = _ActiveEnvironment();
          final container = createContainer(
            environmentOverride: currentEnvironmentProvider.overrideWith(
              () => environment,
            ),
            repositoryOverride: videosRepositoryProvider.overrideWith(
              (ref) => ref.watch(currentEnvironmentProvider).isProduction
                  ? videosRepository
                  : localRepository,
            ),
          );
          final provider = newVideosFeedProvider(PublicationFeed.newCreators);
          await container.read(provider.future);
          final feedRepository = container.read(
            Provider<RiverpodFeedRepository>(RiverpodFeedRepository.new),
          );
          final playbackPages = <List<VideoEvent>>[];
          final playback = feedRepository
              .watchView(const NewCreatorsViewSource())
              .listen(playbackPages.add);
          addTearDown(playback.cancel);
          await pumpEventQueue();
          expect(playbackPages.last.map((video) => video.id), ['production-0']);
          final pendingPage = container.read(provider.notifier).loadMore();
          await oldPageStarted.future;

          environment.switchToLocal();
          final freshPage = container.read(provider.future);
          await pumpEventQueue();
          final duringSwitch = playbackPages.last;
          localFirst.complete(
            HomeFeedResult(
              videos: _videos(1, idPrefix: 'local'),
              hasMore: true,
              paginationCursor: 'p:local',
            ),
          );
          final fresh = await freshPage;
          oldPage.complete(
            HomeFeedResult(videos: _videos(1, idPrefix: 'stale')),
          );
          await pendingPage;

          expect(duringSwitch, isEmpty);
          expect(fresh.videos.map((video) => video.id), ['local-0']);
          await container.read(provider.notifier).loadMore();
          expect(
            container
                .read(provider)
                .requireValue
                .videos
                .map((video) => video.id),
            ['local-0', 'local-more-0'],
          );
        },
      );

      test('stops instead of refetching page one without a cursor', () async {
        stubNewCreators(
          first: HomeFeedResult(
            videos: _videos(2, idPrefix: 'debut'),
            hasMore: true,
          ),
        );
        final container = createContainer();
        final provider = newVideosFeedProvider(PublicationFeed.newCreators);
        await container.read(provider.future);

        await container.read(provider.notifier).loadMore();

        expect(container.read(provider).requireValue.hasMoreContent, isFalse);
        verify(
          () => videosRepository.getNewCreatorVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
          ),
        ).called(1);
      });
    });

    group('relay fallback retries through real VideosRepository', () {
      Event videoEvent(int createdAt, {bool blocked = false}) => Event.fromJson(
        {
          'id': createdAt.toRadixString(16).padLeft(64, '0'),
          'pubkey': blocked
              ? 'b' * 64
              : createdAt.toRadixString(16).padLeft(64, '0'),
          'created_at': createdAt,
          'kind': EventKind.videoVertical,
          'tags': [
            ['d', 'd-$createdAt'],
            ['url', 'https://example.com/$createdAt.mp4'],
          ],
          'content': '',
          'sig': '0' * 128,
        },
      );

      test(
        'surfaces a retryable error on stalled relay continuation without '
        'looping and recovers the next page once relays answer',
        () async {
          final nostrClient = _MockNostrClient();
          var relayCalls = 0;
          var recovered = false;
          when(
            () => nostrClient.readEvents(
              any(),
              preserveAllPageEvents: true,
            ),
          ).thenAnswer((_) async {
            relayCalls++;
            if (!recovered) {
              return QueryResult(
                events: [videoEvent(300)],
                endedBy: QueryEnd.deadline,
              );
            }
            return QueryResult(
              events: [videoEvent(300), videoEvent(290)],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 1,
            );
          });

          final realRepo = VideosRepository(
            nostrClient: nostrClient,
            inMemoryFeedCache: InMemoryFeedCache(),
          );
          final container = createContainer(
            repositoryOverride: videosRepositoryProvider.overrideWithValue(
              realRepo,
            ),
          );
          final provider = newVideosFeedProvider(PublicationFeed.latest);
          final first = await container.read(provider.future);
          expect(first.videos.map((v) => v.createdAt), equals([300]));
          expect(first.hasMoreContent, isTrue);
          expect(relayCalls, equals(1));

          // Repeated identical deadline stops after 1 call instead of looping
          // and keeps `hasMoreContent: true` so the viewer can retry in place.
          await container.read(provider.notifier).loadMore();
          final stalled = container.read(provider).requireValue;
          expect(relayCalls, equals(2));
          expect(stalled.error, isNotNull);
          expect(stalled.hasMoreContent, isTrue);
          expect(stalled.videos.map((v) => v.createdAt), equals([300]));

          // Once relays recover, retrying loadMore picks up from the anchor.
          recovered = true;
          await container.read(provider.notifier).loadMore();
          final afterRecovery = container.read(provider).requireValue;
          expect(afterRecovery.error, isNull);
          expect(
            afterRecovery.videos.map((v) => v.createdAt),
            equals([300, 290]),
          );
        },
      );

      test(
        'preserves hasMoreContent when top-up hits an empty deadline and '
        'continues on loadMore',
        () async {
          final nostrClient = _MockNostrClient();
          var calls = 0;
          when(
            () => nostrClient.readEvents(
              any(),
              preserveAllPageEvents: true,
            ),
          ).thenAnswer((_) async {
            calls++;
            if (calls == 1) {
              return QueryResult(
                events: [
                  for (var i = 0; i < AppConstants.paginationBatchSize - 1; i++)
                    videoEvent(500 - i),
                  videoEvent(400, blocked: true),
                ],
                endedBy: QueryEnd.complete,
                answeredNetworkRelayCount: 1,
              );
            }
            if (calls == 2) {
              return const QueryResult(
                events: [],
                endedBy: QueryEnd.deadline,
              );
            }
            return QueryResult(
              events: [videoEvent(350)],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 1,
            );
          });

          final realRepo = VideosRepository(
            nostrClient: nostrClient,
            inMemoryFeedCache: InMemoryFeedCache(),
            visibilityPolicy: VideoVisibilityPolicy(
              isAuthorBlocked: (pubkey) => pubkey == 'b' * 64,
            ),
          );
          final container = createContainer(
            repositoryOverride: videosRepositoryProvider.overrideWithValue(
              realRepo,
            ),
          );
          final provider = newVideosFeedProvider(PublicationFeed.latest);
          final first = await container.read(provider.future);
          expect(first.hasMoreContent, isTrue);
          expect(first.videos.length, AppConstants.paginationBatchSize - 1);

          await container.read(provider.notifier).loadMore();
          final second = container.read(provider).requireValue;
          expect(second.videos.last.createdAt, equals(350));
          expect(second.hasMoreContent, isFalse);
        },
      );

      test(
        'stalled continuation retains a hidden edit when retried',
        () async {
          final nostrClient = _MockNostrClient();
          final hidden = videoEvent(300);
          final older = Event.fromJson({
            ...hidden.toJson(),
            'id': videoEvent(200).id,
            'created_at': 200,
          });
          final results = [
            QueryResult(
              events: [videoEvent(310)],
              endedBy: QueryEnd.deadline,
            ),
            QueryResult(
              events: [hidden],
              endedBy: QueryEnd.deadline,
            ),
            QueryResult(
              events: [older, videoEvent(100)],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 1,
            ),
          ];
          when(
            () => nostrClient.readEvents(
              any(),
              preserveAllPageEvents: true,
            ),
          ).thenAnswer((_) async => results.removeAt(0));

          final realRepo = VideosRepository(
            nostrClient: nostrClient,
            inMemoryFeedCache: InMemoryFeedCache(),
            visibilityPolicy: VideoVisibilityPolicy(
              isSourceHidden: (v) => v.id == hidden.id,
            ),
          );
          final container = createContainer(
            repositoryOverride: videosRepositoryProvider.overrideWithValue(
              realRepo,
            ),
          );
          final provider = newVideosFeedProvider(PublicationFeed.latest);
          await container.read(provider.future);

          await container.read(provider.notifier).loadMore();
          final stalled = container.read(provider).requireValue;
          expect(stalled.error, contains('Relay pagination stalled'));
          expect(stalled.hasMoreContent, isTrue);

          await container.read(provider.notifier).loadMore();
          final after = container.read(provider).requireValue;
          expect(after.error, isNull);
          expect(after.videos.map((v) => v.createdAt), equals([310, 100]));
        },
      );

      test(
        'starts a fresh Latest window when videosRepositoryProvider is '
        'replaced instead of passing a stale relay cursor',
        () async {
          final nostrClient = _MockNostrClient();
          var ready = false;
          when(
            () => nostrClient.readEvents(
              any(),
              preserveAllPageEvents: true,
            ),
          ).thenAnswer(
            (_) async => ready
                ? QueryResult(
                    events: [videoEvent(300), videoEvent(290)],
                    endedBy: QueryEnd.complete,
                    answeredNetworkRelayCount: 1,
                  )
                : QueryResult(
                    events: [videoEvent(300)],
                    endedBy: QueryEnd.deadline,
                  ),
          );

          final container = createContainer(
            repositoryOverride: videosRepositoryProvider.overrideWith(
              (_) => VideosRepository(
                nostrClient: nostrClient,
                inMemoryFeedCache: InMemoryFeedCache(),
              ),
            ),
          );
          final provider = newVideosFeedProvider(PublicationFeed.latest);
          final first = await container.read(provider.future);
          expect(first.hasMoreContent, isTrue);

          final before = container.read(videosRepositoryProvider);
          ready = true;
          container.invalidate(videosRepositoryProvider);
          expect(
            identical(before, container.read(videosRepositoryProvider)),
            isFalse,
          );

          await container.read(provider.notifier).loadMore();
          final after = container.read(provider).requireValue;
          expect(after.error, isNull);
          expect(after.videos.map((v) => v.createdAt), equals([300, 290]));
        },
      );

      test(
        'removes refused rows from active Latest feed when API continuation '
        'hides a previously cached relay video',
        () async {
          final nostrClient = _MockNostrClient();
          final apiClient = _MockFunnelcakeApiClient();
          final relayVideo = videoEvent(300);
          const pageSize = AppConstants.paginationBatchSize;
          VideoStats stats(int n, {bool hidden = false}) => VideoStats.fromJson(
            {
              'id': videoEvent(n).id,
              'pubkey': videoEvent(n).pubkey,
              'd_tag': 'd-$n',
              'kind': 34236,
              'published_at': 300,
              'created_at': n,
              if (hidden) 'moderation_labels': ['graphic'],
              'video_url': 'https://example.com/$n.mp4',
            },
          );
          when(() => apiClient.isAvailable).thenReturn(true);
          when(
            () => apiClient.getBulkVideoStats(any()),
          ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
          when(apiClient.getRecentVideosPage).thenAnswer(
            (_) async => RecentVideosResponse(
              videos: [for (var n = 301; n < 301 + pageSize; n++) stats(n)],
              serverItemCount: pageSize,
              hasMore: true,
              nextCursor: 'p2',
            ),
          );
          when(() => apiClient.getRecentVideosPage(cursor: 'p2')).thenAnswer(
            (_) async => RecentVideosResponse(
              videos: [stats(300, hidden: true)],
              serverItemCount: 1,
              hasMore: false,
              rawVideoKeys: {relayVideo.id, '34236:${relayVideo.pubkey}:d-300'},
            ),
          );
          when(
            () => nostrClient.readEvents(
              any(),
              useCache: false,
              preserveAllPageEvents: true,
            ),
          ).thenAnswer(
            (_) async => QueryResult(
              events: [relayVideo],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 1,
            ),
          );

          final realRepo = VideosRepository(
            nostrClient: nostrClient,
            funnelcakeApiClient: apiClient,
            visibilityPolicy: VideoVisibilityPolicy(
              resolveLabels: (v) => (
                hide: v.moderationLabels.contains('graphic'),
                warnLabels: const [],
              ),
            ),
            inMemoryFeedCache: InMemoryFeedCache(),
          );
          final container = createContainer(
            repositoryOverride: videosRepositoryProvider.overrideWithValue(
              realRepo,
            ),
          );
          final provider = newVideosFeedProvider(PublicationFeed.latest);
          await container.read(provider.future);
          await container.read(provider.notifier).refresh();
          expect(
            container
                .read(provider)
                .requireValue
                .videos
                .any((v) => v.id == relayVideo.id),
            isTrue,
          );

          await container.read(provider.notifier).loadMore();
          final after = container.read(provider).requireValue;
          expect(after.error, isNull);
          expect(after.videos.any((v) => v.id == relayVideo.id), isFalse);
          expect(
            (await realRepo.getNewVideos(
              limit: pageSize,
            )).videos.any((v) => v.id == relayVideo.id),
            isFalse,
          );
        },
      );

      test(
        'commits skipped-page removals before fetching the next page so a '
        'competing failed refresh cannot restore a refused row',
        () async {
          final firstVideos = _videos(2, idPrefix: 'head');
          final pageThreeCompleter = Completer<HomeFeedResult>();
          var firstPageCalls = 0;

          when(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer((invocation) {
            final cursor = invocation.namedArguments[#cursor] as String?;
            if (cursor == 'c1') {
              return Future.value(
                HomeFeedResult(
                  videos: const [],
                  hasMore: true,
                  paginationCursor: 'c2',
                  removedKeys: {firstVideos.first.id},
                ),
              );
            }
            if (cursor == 'c2') return pageThreeCompleter.future;
            firstPageCalls++;
            if (firstPageCalls == 1) {
              return Future.value(
                HomeFeedResult(
                  videos: firstVideos,
                  hasMore: true,
                  paginationCursor: 'c1',
                ),
              );
            }
            return Future<HomeFeedResult>.error(
              const FunnelcakeApiException(message: 'offline', statusCode: 503),
            );
          });

          final container = createContainer();
          final provider = newVideosFeedProvider(PublicationFeed.latest);
          await container.read(provider.future);

          final loadMoreFuture = container.read(provider.notifier).loadMore();
          await pumpEventQueue();

          // Skipped page 2 has already removed `head-0` while page 3 is pending.
          await container.read(provider.notifier).refresh();
          pageThreeCompleter.complete(
            const HomeFeedResult(videos: [], hasMore: false),
          );
          await loadMoreFuture;

          final after = container.read(provider).requireValue;
          expect(after.videos.map((v) => v.id), ['head-1']);
        },
      );

      test(
        'filters exact-ID WebM replacements on iOS during loadMore',
        () async {
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          final mp4Video = VideoEvent(
            id: 'vid-1',
            pubkey: 'a' * 64,
            createdAt: 2000,
            content: 'MP4 video',
            timestamp: DateTime.fromMillisecondsSinceEpoch(2000 * 1000),
            videoUrl: 'https://example.com/vid-1.mp4',
            thumbnailUrl: 'https://example.com/vid-1.jpg',
          );
          final webmReplacement = mp4Video.copyWith(
            videoUrl: 'https://example.com/vid-1.webm',
          );
          final secondVideo = _videos(1, idPrefix: 'next').single;

          when(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            if (cursor == null) {
              return HomeFeedResult(
                videos: [mp4Video],
                hasMore: true,
                paginationCursor: 'c1',
              );
            }
            return HomeFeedResult(
              videos: [webmReplacement, secondVideo],
              hasMore: false,
            );
          });

          final container = createContainer();
          final provider = newVideosFeedProvider(PublicationFeed.latest);
          await container.read(provider.future);

          await container.read(provider.notifier).loadMore();
          final after = container.read(provider).requireValue;
          expect(after.videos.any((v) => v.isWebM), isFalse);
          expect(after.videos.map((v) => v.id), ['next-0']);
        },
      );

      test(
        'prunes removedKeys from screen when RelayPaginationStalledException '
        'is thrown and preserves the retry cursor',
        () async {
          final firstVideos = _videos(2, idPrefix: 'stall');
          final recoveredVideo = _videos(1, idPrefix: 'after').single;
          var loadMoreCalls = 0;

          when(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            if (cursor == null) {
              return HomeFeedResult(
                videos: firstVideos,
                hasMore: true,
                paginationCursor: 'relay:200:w1',
              );
            }
            loadMoreCalls++;
            if (loadMoreCalls == 1) {
              throw RelayPaginationStalledException(
                removedKeys: {firstVideos.first.id},
              );
            }
            return HomeFeedResult(videos: [recoveredVideo], hasMore: false);
          });

          final container = createContainer();
          final provider = newVideosFeedProvider(PublicationFeed.latest);
          await container.read(provider.future);

          await container.read(provider.notifier).loadMore();
          final afterStall = container.read(provider).requireValue;
          expect(afterStall.error, isNotNull);
          expect(afterStall.videos.map((v) => v.id), ['stall-1']);
          expect(afterStall.hasMoreContent, isTrue);

          await container.read(provider.notifier).loadMore();
          final afterRetry = container.read(provider).requireValue;
          expect(afterRetry.error, isNull);
          expect(afterRetry.videos.map((v) => v.id), ['stall-1', 'after-0']);
        },
      );

      test(
        'delayed page-1 enrichment does not overwrite same-ID warning labels '
        'applied by page 2',
        () async {
          final v0 = _videos(2, idPrefix: 'enrich')[0];
          final v1 = _videos(2, idPrefix: 'enrich')[1];
          final v0Warned = v0.copyWith(moderationLabels: const ['nsfw']);
          stubVideoVisibility(
            videosRepository,
            visibilityPolicy: VideoVisibilityPolicy(
              resolveLabels: (video) =>
                  (hide: false, warnLabels: video.moderationLabels),
            ),
          );
          final page2Extra = _videos(1, idPrefix: 'page2').single;

          final nostrClient = _MockNostrClient();
          final page1EnrichCompleter = Completer<List<Event>>();
          var queryCall = 0;
          when(() => nostrClient.queryEvents(any())).thenAnswer((_) {
            queryCall++;
            if (queryCall == 1) return page1EnrichCompleter.future;
            return Future.value(const <Event>[]);
          });

          when(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            if (cursor == null) {
              return HomeFeedResult(
                videos: [v0, v1],
                hasMore: true,
                paginationCursor: 'p2',
              );
            }
            return HomeFeedResult(
              videos: [v0Warned, page2Extra],
              hasMore: false,
            );
          });

          final container = ProviderContainer(
            overrides: [
              ...getStandardTestOverrides(mockNostrService: nostrClient),
              appReadyProvider.overrideWithValue(true),
              videosRepositoryProvider.overrideWithValue(videosRepository),
              videoEventServiceProvider.overrideWithValue(videoEventService),
              contentBlocklistRepositoryProvider.overrideWithValue(
                blocklistRepository,
              ),
            ],
          );
          addTearDown(container.dispose);
          final provider = newVideosFeedProvider(PublicationFeed.latest);
          await container.read(provider.future);

          // Page 2 replaces v0 in-place with warning labels before page 1's
          // background enrichment resolves.
          await container.read(provider.notifier).loadMore();
          expect(
            container.read(provider).requireValue.videos.first.warnLabels,
            ['nsfw'],
          );

          // Complete page 1's delayed enrichment with an event for v1 (which
          // returns the full batch including the stale unwarned v0 snapshot).
          page1EnrichCompleter.complete([
            Event(
              v1.pubkey,
              34236,
              [
                ['d', 'enriched-v1'],
                ['title', 'Enriched Title'],
                ['url', v1.videoUrl!],
              ],
              'Enriched content',
              createdAt: v1.createdAt,
            )..id = v1.id,
          ]);
          await pumpEventQueue();

          final finalVideos = container.read(provider).requireValue.videos;
          expect(finalVideos.first.id, v0.id);
          expect(finalVideos.first.warnLabels, ['nsfw']);
        },
      );

      test(
        'preserves API warning on active feed when cursorless until fallback '
        'returns the boundary event from relays without API labels',
        () async {
          var apiOnline = true;
          final mockFunnelcakeClient = _MockFunnelcakeApiClient();
          when(() => mockFunnelcakeClient.isAvailable).thenAnswer(
            (_) => apiOnline,
          );
          when(
            () => mockFunnelcakeClient.getBulkVideoStats(any()),
          ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

          final warnedApiRow = VideoStats(
            id: 'explore-warned-boundary',
            pubkey: 'a' * 64,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              400 * 1000,
              isUtc: true,
            ),
            eventCreatedAt: 400,
            publishedAt: 400,
            kind: EventKind.videoVertical,
            dTag: 'explore-warned-boundary',
            title: 'Warned',
            thumbnail: '',
            videoUrl: 'https://example.com/warned.mp4',
            reactions: 0,
            comments: 0,
            reposts: 0,
            engagementScore: 0,
            moderationLabels: const ['nsfw'],
          );
          final unlabeledRelayCopy = Event(
            'a' * 64,
            EventKind.videoVertical,
            const [
              ['d', 'explore-warned-boundary'],
              ['url', 'https://example.com/warned.mp4'],
              ['published_at', '400'],
            ],
            '',
            createdAt: 400,
          )..id = 'explore-warned-boundary';

          when(
            () => mockFunnelcakeClient.getRecentVideosPage(
              limit: any(named: 'limit'),
              before: any(named: 'before'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => RecentVideosResponse(
              videos: [warnedApiRow],
              serverItemCount: 50,
              hasMore: true,
              rawVideoKeys: {
                'explore-warned-boundary',
                '34236:${'a' * 64}:explore-warned-boundary',
              },
            ),
          );

          final nostrClient = _MockNostrClient();
          when(() => nostrClient.queryEvents(any())).thenAnswer(
            (_) async => const <Event>[],
          );
          when(
            () => nostrClient.readEvents(
              any(),
              useCache: any(named: 'useCache'),
              preserveAllPageEvents: any(named: 'preserveAllPageEvents'),
            ),
          ).thenAnswer(
            (_) async => QueryResult(
              events: [unlabeledRelayCopy],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 1,
            ),
          );

          final realRepo = VideosRepository(
            nostrClient: nostrClient,
            funnelcakeApiClient: mockFunnelcakeClient,
            inMemoryFeedCache: InMemoryFeedCache(),
            visibilityPolicy: VideoVisibilityPolicy(
              resolveLabels: (v) => (
                hide: false,
                warnLabels: [if (v.moderationLabels.contains('nsfw')) 'nsfw'],
              ),
            ),
          );

          final container = ProviderContainer(
            overrides: [
              ...getStandardTestOverrides(mockNostrService: nostrClient),
              appReadyProvider.overrideWithValue(true),
              videosRepositoryProvider.overrideWithValue(realRepo),
              videoEventServiceProvider.overrideWithValue(videoEventService),
              contentBlocklistRepositoryProvider.overrideWithValue(
                blocklistRepository,
              ),
            ],
          );
          addTearDown(container.dispose);
          final provider = newVideosFeedProvider(PublicationFeed.latest);
          final initial = await container.read(provider.future);
          expect(initial.videos.single.id, 'explore-warned-boundary');
          expect(initial.videos.single.warnLabels, ['nsfw']);

          // API goes offline; Explore paginates via inclusive `until` fallback.
          apiOnline = false;
          await container.read(provider.notifier).loadMore();
          final afterOutage = container.read(provider).requireValue.videos;
          expect(afterOutage.single.id, 'explore-warned-boundary');
          expect(afterOutage.single.warnLabels, ['nsfw']);
        },
      );
    });
  });
}

List<VideoEvent> _videos(int count, {String idPrefix = 'new'}) => [
  for (var i = 0; i < count; i++)
    VideoEvent(
      id: '$idPrefix-$i',
      pubkey: (i + 1).toRadixString(16).padLeft(64, '0'),
      createdAt: DateTime(2026, 1, count - i).millisecondsSinceEpoch ~/ 1000,
      content: 'Test video',
      timestamp: DateTime(2026, 1, count - i),
      videoUrl: 'https://example.com/$idPrefix-$i.mp4',
      thumbnailUrl: 'https://example.com/$idPrefix-$i.jpg',
    ),
];
