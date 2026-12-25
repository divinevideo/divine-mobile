import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/editor_filter_category.dart';
import 'package:openvine/repositories/filter_favorites_repository.dart';
import 'package:openvine/repositories/saved_names_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

/// A preference store the platform saves nothing to.
class _FullStore extends InMemorySharedPreferencesStore {
  _FullStore(super.data) : super.withData();

  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;
}

void main() {
  group(FilterFavoritesRepository, () {
    late SharedPreferences prefs;

    Future<FilterFavoritesRepository> buildRepository([
      List<String>? stored,
    ]) async {
      SharedPreferences.setMockInitialValues({
        FilterFavoritesRepository.favoritesKey: ?stored,
      });
      prefs = await SharedPreferences.getInstance();
      return FilterFavoritesRepository(prefs);
    }

    List<String> names(FilterFavoritesRepository repository) => [
      for (final filter in repository.favorites) filter.name,
    ];

    group('favorites', () {
      test('are the stored filters this build knows, each once, in the order '
          'they were added', () async {
        final repository = await buildRepository([
          'Ruby',
          'A filter from a newer version',
          'Crema',
          'Ruby',
        ]);

        expect(names(repository), ['Ruby', 'Crema']);
      });

      test('are the very filters the picker offers', () async {
        final repository = await buildRepository([
          for (final filter in EditorFilterCategory.allFilters) filter.name,
        ]);

        expect(repository.favorites, EditorFilterCategory.allFilters);
      });

      test('are empty before any is added', () async {
        final repository = await buildRepository();

        expect(repository.favorites, isEmpty);
      });
    });

    group('toggleFavorite', () {
      test('adds a filter to the end of the favorites, for good', () async {
        final repository = await buildRepository();

        expect(await repository.toggleFavorite('Ruby'), isTrue);
        expect(await repository.toggleFavorite('Crema'), isTrue);

        expect(names(repository), ['Ruby', 'Crema']);
        expect(names(FilterFavoritesRepository(prefs)), ['Ruby', 'Crema']);
      });

      test('takes a favorite out again, and keeps one this build does not '
          'know', () async {
        final repository = await buildRepository([
          'A newer filter',
          'Ruby',
          'Crema',
        ]);

        expect(await repository.toggleFavorite('Ruby'), isFalse);

        expect(names(repository), ['Crema']);
        expect(prefs.getStringList(FilterFavoritesRepository.favoritesKey), [
          'A newer filter',
          'Crema',
        ]);
      });

      test('throws, and leaves the favorites as they were, when the platform '
          'does not save', () async {
        final original = SharedPreferencesStorePlatform.instance;
        SharedPreferences.resetStatic();
        SharedPreferencesStorePlatform.instance = _FullStore({
          'flutter.${FilterFavoritesRepository.favoritesKey}': ['Ruby'],
        });
        addTearDown(() {
          SharedPreferences.resetStatic();
          SharedPreferencesStorePlatform.instance = original;
        });
        final repository = FilterFavoritesRepository(
          await SharedPreferences.getInstance(),
        );

        await expectLater(
          repository.toggleFavorite('Crema'),
          throwsA(isA<SavedNamesWriteException>()),
        );

        expect(names(repository), ['Ruby']);
      });
    });
  });
}
