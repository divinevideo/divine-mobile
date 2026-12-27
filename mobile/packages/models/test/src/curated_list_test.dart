import 'dart:convert';

import 'package:models/models.dart';
import 'package:test/test.dart';

void main() {
  group(CuratedList, () {
    final now = DateTime(2025, 6, 15);
    final later = DateTime(2025, 6, 16);

    CuratedList createSubject({
      String id = 'test-list-id',
      String name = 'Test List',
      String? pubkey =
          'abcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890',
      String? description = 'A test list',
      String? imageUrl,
      List<String> videoEventIds = const [
        'aabbccdd11223344aabbccdd11223344aabbccdd11223344aabbccdd11223344',
        '34236:pubkey123:my-vine',
      ],
      DateTime? createdAt,
      DateTime? updatedAt,
      bool isPublic = true,
      String? nostrEventId,
      bool pendingRepublish = false,
      List<String> tags = const ['test'],
      bool isCollaborative = false,
      List<String> allowedCollaborators = const [],
      String? thumbnailEventId,
      PlayOrder playOrder = PlayOrder.chronological,
    }) {
      return CuratedList(
        id: id,
        name: name,
        pubkey: pubkey,
        description: description,
        imageUrl: imageUrl,
        videoEventIds: videoEventIds,
        createdAt: createdAt ?? now,
        updatedAt: updatedAt ?? now,
        isPublic: isPublic,
        nostrEventId: nostrEventId,
        pendingRepublish: pendingRepublish,
        tags: tags,
        isCollaborative: isCollaborative,
        allowedCollaborators: allowedCollaborators,
        thumbnailEventId: thumbnailEventId,
        playOrder: playOrder,
      );
    }

    test('can be instantiated with required fields', () {
      final list = CuratedList(
        id: 'id',
        name: 'name',
        videoEventIds: const [],
        createdAt: now,
        updatedAt: now,
      );
      expect(list.id, equals('id'));
      expect(list.name, equals('name'));
      expect(list.videoEventIds, isEmpty);
      expect(list.isPublic, isTrue);
      expect(list.pendingRepublish, isFalse);
      expect(list.playOrder, equals(PlayOrder.chronological));
      expect(list.isCollaborative, isFalse);
      expect(list.tags, isEmpty);
      expect(list.allowedCollaborators, isEmpty);
    });

    test('supports value equality', () {
      final list1 = createSubject();
      final list2 = createSubject();
      expect(list1, equals(list2));
    });

    test('supports value inequality', () {
      final list1 = createSubject(name: 'List A');
      final list2 = createSubject(name: 'List B');
      expect(list1, isNot(equals(list2)));
    });

    group('authorScopedId', () {
      test('tells same-named lists from different authors apart', () {
        final now = DateTime(2026);
        CuratedList list(String? pubkey) => CuratedList(
          id: 'my_vine_list',
          name: 'My List',
          videoEventIds: const [],
          createdAt: now,
          updatedAt: now,
          pubkey: pubkey,
        );

        expect(
          list('a' * 64).authorScopedId,
          isNot(equals(list('b' * 64).authorScopedId)),
        );
        expect(
          list('a' * 64).authorScopedId,
          equals('${'a' * 64}:my_vine_list'),
        );
        expect(list(null).authorScopedId, equals(':my_vine_list'));
      });
    });

    group('pendingVisibility', () {
      test('older JSON has no proposal and keeps its accepted visibility', () {
        final source = createSubject(isPublic: false);
        final json = source.toJson()..remove('pendingVisibility');
        final restored = CuratedList.fromJson(json);
        expect(restored.pendingVisibility, isNull);
        expect(restored.publicationTarget, restored);
        expect(restored.isPublic, isFalse);
      });

      test(
        'roundtrip preserves accepted permissions separately from the proposal',
        () {
          final accepted = createSubject(
            isCollaborative: true,
            allowedCollaborators: ['a' * 64],
          );
          final staged = accepted
              .copyWith(
                isPublic: false,
                isCollaborative: false,
                allowedCollaborators: const [],
              )
              .stageVisibilityFrom(
                accepted,
                stageProposal: true,
                relayAccepted: true,
              );
          final restored = CuratedList.fromJson(staged.toJson());
          expect(restored, staged);
          expect(restored.isPublic, isTrue);
          expect(restored.isCollaborative, isTrue);
          expect(restored.allowedCollaborators, ['a' * 64]);
          expect(restored.pendingRepublish, isFalse);
          expect(restored.publicationTarget.isPublic, isFalse);
          expect(restored.publicationTarget.isCollaborative, isFalse);
          expect(restored.publicationTarget.allowedCollaborators, isEmpty);
          expect(restored.publicationTarget.pendingVisibility, isNull);
        },
      );

      test('metadata copies retain a proposal and acceptance can clear it', () {
        final accepted = createSubject();
        final staged = accepted
            .copyWith(isPublic: false)
            .stageVisibilityFrom(
              accepted,
              stageProposal: true,
              relayAccepted: true,
            );
        final renamed = staged.copyWith(name: 'New name');
        expect(renamed.pendingVisibility, staged.pendingVisibility);
        expect(renamed.publicationTarget.name, 'New name');
        expect(
          renamed.copyWith(clearPendingVisibility: true).pendingVisibility,
          isNull,
        );
        expect(renamed.copyWith(clearPendingVisibility: true), isNot(renamed));
      });

      test('legacy unconfirmed proposal cannot change a later publication', () {
        final accepted = createSubject(isPublic: false);
        final legacy = accepted.copyWith(
          pendingVisibility: const CuratedListVisibility(
            isPublic: true,
            isCollaborative: true,
            allowedCollaborators: [],
          ),
        );
        final restored = CuratedList.fromJson(legacy.toJson());
        expect(restored.pendingVisibility!.relayAccepted, isFalse);
        expect(restored.publicationTarget.isPublic, isFalse);
        expect(restored.publicationTarget.isCollaborative, isFalse);
        expect(restored.publicationTarget.pendingVisibility, isNull);
      });

      test('permissions-only change remains acceptance gated', () {
        final accepted = createSubject();
        final staged = accepted
            .copyWith(isCollaborative: true, allowedCollaborators: ['b' * 64])
            .stageVisibilityFrom(
              accepted,
              stageProposal: true,
              relayAccepted: true,
            );
        expect(staged.isPublic, isTrue);
        expect(staged.isCollaborative, isFalse);
        expect(staged.allowedCollaborators, isEmpty);
        expect(staged.publicationTarget.isCollaborative, isTrue);
        expect(staged.publicationTarget.allowedCollaborators, ['b' * 64]);
      });
    });

    group('pendingPlaintextEventIds', () {
      test('older JSON defaults to no local redaction outbox', () {
        final json = createSubject().toJson();
        expect(json.containsKey('pendingPlaintextEventIds'), isFalse);
        expect(CuratedList.fromJson(json).pendingPlaintextEventIds, isEmpty);
      });

      test('outbox survives JSON and metadata copies and can be cleared', () {
        final pending = createSubject().copyWith(
          pendingPlaintextEventIds: ['c' * 64],
        );
        final restored = CuratedList.fromJson(pending.toJson());
        expect(restored, pending);
        expect(restored.copyWith(name: 'Renamed').pendingPlaintextEventIds, [
          'c' * 64,
        ]);
        final completed = restored.copyWith(pendingPlaintextEventIds: const []);
        expect(completed.pendingPlaintextEventIds, isEmpty);
        expect(completed, isNot(restored));
      });
    });

    group('hasVideos', () {
      test('is true when the list references a video', () {
        expect(createSubject().hasVideos, isTrue);
      });

      test('is false when the list references no videos', () {
        expect(createSubject(videoEventIds: const []).hasVideos, isFalse);
      });
    });

    group('publiclyNames', () {
      final list = createSubject(nostrEventId: 'e' * 64);
      final private = list.copyWith(isPublic: false);
      final neverPublished = createSubject();
      final owner = list.pubkey!;
      final reader = 'd' * 64;
      final added = [...list.videoEventIds, 'f' * 64];

      CuratedList adding(CuratedList baseline) => baseline.copyWith(
        videoEventIds: added,
        pendingRepublish: true,
        localEditDraft: CuratedListEditDraft(
          baseline: baseline,
          desired: baseline.copyWith(videoEventIds: added),
        ),
      );

      test('is true for items a published public list holds', () {
        expect(list.publiclyNames(list.videoEventIds, viewer: owner), isTrue);
        expect(
          list.publiclyNames([list.videoEventIds.last], viewer: reader),
          isTrue,
        );
      });

      test('is true for a list by someone else that an older app stored '
          'without its event', () {
        expect(
          neverPublished.publiclyNames(list.videoEventIds, viewer: reader),
          isTrue,
        );
      });

      test('is false for a list of the viewer that was never published', () {
        expect(
          neverPublished.publiclyNames(list.videoEventIds, viewer: owner),
          isFalse,
        );
      });

      test('is false for a list without its event while it is unknown whose '
          'it is', () {
        expect(
          neverPublished.publiclyNames(list.videoEventIds, viewer: null),
          isFalse,
        );
        expect(
          createSubject(
            pubkey: null,
          ).publiclyNames(list.videoEventIds, viewer: owner),
          isFalse,
        );
      });

      test('stays true for what a removal that waits to sync leaves', () {
        final left = [list.videoEventIds.first];
        final shortened = list.copyWith(
          videoEventIds: left,
          localEditDraft: CuratedListEditDraft(
            baseline: list,
            desired: list.copyWith(videoEventIds: left),
          ),
        );

        expect(shortened.publiclyNames(left, viewer: owner), isTrue);
      });

      test('is false for an item whose addition waits to sync', () {
        final extended = adding(list);

        expect(
          extended.publiclyNames(list.videoEventIds, viewer: owner),
          isTrue,
        );
        expect(extended.publiclyNames(added, viewer: owner), isFalse);
      });

      test('is false while it is unknown which items were sent', () {
        final unsent = list.copyWith(
          videoEventIds: added,
          pendingRepublish: true,
        );

        expect(unsent.publiclyNames(added, viewer: owner), isFalse);
        expect(adding(unsent).publiclyNames(added, viewer: owner), isFalse);
      });

      test('is false for an edited list that was never published', () {
        expect(
          adding(
            neverPublished,
          ).publiclyNames(list.videoEventIds, viewer: owner),
          isFalse,
        );
      });

      test('is false for a private list', () {
        expect(
          private.publiclyNames(list.videoEventIds, viewer: owner),
          isFalse,
        );
      });

      test('is false while a change to private waits to sync', () {
        final waiting = list.copyWith(
          localEditDraft: CuratedListEditDraft(
            baseline: list,
            desired: private,
          ),
        );

        expect(waiting.isPublic, isTrue);
        expect(
          waiting.publiclyNames(list.videoEventIds, viewer: owner),
          isFalse,
        );
      });

      test('is false while either the stored or the published version is '
          'private', () {
        CuratedListEditDraft editOf(CuratedList published) =>
            CuratedListEditDraft(baseline: published, desired: list);

        expect(
          list
              .copyWith(localEditDraft: editOf(private))
              .publiclyNames(list.videoEventIds, viewer: owner),
          isFalse,
        );
        expect(
          private
              .copyWith(localEditDraft: editOf(list))
              .publiclyNames(list.videoEventIds, viewer: owner),
          isFalse,
        );
      });

      test('is false while a change to private waits to be saved here', () {
        final accepted = private.stageVisibilityFrom(
          list,
          stageProposal: true,
          relayAccepted: true,
        );

        expect(accepted.isPublic, isTrue);
        expect(
          accepted.publiclyNames(list.videoEventIds, viewer: owner),
          isFalse,
        );
      });

      test('is false while a version from another device waits for a '
          'choice', () {
        final conflicted = list.copyWith(hasRelayConflict: true);

        expect(
          conflicted.publiclyNames(list.videoEventIds, viewer: owner),
          isFalse,
        );
      });

      test('is false for an item the list does not hold', () {
        expect(list.publiclyNames(added, viewer: owner), isFalse);
      });
    });

    group('copyWith', () {
      test('returns same instance when no fields changed', () {
        final list = createSubject();
        expect(list.copyWith(), equals(list));
      });

      test('replaces name', () {
        final list = createSubject(name: 'Original');
        final copied = list.copyWith(name: 'Updated');
        expect(copied.name, equals('Updated'));
        expect(copied.id, equals(list.id));
      });

      test('replaces videoEventIds', () {
        final list = createSubject();
        final newIds = ['new-id-1', 'new-id-2'];
        final copied = list.copyWith(videoEventIds: newIds);
        expect(copied.videoEventIds, equals(newIds));
        expect(copied.name, equals(list.name));
      });

      test('replaces playOrder', () {
        final list = createSubject();
        final copied = list.copyWith(playOrder: PlayOrder.shuffle);
        expect(copied.playOrder, equals(PlayOrder.shuffle));
      });

      test('replaces updatedAt', () {
        final list = createSubject();
        final copied = list.copyWith(updatedAt: later);
        expect(copied.updatedAt, equals(later));
        expect(copied.createdAt, equals(list.createdAt));
      });

      test('clears imageUrl and thumbnailEventId only when asked', () {
        final list = createSubject(
          imageUrl: 'https://a.b/c.jpg',
        ).copyWith(thumbnailEventId: 'thumb');

        expect(list.copyWith(name: 'Renamed').imageUrl, 'https://a.b/c.jpg');
        expect(list.copyWith(name: 'Renamed').thumbnailEventId, 'thumb');
        final cleared = list.copyWith(
          clearImageUrl: true,
          clearThumbnailEventId: true,
        );
        expect(cleared.imageUrl, isNull);
        expect(cleared.thumbnailEventId, isNull);
      });

      test('keeps nostrEventId when it is not passed', () {
        final list = createSubject(nostrEventId: 'event-123');
        expect(
          list.copyWith(name: 'Renamed').nostrEventId,
          equals('event-123'),
        );
      });

      test('nulls description when clearDescription is set', () {
        final list = createSubject(description: 'Original');
        final copied = list.copyWith(clearDescription: true);
        expect(copied.description, isNull);
        expect(copied.name, equals(list.name));
      });

      test('nulls nostrEventId when clearNostrEventId is set', () {
        final list = createSubject(nostrEventId: 'event-123');
        final copied = list.copyWith(clearNostrEventId: true);
        expect(copied.nostrEventId, isNull);
        expect(copied.name, equals(list.name));
      });

      test('replaces pendingRepublish', () {
        final list = createSubject();
        final copied = list.copyWith(pendingRepublish: true);
        expect(copied.pendingRepublish, isTrue);
        expect(copied.name, equals(list.name));
      });

      test('drops preview videos when the previews they came from change', () {
        final video = VideoEvent(
          id: 'a' * 64,
          pubkey: 'd' * 64,
          createdAt: 1750000000,
          content: '',
          timestamp: now,
        );
        final list = createSubject().copyWith(thumbnailVideos: [video]);

        expect(list, isNot(createSubject()));
        expect(list.copyWith(name: 'Renamed').thumbnailVideos, [video]);
        expect(list.copyWith(thumbnailUrls: const []).thumbnailVideos, isEmpty);
        expect(list.copyWith(videoEventIds: const []).thumbnailVideos, isEmpty);
      });
    });

    group('toJson', () {
      test('serializes all fields', () {
        final list = createSubject(
          nostrEventId: 'event-123',
          pendingRepublish: true,
          imageUrl: 'https://example.com/image.jpg',
          thumbnailEventId: 'thumb-456',
          isCollaborative: true,
          allowedCollaborators: ['collab-pubkey'],
          playOrder: PlayOrder.shuffle,
        );
        final json = list.toJson();

        expect(json['id'], equals('test-list-id'));
        expect(json['name'], equals('Test List'));
        expect(json['pubkey'], equals(list.pubkey));
        expect(json['description'], equals('A test list'));
        expect(json['imageUrl'], equals('https://example.com/image.jpg'));
        expect(json['videoEventIds'], hasLength(2));
        expect(json['isPublic'], isTrue);
        expect(json['nostrEventId'], equals('event-123'));
        expect(json['pendingRepublish'], isTrue);
        expect(json['tags'], equals(['test']));
        expect(json['isCollaborative'], isTrue);
        expect(json['allowedCollaborators'], equals(['collab-pubkey']));
        expect(json['thumbnailEventId'], equals('thumb-456'));
        expect(json['playOrder'], equals('shuffle'));
      });

      test('serializes DateTime as ISO 8601', () {
        final list = createSubject();
        final json = list.toJson();
        expect(json['createdAt'], equals(now.toIso8601String()));
        expect(json['updatedAt'], equals(now.toIso8601String()));
      });
    });

    group('fromJson', () {
      test('deserializes all fields', () {
        final original = createSubject(
          nostrEventId: 'event-123',
          imageUrl: 'https://example.com/image.jpg',
          isCollaborative: true,
          playOrder: PlayOrder.reverse,
        );
        final json = original.toJson();
        final deserialized = CuratedList.fromJson(json);

        expect(deserialized, equals(original));
      });

      test('handles missing optional fields with defaults', () {
        final json = <String, dynamic>{
          'id': 'minimal',
          'name': 'Minimal List',
          'createdAt': now.toIso8601String(),
          'updatedAt': now.toIso8601String(),
        };
        final list = CuratedList.fromJson(json);

        expect(list.id, equals('minimal'));
        expect(list.videoEventIds, isEmpty);
        expect(list.isPublic, isTrue);
        expect(list.pendingRepublish, isFalse);
        expect(list.isCollaborative, isFalse);
        expect(list.tags, isEmpty);
        expect(list.allowedCollaborators, isEmpty);
        expect(list.playOrder, equals(PlayOrder.chronological));
      });

      test('roundtrips through toJson/fromJson', () {
        final original = createSubject();
        final roundtripped = CuratedList.fromJson(original.toJson());
        expect(roundtripped, equals(original));
      });
    });

    group('preserved tags', () {
      const series = [
        ['series', 'true'],
        ['L', 'video.divine'],
      ];
      const sealed = [
        [
          'p',
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
        ],
      ];

      test('older JSON has none, and an empty set stays out of JSON', () {
        final json = createSubject().toJson();

        expect(json.containsKey('preservedTags'), isFalse);
        expect(json.containsKey('preservedPrivateTags'), isFalse);
        final list = CuratedList.fromJson(json);
        expect(list.preservedTags, isEmpty);
        expect(list.preservedPrivateTags, isEmpty);
      });

      test('survive encoded JSON, copies and equality', () {
        final list = createSubject().copyWith(
          preservedTags: series,
          preservedPrivateTags: sealed,
        );

        final stored = CuratedList.fromJson(
          jsonDecode(jsonEncode(list.toJson())) as Map<String, dynamic>,
        );

        expect(stored.preservedTags, series);
        expect(stored.preservedPrivateTags, sealed);
        expect(stored, equals(list));
        expect(stored.copyWith(name: 'Renamed').preservedTags, series);
        expect(
          stored,
          isNot(equals(stored.copyWith(preservedPrivateTags: const []))),
        );
        expect(
          stored,
          isNot(equals(stored.copyWith(preservedTags: const []))),
        );
      });

      test('an edit draft keeps them in both snapshots', () {
        final list = createSubject().copyWith(preservedTags: series);
        final draft = CuratedListEditDraft(
          baseline: list,
          desired: list.copyWith(name: 'Renamed'),
        );

        final stored = CuratedListEditDraft.fromJson(
          jsonDecode(jsonEncode(draft.toJson())) as Map<String, dynamic>,
        );

        expect(stored.baseline.preservedTags, series);
        expect(stored.desired.preservedTags, series);
      });

      test('isSeries reads the series marker on either side', () {
        expect(createSubject().isSeries, isFalse);
        expect(
          createSubject().copyWith(preservedTags: series).isSeries,
          isTrue,
        );
        expect(
          createSubject()
              .copyWith(
                preservedPrivateTags: const [
                  ['series', 'true'],
                ],
              )
              .isSeries,
          isTrue,
        );
        expect(
          createSubject()
              .copyWith(
                preservedTags: const [
                  ['series', 'false'],
                  ['series'],
                ],
              )
              .isSeries,
          isFalse,
        );
      });

      test('seriesEpisodes keeps the author short videos in order', () {
        final author = 'a' * 64;
        final first = '34236:$author:first';
        final second = '34236:$author:second';

        final list = createSubject(
          pubkey: author,
          videoEventIds: [
            second,
            'b' * 64,
            '34236:${'d' * 64}:someone-else',
            '34235:$author:long-video',
            '34236:$author:',
            first,
          ],
        );

        expect(list.seriesEpisodes, equals([second, first]));
        expect(
          createSubject(pubkey: null, videoEventIds: [first]).seriesEpisodes,
          isEmpty,
        );
      });

      test('episodeNumberOf counts only episodes, from 1', () {
        final author = 'a' * 64;
        final first = '34236:$author:first';
        final second = '34236:$author:second';
        final someoneElse = '34236:${'d' * 64}:someone-else';

        final list = createSubject(
          pubkey: author,
          videoEventIds: ['b' * 64, first, someoneElse, second],
        );

        expect(list.episodeNumberOf(first), equals(1));
        expect(list.episodeNumberOf(second), equals(2));
        expect(list.episodeNumberOf(someoneElse), isNull);
        expect(list.episodeNumberOf('b' * 64), isNull);
        expect(
          createSubject(
            pubkey: null,
            videoEventIds: [first],
          ).episodeNumberOf(first),
          isNull,
        );
      });
    });

    group('inPlayOrder', () {
      const stored = ['oldest', 'middle', 'newest'];

      for (final order in [PlayOrder.chronological, PlayOrder.reverse]) {
        test('puts the video added last first for ${order.value}', () {
          final list = createSubject(playOrder: order, videoEventIds: stored);

          expect(
            list.inPlayOrder(list.videoEventIds),
            equals(['newest', 'middle', 'oldest']),
          );
          expect(list.videoEventIds, equals(stored));
        });
      }

      test('keeps an order arranged by hand', () {
        final list = createSubject(playOrder: PlayOrder.manual);

        expect(list.inPlayOrder(stored), equals(stored));
      });

      test('keeps every video when shuffled', () {
        final list = createSubject(playOrder: PlayOrder.shuffle);

        expect(list.inPlayOrder(stored), unorderedEquals(stored));
      });

      test('starts a series at its first episode in any play order', () {
        for (final order in PlayOrder.values) {
          final series = createSubject(playOrder: order).copyWith(
            preservedTags: const [
              ['series', 'true'],
            ],
          );

          expect(series.inPlayOrder(stored), equals(stored));
        }
      });
    });

    group('coverEpisode', () {
      final author = 'a' * 64;
      final first = '34236:$author:first';
      final second = '34236:$author:second';

      CuratedList series({
        String? chosen,
        List<String>? episodes,
        List<List<String>> tags = const [
          ['series', 'true'],
        ],
      }) => createSubject(
        pubkey: author,
        videoEventIds: episodes ?? [first, second],
        thumbnailEventId: chosen,
      ).copyWith(preservedTags: tags);

      test('is the first episode until the creator chooses one', () {
        expect(series().hasChosenCover, isFalse);
        expect(series().coverEpisode, equals(first));
      });

      test('is the chosen episode, wherever it moves in the series', () {
        final list = series(chosen: second);

        expect(list.hasChosenCover, isTrue);
        expect(list.coverEpisode, equals(second));
        expect(
          series(chosen: second, episodes: [second, first]).coverEpisode,
          equals(second),
        );
      });

      test('goes back to the first one when the chosen one leaves', () {
        final list = series(chosen: second, episodes: [first]);

        expect(list.hasChosenCover, isTrue);
        expect(list.coverEpisode, equals(first));
      });

      test('ignores a thumbnail that names no episode by the author', () {
        expect(series(chosen: 'b' * 64).hasChosenCover, isFalse);
        expect(
          series(chosen: '34236:${'d' * 64}:other').hasChosenCover,
          isFalse,
        );
        expect(
          series(chosen: second, tags: const []).hasChosenCover,
          isFalse,
        );
      });

      test('is null without episodes', () {
        expect(series(episodes: const []).coverEpisode, isNull);
      });

      group('withoutLapsedCover', () {
        const image = 'https://media.example/second.jpg';

        test('keeps a public series cover it still holds', () {
          final list = series(chosen: second).copyWith(imageUrl: image);

          expect(list.withoutLapsedCover(), same(list));
        });

        test('drops the cover of a private series', () {
          final list = series(
            chosen: second,
          ).copyWith(imageUrl: image, isPublic: false);

          final dropped = list.withoutLapsedCover();

          expect(dropped.thumbnailEventId, isNull);
          expect(dropped.imageUrl, isNull);
          expect(dropped.videoEventIds, equals(list.videoEventIds));
        });

        test('drops a cover whose episode left the series', () {
          final list = series(
            chosen: second,
            episodes: [first],
          ).copyWith(imageUrl: image);

          final dropped = list.withoutLapsedCover();

          expect(dropped.thumbnailEventId, isNull);
          expect(dropped.imageUrl, isNull);
        });

        test('keeps the image and thumbnail of a list with no chosen '
            'cover', () {
          final list = series(
            chosen: 'b' * 64,
            tags: const [],
          ).copyWith(imageUrl: image, isPublic: false);

          expect(list.withoutLapsedCover(), same(list));
        });
      });
    });

    group('generated description', () {
      test('keeps a private description in an older cache row', () {
        const own = 'Curated video list: Road trip';
        final json = createSubject(isPublic: false).toJson()
          ..['description'] = own;
        expect(CuratedList.fromJson(json).description, own);
      });

      test('an unpublished list keeps text from an older app', () {
        const own = 'Curated video list: short films';
        final row = createSubject().toJson()..['description'] = own;
        expect(CuratedList.fromJson(row).description, own);
      });

      test('drops public filler when it carries an older name', () {
        final json = createSubject(nostrEventId: 'a' * 64).toJson()
          ..['description'] = 'Curated video list: Old name';
        expect(CuratedList.fromJson(json).description, isNull);
      });

      test('keeps private and explicitly edited legacy draft text', () {
        const text = 'Curated video list: Old name';
        final row = createSubject(nostrEventId: 'a' * 64).toJson()
          ..['description'] = text;
        for (final baseline in [
          {...row, 'isPublic': false},
          {...row, 'description': 'Original'},
          {...row, 'explicitDescription': true},
        ]) {
          final restored = CuratedList.fromJson({
            ...row,
            'pendingRepublish': true,
            'localEditDraft': {
              'version': 1,
              'baseline': baseline,
              'desired': row,
            },
          });
          expect(restored.description, text);
          expect(restored.unresolvedDescription, isNull);
          expect(restored.localEditDraft!.desired.description, text);
        }
      });

      test('keeps unchanged legacy draft text unresolved across restarts', () {
        const text = 'Curated video list: Old name';
        final baseline = createSubject(nostrEventId: 'a' * 64).toJson()
          ..['description'] = text;
        final desired = {...baseline, 'name': 'New name'};
        final restored = CuratedList.fromJson({
          ...desired,
          'pendingRepublish': true,
          'localEditDraft': {
            'version': 1,
            'baseline': baseline,
            'desired': desired,
          },
        });
        expect(restored.description, isNull);
        expect(restored.unresolvedDescription, text);
        expect(restored.toJson(), isNot(contains('explicitDescription')));
        final reloaded = CuratedList.fromJson(restored.toJson());
        expect(reloaded, restored);
        expect(reloaded.localEditDraft!.baseline.unresolvedDescription, text);
        expect(reloaded.localEditDraft!.desired.unresolvedDescription, text);
      });

      test('a pending rename without draft snapshots cannot prove intent', () {
        const text = 'Curated video list: Old name';
        final row = createSubject(
          pendingRepublish: true,
          nostrEventId: 'a' * 64,
        ).toJson()..['description'] = text;
        final restored = CuratedList.fromJson(row);
        expect(restored.description, isNull);
        expect(restored.unresolvedDescription, text);
        expect(restored.toJson(), isNot(contains('explicitDescription')));
        expect(CuratedList.fromJson(restored.toJson()), restored);

        for (final known in [
          {...row, 'explicitDescription': true},
          {...row, 'isPublic': false},
          {...row, 'nostrEventId': null},
        ]) {
          final list = CuratedList.fromJson(known);
          expect(list.description, text);
          expect(list.unresolvedDescription, isNull);
        }
      });

      test('preserves ambiguous text only until an explicit edit', () {
        const text = 'Curated video list: Old name';
        final oldRow = createSubject(nostrEventId: 'a' * 64).toJson()
          ..['description'] = text;
        final cached = CuratedList.fromJson(oldRow);
        final renamed = cached.copyWith(name: 'New name');
        final restored = CuratedList.fromJson(renamed.toJson());
        expect(restored.description, isNull);
        expect(restored.unresolvedDescription, text);
        for (final edit in [
          restored.copyWith(clearDescription: true),
          restored.copyWith(description: text),
        ]) {
          final reloaded = CuratedList.fromJson({
            ...renamed.toJson(),
            ...edit.toJson(),
          });
          expect(reloaded.unresolvedDescription, isNull);
          expect(reloaded.description, edit.description);
        }
      });

      test('keeps an explicit edit matching the old placeholder', () {
        const own = 'Curated video list: Test List';
        final list = createSubject(
          description: null,
        ).copyWith(description: own);
        expect(list.description, own);
        expect(CuratedList.fromJson(list.toJson()).description, own);
      });

      test('drops the filler a cached list was saved with', () {
        final json = createSubject(nostrEventId: 'a' * 64).toJson()
          ..['description'] = 'Curated video list: Test List';

        expect(CuratedList.fromJson(json).description, isNull);
      });

      test('keeps a multi-line description that starts like the filler', () {
        const own = 'Curated video list: road trips\nShot on the coast';

        expect(createSubject(description: own).description, equals(own));
      });

      test('keeps a CR-delimited description that starts like the filler', () {
        const own = 'Curated video list: road trips\rShot on the coast';

        expect(createSubject(description: own).description, equals(own));
      });

      test('keeps a description written by the owner', () {
        expect(
          createSubject(description: 'Best of 2025').description,
          equals('Best of 2025'),
        );
      });
    });

    group('empty description', () {
      test('reads as no description from a cached list', () {
        final json = createSubject().toJson()..['description'] = '';

        expect(CuratedList.fromJson(json).description, isNull);
      });

      test('reads as no description when a copy sets it', () {
        final list = createSubject(
          description: 'Best of 2025',
        ).copyWith(description: '');

        expect(list.description, isNull);
      });
    });

    group('UTF-16 well-formedness', () {
      // The headless flutter_tester does not throw on a lone surrogate — only
      // the real engine does — so this asserts the model value rather than a
      // rendered widget.
      test('replaces lone surrogates in name and description', () {
        final list = createSubject(
          name: 'Skate${String.fromCharCode(0xD83D)} picks',
          description: 'best of${String.fromCharCode(0xDE00)} 2025',
        );

        expect(list.name, equals('Skate� picks'));
        expect(list.description, equals('best of� 2025'));
      });

      test('keeps well-formed name and description identical', () {
        const name = 'Skate \u{1F600} picks';

        expect(createSubject(name: name).name, same(name));
        expect(createSubject(description: null).description, isNull);
      });
    });
  });

  group(PlayOrder, () {
    group('value', () {
      test('serializes all enum values', () {
        expect(PlayOrder.chronological.value, equals('chronological'));
        expect(PlayOrder.reverse.value, equals('reverse'));
        expect(PlayOrder.manual.value, equals('manual'));
        expect(PlayOrder.shuffle.value, equals('shuffle'));
      });
    });

    group('fromString', () {
      test('deserializes all enum values', () {
        expect(
          PlayOrderExtension.fromString('chronological'),
          equals(PlayOrder.chronological),
        );
        expect(
          PlayOrderExtension.fromString('reverse'),
          equals(PlayOrder.reverse),
        );
        expect(
          PlayOrderExtension.fromString('manual'),
          equals(PlayOrder.manual),
        );
        expect(
          PlayOrderExtension.fromString('shuffle'),
          equals(PlayOrder.shuffle),
        );
      });

      test('defaults to chronological for unknown values', () {
        expect(
          PlayOrderExtension.fromString('unknown'),
          equals(PlayOrder.chronological),
        );
        expect(
          PlayOrderExtension.fromString(''),
          equals(PlayOrder.chronological),
        );
      });
    });

    test('roundtrips through value/fromString', () {
      for (final order in PlayOrder.values) {
        expect(PlayOrderExtension.fromString(order.value), equals(order));
      }
    });
  });
}
