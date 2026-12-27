import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/features/creator_highlights/creator_highlight.dart';
import 'package:openvine/features/creator_highlights/creator_highlights_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Preferences extends Mock implements SharedPreferences {}

const owner =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const other =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const videoId =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
final now = DateTime.utc(2026, 10, 30, 12);
Map<String, Object?> video({
  String id = videoId,
  String pubkey = owner,
  int? views = 0,
  int likes = 0,
  int comments = 0,
  DateTime? published,
  String dTag = 'one',
  bool archive = false,
  int kind = 34236,
}) => {
  'id': id,
  'pubkey': pubkey,
  'kind': kind,
  'created_at': (published ?? now).millisecondsSinceEpoch ~/ 1000,
  'tags': [
    ['d', dTag],
  ],
  'video_url': 'https://example.com/video.mp4',
  'title': 'A tiny dance',
  'views': views,
  'likes': likes,
  'comments': comments,
  'verified_archive': archive,
};

void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  CreatorHighlightsRepository repository(
    List<Map<String, Object?>> videos, {
    bool hasMore = false,
    Set<String> deleted = const {},
    Map<String, int> deletedAddresses = const {},
    bool bulkFails = false,
    List<List<Map<String, Object?>>>? pages,
    DateTime Function()? clock,
  }) {
    var page = 0;
    final client = FunnelcakeApiClient(
      baseUrl: 'https://example.com',
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/videos')) {
          return http.Response(
            jsonEncode({
              'data': pages == null ? videos : pages[page++],
              'pagination': {'has_more': hasMore},
            }),
            200,
          );
        }
        return http.Response(
          bulkFails
              ? '{}'
              : jsonEncode({
                  'stats': {
                    for (final v in videos)
                      v['id']: {
                        'event_id': v['id'],
                        'views': v['views'],
                        'reactions': v['likes'],
                        'comments': v['comments'],
                      },
                  },
                }),
          bulkFails ? 503 : 200,
        );
      }),
    );
    return FunnelcakeCreatorHighlightsRepository(
      client: client,
      preferences: prefs,
      now: clock ?? () => now,
      locallyDeletedEventIds: () => deleted,
      locallyDeletedAddresses: () => deletedAddresses,
    );
  }

  group('load', () {
    test('a successful null-view response remains unknown, not zero', () async {
      final card = await repository([
        video(views: null),
        video(id: other, dTag: 'two', views: 42),
      ]).load(owner);
      expect(card?.createdToday, 2);
      expect(card?.creationDaysThisWeek, 1);
      expect(card?.views, isNull);
      expect(card?.topVideo, isNull);
    });
    test(
      'a zero-audience original creation day earns a card automatically',
      () async {
        final card = await repository([video()]).load(owner);
        expect(card?.createdToday, 1);
        expect(card?.creationDaysThisWeek, 1);
        expect(card?.views, 0);
        expect(card?.topVideo?.pubkey, owner);
      },
    );
    test(
      'missing views stay unknown and do not become archive loops',
      () async {
        final raw = video(views: null)..['embedded_loops'] = 9000000;
        final card = await repository([raw], bulkFails: true).load(owner);
        expect(card?.createdToday, 1);
        expect(card?.views, isNull);
        expect(card?.topVideo, isNull);
      },
    );
    for (final key in ['views', 'view_count', 'total_views']) {
      test('an event $key tag cannot supply missing API metrics', () async {
        final raw = video(views: null);
        (raw['tags']! as List<List<String>>).add([key, '999999']);
        for (final failed in [false, true]) {
          final card = await repository([raw], bulkFails: failed).load(owner);
          expect(card?.createdToday, 1);
          expect(card?.views, isNull);
          expect(card?.topVideo, isNull);
        }
      });
    }
    test(
      'known view counts total only original videos published this week',
      () async {
        final card = await repository([
          video(views: 20),
          video(
            id: other,
            dTag: 'two',
            views: 7,
            published: now.subtract(const Duration(days: 2)),
          ),
        ]).load(owner);
        expect(card?.views, 27);
        expect(card?.creationDaysThisWeek, 2);
        expect(card?.topVideo?.id, videoId);
      },
    );
    test(
      'foreign, archived, deleted and future videos never earn a card',
      () async {
        expect(
          await repository([
            video(pubkey: other),
            video(archive: true),
            video(published: now.add(const Duration(days: 1))),
          ]).load(owner),
          isNull,
        );
        expect(
          await repository([video()], deleted: {videoId}).load(owner),
          isNull,
        );
      },
    );
    test(
      'an incomplete scan never claims a weekly total or top video',
      () async {
        final card = await repository([video()], hasMore: true).load(owner);
        expect(card?.createdToday, 1);
        expect(card?.views, isNull);
        expect(card?.topVideo, isNull);
      },
    );
    test(
      'an empty partial page does not certify complete statistics',
      () async {
        final card = await repository(
          [video()],
          hasMore: true,
          pages: [
            [video()],
            [],
          ],
        ).load(owner);
        expect(card?.createdToday, 1);
        expect(card?.views, isNull);
        expect(card?.topVideo, isNull);
      },
    );
    test(
      'editing an old publication does not invent a new creative day',
      () async {
        final edited = video()
          ..['published_at'] =
              now.subtract(const Duration(days: 10)).millisecondsSinceEpoch ~/
              1000;
        expect(await repository([edited]).load(owner), isNull);
      },
    );
    test('edit siblings count as one publication', () async {
      final card = await repository([
        video(views: 3),
        video(id: other, views: 4),
      ]).load(owner);
      expect(card?.createdToday, 1);
      expect(card?.creationDaysThisWeek, 1);
    });
    test(
      'a local calendar rollover never calls yesterday’s creation today',
      () async {
        var time = now;
        final repo = repository([video()], clock: () => time);
        final first = (await repo.load(owner))!;
        await repo.markPresented(owner, first.localDate, nextRotation: 1);
        time = now.add(const Duration(days: 1));
        final next = (await repo.load(owner))!;
        expect(next.createdToday, 0);
        expect(next.localDate, isNot(first.localDate));
        expect(next.celebrate, isTrue);
      },
    );
    test(
      'older sibling evidence prevents an edit earning a new creation day',
      () async {
        expect(
          await repository([
            video(),
            video(id: other, published: now.subtract(const Duration(days: 10))),
          ]).load(owner),
          isNull,
        );
      },
    );
    test('a coordinate deletion also removes an older revision', () async {
      expect(
        await repository(
          [video(id: other)],
          deleted: {videoId},
          deletedAddresses: {
            '34236:$owner:one': now.millisecondsSinceEpoch ~/ 1000,
          },
        ).load(owner),
        isNull,
      );
    });
    test('a deletion saved under the old 34236 key also removes a Kind 34235 '
        'video (#10776)', () async {
      expect(
        await repository(
          [video(id: other, kind: 34235)],
          deleted: {videoId},
          deletedAddresses: {
            '34236:$owner:one': now.millisecondsSinceEpoch ~/ 1000,
          },
        ).load(owner),
        isNull,
      );
    });
    test(
      'a later revision is not hidden by an older coordinate tombstone',
      () async {
        final card = await repository(
          [video()],
          deletedAddresses: {
            '34236:$owner:one':
                now.subtract(const Duration(days: 1)).millisecondsSinceEpoch ~/
                1000,
          },
        ).load(owner);
        expect(card?.createdToday, 1);
      },
    );
    test(
      'a deleted sibling cannot replace a surviving later revision',
      () async {
        final publication = now.subtract(const Duration(days: 2));
        final card = await repository(
          [
            video(id: other, views: 900, published: publication)
              ..['published_at'] = publication.millisecondsSinceEpoch ~/ 1000,
            video(views: 3)
              ..['published_at'] = publication.millisecondsSinceEpoch ~/ 1000,
          ],
          deletedAddresses: {
            '34236:$owner:one':
                now.subtract(const Duration(days: 1)).millisecondsSinceEpoch ~/
                1000,
          },
        ).load(owner);
        expect(card?.topVideo?.id, videoId);
        expect(card?.views, 3);
        expect(card?.createdToday, 0);
        expect(card?.creationDaysThisWeek, 1);
      },
    );
    test(
      'a deleted original still establishes an old publication date',
      () async {
        final card = await repository(
          [
            video(id: other, published: now.subtract(const Duration(days: 10))),
            video(),
          ],
          deleted: {other},
        ).load(owner);
        expect(card, isNull);
      },
    );
    test(
      'a deleted original preserves its day without contributing views',
      () async {
        final card = await repository(
          [
            video(
              id: other,
              views: 900,
              published: now.subtract(const Duration(days: 2)),
            ),
            video(views: 3)
              ..['published_at'] = now.millisecondsSinceEpoch ~/ 1000,
          ],
          deleted: {other},
        ).load(owner);
        expect(card?.topVideo?.id, videoId);
        expect(card?.views, 3);
        expect(card?.createdToday, 0);
        expect(card?.creationDaysThisWeek, 1);
        expect(
          card?.topVideo?.publishedAt,
          '${now.subtract(const Duration(days: 2)).millisecondsSinceEpoch ~/ 1000}',
        );
      },
    );
    test('totals likes and comments across this week’s works', () async {
      final card = await repository([
        video(views: 9, likes: 2, comments: 1),
        // An edit sibling of the first work: its counts do not add up.
        video(id: other, views: 4, likes: 5),
        video(
          id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
          dTag: 'two',
          views: 20,
          likes: 3,
          comments: 4,
        ),
      ]).load(owner);
      expect(card?.likes, 8);
      expect(card?.comments, 5);
      expect(card?.views, 29);
      expect(card?.topVideoViews, 20);
      expect(card?.spotlights, [
        CreatorSpotlight.createdToday,
        CreatorSpotlight.topVideo,
        CreatorSpotlight.weeklyViews,
        CreatorSpotlight.weeklyLikes,
        CreatorSpotlight.weeklyComments,
        CreatorSpotlight.creativeDays,
      ]);
    });
    test('engagement stays unknown when statistics are unavailable', () async {
      final card = await repository([
        video(likes: 2, comments: 1),
      ], bulkFails: true).load(owner);
      expect(card?.likes, isNull);
      expect(card?.comments, isNull);
      expect(card?.spotlights, [
        CreatorSpotlight.createdToday,
        CreatorSpotlight.creativeDays,
      ]);
    });
    test('an empty creator account does not invent activity', () async {
      expect(await repository([]).load(owner), isNull);
    });
  });

  group('invite', () {
    // Local noon on Friday 2026-10-30, so "today" and its Monday-start week
    // (2026-10-26) are the same in every timezone the tests run in.
    final localNow = DateTime(2026, 10, 30, 12);
    final key = FunnelcakeCreatorHighlightsRepository.inviteKey(owner);
    final earlier = localNow.subtract(const Duration(days: 2));
    CreatorHighlightsRepository local(List<Map<String, Object?>> videos) =>
        repository(videos, clock: () => localNow);

    test('offers the invite on a day with a publication today', () async {
      final card = await local([video(published: localNow)]).load(owner);
      expect(card?.showInvite, isTrue);
    });
    test('withholds the invite when nothing was published today', () async {
      final card = await local([video(published: earlier)]).load(owner);
      expect(card, isNotNull);
      expect(card!.showInvite, isFalse);
    });
    test('withholds the invite after three posting days this week', () async {
      await prefs.setString(key, '2026-10-26,2026-10-27,2026-10-28');
      final card = await local([video(published: localNow)]).load(owner);
      expect(card?.showInvite, isFalse);
    });
    test('keeps the invite on a day already counted', () async {
      await prefs.setString(key, '2026-10-26,2026-10-27,2026-10-30');
      final card = await local([video(published: localNow)]).load(owner);
      expect(card?.showInvite, isTrue);
    });
    test('a new week resets the limit', () async {
      await prefs.setString(key, '2026-10-19,2026-10-20,2026-10-21');
      final card = await local([video(published: localNow)]).load(owner);
      expect(card?.showInvite, isTrue);
    });
    test("another account's record does not apply", () async {
      await prefs.setString(
        FunnelcakeCreatorHighlightsRepository.inviteKey(other),
        '2026-10-26,2026-10-27,2026-10-28',
      );
      final card = await local([video(published: localNow)]).load(owner);
      expect(card?.showInvite, isTrue);
    });
    test('the same day is recorded once', () async {
      final repo = local([]);
      await repo.markInviteShown(owner, '2026-10-30');
      await repo.markInviteShown(owner, '2026-10-30');
      expect(prefs.getString(key), '2026-10-30');
    });
    test("a later day joins the week's record", () async {
      await prefs.setString(key, '2026-10-26,2026-10-27');
      await local([]).markInviteShown(owner, '2026-10-28');
      expect(
        prefs.getString(key),
        '2026-10-26,2026-10-27,2026-10-28',
      );
    });
    test('three shown days withhold the invite on the fourth', () async {
      final repo = local([video(published: localNow)]);
      for (final day in ['2026-10-26', '2026-10-27', '2026-10-28']) {
        await repo.markInviteShown(owner, day);
      }
      final card = await repo.load(owner);
      expect(card?.createdToday, 1);
      expect(card?.showInvite, isFalse);
    });
    test('keeps only the last two weeks of dates', () async {
      await prefs.setString(key, '2026-10-01,2026-10-19,2026-10-20');
      await local([]).markInviteShown(owner, '2026-10-27');
      expect(prefs.getString(key), '2026-10-19,2026-10-20,2026-10-27');
    });
    test('stepping back across a Monday keeps last week counted', () async {
      // Three days in the week of Nov 9, a Monday Nov 16, then the phone's
      // local date moves back to Sunday Nov 15 (a westward time change).
      final repo = local([]);
      for (final day in [
        '2026-11-09',
        '2026-11-10',
        '2026-11-11',
        '2026-11-16',
      ]) {
        await repo.markInviteShown(owner, day);
      }
      final sunday = DateTime(2026, 11, 15, 12);
      final card = await repository([
        video(published: sunday),
      ], clock: () => sunday).load(owner);
      expect(card?.createdToday, 1);
      expect(card?.showInvite, isFalse);
    });
    test('a rejected invite write throws an operational exception', () async {
      final storage = _Preferences();
      prefs = storage;
      when(() => storage.getString(any())).thenReturn(null);
      when(
        () => storage.setString(any(), any()),
      ).thenAnswer((_) async => false);
      await expectLater(
        local([]).markInviteShown(owner, '2026-10-30'),
        throwsA(isA<CreatorHighlightPresentationException>()),
      );
    });
  });

  group('markPresented', () {
    test('the next showing resumes the spotlight rotation', () async {
      final repo = repository([video()]);
      final first = (await repo.load(owner))!;
      expect(first.rotation, 0);
      await repo.markPresented(owner, first.localDate, nextRotation: 3);
      final card = (await repo.load(owner))!;
      expect(card.rotation, 3);
      expect(card.celebrate, isFalse);
    });
    test('a marker saved before rotation existed still suppresses', () async {
      final repo = repository([video()]);
      final first = (await repo.load(owner))!;
      await prefs.setString(
        FunnelcakeCreatorHighlightsRepository.presentationKey(owner),
        first.localDate,
      );
      final card = (await repo.load(owner))!;
      expect(card.rotation, 0);
      expect(card.celebrate, isFalse);
    });
    test('a rejected storage write throws an operational exception', () async {
      final storage = _Preferences();
      prefs = storage;
      when(() => storage.setString(any(), any()))
          .thenAnswer((_) async => false);
      await expectLater(
        repository([]).markPresented(owner, '2026-10-30', nextRotation: 1),
        throwsA(isA<CreatorHighlightPresentationException>()),
      );
    });
    test(
      'daily animation claims are private to owner and calendar date',
      () async {
        final repo = repository([video()]);
        final card = (await repo.load(owner))!;
        expect(card.celebrate, isTrue);
        await repo.markPresented(owner, card.localDate, nextRotation: 1);
        expect((await repo.load(owner))?.celebrate, isFalse);
        expect(
          prefs.getString(
            '${FunnelcakeCreatorHighlightsRepository.presentationPrefix}$other',
          ),
          isNull,
        );
      },
    );
    test(
      'requests view=compact and parses tag-free compact payloads',
      () async {
        final seenUris = <Uri>[];
        final client = FunnelcakeApiClient(
          baseUrl: 'https://example.com',
          httpClient: MockClient((request) async {
            seenUris.add(request.url);
            if (request.url.path.endsWith('/videos')) {
              return http.Response(
                jsonEncode({
                  'data': [
                    {
                      'id': videoId,
                      'pubkey': owner,
                      'kind': 34236,
                      'd_tag': 'compact-one',
                      'created_at': now.millisecondsSinceEpoch ~/ 1000,
                      'video_url': 'https://example.com/video.mp4',
                      'title': 'Compact dance',
                      'views': 19,
                      'verified_archive': false,
                    },
                  ],
                  'pagination': {'has_more': false},
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({
                'stats': {
                  videoId: {
                    'event_id': videoId,
                    'views': 19,
                    'reactions': 4,
                    'comments': 2,
                  },
                },
              }),
              200,
            );
          }),
        );
        final repo = FunnelcakeCreatorHighlightsRepository(
          client: client,
          preferences: prefs,
          now: () => now,
        );

        final card = await repo.load(owner);

        expect(seenUris.first.queryParameters['view'], equals('compact'));
        expect(card?.createdToday, 1);
        expect(card?.views, 19);
        expect(card?.topVideo?.id, videoId);
      },
    );
  });
}
