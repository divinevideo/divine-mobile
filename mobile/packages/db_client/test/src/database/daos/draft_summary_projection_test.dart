// ABOUTME: Guards Library and diagnostic projections against payload transfer.
// ABOUTME: Verifies ownership, sorting and malformed-row inventory behavior.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _ReadRecorder extends QueryInterceptor {
  List<Map<String, Object?>> rows = [];
  String statement = '';
  List<Object?> args = [];

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    this.statement = statement;
    this.args = args;
    return rows = await executor.runSelect(statement, args);
  }
}

void main() {
  group('draft projections', () {
    late AppDatabase db;
    late _ReadRecorder recorder;
    const owner =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const foreign =
        'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

    setUp(() {
      recorder = _ReadRecorder();
      db = AppDatabase.test(NativeDatabase.memory().interceptWith(recorder));
    });
    tearDown(() => db.close());

    Future<void> seed(
      String id, {
      String? account,
      int day = 1,
      String? data,
    }) => db.draftsDao.saveDraftWithClips(
      id: id,
      title: 'Title $id',
      description: '',
      publishStatus: 'failed',
      createdAt: DateTime(2026),
      lastModified: DateTime(2026, 1, day),
      ownerPubkey: account,
      data:
          data ??
          jsonEncode({
            'finalRenderVersion': 2,
            'editorStateHistory': 'history-payload' * 10000,
          }),
      renderedFilePath: 'render.mp4',
      renderedThumbnailPath: 'render.jpg',
      customThumbnailPath: 'cover.jpg',
      clipDataList: [
        DraftClipData(
          id: 'clip-$id',
          orderIndex: 0,
          durationMs: 6000,
          recordedAt: DateTime(2026),
          data: 'clip-payload',
          filePath: 'clip.mp4',
        ),
      ],
    );

    test(
      'reminders select only the owned draft and related lock rows',
      () async {
        await seed('selected', account: owner);
        await seed('other', account: owner);
        await seed('legacy');
        const copy = '{"sourceDraftId":"selected"}';
        await seed('part', account: owner, data: copy);
        await seed('legacy-lock', data: copy);
        await seed('foreign-lock', account: foreign, data: copy);
        Future<Iterable<String>> ids(String id) async {
          final rows = await db.draftsDao
              .watchReminderRows(id: id, ownerPubkey: owner)
              .first;
          return rows.map((row) => row.id);
        }

        expect(
          await ids('selected'),
          unorderedEquals(['selected', 'part', 'legacy-lock']),
        );
        expect(jsonEncode(recorder.rows), isNot(contains('history-payload')));
        expect(await ids('legacy'), isEmpty);
        expect(await ids('foreign-lock'), isEmpty);
      },
    );

    test('summary result never transfers the editor payload', () async {
      await seed('owned', account: owner);
      final summary = (await db.draftsDao.getDraftSummaries(
        ownerPubkey: owner,
      )).single;
      expect(summary.title, 'Title owned');
      expect(summary.publishStatus, 'failed');
      expect(summary.finalRenderVersion, 2);
      expect(summary.customThumbnailPath, 'cover.jpg');
      expect(summary.renderedFilePath, 'render.mp4');
      expect(summary.renderedThumbnailPath, 'render.jpg');
      expect(recorder.rows.single.keys, isNot(contains('data')));
      expect(jsonEncode(recorder.rows), isNot(contains('history-payload')));
    });

    // A payload can only be read through a JSON function, and SQLite calls
    // none where an index already holds the answer. The table's narrower
    // indexes on the same columns must not be picked over that one.
    test('summary is answered without opening a payload', () async {
      await seed('owned', account: owner);
      Future<Iterable<String>> jsonCalls() async {
        await db.draftsDao.getDraftSummaries(ownerPubkey: owner);
        final program = await db
            .customSelect(
              'EXPLAIN ${recorder.statement}',
              variables: [for (final arg in recorder.args) Variable(arg)],
            )
            .get();
        return program
            .map((row) => row.read<String?>('p4') ?? '')
            .where((call) => call.startsWith('json_'));
      }

      expect(await jsonCalls(), isEmpty);
      await db.customStatement('DROP INDEX idx_draft_library');
      expect(await jsonCalls(), isNotEmpty);
    });

    test('summary follows a payload that changes', () async {
      await seed('draft', account: owner, data: '{}');
      await seed(
        'draft',
        account: owner,
        data: jsonEncode({
          'finalRenderVersion': 3,
          'scheduledAt': '2026-12-24T10:00:00.000',
          'series': {'name': 'Winter'},
          'maxOutputDurationMs': 60000,
          'seriesPartsPublished': 2,
          'sourceDraftId': 'original',
        }),
      );

      final summary = (await db.draftsDao.getDraftSummaries(
        ownerPubkey: owner,
      )).single;
      expect(summary.finalRenderVersion, 3);
      expect(summary.hasPostTime, isTrue);
      expect(summary.seriesName, 'Winter');
      expect(summary.maxOutputDurationMs, 60000);
      expect(summary.seriesPartsPublished, 2);
      expect(summary.sourceDraftId, 'original');
    });

    test('summary includes owned and legacy rows, newest first', () async {
      await seed('owned', account: owner);
      await seed('legacy', day: 2);
      await seed('foreign', account: foreign, day: 3);
      await seed('anonymous', account: '__anonymous_offline_draft__', day: 4);
      expect(
        (await db.draftsDao.getDraftSummaries(
          ownerPubkey: owner,
        )).map((r) => r.id),
        ['legacy', 'owned'],
      );
      expect(await db.draftsDao.getDraftSummaries(), hasLength(4));
    });

    test(
      'missing render version defaults to the full draft legacy version',
      () async {
        await seed('legacy-render', data: '{}');
        expect(
          (await db.draftsDao.getDraftSummaries()).single.finalRenderVersion,
          0,
        );
      },
    );

    test('malformed payload is hidden but remains in inventory', () async {
      await seed('bad', data: 'not json');
      expect(await db.draftsDao.getDraftSummaries(), isEmpty);
      expect(await db.draftsDao.getDraftInventory(), [
        (id: 'bad', ownerPubkey: null),
      ]);
      expect(recorder.rows.single.keys, isNot(contains('data')));
      final clips = await db.clipsDao.getClipInventory();
      expect(clips.single.draftId, 'bad');
      expect(clips.single.filePath, 'clip.mp4');
      expect(recorder.rows.single.keys, isNot(contains('data')));
    });
  });
}
