// ABOUTME: Tests for SavedEffectStyleRepository against an in-memory Drift
// ABOUTME: database: the save/load round-trip, ownership, and corrupt rows.

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/saved_effect_style.dart';
import 'package:openvine/repositories/saved_effect_style_repository.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:uuid/data.dart';
import 'package:uuid/uuid.dart';

import '../helpers/test_pubkeys.dart';

void main() {
  final ownerA = testPubkeyFromSeed(1);
  final ownerB = testPubkeyFromSeed(2);

  final style = EffectStyle(
    effects: [
      EditorVideoEffect.of(
        id: 'glitch',
        type: const EditorEffectType.builtIn(VideoEffectType.glitch),
        intensity: 0.4,
        onBeat: true,
      ),
      EditorVideoEffect.of(
        id: 'intro',
        type: EditorEffectType.introFade,
        intensity: 1,
        startTime: Duration.zero,
        endTime: const Duration(seconds: 1),
      ),
    ],
    videoEnd: const Duration(seconds: 6),
  );

  group(SavedEffectStyleRepository, () {
    late AppDatabase database;
    late DateTime now;
    var nextId = 0;

    setUp(() {
      database = AppDatabase.test(NativeDatabase.memory());
      // Local, not UTC: Drift reads a DateTimeColumn back as local time.
      now = DateTime(2026, 12, 9, 12);
      nextId = 0;
    });

    tearDown(() => database.close());

    SavedEffectStyleRepository repositoryFor(String? owner) =>
        SavedEffectStyleRepository(
          dao: database.savedEffectStylesDao,
          ownerPubkey: owner,
          uuid: _SequentialUuid(() => 'style-${++nextId}'),
          now: () => now,
        );

    group('save', () {
      test('round-trips a style through the database', () async {
        final repository = repositoryFor(ownerA);

        final saved = await repository.save(rawName: ' Neon ', style: style);
        final loaded = await repository.getStyles();

        expect(
          saved,
          equals(
            SavedEffectStyle(
              id: 'style-1',
              name: 'Neon',
              style: style,
              createdAt: now,
            ),
          ),
        );
        expect(loaded, equals([saved]));
      });

      test('appends after the highest existing order index', () async {
        final repository = repositoryFor(ownerA);
        await repository.save(rawName: 'First', style: style);
        await repository.save(rawName: 'Second', style: style);

        final loaded = await repository.getStyles();

        expect(loaded.map((s) => s.name), ['First', 'Second']);
        expect(loaded.map((s) => s.orderIndex), [0, 1]);
      });

      test('stores neither a blank name nor a style without effects', () async {
        final repository = repositoryFor(ownerA);

        expect(await repository.save(rawName: '   ', style: style), isNull);
        expect(
          await repository.save(
            rawName: 'Empty',
            style: const EffectStyle(effects: []),
          ),
          isNull,
        );
        expect(await repository.getStyles(), isEmpty);
      });

      test('stamps the owner so other accounts do not see it', () async {
        await repositoryFor(ownerA).save(rawName: 'Mine', style: style);

        expect(await repositoryFor(ownerB).getStyles(), isEmpty);
        expect(await repositoryFor(ownerA).getStyles(), hasLength(1));
      });
    });

    group('getStyles', () {
      test('skips a row whose payload no longer decodes', () async {
        final repository = repositoryFor(ownerA);
        await repository.save(rawName: 'Good', style: style);
        await database.savedEffectStylesDao.upsertStyle(
          id: 'corrupt',
          name: 'Bad',
          style: 'not json at all',
          createdAt: now,
          orderIndex: 1,
          ownerPubkey: ownerA,
        );
        await database.savedEffectStylesDao.upsertStyle(
          id: 'unknown-effects',
          name: 'Bad too',
          style:
              '{"version":1,"effects":'
              '[{"id":"x","custom":{"id":"divine.fromTheFuture"}}]}',
          createdAt: now,
          orderIndex: 2,
          ownerPubkey: ownerA,
        );

        final loaded = await repository.getStyles();

        expect(loaded.map((s) => s.name), ['Good']);
      });
    });

    group('rename', () {
      test('renames and reports success', () async {
        final repository = repositoryFor(ownerA);
        final saved = await repository.save(rawName: 'Neon', style: style);

        final renamed = await repository.rename(
          id: saved!.id,
          rawName: ' Retro ',
        );

        expect(renamed, isTrue);
        final loaded = await repository.getStyles();
        expect(loaded.single.name, 'Retro');
      });

      test('rejects a blank name and an unknown id', () async {
        final repository = repositoryFor(ownerA);
        final saved = await repository.save(rawName: 'Neon', style: style);

        expect(await repository.rename(id: saved!.id, rawName: ' '), isFalse);
        expect(await repository.rename(id: 'nope', rawName: 'X'), isFalse);
        final loaded = await repository.getStyles();
        expect(loaded.single.name, 'Neon');
      });
    });

    group('delete', () {
      test('removes the style and reports whether it existed', () async {
        final repository = repositoryFor(ownerA);
        final saved = await repository.save(rawName: 'Neon', style: style);

        expect(await repository.delete(saved!.id), isTrue);
        expect(await repository.delete(saved.id), isFalse);
        expect(await repository.getStyles(), isEmpty);
      });
    });

    group('reorder', () {
      test('persists the given order', () async {
        final repository = repositoryFor(ownerA);
        await repository.save(rawName: 'A', style: style);
        await repository.save(rawName: 'B', style: style);
        await repository.save(rawName: 'C', style: style);

        await repository.reorder(['style-3', 'style-1', 'style-2']);

        final loaded = await repository.getStyles();
        expect(loaded.map((s) => s.name), ['C', 'A', 'B']);
      });
    });
  });
}

/// A [Uuid] whose `v4` hands out ids from [next], so tests can name rows.
class _SequentialUuid extends Uuid {
  const _SequentialUuid(this.next);

  final String Function() next;

  @override
  String v4({
    @Deprecated('use config instead. Removal in 5.0.0')
    Map<String, dynamic>? options,
    V4Options? config,
  }) => next();
}
