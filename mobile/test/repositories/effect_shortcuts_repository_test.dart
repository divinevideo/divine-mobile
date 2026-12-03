import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/repositories/effect_shortcuts_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

      test('cancels out when toggled twice before the first write '
          'lands', () async {
        final repository = await buildRepository();

        await Future.wait([
          repository.toggleFavorite(EditorEffectType.echo),
          repository.toggleFavorite(EditorEffectType.echo),
        ]);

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
  });
}
