import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/filter_favorites/filter_favorites_cubit.dart';
import 'package:openvine/models/video_editor/editor_filter_category.dart';
import 'package:openvine/models/video_editor/favorite_toggle_result.dart';
import 'package:openvine/repositories/filter_favorites_repository.dart';
import 'package:openvine/repositories/saved_names_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockFilterFavoritesRepository extends Mock
    implements FilterFavoritesRepository {}

void main() {
  group(FilterFavoritesCubit, () {
    final ruby = editorFilterNamed('Ruby')!;
    final crema = editorFilterNamed('Crema')!;
    late FilterFavoritesRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        FilterFavoritesRepository.favoritesKey: ['Ruby'],
      });
      repository = FilterFavoritesRepository(
        await SharedPreferences.getInstance(),
      );
    });

    FilterFavoritesCubit buildCubit() =>
        FilterFavoritesCubit(repository: repository);

    test('starts with the stored favorites', () {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      expect(cubit.state.favorites, [ruby]);
      expect(cubit.state.isFavorite('Ruby'), isTrue);
      expect(cubit.state.isFavorite('Crema'), isFalse);
    });

    group('toggleFavorite', () {
      blocTest<FilterFavoritesCubit, FilterFavoritesState>(
        'adds a filter to the end of the favorites',
        build: buildCubit,
        act: (cubit) async => expect(
          await cubit.toggleFavorite('Crema'),
          FavoriteToggleResult.added,
        ),
        expect: () => [
          FilterFavoritesState(favorites: [ruby, crema]),
        ],
        verify: (_) => expect(repository.favorites, [ruby, crema]),
      );

      blocTest<FilterFavoritesCubit, FilterFavoritesState>(
        'takes a favorite out again',
        build: buildCubit,
        act: (cubit) async => expect(
          await cubit.toggleFavorite('Ruby'),
          FavoriteToggleResult.removed,
        ),
        expect: () => [const FilterFavoritesState()],
      );

      test('completes overlapping toggles each with what it did', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final results = await Future.wait([
          cubit.toggleFavorite('Crema'),
          cubit.toggleFavorite('Crema'),
        ]);

        expect(results, [
          FavoriteToggleResult.added,
          FavoriteToggleResult.removed,
        ]);
        expect(cubit.state.favorites, [ruby]);
      });

      test('stores the favorite even once the editor closed before it '
          'landed', () async {
        final cubit = buildCubit();
        final toggled = cubit.toggleFavorite('Crema');
        await cubit.close();

        expect(await toggled, FavoriteToggleResult.added);
        expect(repository.favorites, [ruby, crema]);
      });

      group('when the change is not saved', () {
        late _MockFilterFavoritesRepository failing;

        setUp(() {
          failing = _MockFilterFavoritesRepository();
          when(() => failing.favorites).thenReturn([ruby]);
          when(() => failing.toggleFavorite(any())).thenAnswer(
            (_) async => throw const SavedNamesWriteException(
              FilterFavoritesRepository.favoritesKey,
            ),
          );
        });

        blocTest<FilterFavoritesCubit, FilterFavoritesState>(
          'fails, and keeps the favorites as they were',
          build: () => FilterFavoritesCubit(repository: failing),
          act: (cubit) async => expect(
            await cubit.toggleFavorite('Crema'),
            FavoriteToggleResult.failed,
          ),
          errors: () => [isA<SavedNamesWriteException>()],
          verify: (cubit) => expect(cubit.state.favorites, [ruby]),
        );
      });
    });
  });
}
