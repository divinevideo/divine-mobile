// ABOUTME: Unit tests for ClipsDao with draft-scoped queries and ordering
// ABOUTME: operations. Tests upsertClip, getClipsByDraftId, deleteClip,
// ABOUTME: deleteClipsByDraftId, watchClipsByDraftId.

import 'dart:convert';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late ClipsDao dao;
  late DraftsDao draftsDao;
  late String tempDbPath;

  const testDraftId = 'draft_1700000000000';
  const testDraftId2 = 'draft_1700000001000';

  setUp(() async {
    final tempDir = Directory.systemTemp.createTempSync('clips_dao_test_');
    tempDbPath = '${tempDir.path}/test.db';

    database = AppDatabase.test(NativeDatabase(File(tempDbPath)));
    dao = database.clipsDao;
    draftsDao = database.draftsDao;

    // Insert parent drafts so foreign key constraints are satisfied
    await draftsDao.upsertDraft(
      id: testDraftId,
      title: 'Test Draft',
      description: 'A test draft',
      publishStatus: 'draft',
      createdAt: DateTime(2023, 11, 14),
      lastModified: DateTime(2023, 11, 14),
      renderedFilePath: 'test.mp4',
      renderedThumbnailPath: 'thumbnail.jpeg',
      data: '{}',
    );
    await draftsDao.upsertDraft(
      id: testDraftId2,
      title: 'Test Draft 2',
      description: 'Another test draft',
      publishStatus: 'draft',
      createdAt: DateTime(2023, 11, 15),
      lastModified: DateTime(2023, 11, 15),
      renderedFilePath: 'test.mp4',
      renderedThumbnailPath: 'thumbnail.jpeg',
      data: '{}',
    );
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

  group(ClipsDao, () {
    group('upsertClip', () {
      test('inserts new clip', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{"filePath":"video_1.mp4"}',
        );

        final results = await dao.getClipsByDraftId(testDraftId);
        expect(results, hasLength(1));
        expect(results.first.id, equals('clip_1'));
        expect(results.first.draftId, equals(testDraftId));
        expect(results.first.orderIndex, equals(0));
        expect(results.first.durationMs, equals(3000));
        expect(results.first.data, equals('{"filePath":"video_1.mp4"}'));
      });

      test('updates existing clip with same ID', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{"filePath":"video_1.mp4"}',
        );

        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 5000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{"filePath":"video_1_updated.mp4"}',
        );

        final results = await dao.getClipsByDraftId(testDraftId);
        expect(results, hasLength(1));
        expect(results.first.durationMs, equals(5000));
        expect(results.first.orderIndex, equals(1));
        expect(
          results.first.data,
          equals('{"filePath":"video_1_updated.mp4"}'),
        );
      });

      test('inserts multiple clips for different drafts', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_2',
          draftId: testDraftId2,
          orderIndex: 0,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final draft1Clips = await dao.getClipsByDraftId(testDraftId);
        final draft2Clips = await dao.getClipsByDraftId(testDraftId2);
        expect(draft1Clips, hasLength(1));
        expect(draft2Clips, hasLength(1));
      });
    });

    group('referencedFilenames', () {
      test(
        'checks indexed and JSON paths beyond SQLite’s SQL variable limit',
        () async {
          await dao.upsertClip(
            id: 'clip_frames',
            draftId: testDraftId,
            orderIndex: 0,
            durationMs: 3000,
            recordedAt: DateTime(2023, 11, 14, 10),
            filePath: 'indexed.mp4',
            thumbnailPath: null,
            data: '{"stopMotionFrames":[{"path":"frame_1001.jpg"}]}',
          );

          final filenames = {
            'indexed.mp4',
            for (var i = 0; i < 20000; i++) 'frame_$i.jpg',
          };

          final referenced = await dao.referencedFilenames(filenames);

          expect(referenced, {'indexed.mp4', 'frame_1001.jpg'});
        },
      );

      test('protects the files behind a baked green screen', () async {
        // Baking a green screen swaps `file_path` to the keyed render, so the
        // pre-key original and the background image are only reachable through
        // the JSON blob. Without them in the scan, the next draft save reaps
        // both: Remove stops working and a re-tune stacks a second key on
        // already-keyed pixels.
        await dao.upsertClip(
          id: 'clip_keyed',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'clip_keyed_chromakey_1.mp4',
          thumbnailPath: null,
          data:
              '{"chromaKeySourcePath":"pre_key.mp4",'
              '"chromaKey":{"backgroundImage":"chroma_bg_1.png"}}',
        );

        final referenced = await dao.referencedFilenames({
          'pre_key.mp4',
          'chroma_bg_1.png',
          'unrelated.mp4',
        });

        expect(referenced, {'pre_key.mp4', 'chroma_bg_1.png'});
      });

      test('protects the footage under a stabilized clip', () async {
        // Stabilizing swaps `file_path` to the steadied render, so the raw
        // footage is only reachable through the JSON blob. Reaped, turning
        // stabilization off fails for good.
        await dao.upsertClip(
          id: 'clip_steadied',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'clip_steadied_stabilized_1.mp4',
          thumbnailPath: null,
          data: '{"stabilization":{"rawSourcePath":"unsteady.mp4"}}',
        );

        final referenced = await dao.referencedFilenames({
          'unsteady.mp4',
          'unrelated.mp4',
        });

        expect(referenced, {'unsteady.mp4'});
      });

      test('protects the footage under a boomerang', () async {
        // A boomerang swaps `file_path` to the bounced render, so the footage
        // it was made from is only reachable through the JSON blob. Reaped,
        // turning the boomerang off fails for good.
        await dao.upsertClip(
          id: 'clip_bounced',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'clip_bounced_boomerang_1.mp4',
          thumbnailPath: null,
          data: '{"boomerang":{"boomerangSourcePath":"take.mp4"}}',
        );

        final referenced = await dao.referencedFilenames({
          'take.mp4',
          'unrelated.mp4',
        });

        expect(referenced, {'take.mp4'});
      });

      test('protects the backdrop video a chroma key plays', () async {
        // A video backdrop is another library clip's file. Deleting that clip
        // must not take the file away from a key that still renders it: a
        // recorded key waiting to bake, or a baked one that can be re-keyed.
        await dao.upsertClip(
          id: 'clip_backdrops',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'clip_backdrops.mp4',
          thumbnailPath: null,
          data:
              '{"captureChromaKey":{"backgroundVideo":"pending_backdrop.mp4"},'
              '"chromaKey":{"backgroundVideo":"baked_backdrop.mp4"}}',
        );

        final referenced = await dao.referencedFilenames({
          'pending_backdrop.mp4',
          'baked_backdrop.mp4',
          'unrelated.mp4',
        });

        expect(referenced, {'pending_backdrop.mp4', 'baked_backdrop.mp4'});
      });

      test("protects a dual-camera take's library picture", () async {
        // The composite is what the library card and the draft cover show.
        // `thumbnail_path` holds the main frame alone, so the JSON blob is
        // the only reference. Reaped, the card shows a blank tile for good.
        await dao.upsertClip(
          id: 'clip_dual',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'clip_dual.mp4',
          thumbnailPath: 'clip_dual.jpg',
          data:
              '{"secondaryCamera":{"clip":{"filePath":"clip_dual_second.mp4"},'
              '"compositeThumbnailPath":"clip_dual_composite.jpg"}}',
        );

        final referenced = await dao.referencedFilenames({
          'clip_dual_composite.jpg',
          'unrelated.jpg',
        });

        expect(referenced, {'clip_dual_composite.jpg'});
      });

      test('protects files listed in an array under a file key', () async {
        await dao.upsertClip(
          id: 'clip_retained',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'clip_retained.mp4',
          thumbnailPath: null,
          data:
              '{"transform":{"retainedSourcePaths":'
              '["/docs/old_take.mp4",["nested_take.mp4"]]}}',
        );

        final referenced = await dao.referencedFilenames({
          'old_take.mp4',
          'nested_take.mp4',
          'unrelated.mp4',
        });

        expect(referenced, {'old_take.mp4', 'nested_take.mp4'});
      });

      test('ignores file names stored under other keys', () async {
        await dao.upsertClip(
          id: 'clip_titled',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'clip_titled.mp4',
          thumbnailPath: null,
          data:
              '{"title":"titled.mp4","tags":["tagged.mp4"],'
              '"_filePath":"underscored.mp4"}',
        );
        await dao.upsertClip(
          id: 'clip_array',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'clip_array.mp4',
          thumbnailPath: null,
          data: '["top_level.mp4"]',
        );

        final referenced = await dao.referencedFilenames({
          'titled.mp4',
          'tagged.mp4',
          'underscored.mp4',
          'top_level.mp4',
        });

        expect(referenced, isEmpty);
      });

      test("still reads other clips' data next to a corrupt row", () async {
        await dao.upsertClip(
          id: 'clip_corrupt',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: null,
          thumbnailPath: null,
          data: '{"ghostFramePath":"kept_ghost.jpg"',
        );
        await dao.upsertClip(
          id: 'clip_valid',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: null,
          thumbnailPath: null,
          data: '{"ghostFramePath":"kept_ghost.jpg"}',
        );

        expect(await dao.referencedFilenames({'kept_ghost.jpg'}), {
          'kept_ghost.jpg',
        });
      });

      test('leaves out what only the trash holds when asked to', () async {
        Future<void> insertClip(String id, {required String still}) =>
            dao.upsertClip(
              id: id,
              orderIndex: 0,
              durationMs: 3000,
              recordedAt: DateTime(2023, 11, 14, 10),
              filePath: '$id.mp4',
              thumbnailPath: 'shared.jpg',
              data: '{"stopMotionFrames":[{"path":"$still"}]}',
            );
        await insertClip('trashed', still: 'trashed_still.jpg');
        await insertClip('kept', still: 'kept_still.jpg');
        await dao.softDeleteClip(id: 'trashed', deletedAt: DateTime(2026));
        const filenames = {
          'trashed.mp4',
          'trashed_still.jpg',
          'kept.mp4',
          'kept_still.jpg',
          'shared.jpg',
        };

        expect(await dao.referencedFilenames(filenames), equals(filenames));
        expect(
          await dao.referencedFilenames(filenames, includeTrashed: false),
          equals({'kept.mp4', 'kept_still.jpg', 'shared.jpg'}),
        );
      });

      group('exceptOwnerPubkey', () {
        const departing =
            'aaaa1111aaaa1111aaaa1111aaaa1111'
            'aaaa1111aaaa1111aaaa1111aaaa1111';
        const staying =
            'bbbb2222bbbb2222bbbb2222bbbb2222'
            'bbbb2222bbbb2222bbbb2222bbbb2222';

        Future<void> insertClip(
          String name, {
          String? ownerPubkey,
          String? draftId,
        }) => dao.upsertClip(
          id: 'clip_$name',
          draftId: draftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: '$name.mp4',
          thumbnailPath: '$name.jpg',
          data: '{"ghostFramePath":"${name}_ghost.jpg"}',
          ownerPubkey: ownerPubkey,
        );

        const everyFile = {
          'departing.mp4',
          'departing.jpg',
          'departing_ghost.jpg',
          'staying.mp4',
          'staying.jpg',
          'staying_ghost.jpg',
          'ownerless.mp4',
          'ownerless.jpg',
          'ownerless_ghost.jpg',
        };

        setUp(() async {
          await insertClip('departing', ownerPubkey: departing);
          await insertClip('staying', ownerPubkey: staying);
          await insertClip('ownerless');
        });

        test("ignores that account's rows and no one else's", () async {
          expect(
            await dao.referencedFilenames(
              everyFile,
              exceptOwnerPubkey: departing,
            ),
            {
              'staying.mp4',
              'staying.jpg',
              'staying_ghost.jpg',
              'ownerless.mp4',
              'ownerless.jpg',
              'ownerless_ghost.jpg',
            },
          );
        });

        test('counts every row when no account is left out', () async {
          expect(await dao.referencedFilenames(everyFile), everyFile);
        });

        test('keeps a file that another account also uses', () async {
          await dao.upsertClip(
            id: 'clip_shared_departing',
            orderIndex: 0,
            durationMs: 3000,
            recordedAt: DateTime(2023, 11, 14, 10),
            filePath: 'shared.mp4',
            thumbnailPath: null,
            data: '{"ghostFramePath":"shared_ghost.jpg"}',
            ownerPubkey: departing,
          );
          await dao.upsertClip(
            id: 'clip_shared_staying',
            orderIndex: 0,
            durationMs: 3000,
            recordedAt: DateTime(2023, 11, 14, 10),
            filePath: 'shared.mp4',
            thumbnailPath: null,
            data: '{"ghostFramePath":"shared_ghost.jpg"}',
            ownerPubkey: staying,
          );

          expect(
            await dao.referencedFilenames({
              'shared.mp4',
              'shared_ghost.jpg',
              'departing.mp4',
            }, exceptOwnerPubkey: departing),
            {'shared.mp4', 'shared_ghost.jpg'},
          );
        });

        test("keeps that account's clips in a draft it does not own", () async {
          // Sign-in gives ownerless drafts and clips to the account in two
          // steps, so a draft and its clips can end up with different owners.
          for (final (name, draftOwner) in [
            ('own', departing),
            ('other', staying),
            ('nobody', null),
          ]) {
            await draftsDao.upsertDraft(
              id: 'draft_$name',
              title: '',
              description: '',
              publishStatus: 'draft',
              createdAt: DateTime(2023, 11, 14),
              lastModified: DateTime(2023, 11, 14),
              renderedFilePath: null,
              renderedThumbnailPath: null,
              data: '{}',
              ownerPubkey: draftOwner,
            );
            await insertClip(
              name,
              ownerPubkey: departing,
              draftId: 'draft_$name',
            );
          }

          expect(
            await dao.referencedFilenames({
              'own.mp4',
              'own.jpg',
              'own_ghost.jpg',
              'other.mp4',
              'other.jpg',
              'other_ghost.jpg',
              'nobody.mp4',
              'nobody.jpg',
              'nobody_ghost.jpg',
            }, exceptOwnerPubkey: departing),
            {
              'other.mp4',
              'other.jpg',
              'other_ghost.jpg',
              'nobody.mp4',
              'nobody.jpg',
              'nobody_ghost.jpg',
            },
          );
        });
      });
    });

    group('getClipsByDraftId', () {
      test('returns clips sorted by orderIndex ascending', () async {
        await dao.upsertClip(
          id: 'clip_c',
          draftId: testDraftId,
          orderIndex: 2,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_a',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 2000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_b',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 12),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final results = await dao.getClipsByDraftId(testDraftId);
        expect(results[0].id, equals('clip_a'));
        expect(results[1].id, equals('clip_b'));
        expect(results[2].id, equals('clip_c'));
      });

      test('returns empty list for non-existent draft', () async {
        final results = await dao.getClipsByDraftId('nonexistent');
        expect(results, isEmpty);
      });

      test('does not return clips from other drafts', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_2',
          draftId: testDraftId2,
          orderIndex: 0,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final results = await dao.getClipsByDraftId(testDraftId);
        expect(results, hasLength(1));
        expect(results.first.id, equals('clip_1'));
      });
    });

    group('getClipById', () {
      test('returns clip when found', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{"filePath":"video.mp4"}',
        );

        final result = await dao.getClipById('clip_1');
        expect(result, isNotNull);
        expect(result!.id, equals('clip_1'));
        expect(result.data, equals('{"filePath":"video.mp4"}'));
      });

      test('returns null for non-existent clip', () async {
        final result = await dao.getClipById('nonexistent');
        expect(result, isNull);
      });
    });

    group('getAllClips', () {
      test('returns all clips sorted by recordedAt descending', () async {
        await dao.upsertClip(
          id: 'clip_old',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_new',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 12),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_mid',
          draftId: testDraftId2,
          orderIndex: 0,
          durationMs: 5000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final results = await dao.getAllClips();
        expect(results, hasLength(3));
        expect(results[0].id, equals('clip_new'));
        expect(results[1].id, equals('clip_mid'));
        expect(results[2].id, equals('clip_old'));
      });

      test('respects limit parameter', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_2',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_3',
          draftId: testDraftId,
          orderIndex: 2,
          durationMs: 5000,
          recordedAt: DateTime(2023, 11, 14, 12),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final results = await dao.getAllClips(limit: 2);
        expect(results, hasLength(2));
      });

      test('returns empty list when no clips exist', () async {
        final results = await dao.getAllClips();
        expect(results, isEmpty);
      });

      test('excludes trashed clips by default', () async {
        await dao.upsertClip(
          id: 'clip_active',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'active.mp4',
          thumbnailPath: 'active.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_trashed',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'trashed.mp4',
          thumbnailPath: 'trashed.jpeg',
          data: '{}',
        );
        await dao.softDeleteClip(
          id: 'clip_trashed',
          deletedAt: DateTime(2023, 11, 15),
        );

        final results = await dao.getAllClips();
        expect(results, hasLength(1));
        expect(results.single.id, equals('clip_active'));
      });

      test('includes trashed clips when includeTrashed is true', () async {
        await dao.upsertClip(
          id: 'clip_active',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'active.mp4',
          thumbnailPath: 'active.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_trashed',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'trashed.mp4',
          thumbnailPath: 'trashed.jpeg',
          data: '{}',
        );
        await dao.softDeleteClip(
          id: 'clip_trashed',
          deletedAt: DateTime(2023, 11, 15),
        );

        final results = await dao.getAllClips(includeTrashed: true);
        expect(
          results.map((c) => c.id),
          containsAll(<String>['clip_active', 'clip_trashed']),
        );
      });
    });

    group('getClipsWithGhostFrames', () {
      Future<void> insertClip({
        required String id,
        required String data,
        String? draftId,
      }) => dao.upsertClip(
        id: id,
        draftId: draftId,
        orderIndex: 0,
        durationMs: 3000,
        recordedAt: DateTime(2023, 11, 14, 10),
        filePath: null,
        thumbnailPath: null,
        data: data,
      );

      test('returns only clips carrying a ghost frame', () async {
        await insertClip(
          id: 'clip_ghost',
          draftId: testDraftId,
          data: json.encode({
            'filePath': 'video.mp4',
            'ghostFramePath': 'ghost.jpg',
          }),
        );
        await insertClip(
          id: 'clip_null_ghost',
          draftId: testDraftId,
          data: json.encode({'filePath': 'video.mp4', 'ghostFramePath': null}),
        );
        await insertClip(
          id: 'clip_no_key',
          draftId: testDraftId,
          data: json.encode({'filePath': 'video.mp4'}),
        );

        final results = await dao.getClipsWithGhostFrames();

        expect(results, hasLength(1));
        expect(results.single.id, equals('clip_ghost'));
        expect(results.single.draftId, equals(testDraftId));
        expect(results.single.data, contains('ghost.jpg'));
      });

      test('includes trashed and library clips', () async {
        // A trashed clip can be restored and a library clip has no draft, so
        // both still hold their ghost frame alive.
        await insertClip(
          id: 'clip_trashed',
          draftId: testDraftId,
          data: json.encode({'ghostFramePath': 'trashed_ghost.jpg'}),
        );
        await dao.softDeleteClip(
          id: 'clip_trashed',
          deletedAt: DateTime(2023, 11, 15),
        );
        await insertClip(
          id: 'clip_library',
          data: json.encode({'ghostFramePath': 'library_ghost.jpg'}),
        );

        final results = await dao.getClipsWithGhostFrames();

        expect(
          results.map((row) => row.id),
          containsAll(<String>['clip_trashed', 'clip_library']),
        );
        expect(
          results.firstWhere((row) => row.id == 'clip_library').draftId,
          isNull,
        );
      });

      test('returns empty list when no clip has a ghost frame', () async {
        await insertClip(
          id: 'clip_plain',
          draftId: testDraftId,
          data: json.encode({'filePath': 'video.mp4'}),
        );

        expect(await dao.getClipsWithGhostFrames(), isEmpty);
      });
    });

    group('getClipDataWithRecordingHashes', () {
      Future<void> insertClip({
        required String id,
        required String data,
        String? draftId,
        String? ownerPubkey,
      }) => dao.upsertClip(
        id: id,
        draftId: draftId,
        orderIndex: 0,
        durationMs: 3000,
        recordedAt: DateTime(2023, 11, 14, 10),
        filePath: null,
        thumbnailPath: null,
        data: data,
        ownerPubkey: ownerPubkey,
      );

      test('returns the clips of the owner that carry a hash, '
          'on the clip or on a source', () async {
        await insertClip(
          id: 'recording',
          ownerPubkey: 'owner',
          data: json.encode({'filePath': 'a.mp4', 'recordingSha256': 'aa'}),
        );
        await insertClip(
          id: 'edit',
          draftId: testDraftId,
          ownerPubkey: 'owner',
          data: json.encode({
            'filePath': 'edit.mp4',
            'derivedFrom': [
              {'path': 'b.mp4', 'kind': 'video', 'recordingSha256': 'bb'},
            ],
          }),
        );
        await insertClip(
          id: 'trashed',
          ownerPubkey: 'owner',
          data: json.encode({'filePath': 'c.mp4', 'recordingSha256': 'cc'}),
        );
        await dao.softDeleteClip(
          id: 'trashed',
          deletedAt: DateTime(2023, 11, 15),
        );
        await insertClip(
          id: 'plain',
          ownerPubkey: 'owner',
          data: json.encode({'filePath': 'd.mp4'}),
        );
        await insertClip(
          id: 'other_account',
          ownerPubkey: 'other',
          data: json.encode({'filePath': 'e.mp4', 'recordingSha256': 'ee'}),
        );

        final results = await dao.getClipDataWithRecordingHashes(
          ownerPubkey: 'owner',
        );

        expect(results, hasLength(3));
        expect(results, everyElement(isNot(contains('"ee"'))));
        expect(results, everyElement(isNot(contains('d.mp4'))));
      });
    });

    group('getClipIdsByFileName', () {
      Future<void> insertClip({
        required String id,
        required String filePath,
        String? draftId,
        String? ownerPubkey,
      }) => dao.upsertClip(
        id: id,
        draftId: draftId,
        orderIndex: 0,
        durationMs: 3000,
        recordedAt: DateTime(2023, 11, 14, 10),
        filePath: filePath,
        thumbnailPath: null,
        data: '{}',
        ownerPubkey: ownerPubkey,
      );

      test('returns every clip of the owner that plays the file', () async {
        await insertClip(id: 'library', filePath: 'take.mp4', ownerPubkey: 'a');
        await insertClip(
          id: '$testDraftId:library',
          draftId: testDraftId,
          filePath: 'take.mp4',
          ownerPubkey: 'a',
        );
        await insertClip(id: 'trashed', filePath: 'take.mp4', ownerPubkey: 'a');
        await dao.softDeleteClip(
          id: 'trashed',
          deletedAt: DateTime(2023, 11, 15),
        );
        await insertClip(id: 'legacy', filePath: 'take.mp4');
        await insertClip(id: 'other_file', filePath: 'b.mp4', ownerPubkey: 'a');
        await insertClip(
          id: 'other_account',
          filePath: 'take.mp4',
          ownerPubkey: 'b',
        );

        final ids = await dao.getClipIdsByFileName(
          'take.mp4',
          ownerPubkey: 'a',
        );

        expect(
          ids,
          unorderedEquals([
            'library',
            '$testDraftId:library',
            'trashed',
            'legacy',
          ]),
        );
      });
    });

    group('rewriteClipData', () {
      Future<void> insertClip(String id, String data) => dao.upsertClip(
        id: id,
        orderIndex: 0,
        durationMs: 3000,
        recordedAt: DateTime(2023, 11, 14, 10),
        filePath: 'video.mp4',
        thumbnailPath: null,
        data: data,
      );

      test('replaces the data with what the rewrite returns', () async {
        await insertClip('clip', '{"a":1}');

        final rewritten = await dao.rewriteClipData(
          id: 'clip',
          rewrite: (data) => data.replaceFirst('1', '2'),
        );

        expect(rewritten, isTrue);
        expect((await dao.getClipById('clip'))!.data, equals('{"a":2}'));
      });

      test('leaves the row alone when the rewrite returns null', () async {
        await insertClip('clip', '{"a":1}');

        final rewritten = await dao.rewriteClipData(
          id: 'clip',
          rewrite: (_) => null,
        );

        expect(rewritten, isFalse);
        expect((await dao.getClipById('clip'))!.data, equals('{"a":1}'));
      });

      test('never brings back a clip that is gone', () async {
        final rewritten = await dao.rewriteClipData(
          id: 'deleted',
          rewrite: (_) => '{"a":2}',
        );

        expect(rewritten, isFalse);
        expect(await dao.getClipById('deleted'), isNull);
      });
    });

    group('updateOrderIndex', () {
      test('updates order index of clip', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final result = await dao.updateOrderIndex(id: 'clip_1', orderIndex: 5);

        expect(result, isTrue);
        final clip = await dao.getClipById('clip_1');
        expect(clip!.orderIndex, equals(5));
      });

      test('returns false for non-existent clip', () async {
        final result = await dao.updateOrderIndex(
          id: 'nonexistent',
          orderIndex: 0,
        );
        expect(result, isFalse);
      });

      test('does not affect other clips', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_2',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        await dao.updateOrderIndex(id: 'clip_1', orderIndex: 5);

        final clip2 = await dao.getClipById('clip_2');
        expect(clip2!.orderIndex, equals(1));
      });
    });

    group('deleteClip', () {
      test('deletes clip by ID', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_2',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final deleted = await dao.deleteClip('clip_1');

        expect(deleted, equals(1));
        final results = await dao.getClipsByDraftId(testDraftId);
        expect(results, hasLength(1));
        expect(results.first.id, equals('clip_2'));
      });

      test('returns 0 for non-existent clip', () async {
        final deleted = await dao.deleteClip('nonexistent');
        expect(deleted, equals(0));
      });
    });

    group('deleteClipsByDraftId', () {
      test('deletes all clips for a draft', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_2',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_3',
          draftId: testDraftId2,
          orderIndex: 0,
          durationMs: 5000,
          recordedAt: DateTime(2023, 11, 14, 12),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final deleted = await dao.deleteClipsByDraftId(testDraftId);

        expect(deleted, equals(2));
        final draft1Clips = await dao.getClipsByDraftId(testDraftId);
        expect(draft1Clips, isEmpty);
        final draft2Clips = await dao.getClipsByDraftId(testDraftId2);
        expect(draft2Clips, hasLength(1));
      });

      test('returns 0 when draft has no clips', () async {
        final deleted = await dao.deleteClipsByDraftId(testDraftId);
        expect(deleted, equals(0));
      });
    });

    group('deleteOrphanedDraftClips', () {
      const deletedDraftId = 'draft_1690000000000';
      const autosaveDraftId = 'draft_autosave';

      Future<void> insertClip(
        String id, {
        String? draftId,
        String? ownerPubkey,
      }) => dao.upsertClip(
        id: id,
        draftId: draftId,
        orderIndex: 0,
        durationMs: 3000,
        recordedAt: DateTime(2023, 11, 14, 10),
        filePath: '$id.mp4',
        thumbnailPath: '$id.jpg',
        data: '{}',
        ownerPubkey: ownerPubkey,
      );

      Future<Set<String>> remainingIds() async => (await dao.getAllClips(
        includeTrashed: true,
      )).map((r) => r.id).toSet();

      test('deletes rows of a missing draft across owners', () async {
        await insertClip('orphan_a', draftId: deletedDraftId);
        await insertClip(
          'orphan_b',
          draftId: deletedDraftId,
          ownerPubkey: 'a' * 64,
        );
        await insertClip('live', draftId: testDraftId);
        await insertClip('library');

        final deleted = await dao.deleteOrphanedDraftClips(
          keepDraftIds: const {},
        );

        expect(
          deleted.map((row) => row.id),
          unorderedEquals(['orphan_a', 'orphan_b']),
        );
        expect(
          deleted.map((row) => row.filePath),
          unorderedEquals(['orphan_a.mp4', 'orphan_b.mp4']),
        );
        expect(await remainingIds(), equals({'live', 'library'}));
      });

      test('keeps rows of a kept draft id without its draft row', () async {
        await insertClip('autosave', draftId: autosaveDraftId);
        await insertClip('orphan', draftId: deletedDraftId);

        final deleted = await dao.deleteOrphanedDraftClips(
          keepDraftIds: {autosaveDraftId},
        );

        expect(deleted.map((row) => row.id), equals(['orphan']));
        expect(await remainingIds(), equals({'autosave'}));
      });

      test('keeps trashed rows of a missing draft', () async {
        await insertClip('trashed', draftId: deletedDraftId);
        await dao.softDeleteClip(id: 'trashed', deletedAt: DateTime(2026));

        final deleted = await dao.deleteOrphanedDraftClips(
          keepDraftIds: const {},
        );

        expect(deleted, isEmpty);
        expect(await remainingIds(), equals({'trashed'}));
      });

      test('keeps library rows when no draft rows exist', () async {
        await draftsDao.clearAll();
        await insertClip('library');

        expect(
          await dao.deleteOrphanedDraftClips(keepDraftIds: const {}),
          isEmpty,
        );
        expect(await remainingIds(), equals({'library'}));
      });

      test('is a no-op on a second run', () async {
        await insertClip('orphan', draftId: deletedDraftId);
        expect(
          await dao.deleteOrphanedDraftClips(keepDraftIds: const {}),
          hasLength(1),
        );

        expect(
          await dao.deleteOrphanedDraftClips(keepDraftIds: const {}),
          isEmpty,
        );
      });
    });

    group('deleteAllTrashedClips', () {
      Future<void> insertClip(
        String id, {
        String? draftId,
        String? ownerPubkey,
      }) => dao.upsertClip(
        id: id,
        draftId: draftId,
        orderIndex: 0,
        durationMs: 3000,
        recordedAt: DateTime(2023, 11, 14, 10),
        filePath: '$id.mp4',
        thumbnailPath: null,
        data: '{}',
        ownerPubkey: ownerPubkey,
      );

      test('deletes and returns the trashed rows of every owner', () async {
        await insertClip('trashed_a', ownerPubkey: 'a' * 64);
        await insertClip('trashed_d', ownerPubkey: 'd' * 64);
        await insertClip('trashed_draft', draftId: testDraftId);
        await insertClip('kept', ownerPubkey: 'a' * 64);
        for (final id in ['trashed_a', 'trashed_d', 'trashed_draft']) {
          await dao.softDeleteClip(id: id, deletedAt: DateTime(2026));
        }

        final deleted = await dao.deleteAllTrashedClips();

        expect(
          deleted.map((row) => row.id),
          unorderedEquals(['trashed_a', 'trashed_d', 'trashed_draft']),
        );
        expect(
          (await dao.getAllClips(includeTrashed: true)).map((row) => row.id),
          equals(['kept']),
        );
      });
    });

    group('watchClipsByDraftId', () {
      test('emits initial list ordered by orderIndex', () async {
        await dao.upsertClip(
          id: 'clip_b',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_a',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final stream = dao.watchClipsByDraftId(testDraftId);
        final results = await stream.first;

        expect(results, hasLength(2));
        expect(results[0].id, equals('clip_a'));
        expect(results[1].id, equals('clip_b'));
      });

      test('emits empty list for non-existent draft', () async {
        final stream = dao.watchClipsByDraftId('nonexistent');
        final results = await stream.first;
        expect(results, isEmpty);
      });
    });

    group('watchClipById', () {
      test('emits clip when found', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{"test": true}',
        );

        final stream = dao.watchClipById('clip_1');
        final result = await stream.first;

        expect(result, isNotNull);
        expect(result!.id, equals('clip_1'));
      });

      test('emits null for non-existent clip', () async {
        final stream = dao.watchClipById('nonexistent');
        final result = await stream.first;
        expect(result, isNull);
      });
    });

    group('getCountByDraftId', () {
      test('returns count of clips for a draft', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_2',
          draftId: testDraftId,
          orderIndex: 1,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_3',
          draftId: testDraftId2,
          orderIndex: 0,
          durationMs: 5000,
          recordedAt: DateTime(2023, 11, 14, 12),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final count = await dao.getCountByDraftId(testDraftId);
        expect(count, equals(2));
      });

      test('returns 0 for draft with no clips', () async {
        final count = await dao.getCountByDraftId(testDraftId);
        expect(count, equals(0));
      });

      test('returns 0 for non-existent draft', () async {
        final count = await dao.getCountByDraftId('nonexistent');
        expect(count, equals(0));
      });
    });

    group('clearAll', () {
      test('deletes all clips', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_2',
          draftId: testDraftId2,
          orderIndex: 0,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final deleted = await dao.clearAll();

        expect(deleted, equals(2));
        final results = await dao.getAllClips();
        expect(results, isEmpty);
      });

      test('returns 0 when table is empty', () async {
        final deleted = await dao.clearAll();
        expect(deleted, equals(0));
      });
    });

    group('library clips (no draft)', () {
      test('inserts clip without draftId', () async {
        await dao.upsertClip(
          id: 'lib_clip_1',
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{"filePath":"library_video.mp4"}',
        );

        final result = await dao.getClipById('lib_clip_1');
        expect(result, isNotNull);
        expect(result!.draftId, isNull);
        expect(result.data, equals('{"filePath":"library_video.mp4"}'));
      });

      test('getLibraryClips returns only clips without draftId', () async {
        await dao.upsertClip(
          id: 'lib_clip_1',
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'lib_clip_2',
          orderIndex: 0,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 12),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'draft_clip',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 5000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final libraryClips = await dao.getLibraryClips();
        expect(libraryClips, hasLength(2));
        // Newest first
        expect(libraryClips[0].id, equals('lib_clip_2'));
        expect(libraryClips[1].id, equals('lib_clip_1'));
      });

      test(
        'getLibraryClips includes the autosave draft when requested',
        () async {
          await dao.upsertClip(
            id: 'lib_clip',
            orderIndex: 0,
            durationMs: 3000,
            recordedAt: DateTime(2023, 11, 14, 10),
            filePath: 'test.mp4',
            thumbnailPath: 'thumbnail.jpeg',
            data: '{}',
          );
          await dao.upsertClip(
            id: 'autosave_clip',
            draftId: 'draft_autosave',
            orderIndex: 0,
            durationMs: 4000,
            recordedAt: DateTime(2023, 11, 14, 12),
            filePath: 'test.mp4',
            thumbnailPath: 'thumbnail.jpeg',
            data: '{}',
          );
          await dao.upsertClip(
            id: 'named_draft_clip',
            draftId: 'draft_real',
            orderIndex: 0,
            durationMs: 5000,
            recordedAt: DateTime(2023, 11, 14, 11),
            filePath: 'test.mp4',
            thumbnailPath: 'thumbnail.jpeg',
            data: '{}',
          );

          // Default: only draftId IS NULL.
          expect(
            (await dao.getLibraryClips()).map((c) => c.id),
            equals(['lib_clip']),
          );

          // With the autosave draft included: loose + autosave clips, but
          // not the named-project clip.
          final withAutosave = await dao.getLibraryClips(
            includeAutosaveDraftId: 'draft_autosave',
          );
          expect(
            withAutosave.map((c) => c.id),
            equals(['autosave_clip', 'lib_clip']),
          );
        },
      );

      test('getLibraryClips respects limit', () async {
        await dao.upsertClip(
          id: 'lib_1',
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'lib_2',
          orderIndex: 0,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'lib_3',
          orderIndex: 0,
          durationMs: 5000,
          recordedAt: DateTime(2023, 11, 14, 12),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final results = await dao.getLibraryClips(limit: 2);
        expect(results, hasLength(2));
      });

      test('getLibraryClips returns empty when none exist', () async {
        await dao.upsertClip(
          id: 'draft_clip',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final results = await dao.getLibraryClips();
        expect(results, isEmpty);
      });

      test('watchLibraryClips emits only library clips', () async {
        await dao.upsertClip(
          id: 'lib_clip_1',
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'draft_clip',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 5000,
          recordedAt: DateTime(2023, 11, 14, 12),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final stream = dao.watchLibraryClips();
        final results = await stream.first;

        expect(results, hasLength(1));
        expect(results.first.id, equals('lib_clip_1'));
      });

      test('clearLibraryClips removes only library clips', () async {
        await dao.upsertClip(
          id: 'lib_clip_1',
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'lib_clip_2',
          orderIndex: 0,
          durationMs: 4000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'draft_clip',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 5000,
          recordedAt: DateTime(2023, 11, 14, 12),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final deleted = await dao.clearLibraryClips();

        expect(deleted, equals(2));
        final libraryClips = await dao.getLibraryClips();
        expect(libraryClips, isEmpty);
        // Draft clips should remain
        final draftClips = await dao.getClipsByDraftId(testDraftId);
        expect(draftClips, hasLength(1));
      });

      test('clearLibraryClips returns 0 when no library clips', () async {
        await dao.upsertClip(
          id: 'draft_clip',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumbnail.jpeg',
          data: '{}',
        );

        final deleted = await dao.clearLibraryClips();
        expect(deleted, equals(0));
      });
    });

    group('isFileReferenced', () {
      test('returns true when filename matches filePath', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'video_abc.mp4',
          thumbnailPath: 'thumb_abc.jpeg',
          data: '{}',
        );

        final result = await dao.isFileReferenced('video_abc.mp4');
        expect(result, isTrue);
      });

      test('returns true when filename matches thumbnailPath', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'video_abc.mp4',
          thumbnailPath: 'thumb_abc.jpeg',
          data: '{}',
        );

        final result = await dao.isFileReferenced('thumb_abc.jpeg');
        expect(result, isTrue);
      });

      test(
        'retained source lists protect media, ignoring other string lists',
        () async {
          await dao.upsertClip(
            id: 'repaired',
            draftId: testDraftId,
            orderIndex: 0,
            durationMs: 6300,
            recordedAt: DateTime(2026),
            filePath: 'aligned.mp4',
            thumbnailPath: null,
            data: json.encode({
              'retainedSourcePaths': ['excluded-render.mp4'],
              'labels': ['not-a-source.mp4'],
            }),
          );

          expect(await dao.isFileReferenced('excluded-render.mp4'), isTrue);
          expect(await dao.isFileReferenced('not-a-source.mp4'), isFalse);
          expect(await dao.isFileReferenced('excluded.mp4'), isFalse);
        },
      );

      test('returns false when filename is not referenced', () async {
        await dao.upsertClip(
          id: 'clip_1',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'video_abc.mp4',
          thumbnailPath: 'thumb_abc.jpeg',
          data: '{}',
        );

        final result = await dao.isFileReferenced('nonexistent.mp4');
        expect(result, isFalse);
      });

      test('returns false when no clips exist', () async {
        final result = await dao.isFileReferenced('anything.mp4');
        expect(result, isFalse);
      });

      test('returns true when filename matches library clip', () async {
        await dao.upsertClip(
          id: 'lib_clip_1',
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'lib_video.mp4',
          thumbnailPath: 'lib_thumb.jpeg',
          data: '{}',
        );

        final result = await dao.isFileReferenced('lib_video.mp4');
        expect(result, isTrue);
      });

      test('returns false when filePath and thumbnailPath are null', () async {
        await dao.upsertClip(
          id: 'clip_null',
          draftId: testDraftId,
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: null,
          thumbnailPath: null,
          data: '{}',
        );

        final result = await dao.isFileReferenced('something.mp4');
        expect(result, isFalse);
      });

      test(
        'returns true for a stop-motion still referenced only inside data',
        () async {
          // A stop-motion clip keeps its stills in the `data` JSON blob; only
          // the first frame is mirrored into thumbnail_path. Every other still
          // must still count as referenced, or file cleanup would delete it.
          await dao.upsertClip(
            id: 'sm_clip',
            orderIndex: 0,
            durationMs: 2000,
            recordedAt: DateTime(2023, 11, 14, 10),
            filePath: null,
            thumbnailPath: 'sm_frame_0.jpg',
            data:
                '{"id":"sm_clip","stopMotionFrames":['
                '{"path":"sm_frame_0.jpg","durationUs":41667},'
                '{"path":"sm_frame_1.jpg","durationUs":41667},'
                '{"path":"sm_frame_2.jpg","durationUs":41667}]}',
          );

          // The thumbnail (indexed) and a non-thumbnail still (data-only) are
          // both referenced; an unrelated basename is not.
          expect(await dao.isFileReferenced('sm_frame_0.jpg'), isTrue);
          expect(await dao.isFileReferenced('sm_frame_1.jpg'), isTrue);
          expect(await dao.isFileReferenced('sm_frame_9.jpg'), isFalse);
        },
      );

      test(
        'returns true for reverse caches referenced only inside data',
        () async {
          // A reverse toggle caches the forward and reversed renders on the
          // clip; neither has an indexed column. The editor now hands both to
          // file cleanup when a transform clears them, so a clip that still
          // points at one — a duplicate sharing the cache — has to keep it.
          await dao.upsertClip(
            id: 'rev_clip',
            orderIndex: 0,
            durationMs: 3000,
            recordedAt: DateTime(2023, 11, 14, 10),
            filePath: 'rev_current.mp4',
            thumbnailPath: null,
            data:
                '{"id":"rev_clip","filePath":"rev_current.mp4",'
                '"forwardVideoPath":"fwd_cache.mp4",'
                '"reversedVideoPath":"rev_cache.mp4"}',
          );

          expect(await dao.isFileReferenced('fwd_cache.mp4'), isTrue);
          expect(await dao.isFileReferenced('rev_cache.mp4'), isTrue);
          expect(await dao.isFileReferenced('other_cache.mp4'), isFalse);
        },
      );

      test(
        'returns true for a still stored as a legacy absolute path in data',
        () async {
          // A legacy row can store the full path rather than a basename. The
          // quoted-basename phase-1 LIKE misses it, so the JSON matcher
          // (decode + basename compare) is the branch that catches it.
          await dao.upsertClip(
            id: 'sm_legacy',
            orderIndex: 0,
            durationMs: 1000,
            recordedAt: DateTime(2023, 11, 14, 10),
            filePath: null,
            thumbnailPath: null,
            data:
                '{"id":"sm_legacy","stopMotionFrames":['
                '{"path":"/docs/clips/keyframe99.jpg","durationUs":41667}]}',
          );

          expect(await dao.isFileReferenced('keyframe99.jpg'), isTrue);
          expect(await dao.isFileReferenced('keyframe98.jpg'), isFalse);
        },
      );

      test('tolerates a malformed data blob without throwing', () async {
        // A corrupt row whose data mentions the name but is not valid JSON must
        // be skipped by the FormatException guard, not crash the cleanup query.
        await dao.upsertClip(
          id: 'corrupt',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: null,
          thumbnailPath: null,
          data: 'not-json-but-mentions badfile.jpg here',
        );

        expect(await dao.isFileReferenced('badfile.jpg'), isFalse);
      });
    });

    group('ownerPubkey isolation', () {
      const pubkeyA =
          'aaaa1111aaaa1111aaaa1111aaaa1111'
          'aaaa1111aaaa1111aaaa1111aaaa1111';
      const pubkeyB =
          'bbbb2222bbbb2222bbbb2222bbbb2222'
          'bbbb2222bbbb2222bbbb2222bbbb2222';

      test('upsertClip stores ownerPubkey', () async {
        await dao.upsertClip(
          id: 'clip_owned',
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumb.jpeg',
          data: '{}',
          ownerPubkey: pubkeyA,
        );

        final clip = await dao.getClipById('clip_owned');
        expect(clip, isNotNull);
        expect(clip!.ownerPubkey, equals(pubkeyA));
      });

      test('upsertClip without ownerPubkey stores null', () async {
        await dao.upsertClip(
          id: 'clip_legacy',
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'test.mp4',
          thumbnailPath: 'thumb.jpeg',
          data: '{}',
        );

        final clip = await dao.getClipById('clip_legacy');
        expect(clip, isNotNull);
        expect(clip!.ownerPubkey, isNull);
      });

      test('getLibraryClips returns only owned + legacy clips', () async {
        // Clip owned by A
        await dao.upsertClip(
          id: 'clip_a',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'a.mp4',
          thumbnailPath: 'a.jpeg',
          data: '{}',
          ownerPubkey: pubkeyA,
        );
        // Clip owned by B
        await dao.upsertClip(
          id: 'clip_b',
          orderIndex: 0,
          durationMs: 2000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'b.mp4',
          thumbnailPath: 'b.jpeg',
          data: '{}',
          ownerPubkey: pubkeyB,
        );
        // Legacy clip (no owner)
        await dao.upsertClip(
          id: 'clip_legacy',
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 12),
          filePath: 'legacy.mp4',
          thumbnailPath: 'legacy.jpeg',
          data: '{}',
        );

        final clipsA = await dao.getLibraryClips(ownerPubkey: pubkeyA);
        expect(clipsA, hasLength(2));
        final idsA = clipsA.map((c) => c.id).toSet();
        expect(idsA, containsAll(['clip_a', 'clip_legacy']));
        expect(idsA, isNot(contains('clip_b')));

        final clipsB = await dao.getLibraryClips(ownerPubkey: pubkeyB);
        expect(clipsB, hasLength(2));
        final idsB = clipsB.map((c) => c.id).toSet();
        expect(idsB, containsAll(['clip_b', 'clip_legacy']));
        expect(idsB, isNot(contains('clip_a')));
      });

      test('getLibraryClips without ownerPubkey returns all clips', () async {
        await dao.upsertClip(
          id: 'clip_a',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'a.mp4',
          thumbnailPath: 'a.jpeg',
          data: '{}',
          ownerPubkey: pubkeyA,
        );
        await dao.upsertClip(
          id: 'clip_b',
          orderIndex: 0,
          durationMs: 2000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'b.mp4',
          thumbnailPath: 'b.jpeg',
          data: '{}',
          ownerPubkey: pubkeyB,
        );
        await dao.upsertClip(
          id: 'clip_legacy',
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 12),
          filePath: 'legacy.mp4',
          thumbnailPath: 'legacy.jpeg',
          data: '{}',
        );

        final allClips = await dao.getLibraryClips();
        expect(allClips, hasLength(3));
      });

      test('watchLibraryClips filters by ownerPubkey', () async {
        await dao.upsertClip(
          id: 'clip_a',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'a.mp4',
          thumbnailPath: 'a.jpeg',
          data: '{}',
          ownerPubkey: pubkeyA,
        );
        await dao.upsertClip(
          id: 'clip_b',
          orderIndex: 0,
          durationMs: 2000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'b.mp4',
          thumbnailPath: 'b.jpeg',
          data: '{}',
          ownerPubkey: pubkeyB,
        );
        await dao.upsertClip(
          id: 'clip_legacy',
          orderIndex: 0,
          durationMs: 3000,
          recordedAt: DateTime(2023, 11, 14, 12),
          filePath: 'legacy.mp4',
          thumbnailPath: 'legacy.jpeg',
          data: '{}',
        );

        final stream = dao.watchLibraryClips(ownerPubkey: pubkeyA);
        final results = await stream.first;

        expect(results, hasLength(2));
        final ids = results.map((c) => c.id).toSet();
        expect(ids, containsAll(['clip_a', 'clip_legacy']));
        expect(ids, isNot(contains('clip_b')));
      });

      test('clips of user A are invisible to user B', () async {
        await dao.upsertClip(
          id: 'clip_a_only',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'a.mp4',
          thumbnailPath: 'a.jpeg',
          data: '{}',
          ownerPubkey: pubkeyA,
        );

        final clipsB = await dao.getLibraryClips(ownerPubkey: pubkeyB);
        expect(clipsB, isEmpty);
      });

      test(
        'getTrashedClipsOlderThan returns owner and legacy trash only',
        () async {
          final now = DateTime(2024, 1, 31);
          final oldDeletedAt = DateTime(2023, 12);
          final cutoff = DateTime(2024);

          await dao.upsertClip(
            id: 'clip_a_old',
            orderIndex: 0,
            durationMs: 1000,
            recordedAt: now,
            filePath: 'a.mp4',
            thumbnailPath: 'a.jpeg',
            data: '{}',
            ownerPubkey: pubkeyA,
          );
          await dao.upsertClip(
            id: 'clip_b_old',
            orderIndex: 0,
            durationMs: 1000,
            recordedAt: now,
            filePath: 'b.mp4',
            thumbnailPath: 'b.jpeg',
            data: '{}',
            ownerPubkey: pubkeyB,
          );
          await dao.upsertClip(
            id: 'clip_legacy_old',
            orderIndex: 0,
            durationMs: 1000,
            recordedAt: now,
            filePath: 'legacy.mp4',
            thumbnailPath: 'legacy.jpeg',
            data: '{}',
          );
          await dao.upsertClip(
            id: 'clip_a_recent',
            orderIndex: 0,
            durationMs: 1000,
            recordedAt: now,
            filePath: 'recent.mp4',
            thumbnailPath: 'recent.jpeg',
            data: '{}',
            ownerPubkey: pubkeyA,
          );

          await dao.softDeleteClip(id: 'clip_a_old', deletedAt: oldDeletedAt);
          await dao.softDeleteClip(id: 'clip_b_old', deletedAt: oldDeletedAt);
          await dao.softDeleteClip(
            id: 'clip_legacy_old',
            deletedAt: oldDeletedAt,
          );
          await dao.softDeleteClip(id: 'clip_a_recent', deletedAt: now);

          final scoped = await dao.getTrashedClipsOlderThan(
            cutoff,
            ownerPubkey: pubkeyA,
          );

          expect(scoped.map((clip) => clip.id).toSet(), {
            'clip_a_old',
            'clip_legacy_old',
          });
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

      test('deletes all clips for user', () async {
        await dao.upsertClip(
          id: 'clip_a1',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'a1.mp4',
          thumbnailPath: 'a1.jpeg',
          data: '{}',
          ownerPubkey: pubkeyA,
        );
        await dao.upsertClip(
          id: 'clip_a2',
          orderIndex: 1,
          durationMs: 2000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'a2.mp4',
          thumbnailPath: 'a2.jpeg',
          data: '{}',
          ownerPubkey: pubkeyA,
        );

        final deleted = await dao.deleteAllForUser(pubkeyA);

        expect(deleted, equals(2));
        final remaining = await dao.getAllClips();
        expect(remaining, isEmpty);
      });

      test('does not delete clips for other users', () async {
        await dao.upsertClip(
          id: 'clip_a',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'a.mp4',
          thumbnailPath: 'a.jpeg',
          data: '{}',
          ownerPubkey: pubkeyA,
        );
        await dao.upsertClip(
          id: 'clip_b',
          orderIndex: 0,
          durationMs: 2000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'b.mp4',
          thumbnailPath: 'b.jpeg',
          data: '{}',
          ownerPubkey: pubkeyB,
        );

        await dao.deleteAllForUser(pubkeyA);

        final remaining = await dao.getAllClips();
        expect(remaining, hasLength(1));
        expect(remaining.first.id, equals('clip_b'));
      });

      test('does not delete legacy clips with null ownerPubkey', () async {
        await dao.upsertClip(
          id: 'clip_a',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'a.mp4',
          thumbnailPath: 'a.jpeg',
          data: '{}',
          ownerPubkey: pubkeyA,
        );
        await dao.upsertClip(
          id: 'clip_legacy',
          orderIndex: 0,
          durationMs: 2000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'legacy.mp4',
          thumbnailPath: 'legacy.jpeg',
          data: '{}',
        );

        await dao.deleteAllForUser(pubkeyA);

        final remaining = await dao.getAllClips();
        expect(remaining, hasLength(1));
        expect(remaining.first.id, equals('clip_legacy'));
      });

      test('returns 0 when no clips exist', () async {
        final deleted = await dao.deleteAllForUser(pubkeyA);

        expect(deleted, equals(0));
      });

      // Sign-in gives ownerless drafts and clips to the account in two steps,
      // so a draft and its clips can end up with different owners.
      test('gives a clip in a draft to the owner of the draft', () async {
        for (final (draftId, draftOwner) in [
          ('own', pubkeyA),
          ('other', pubkeyB),
          ('nobody', null),
        ]) {
          await draftsDao.upsertDraft(
            id: draftId,
            title: '',
            description: '',
            publishStatus: 'draft',
            createdAt: DateTime(2023, 11, 14),
            lastModified: DateTime(2023, 11, 14),
            renderedFilePath: null,
            renderedThumbnailPath: null,
            data: '{}',
            ownerPubkey: draftOwner,
          );
        }
        for (final (id, draftId, clipOwner) in [
          ('in the library', null, pubkeyA),
          ('in their own draft', 'own', pubkeyA),
          ('in a draft that is gone', 'gone', pubkeyA),
          ('in the draft of another account', 'other', pubkeyA),
          ('in a draft without an owner', 'nobody', pubkeyA),
          ('of another account', 'own', pubkeyB),
        ]) {
          await dao.upsertClip(
            id: id,
            draftId: draftId,
            orderIndex: 0,
            durationMs: 1000,
            recordedAt: DateTime(2023, 11, 14, 10),
            filePath: 'video.mp4',
            thumbnailPath: null,
            data: '{}',
            ownerPubkey: clipOwner,
          );
        }

        final deleted = await dao.deleteAllForUser(pubkeyA);

        expect(deleted, equals(3));
        expect(
          {
            for (final clip in await dao.getAllClips())
              clip.id: clip.ownerPubkey,
          },
          {
            'in the draft of another account': pubkeyB,
            'in a draft without an owner': null,
            'of another account': pubkeyB,
          },
        );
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

      test('claims NULL-owner rows for the given pubkey', () async {
        await dao.upsertClip(
          id: 'clip_legacy1',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'l1.mp4',
          thumbnailPath: 'l1.jpeg',
          data: '{}',
        );
        await dao.upsertClip(
          id: 'clip_legacy2',
          orderIndex: 1,
          durationMs: 2000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'l2.mp4',
          thumbnailPath: 'l2.jpeg',
          data: '{}',
        );

        final claimed = await dao.claimLegacyRows(pubkeyA);

        expect(claimed, equals(2));
        final all = await dao.getAllClips(ownerPubkey: pubkeyA);
        expect(all, hasLength(2));
        for (final clip in all) {
          expect(clip.ownerPubkey, equals(pubkeyA));
        }
      });

      test('does not modify already-owned rows', () async {
        await dao.upsertClip(
          id: 'clip_b',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'b.mp4',
          thumbnailPath: 'b.jpeg',
          data: '{}',
          ownerPubkey: pubkeyB,
        );
        await dao.upsertClip(
          id: 'clip_legacy',
          orderIndex: 0,
          durationMs: 2000,
          recordedAt: DateTime(2023, 11, 14, 11),
          filePath: 'legacy.mp4',
          thumbnailPath: 'legacy.jpeg',
          data: '{}',
        );

        await dao.claimLegacyRows(pubkeyA);

        final clipB = await dao.getClipById('clip_b');
        expect(clipB!.ownerPubkey, equals(pubkeyB));
      });

      test('claimed rows are no longer visible to other users', () async {
        await dao.upsertClip(
          id: 'clip_legacy',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'legacy.mp4',
          thumbnailPath: 'legacy.jpeg',
          data: '{}',
        );

        await dao.claimLegacyRows(pubkeyA);

        final clipsB = await dao.getAllClips(ownerPubkey: pubkeyB);
        expect(clipsB, isEmpty);
      });

      test(
        'anonymous rows do not leak to signed-in owners before claim',
        () async {
          await dao.upsertClip(
            id: 'clip_anonymous',
            orderIndex: 0,
            durationMs: 1000,
            recordedAt: DateTime(2023, 11, 14, 10),
            filePath: 'anonymous.mp4',
            thumbnailPath: 'anonymous.jpeg',
            data: '{}',
            ownerPubkey: anonymousOwner,
          );

          final clipsB = await dao.getAllClips(ownerPubkey: pubkeyB);

          expect(clipsB, isEmpty);
        },
      );

      test('claims anonymous rows for the next signed-in owner', () async {
        await dao.upsertClip(
          id: 'clip_anonymous',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'anonymous.mp4',
          thumbnailPath: 'anonymous.jpeg',
          data: '{}',
          ownerPubkey: anonymousOwner,
        );

        final claimed = await dao.claimLegacyRows(
          pubkeyA,
          sourceOwnerPubkey: anonymousOwner,
        );

        expect(claimed, equals(1));
        final clipsA = await dao.getAllClips(ownerPubkey: pubkeyA);
        expect(clipsA.map((clip) => clip.id), contains('clip_anonymous'));
        expect(clipsA.single.ownerPubkey, equals(pubkeyA));

        final clipsB = await dao.getAllClips(ownerPubkey: pubkeyB);
        expect(clipsB, isEmpty);
      });

      test('returns 0 when no legacy rows exist', () async {
        await dao.upsertClip(
          id: 'clip_a',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime(2023, 11, 14, 10),
          filePath: 'a.mp4',
          thumbnailPath: 'a.jpeg',
          data: '{}',
          ownerPubkey: pubkeyA,
        );

        final claimed = await dao.claimLegacyRows(pubkeyA);

        expect(claimed, equals(0));
      });
    });
  });
}
