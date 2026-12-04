import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/repositories/effect_shortcuts_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

/// A preference store that turns writes down or fails them, as a platform
/// does when it cannot save.
class _FailingStore extends InMemorySharedPreferencesStore {
  _FailingStore(Map<String, List<String>> stored)
    : super.withData({
        for (final MapEntry(:key, :value) in stored.entries)
          'flutter.$key': value,
      });

  /// How many of the next writes the platform answers with false.
  int writesToTurnDown = 0;

  /// What every write throws while set.
  Exception? error;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (error case final error?) throw error;
    if (writesToTurnDown > 0) {
      writesToTurnDown--;
      return false;
    }
    return super.setValue(valueType, key, value);
  }
}

void main() {
  group(EffectShortcutsRepository, () {
    late SharedPreferences prefs;

    Future<EffectShortcutsRepository> buildRepository([
      Map<String, Object> stored = const {},
    ]) async {
      SharedPreferences.setMockInitialValues(stored);
      prefs = await SharedPreferences.getInstance();
      return EffectShortcutsRepository(prefs);
    }

    /// Known effects from different categories, in no particular order.
    final types = [
      EditorEffectType.echo,
      EditorEffectType.tiltShift,
      EditorEffectType.sparkles,
      EditorEffectType.camcorder,
      EditorEffectType.stutter,
      EditorEffectType.fisheye,
      EditorEffectType.timeSplit,
      EditorEffectType.longExposure,
      EditorEffectType.motionOnly,
      EditorEffectType.timeWarp,
    ];

    group('favorites', () {
      test('are the stored effects this build knows, each once, in the '
          'order they were added', () async {
        final repository = await buildRepository({
          EffectShortcutsRepository.favoritesKey: [
            EditorEffectType.sparkles.name,
            'an_effect_from_a_newer_version',
            EditorEffectType.echo.name,
            EditorEffectType.sparkles.name,
          ],
        });

        expect(repository.favorites, [
          EditorEffectType.sparkles,
          EditorEffectType.echo,
        ]);
      });

      test('are empty before any is added', () async {
        final repository = await buildRepository();

        expect(repository.favorites, isEmpty);
      });
    });

    group('toggleFavorite', () {
      test('adds an effect to the end of the favorites, for good', () async {
        final repository = await buildRepository();

        await repository.toggleFavorite(EditorEffectType.echo);
        await repository.toggleFavorite(EditorEffectType.tiltShift);

        expect(repository.favorites, [
          EditorEffectType.echo,
          EditorEffectType.tiltShift,
        ]);
        expect(EffectShortcutsRepository(prefs).favorites, [
          EditorEffectType.echo,
          EditorEffectType.tiltShift,
        ]);
      });

      test('takes a favorite out again', () async {
        final repository = await buildRepository({
          EffectShortcutsRepository.favoritesKey: [
            EditorEffectType.echo.name,
            EditorEffectType.tiltShift.name,
          ],
        });

        await repository.toggleFavorite(EditorEffectType.echo);

        expect(repository.favorites, [EditorEffectType.tiltShift]);
      });

      test('completes with whether the effect is a favorite now', () async {
        final repository = await buildRepository();

        expect(await repository.toggleFavorite(EditorEffectType.echo), isTrue);
        expect(
          await repository.toggleFavorite(EditorEffectType.echo),
          isFalse,
        );
      });

      test('stars and unstars when toggled twice before the first write '
          'lands, each saying what it did', () async {
        final repository = await buildRepository();

        final results = await Future.wait([
          repository.toggleFavorite(EditorEffectType.echo),
          repository.toggleFavorite(EditorEffectType.echo),
        ]);

        expect(results, [isTrue, isFalse]);
        expect(repository.favorites, isEmpty);
      });

      test('keeps a favorite this build does not know, so a newer version '
          'still finds it', () async {
        final repository = await buildRepository({
          EffectShortcutsRepository.favoritesKey: ['a_newer_effect'],
        });

        await repository.toggleFavorite(EditorEffectType.echo);

        expect(repository.favorites, [EditorEffectType.echo]);
        expect(prefs.getStringList(EffectShortcutsRepository.favoritesKey), [
          'a_newer_effect',
          EditorEffectType.echo.name,
        ]);
      });
    });

    group('recent', () {
      test('are at most ${EffectShortcutsRepository.maxRecent} stored '
          'effects this build knows, the latest first', () async {
        final repository = await buildRepository({
          EffectShortcutsRepository.recentKey: [
            'a_removed_effect',
            for (final type in types) type.name,
          ],
        });

        expect(
          repository.recent,
          types.take(EffectShortcutsRepository.maxRecent),
        );
      });
    });

    group('recordUse', () {
      test('puts the effect first, once', () async {
        final repository = await buildRepository();

        await repository.recordUse(EditorEffectType.echo);
        await repository.recordUse(EditorEffectType.tiltShift);
        await repository.recordUse(EditorEffectType.echo);

        expect(repository.recent, [
          EditorEffectType.echo,
          EditorEffectType.tiltShift,
        ]);
        expect(EffectShortcutsRepository(prefs).recent, repository.recent);
      });

      test('drops the oldest effect past '
          '${EffectShortcutsRepository.maxRecent}, and the ones this build '
          'does not know', () async {
        final full = types.take(EffectShortcutsRepository.maxRecent).toList();
        final repository = await buildRepository({
          EffectShortcutsRepository.recentKey: [
            'a_removed_effect',
            for (final type in full) type.name,
          ],
        });
        final newest = types[EffectShortcutsRepository.maxRecent];

        await repository.recordUse(newest);

        expect(repository.recent, [newest, ...full.take(full.length - 1)]);
        expect(
          prefs.getStringList(EffectShortcutsRepository.recentKey),
          hasLength(EffectShortcutsRepository.maxRecent),
        );
      });
    });

    group('a write the platform does not save', () {
      late _FailingStore store;

      Future<EffectShortcutsRepository> buildFailing(
        Map<String, List<String>> stored,
      ) async {
        store = _FailingStore(stored);
        final original = SharedPreferencesStorePlatform.instance;
        SharedPreferences.resetStatic();
        SharedPreferencesStorePlatform.instance = store;
        addTearDown(() {
          SharedPreferences.resetStatic();
          SharedPreferencesStorePlatform.instance = original;
        });
        prefs = await SharedPreferences.getInstance();
        return EffectShortcutsRepository(prefs);
      }

      test('throws, and leaves the favorites as they were, when the platform '
          'turns it down', () async {
        final repository = await buildFailing({
          EffectShortcutsRepository.favoritesKey: [
            EditorEffectType.tiltShift.name,
          ],
        });
        store.writesToTurnDown = 1;

        await expectLater(
          repository.toggleFavorite(EditorEffectType.echo),
          throwsA(isA<EffectShortcutsWriteException>()),
        );

        expect(repository.favorites, [EditorEffectType.tiltShift]);
        expect(EffectShortcutsRepository(prefs).favorites, [
          EditorEffectType.tiltShift,
        ]);
      });

      test('throws, and leaves the favorites as they were, when the platform '
          'throws', () async {
        final repository = await buildFailing({
          EffectShortcutsRepository.favoritesKey: [
            EditorEffectType.tiltShift.name,
          ],
        });
        store.error = PlatformException(code: 'disk_full');

        await expectLater(
          repository.toggleFavorite(EditorEffectType.tiltShift),
          throwsA(isA<PlatformException>()),
        );

        expect(repository.favorites, [EditorEffectType.tiltShift]);
      });

      test('throws, and leaves the recent effects as they were', () async {
        final repository = await buildFailing({
          EffectShortcutsRepository.recentKey: [EditorEffectType.stutter.name],
        });
        store.writesToTurnDown = 1;

        await expectLater(
          repository.recordUse(EditorEffectType.echo),
          throwsA(isA<EffectShortcutsWriteException>()),
        );

        expect(repository.recent, [EditorEffectType.stutter]);
      });

      test('lets a toggle waiting behind a failed one decide from what was '
          'saved', () async {
        final repository = await buildFailing({});
        store.writesToTurnDown = 1;

        final failed = repository.toggleFavorite(EditorEffectType.echo);
        final next = repository.toggleFavorite(EditorEffectType.echo);

        await expectLater(
          failed,
          throwsA(isA<EffectShortcutsWriteException>()),
        );
        expect(await next, isTrue);
        expect(repository.favorites, [EditorEffectType.echo]);
      });
    });
  });
}
