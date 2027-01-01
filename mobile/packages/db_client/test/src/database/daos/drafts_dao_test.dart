// ABOUTME: Unit tests for DraftsDao - focused on isDraftFileReferenced
// ABOUTME: and basic CRUD operations.

import 'dart:convert';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DraftsDao dao;
  late String tempDbPath;

  setUp(() async {
    final tempDir = Directory.systemTemp.createTempSync('drafts_dao_test_');
    tempDbPath = '${tempDir.path}/test.db';

    database = AppDatabase.test(NativeDatabase(File(tempDbPath)));
    dao = database.draftsDao;
  });

  tearDown(() async {
    await database.close();
    final file = File(tempDbPath);
    if (file.existsSync()) {
      file.deleteSync();
    }
    final dir = Directory(tempDbPath).parent;
    if (dir.existsSync()) {
      dir.deleteSync(recursive: true);
    }
  });

  group(DraftsDao, () {
    group('isDraftFileReferenced', () {
      test('finds files in the draft-owned asset manifest', () async {
        await dao.saveDraftWithClips(
          id: 'manifest-draft',
          title: 'Manifest draft',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2026),
          lastModified: DateTime(2026),
          data: jsonEncode({
            draftOwnedFileBasenamesKey: ['detached.mp4', 'detached.jpg'],
          }),
          renderedFilePath: null,
          renderedThumbnailPath: null,
          customThumbnailPath: null,
          clipDataList: const [],
        );

        expect(await dao.isDraftFileReferenced('detached.mp4'), isTrue);
        expect(await dao.isDraftFileReferenced('detached.jpg'), isTrue);
        expect(await dao.isDraftFileReferenced('missing.mp4'), isFalse);
      });

      test('returns true when filename matches renderedFilePath', () async {
        await dao.upsertDraft(
          id: 'draft_1',
          title: 'Test',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2023, 11, 14),
          lastModified: DateTime(2023, 11, 14),
          renderedFilePath: 'rendered_video.mp4',
          renderedThumbnailPath: 'rendered_thumb.jpeg',
          data: '{}',
        );

        final result = await dao.isDraftFileReferenced('rendered_video.mp4');
        expect(result, isTrue);
      });

      test(
        'returns true when filename matches renderedThumbnailPath',
        () async {
          await dao.upsertDraft(
            id: 'draft_1',
            title: 'Test',
            description: '',
            publishStatus: 'draft',
            createdAt: DateTime(2023, 11, 14),
            lastModified: DateTime(2023, 11, 14),
            renderedFilePath: 'rendered_video.mp4',
            renderedThumbnailPath: 'rendered_thumb.jpeg',
            data: '{}',
          );

          final result = await dao.isDraftFileReferenced('rendered_thumb.jpeg');
          expect(result, isTrue);
        },
      );

      test('returns true when filename matches customThumbnailPath', () async {
        await dao.upsertDraft(
          id: 'draft_1',
          title: 'Test',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2023, 11, 14),
          lastModified: DateTime(2023, 11, 14),
          renderedFilePath: null,
          renderedThumbnailPath: null,
          customThumbnailPath: 'selected_cover.jpeg',
          data: '{}',
        );

        final result = await dao.isDraftFileReferenced('selected_cover.jpeg');
        expect(result, isTrue);
      });

      test('returns false when filename is not referenced', () async {
        await dao.upsertDraft(
          id: 'draft_1',
          title: 'Test',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2023, 11, 14),
          lastModified: DateTime(2023, 11, 14),
          renderedFilePath: 'rendered_video.mp4',
          renderedThumbnailPath: 'rendered_thumb.jpeg',
          data: '{}',
        );

        final result = await dao.isDraftFileReferenced('nonexistent.mp4');
        expect(result, isFalse);
      });

      test('returns false when no drafts exist', () async {
        final result = await dao.isDraftFileReferenced('anything.mp4');
        expect(result, isFalse);
      });

      test('returns false when renderedFilePath and '
          'renderedThumbnailPath are null', () async {
        await dao.upsertDraft(
          id: 'draft_null',
          title: 'Test',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2023, 11, 14),
          lastModified: DateTime(2023, 11, 14),
          renderedFilePath: null,
          renderedThumbnailPath: null,
          data: '{}',
        );

        final result = await dao.isDraftFileReferenced('something.mp4');
        expect(result, isFalse);
      });

      test('returns true when multiple drafts exist and '
          'one matches', () async {
        await dao.upsertDraft(
          id: 'draft_1',
          title: 'First',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2023, 11, 14),
          lastModified: DateTime(2023, 11, 14),
          renderedFilePath: 'video_a.mp4',
          renderedThumbnailPath: 'thumb_a.jpeg',
          data: '{}',
        );
        await dao.upsertDraft(
          id: 'draft_2',
          title: 'Second',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2023, 11, 15),
          lastModified: DateTime(2023, 11, 15),
          renderedFilePath: 'video_b.mp4',
          renderedThumbnailPath: 'thumb_b.jpeg',
          data: '{}',
        );

        expect(await dao.isDraftFileReferenced('video_b.mp4'), isTrue);
        expect(await dao.isDraftFileReferenced('video_c.mp4'), isFalse);
      });
    });

    group('referencedDraftFilenames', () {
      test('resolves indexed and manifest paths in a large batch', () async {
        await dao.saveDraftWithClips(
          id: 'draft_a',
          title: 'A',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2026),
          lastModified: DateTime(2026),
          renderedFilePath: 'render_a.mp4',
          renderedThumbnailPath: 'thumb_a.jpeg',
          customThumbnailPath: 'cover_a.jpeg',
          data: jsonEncode({
            draftOwnedFileBasenamesKey: ['layer_a.mp4'],
          }),
          clipDataList: const [],
        );
        await dao.saveDraftWithClips(
          id: 'draft_b',
          title: 'B',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2026),
          lastModified: DateTime(2026),
          renderedFilePath: null,
          renderedThumbnailPath: null,
          customThumbnailPath: null,
          data: jsonEncode({
            draftOwnedFileBasenamesKey: ['layer_b.jpg', 42],
          }),
          clipDataList: const [],
        );

        final referenced = await dao.referencedDraftFilenames({
          'render_a.mp4',
          'thumb_a.jpeg',
          'cover_a.jpeg',
          'layer_a.mp4',
          'layer_b.jpg',
          'orphan.mp4',
          for (var i = 0; i < 20000; i++) 'frame_$i.jpg',
        });

        expect(referenced, {
          'render_a.mp4',
          'thumb_a.jpeg',
          'cover_a.jpeg',
          'layer_a.mp4',
          'layer_b.jpg',
        });
      });

      test('returns an empty set for no filenames', () async {
        expect(await dao.referencedDraftFilenames(const {}), isEmpty);
      });

      test('skips a draft whose data is not valid JSON', () async {
        await dao.upsertDraft(
          id: 'draft_corrupt',
          title: 'Corrupt',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2026),
          lastModified: DateTime(2026),
          renderedFilePath: null,
          renderedThumbnailPath: null,
          data: '{not json',
        );

        expect(await dao.referencedDraftFilenames({'x.mp4'}), isEmpty);
      });

      test(
        "still reads other drafts' manifests next to a corrupt draft",
        () async {
          await dao.upsertDraft(
            id: 'draft_corrupt',
            title: 'Corrupt',
            description: '',
            publishStatus: 'draft',
            createdAt: DateTime(2026),
            lastModified: DateTime(2026),
            renderedFilePath: null,
            renderedThumbnailPath: null,
            data:
                '{"backgroundVideo": "backdrop.mp4", '
                '"$draftOwnedFileBasenamesKey": ["kept.mp4"',
          );
          await dao.upsertDraft(
            id: 'draft_valid',
            title: 'Valid',
            description: '',
            publishStatus: 'draft',
            createdAt: DateTime(2026),
            lastModified: DateTime(2026),
            renderedFilePath: null,
            renderedThumbnailPath: null,
            data: jsonEncode({
              draftOwnedFileBasenamesKey: ['kept.mp4'],
            }),
          );

          expect(await dao.referencedDraftFilenames({'kept.mp4'}), {
            'kept.mp4',
          });
        },
      );

      test('ignores a manifest that is not a list and a background video '
          'that is not a name', () async {
        final manifests = <Object>[
          'as_string.mp4',
          {'as_object': 'as_object.mp4'},
        ];
        for (final (index, manifest) in manifests.indexed) {
          await dao.upsertDraft(
            id: 'draft_$index',
            title: 'Draft $index',
            description: '',
            publishStatus: 'draft',
            createdAt: DateTime(2026),
            lastModified: DateTime(2026),
            renderedFilePath: null,
            renderedThumbnailPath: null,
            data: jsonEncode({
              draftOwnedFileBasenamesKey: manifest,
              'backgroundVideo': null,
            }),
          );
        }
        await dao.upsertDraft(
          id: 'draft_array',
          title: 'Top-level array',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2026),
          lastModified: DateTime(2026),
          renderedFilePath: null,
          renderedThumbnailPath: null,
          data: jsonEncode(['as_array.mp4']),
        );

        expect(
          await dao.referencedDraftFilenames({
            'as_string.mp4',
            'as_object.mp4',
            'as_array.mp4',
          }),
          isEmpty,
        );
      });

      // Drafts saved so far do not list this video in their manifest.
      test('finds the video behind a green screen on a layer, in every step '
          'of the history', () async {
        Map<String, Object> layer(String backgroundVideo) => {
          'meta': {
            'chromaKey': {'backgroundVideo': backgroundVideo},
          },
        };
        await dao.upsertDraft(
          id: 'draft_green_screen',
          title: 'Green screen',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2026),
          lastModified: DateTime(2026),
          renderedFilePath: null,
          renderedThumbnailPath: null,
          data: jsonEncode({
            'title': 'only_a_title.mp4',
            'editorStateHistory': {
              'history': [
                {
                  'layers': [layer('undone.mp4')],
                },
                {
                  'layers': [layer('/an/old/folder/shown.mp4')],
                },
              ],
            },
          }),
        );

        expect(
          await dao.referencedDraftFilenames({
            'undone.mp4',
            'shown.mp4',
            'only_a_title.mp4',
          }),
          {'undone.mp4', 'shown.mp4'},
        );
      });

      group('exceptOwnerPubkey', () {
        const departing =
            'aaaa1111aaaa1111aaaa1111aaaa1111'
            'aaaa1111aaaa1111aaaa1111aaaa1111';
        const staying =
            'bbbb2222bbbb2222bbbb2222bbbb2222'
            'bbbb2222bbbb2222bbbb2222bbbb2222';

        Future<void> insertDraft(String name, {String? ownerPubkey}) =>
            dao.upsertDraft(
              id: 'draft_$name',
              title: name,
              description: '',
              publishStatus: 'draft',
              createdAt: DateTime(2026),
              lastModified: DateTime(2026),
              renderedFilePath: '$name.mp4',
              renderedThumbnailPath: '$name.jpg',
              customThumbnailPath: '${name}_cover.jpg',
              data: jsonEncode({
                draftOwnedFileBasenamesKey: ['${name}_layer.mp4'],
                'backgroundVideo': '${name}_backdrop.mp4',
              }),
              ownerPubkey: ownerPubkey,
            );

        const everyFile = {
          'departing.mp4',
          'departing.jpg',
          'departing_cover.jpg',
          'departing_layer.mp4',
          'departing_backdrop.mp4',
          'staying.mp4',
          'staying.jpg',
          'staying_cover.jpg',
          'staying_layer.mp4',
          'staying_backdrop.mp4',
          'ownerless.mp4',
          'ownerless.jpg',
          'ownerless_cover.jpg',
          'ownerless_layer.mp4',
          'ownerless_backdrop.mp4',
        };

        setUp(() async {
          await insertDraft('departing', ownerPubkey: departing);
          await insertDraft('staying', ownerPubkey: staying);
          await insertDraft('ownerless');
        });

        test("ignores that account's drafts and no one else's", () async {
          expect(
            await dao.referencedDraftFilenames(
              everyFile,
              exceptOwnerPubkey: departing,
            ),
            {
              'staying.mp4',
              'staying.jpg',
              'staying_cover.jpg',
              'staying_layer.mp4',
              'staying_backdrop.mp4',
              'ownerless.mp4',
              'ownerless.jpg',
              'ownerless_cover.jpg',
              'ownerless_layer.mp4',
              'ownerless_backdrop.mp4',
            },
          );
        });

        test('counts every draft when no account is left out', () async {
          expect(await dao.referencedDraftFilenames(everyFile), everyFile);
        });
      });
    });

    group('ownerPubkey isolation', () {
      const pubkeyA =
          'aaaa1111aaaa1111aaaa1111aaaa1111'
          'aaaa1111aaaa1111aaaa1111aaaa1111';
      const pubkeyB =
          'bbbb2222bbbb2222bbbb2222bbbb2222'
          'bbbb2222bbbb2222bbbb2222bbbb2222';

      Future<void> insertDraft({
        required String id,
        String? ownerPubkey,
        String publishStatus = 'draft',
        DateTime? lastModified,
      }) async {
        await dao.upsertDraft(
          id: id,
          title: 'Draft $id',
          description: '',
          publishStatus: publishStatus,
          createdAt: DateTime(2023, 11, 14),
          lastModified: lastModified ?? DateTime(2023, 11, 14),
          renderedFilePath: 'rendered.mp4',
          renderedThumbnailPath: 'thumb.jpeg',
          data: '{}',
          ownerPubkey: ownerPubkey,
        );
      }

      test('upsertDraft stores ownerPubkey', () async {
        await insertDraft(id: 'draft_owned', ownerPubkey: pubkeyA);

        final draft = await dao.getDraftById('draft_owned');
        expect(draft, isNotNull);
        expect(draft!.ownerPubkey, equals(pubkeyA));
      });

      test('upsertDraft without ownerPubkey stores null', () async {
        await insertDraft(id: 'draft_legacy');

        final draft = await dao.getDraftById('draft_legacy');
        expect(draft, isNotNull);
        expect(draft!.ownerPubkey, isNull);
      });

      test('getAllDrafts returns only owned + legacy drafts', () async {
        await insertDraft(id: 'draft_a', ownerPubkey: pubkeyA);
        await insertDraft(id: 'draft_b', ownerPubkey: pubkeyB);
        await insertDraft(id: 'draft_legacy');

        final draftsA = await dao.getAllDrafts(ownerPubkey: pubkeyA);
        expect(draftsA, hasLength(2));
        final idsA = draftsA.map((d) => d.id).toSet();
        expect(idsA, containsAll(['draft_a', 'draft_legacy']));
        expect(idsA, isNot(contains('draft_b')));

        final draftsB = await dao.getAllDrafts(ownerPubkey: pubkeyB);
        expect(draftsB, hasLength(2));
        final idsB = draftsB.map((d) => d.id).toSet();
        expect(idsB, containsAll(['draft_b', 'draft_legacy']));
        expect(idsB, isNot(contains('draft_a')));
      });

      test('getDraftById returns only owned + legacy drafts', () async {
        await insertDraft(id: 'draft_a', ownerPubkey: pubkeyA);
        await insertDraft(id: 'draft_b', ownerPubkey: pubkeyB);
        await insertDraft(id: 'draft_legacy');

        expect(
          await dao.getDraftById('draft_a', ownerPubkey: pubkeyA),
          isNotNull,
        );
        expect(
          await dao.getDraftById('draft_legacy', ownerPubkey: pubkeyA),
          isNotNull,
        );
        expect(await dao.getDraftById('draft_b', ownerPubkey: pubkeyA), isNull);
      });

      test('getDraftById without ownerPubkey reads across accounts', () async {
        await insertDraft(id: 'draft_b', ownerPubkey: pubkeyB);

        final draft = await dao.getDraftById('draft_b');
        expect(draft, isNotNull);
        expect(draft!.ownerPubkey, equals(pubkeyB));
      });

      test('getAllDrafts without ownerPubkey returns all drafts', () async {
        await insertDraft(id: 'draft_a', ownerPubkey: pubkeyA);
        await insertDraft(id: 'draft_b', ownerPubkey: pubkeyB);
        await insertDraft(id: 'draft_legacy');

        final all = await dao.getAllDrafts();
        expect(all, hasLength(3));
      });

      test('getDraftsByStatus filters by owner', () async {
        await insertDraft(
          id: 'draft_a',
          ownerPubkey: pubkeyA,
          publishStatus: 'published',
        );
        await insertDraft(
          id: 'draft_b',
          ownerPubkey: pubkeyB,
          publishStatus: 'published',
        );
        await insertDraft(id: 'draft_legacy', publishStatus: 'published');

        final published = await dao.getDraftsByStatus(
          'published',
          ownerPubkey: pubkeyA,
        );
        expect(published, hasLength(2));
        final ids = published.map((d) => d.id).toSet();
        expect(ids, containsAll(['draft_a', 'draft_legacy']));
        expect(ids, isNot(contains('draft_b')));
      });

      test('watchAllDrafts filters by ownerPubkey', () async {
        await insertDraft(id: 'draft_a', ownerPubkey: pubkeyA);
        await insertDraft(id: 'draft_b', ownerPubkey: pubkeyB);
        await insertDraft(id: 'draft_legacy');

        final stream = dao.watchAllDrafts(ownerPubkey: pubkeyA);
        final results = await stream.first;

        expect(results, hasLength(2));
        final ids = results.map((d) => d.id).toSet();
        expect(ids, containsAll(['draft_a', 'draft_legacy']));
        expect(ids, isNot(contains('draft_b')));
      });

      test('watchDraftsByStatus filters by ownerPubkey', () async {
        await insertDraft(id: 'draft_a', ownerPubkey: pubkeyA);
        await insertDraft(id: 'draft_b', ownerPubkey: pubkeyB);
        await insertDraft(id: 'draft_legacy');

        final stream = dao.watchDraftsByStatus('draft', ownerPubkey: pubkeyA);
        final results = await stream.first;

        expect(results, hasLength(2));
        final ids = results.map((d) => d.id).toSet();
        expect(ids, containsAll(['draft_a', 'draft_legacy']));
      });

      test('getCountByStatus filters by owner', () async {
        await insertDraft(id: 'draft_a', ownerPubkey: pubkeyA);
        await insertDraft(id: 'draft_b', ownerPubkey: pubkeyB);
        await insertDraft(id: 'draft_legacy');

        final countA = await dao.getCountByStatus(
          'draft',
          ownerPubkey: pubkeyA,
        );
        expect(countA, equals(2));

        final countB = await dao.getCountByStatus(
          'draft',
          ownerPubkey: pubkeyB,
        );
        expect(countB, equals(2));
      });

      test('getCount filters by owner', () async {
        await insertDraft(id: 'draft_a', ownerPubkey: pubkeyA);
        await insertDraft(id: 'draft_b', ownerPubkey: pubkeyB);
        await insertDraft(id: 'draft_legacy');

        final countA = await dao.getCount(ownerPubkey: pubkeyA);
        expect(countA, equals(2));

        final countB = await dao.getCount(ownerPubkey: pubkeyB);
        expect(countB, equals(2));

        final countAll = await dao.getCount();
        expect(countAll, equals(3));
      });

      test('drafts of user A are invisible to user B', () async {
        await insertDraft(id: 'draft_a_only', ownerPubkey: pubkeyA);

        final draftsB = await dao.getAllDrafts(ownerPubkey: pubkeyB);
        expect(draftsB, isEmpty);
      });

      test('saveDraftWithClips stores ownerPubkey', () async {
        await dao.saveDraftWithClips(
          id: 'draft_txn',
          title: 'Transactional',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2023, 11, 14),
          lastModified: DateTime(2023, 11, 14),
          renderedFilePath: null,
          renderedThumbnailPath: null,
          customThumbnailPath: null,
          data: '{}',
          clipDataList: const [],
          ownerPubkey: pubkeyA,
        );

        final draft = await dao.getDraftById('draft_txn');
        expect(draft, isNotNull);
        expect(draft!.ownerPubkey, equals(pubkeyA));
      });
    });

    group('draft clip ownership', () {
      Future<void> saveDraftWithOneClip(
        String draftId, {
        String data = '{}',
        String publishStatus = 'draft',
      }) {
        return dao.saveDraftWithClips(
          id: draftId,
          title: 'D',
          description: '',
          publishStatus: publishStatus,
          createdAt: DateTime(2026),
          lastModified: DateTime(2026),
          renderedFilePath: null,
          renderedThumbnailPath: null,
          customThumbnailPath: null,
          data: data,
          clipDataList: [
            DraftClipData(
              id: 'c0',
              orderIndex: 0,
              durationMs: 1000,
              recordedAt: DateTime(2026),
              data: '{}',
              filePath: 'clip.mp4',
            ),
          ],
        );
      }

      const owner =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

      test('addToSeries claims a legacy draft and retains its clip', () async {
        await saveDraftWithOneClip('legacy');
        expect((await dao.getDraftSummaries()).single.canAddToSeries, isTrue);
        expect(
          await dao.addToSeries(
            ids: {'legacy'},
            ownerPubkey: owner,
            series: {'newName': 'Hiking'},
          ),
          isTrue,
        );
        final row = (await dao.getDraftById('legacy'))!;
        expect(row.ownerPubkey, owner);
        expect((await dao.getDraftSummaries()).single.seriesName, 'Hiking');
        expect(
          await database.clipsDao.getClipsByDraftId('legacy'),
          hasLength(1),
        );
      });

      test('addToSeries keeps the post time of a draft that has one', () async {
        const postTime = '2027-01-01T09:00:00.000Z';
        await saveDraftWithOneClip(
          'timed',
          data: jsonEncode({'scheduledAt': postTime}),
        );
        await saveDraftWithOneClip('untimed');
        final summaries = {
          for (final row in await dao.getDraftSummaries()) row.id: row,
        };
        expect(summaries['timed']!.canAddToSeries, isTrue);
        expect(summaries['timed']!.hasPostTime, isTrue);
        expect(summaries['untimed']!.hasPostTime, isFalse);

        expect(
          await dao.addToSeries(
            ids: {'timed'},
            ownerPubkey: owner,
            series: {'newName': 'Hiking'},
          ),
          isTrue,
        );

        final row = (await dao.getDraftById('timed'))!;
        final data = jsonDecode(row.data) as Map<String, dynamic>;
        expect(data['scheduledAt'], postTime);
        expect(data['series'], {'newName': 'Hiking'});
      });

      test(
        'addToSeries sets the hashtags given for a draft and keeps the rest',
        () async {
          await saveDraftWithOneClip(
            'tagged',
            data: jsonEncode({
              'hashtags': ['dinner'],
            }),
          );
          await saveDraftWithOneClip(
            'kept',
            data: jsonEncode({
              'hashtags': ['lunch'],
            }),
          );
          expect(
            await dao.addToSeries(
              ids: {'tagged', 'kept'},
              ownerPubkey: owner,
              series: {'newName': 'Kitchen'},
              edits: {
                'tagged': (
                  source: (await dao.getDraftById('tagged'))!.data,
                  tags: ['dinner', 'cooking'],
                ),
              },
            ),
            isTrue,
          );
          Future<Object?> hashtagsOf(String id) async =>
              (jsonDecode((await dao.getDraftById(id))!.data)
                  as Map<String, dynamic>)['hashtags'];
          expect(await hashtagsOf('tagged'), ['dinner', 'cooking']);
          expect(await hashtagsOf('kept'), ['lunch']);
          expect(
            (await dao.getDraftSummaries()).map((row) => row.seriesName),
            everyElement('Kitchen'),
          );
        },
      );

      test(
        'addToSeries refuses both drafts after an intervening edit',
        () async {
          const original = '{"hashtags":["travel"]}';
          const edit = '{"hashtags":["revised"]}';
          await saveDraftWithOneClip('first', data: original);
          await saveDraftWithOneClip('second', data: original);
          final before = (await dao.getDraftById('first'))!;
          expect(before.data, original);
          // Same timestamp and eligibility, different payload.
          await saveDraftWithOneClip('first', data: edit);

          expect(
            await dao.addToSeries(
              ids: {'first', 'second'},
              ownerPubkey: owner,
              series: {'coordinate': '30005:$owner:trip'},
              edits: {
                'first': (source: before.data, tags: ['travel', 'vanlife']),
                'second': (source: original, tags: ['travel', 'vanlife']),
              },
            ),
            isFalse,
          );
          expect((await dao.getDraftById('first'))!.data, edit);
          expect((await dao.getDraftById('second'))!.data, original);
        },
      );

      test(
        'addToSeries changes no draft when one in the batch is stale',
        () async {
          await saveDraftWithOneClip('fresh');
          await saveDraftWithOneClip(
            'taken',
            data: jsonEncode({
              'series': {'newName': 'Home'},
            }),
          );
          expect(
            await dao.addToSeries(
              ids: {'fresh', 'taken'},
              ownerPubkey: owner,
              series: {'newName': 'Hiking'},
            ),
            isFalse,
          );
          final fresh = (await dao.getDraftSummaries()).singleWhere(
            (row) => row.id == 'fresh',
          );
          expect(fresh.seriesName, isNull);
          expect(fresh.canAddToSeries, isTrue);
        },
      );

      // A publish copy outlives a failed upload, and a retry publishes the
      // copy and then deletes the source, so a choice saved on the source
      // would be lost without a word.
      for (final status in ['publishing', 'scheduled', 'failed']) {
        test(
          'addToSeries leaves a source alone while its copy is $status',
          () async {
            await saveDraftWithOneClip('src');
            await saveDraftWithOneClip(
              'copy',
              publishStatus: status,
              data: jsonEncode({'sourceDraftId': 'src'}),
            );
            final summaries = await dao.getDraftSummaries();
            expect(
              summaries.singleWhere((row) => row.id == 'src').canAddToSeries,
              isFalse,
            );
            expect(
              await dao.addToSeries(
                ids: {'src'},
                ownerPubkey: owner,
                series: {'newName': 'Hiking'},
              ),
              isFalse,
            );
          },
        );
      }

      for (final key in ['videoReplyContext', 'collabRoomId']) {
        test('addToSeries leaves a draft with $key alone', () async {
          await saveDraftWithOneClip('reply', data: jsonEncode({key: 'value'}));
          expect(
            (await dao.getDraftSummaries()).single.canAddToSeries,
            isFalse,
          );
          expect(
            await dao.addToSeries(
              ids: {'reply'},
              ownerPubkey: owner,
              series: {'newName': 'Hiking'},
            ),
            isFalse,
          );
        });
      }

      test('deleteDraft also deletes the draft clip rows', () async {
        await saveDraftWithOneClip('d1');
        expect(await database.clipsDao.getClipsByDraftId('d1'), isNotEmpty);

        await dao.deleteDraft('d1');

        // The FK cascade never fires (foreign_keys is off), so the rows must be
        // deleted explicitly — otherwise they keep the media referenced.
        expect(await database.clipsDao.getClipsByDraftId('d1'), isEmpty);
        expect(await dao.getDraftById('d1'), isNull);
      });

      test(
        'clearAll deletes draft clip rows but keeps library clips',
        () async {
          await saveDraftWithOneClip('d2');
          // A library clip has a NULL draftId and must survive clearAll.
          await database.clipsDao.upsertClip(
            id: 'lib_clip',
            orderIndex: 0,
            durationMs: 1000,
            recordedAt: DateTime(2026),
            data: '{}',
            filePath: 'lib.mp4',
            thumbnailPath: null,
          );

          await dao.clearAll();

          expect(await database.clipsDao.getClipsByDraftId('d2'), isEmpty);
          expect(await database.clipsDao.getClipById('lib_clip'), isNotNull);
        },
      );
    });

    group('deleteAllForUser', () {
      const pubkeyA =
          'aaaa1111aaaa1111aaaa1111aaaa1111'
          'aaaa1111aaaa1111aaaa1111aaaa1111';
      const pubkeyB =
          'bbbb2222bbbb2222bbbb2222bbbb2222'
          'bbbb2222bbbb2222bbbb2222bbbb2222';

      Future<void> insertDraft({
        required String id,
        String? ownerPubkey,
      }) async {
        await dao.upsertDraft(
          id: id,
          title: 'Draft $id',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2023, 11, 14),
          lastModified: DateTime(2023, 11, 14),
          renderedFilePath: null,
          renderedThumbnailPath: null,
          data: '{}',
          ownerPubkey: ownerPubkey,
        );
      }

      test('deletes all drafts for user', () async {
        await insertDraft(id: 'draft_a1', ownerPubkey: pubkeyA);
        await insertDraft(id: 'draft_a2', ownerPubkey: pubkeyA);

        final deleted = await dao.deleteAllForUser(pubkeyA);

        expect(deleted, equals(2));
        final remaining = await dao.getAllDrafts();
        expect(remaining, isEmpty);
      });

      test('does not delete drafts for other users', () async {
        await insertDraft(id: 'draft_a', ownerPubkey: pubkeyA);
        await insertDraft(id: 'draft_b', ownerPubkey: pubkeyB);

        await dao.deleteAllForUser(pubkeyA);

        final remaining = await dao.getAllDrafts();
        expect(remaining, hasLength(1));
        expect(remaining.first.id, equals('draft_b'));
      });

      test('does not delete legacy drafts with null ownerPubkey', () async {
        await insertDraft(id: 'draft_a', ownerPubkey: pubkeyA);
        await insertDraft(id: 'draft_legacy');

        await dao.deleteAllForUser(pubkeyA);

        final remaining = await dao.getAllDrafts();
        expect(remaining, hasLength(1));
        expect(remaining.first.id, equals('draft_legacy'));
      });

      test('returns 0 when no drafts exist', () async {
        final deleted = await dao.deleteAllForUser(pubkeyA);

        expect(deleted, equals(0));
      });
    });

    group('updatePublishStatus with requireScheduledPost', () {
      setUp(
        () => dao.upsertDraft(
          id: 'draft-1',
          title: '',
          description: '',
          publishStatus: 'publishing',
          createdAt: DateTime(2026),
          lastModified: DateTime(2026),
          data: '{}',
          renderedFilePath: null,
          renderedThumbnailPath: null,
        ),
      );

      Future<void> schedulePost(
        ScheduledPostStatus status, {
        String eventId = 'event-1',
        String draftId = 'draft-1',
      }) => database.scheduledPostsDao.enqueue(
        ScheduledPost(
          eventId: eventId,
          ownerPubkey: 'owner',
          draftId: draftId,
          kind: 34236,
          signedEventJson: '{}',
          publishAt: 1800000000,
          status: status,
          createdAt: DateTime.utc(2026),
        ),
      );

      Future<String?> markScheduled() async {
        final updated = await dao.updatePublishStatus(
          id: 'draft-1',
          publishStatus: 'scheduled',
          requireScheduledPost: true,
        );
        final status = (await dao.getDraftById('draft-1'))?.publishStatus;
        expect(updated, equals(status == 'scheduled'));
        return status;
      }

      for (final (postStatus, draftStatus) in [
        (ScheduledPostStatus.pendingSubmit, 'scheduled'),
        (ScheduledPostStatus.scheduled, 'scheduled'),
        (ScheduledPostStatus.failed, 'scheduled'),
        (ScheduledPostStatus.cancelled, 'publishing'),
        (ScheduledPostStatus.published, 'publishing'),
      ]) {
        test('leaves the draft $draftStatus '
            'beside a ${postStatus.name} post', () async {
          await schedulePost(postStatus);

          expect(await markScheduled(), equals(draftStatus));
        });
      }

      test('updates a draft whose post is being replaced', () async {
        await schedulePost(ScheduledPostStatus.cancelled);
        await schedulePost(
          ScheduledPostStatus.pendingSubmit,
          eventId: 'event-2',
        );

        expect(await markScheduled(), equals('scheduled'));
      });

      test('ignores the post of another draft', () async {
        await schedulePost(ScheduledPostStatus.scheduled, draftId: 'draft-2');

        expect(await markScheduled(), equals('publishing'));
      });
    });

    group('claimLegacyRows', () {
      const pubkeyA =
          'aaaa1111aaaa1111aaaa1111aaaa1111'
          'aaaa1111aaaa1111aaaa1111aaaa1111';
      const pubkeyB =
          'bbbb2222bbbb2222bbbb2222bbbb2222'
          'bbbb2222bbbb2222bbbb2222bbbb2222';
      const anonymousOwner = '__anonymous_offline_draft__';

      Future<void> insertDraft({
        required String id,
        String? ownerPubkey,
      }) async {
        await dao.upsertDraft(
          id: id,
          title: 'Draft $id',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2023, 11, 14),
          lastModified: DateTime(2023, 11, 14),
          renderedFilePath: null,
          renderedThumbnailPath: null,
          data: '{}',
          ownerPubkey: ownerPubkey,
        );
      }

      test('claims NULL-owner rows for the given pubkey', () async {
        await insertDraft(id: 'draft_legacy1');
        await insertDraft(id: 'draft_legacy2');

        final claimed = await dao.claimLegacyRows(pubkeyA);

        expect(claimed, equals(2));
        final all = await dao.getAllDrafts(ownerPubkey: pubkeyA);
        expect(all, hasLength(2));
        for (final draft in all) {
          expect(draft.ownerPubkey, equals(pubkeyA));
        }
      });

      test('does not modify already-owned rows', () async {
        await insertDraft(id: 'draft_b', ownerPubkey: pubkeyB);
        await insertDraft(id: 'draft_legacy');

        await dao.claimLegacyRows(pubkeyA);

        final draftB = await dao.getDraftById('draft_b');
        expect(draftB!.ownerPubkey, equals(pubkeyB));
      });

      test('claimed rows are no longer visible to other users', () async {
        await insertDraft(id: 'draft_legacy');

        await dao.claimLegacyRows(pubkeyA);

        final draftsB = await dao.getAllDrafts(ownerPubkey: pubkeyB);
        expect(draftsB, isEmpty);
      });

      test(
        'anonymous rows do not leak to signed-in owners before claim',
        () async {
          await insertDraft(id: 'draft_anonymous', ownerPubkey: anonymousOwner);

          final draftsB = await dao.getAllDrafts(ownerPubkey: pubkeyB);

          expect(draftsB, isEmpty);
        },
      );

      test('claims anonymous rows for the next signed-in owner', () async {
        await insertDraft(id: 'draft_anonymous', ownerPubkey: anonymousOwner);

        final claimed = await dao.claimLegacyRows(
          pubkeyA,
          sourceOwnerPubkey: anonymousOwner,
        );

        expect(claimed, equals(1));
        final draftsA = await dao.getAllDrafts(ownerPubkey: pubkeyA);
        expect(draftsA.map((draft) => draft.id), contains('draft_anonymous'));
        expect(draftsA.single.ownerPubkey, equals(pubkeyA));

        final draftsB = await dao.getAllDrafts(ownerPubkey: pubkeyB);
        expect(draftsB, isEmpty);
      });

      test('returns 0 when no legacy rows exist', () async {
        await insertDraft(id: 'draft_a', ownerPubkey: pubkeyA);

        final claimed = await dao.claimLegacyRows(pubkeyA);

        expect(claimed, equals(0));
      });
    });
  });
}
