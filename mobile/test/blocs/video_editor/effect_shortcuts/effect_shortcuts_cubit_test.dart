import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/effect_shortcuts/effect_shortcuts_cubit.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/favorite_toggle_result.dart';
import 'package:openvine/repositories/effect_shortcuts_repository.dart';
import 'package:openvine/repositories/saved_names_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockEffectShortcutsRepository extends Mock
    implements EffectShortcutsRepository {}

void main() {
  setUpAll(() => registerFallbackValue(EditorEffectType.echo));

  group(EffectShortcutsCubit, () {
    late EffectShortcutsRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        EffectShortcutsRepository.favoritesKey: [
          EditorEffectType.echo.name,
          'an_effect_from_a_newer_version',
        ],
        EffectShortcutsRepository.recentKey: [
          EditorEffectType.stutter.name,
          EditorEffectType.fisheye.name,
        ],
      });
      repository = EffectShortcutsRepository(
        await SharedPreferences.getInstance(),
      );
    });

    EffectShortcutsCubit buildCubit() =>
        EffectShortcutsCubit(repository: repository);

    test('starts with the stored favorites and recent effects this build '
        'knows', () {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      expect(
        cubit.state,
        const EffectShortcutsState(
          favorites: [EditorEffectType.echo],
          recent: [EditorEffectType.stutter, EditorEffectType.fisheye],
        ),
      );
      expect(cubit.state.isFavorite(EditorEffectType.echo), isTrue);
      expect(cubit.state.isFavorite(EditorEffectType.stutter), isFalse);
    });

    group('toggleFavorite', () {
      blocTest<EffectShortcutsCubit, EffectShortcutsState>(
        'adds an effect to the end of the favorites',
        build: buildCubit,
        act: (cubit) => cubit.toggleFavorite(EditorEffectType.tiltShift),
        expect: () => [
          isA<EffectShortcutsState>().having(
            (state) => state.favorites,
            'favorites',
            [EditorEffectType.echo, EditorEffectType.tiltShift],
          ),
        ],
        verify: (_) => expect(repository.favorites, [
          EditorEffectType.echo,
          EditorEffectType.tiltShift,
        ]),
      );

      blocTest<EffectShortcutsCubit, EffectShortcutsState>(
        'takes a favorite out again',
        build: buildCubit,
        act: (cubit) => cubit.toggleFavorite(EditorEffectType.echo),
        expect: () => [
          isA<EffectShortcutsState>().having(
            (state) => state.favorites,
            'favorites',
            isEmpty,
          ),
        ],
      );

      test('completes with what each toggle did', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        expect(
          await cubit.toggleFavorite(EditorEffectType.tiltShift),
          FavoriteToggleResult.added,
        );
        expect(
          await cubit.toggleFavorite(EditorEffectType.tiltShift),
          FavoriteToggleResult.removed,
        );
      });

      test('completes overlapping toggles each with what it did', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final results = await Future.wait([
          cubit.toggleFavorite(EditorEffectType.tiltShift),
          cubit.toggleFavorite(EditorEffectType.tiltShift),
        ]);

        expect(results, [
          FavoriteToggleResult.added,
          FavoriteToggleResult.removed,
        ]);
        expect(cubit.state.favorites, [EditorEffectType.echo]);
      });

      group('when the change is not saved', () {
        late _MockEffectShortcutsRepository failing;

        setUp(() {
          failing = _MockEffectShortcutsRepository();
          when(() => failing.favorites).thenReturn([EditorEffectType.echo]);
          when(() => failing.recent).thenReturn(const []);
          when(() => failing.toggleFavorite(any())).thenAnswer(
            (_) async => throw const SavedNamesWriteException(
              EffectShortcutsRepository.favoritesKey,
            ),
          );
        });

        blocTest<EffectShortcutsCubit, EffectShortcutsState>(
          'fails, and keeps the favorites as they were',
          build: () => EffectShortcutsCubit(repository: failing),
          act: (cubit) async => expect(
            await cubit.toggleFavorite(EditorEffectType.tiltShift),
            FavoriteToggleResult.failed,
          ),
          errors: () => [isA<SavedNamesWriteException>()],
          verify: (cubit) =>
              expect(cubit.state.favorites, [EditorEffectType.echo]),
        );
      });
    });

    group('recordUse', () {
      blocTest<EffectShortcutsCubit, EffectShortcutsState>(
        'puts the used effect first',
        build: buildCubit,
        act: (cubit) => cubit.recordUse(EditorEffectType.fisheye),
        expect: () => [
          isA<EffectShortcutsState>().having(
            (state) => state.recent,
            'recent',
            [EditorEffectType.fisheye, EditorEffectType.stutter],
          ),
        ],
      );

      test('stores the use even once the editor closed before it '
          'landed', () async {
        final cubit = buildCubit();
        final recorded = cubit.recordUse(EditorEffectType.sparkles);
        await cubit.close();

        await expectLater(recorded, completes);
        expect(repository.recent.first, EditorEffectType.sparkles);
      });
    });
  });
}
