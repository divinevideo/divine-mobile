import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/settings_search/settings_search_cubit.dart';

void main() {
  group(SettingsSearchCubit, () {
    late SettingsSearchCubit cubit;

    setUp(() => cubit = SettingsSearchCubit());
    tearDown(() => cubit.close());

    test('ranks exact titles, prefixes, title words, then synonyms', () {
      const exact = SettingsSearchEntry(
        id: 'exact',
        title: 'Audio',
        breadcrumb: 'Create',
      );
      const prefix = SettingsSearchEntry(
        id: 'prefix',
        title: 'Audio sharing',
        breadcrumb: 'Create',
      );
      const words = SettingsSearchEntry(
        id: 'words',
        title: 'Share audio',
        breadcrumb: 'Create',
      );
      const synonym = SettingsSearchEntry(
        id: 'synonym',
        title: 'Sound',
        breadcrumb: 'Create',
        keywords: 'audio',
      );
      cubit
        ..updateEntries([synonym, words, prefix, exact])
        ..search('audio');
      expect(cubit.state.results, [exact, prefix, words, synonym]);
    });

    test('ranks a padded query like the bare one', () {
      const exact = SettingsSearchEntry(
        id: 'exact',
        title: 'Audio',
        breadcrumb: 'Create',
      );
      const prefix = SettingsSearchEntry(
        id: 'prefix',
        title: 'Audio sharing',
        breadcrumb: 'Create',
      );
      cubit
        ..updateEntries([prefix, exact])
        ..search('  audio  ');
      expect(cubit.state.results, [exact, prefix]);
    });

    test('keeps catalog order between equally ranked matches', () {
      const first = SettingsSearchEntry(
        id: 'first',
        title: 'Audio sharing',
        breadcrumb: 'Create',
      );
      const second = SettingsSearchEntry(
        id: 'second',
        title: 'Audio mix',
        breadcrumb: 'Create',
      );
      cubit
        ..updateEntries([first, second])
        ..search('audio');
      expect(cubit.state.results, [first, second]);
    });

    test('normalizes case, whitespace and composed or decomposed accents', () {
      const entry = SettingsSearchEntry(
        id: 'notifications',
        title: 'Préférences vidéo',
        breadcrumb: 'Paramètres',
      );
      cubit.updateEntries([entry]);
      for (final query in [
        '  VIDEO   preferences  ',
        'pre\u0301fe\u0301rences',
        'VIDÉO',
      ]) {
        cubit.search(query);
        expect(cubit.state.results, [entry], reason: query);
      }
    });

    test('folds letters that do not decompose into a base and a mark', () {
      for (final (title, query) in [
        ('Chủ đề', 'chu de'),
        ('Łódź', 'lodz'),
        ('Søren', 'soren'),
        ('Straße', 'strasse'),
        ('Kısa', 'kisa'),
      ]) {
        final entry = SettingsSearchEntry(
          id: title,
          title: title,
          breadcrumb: 'Settings',
        );
        cubit
          ..updateEntries([entry])
          ..search(query);
        expect(cubit.state.results, [entry], reason: '$query -> $title');
      }
    });

    test('matches CJK substrings without requiring word boundaries', () {
      const entry = SettingsSearchEntry(
        id: 'language',
        title: '应用语言',
        breadcrumb: '设置',
      );
      cubit
        ..updateEntries([entry])
        ..search('语言');
      expect(cubit.state.results, [entry]);
    });

    test(
      'requires every query word and does not match unrelated breadcrumbs',
      () {
        cubit
          ..updateEntries([
            const SettingsSearchEntry(
              id: 'audio',
              title: 'Audio',
              breadcrumb: 'Creating',
              keywords: 'reuse',
            ),
          ])
          ..search('audio reuse');
        expect(cubit.state.results, hasLength(1));
        cubit.search('audio missing');
        expect(cubit.state.results, isEmpty);
        cubit.search('Creating');
        expect(cubit.state.results, isEmpty);
      },
    );

    test('refreshes localized and available entries without losing query', () {
      const english = SettingsSearchEntry(
        id: 'appearance',
        title: 'Appearance',
        breadcrumb: 'App',
      );
      const french = SettingsSearchEntry(
        id: 'appearance',
        title: 'Apparence',
        breadcrumb: 'Appli',
      );
      cubit
        ..updateEntries([english])
        ..search('app');
      expect(cubit.state.results, [english]);
      cubit.updateEntries([french]);
      expect(cubit.state.query, 'app');
      expect(cubit.state.results, [french]);
      cubit.updateEntries([]);
      expect(cubit.state.results, isEmpty);
    });

    test(
      'a query typed before the catalog arrives is matched once it does',
      () {
        const entry = SettingsSearchEntry(
          id: 'appearance',
          title: 'Appearance',
          breadcrumb: 'App',
        );
        cubit.search('app');
        expect(cubit.state.isSearching, isTrue);
        expect(cubit.state.hasEntries, isFalse);
        cubit.updateEntries([entry]);
        expect(cubit.state.hasEntries, isTrue);
        expect(cubit.state.results, [entry]);
      },
    );

    test('empty and cleared queries restore normal Settings', () {
      cubit.search('missing');
      expect(cubit.state.isSearching, isTrue);
      expect(cubit.state.results, isEmpty);
      cubit.search('  ');
      expect(cubit.state.isSearching, isFalse);
    });
  });
}
