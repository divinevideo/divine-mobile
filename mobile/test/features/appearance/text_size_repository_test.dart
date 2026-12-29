import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/features/appearance/models/text_size.dart';
import 'package:openvine/features/appearance/repositories/text_size_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockSharedPreferences extends Mock implements SharedPreferences {}

void main() {
  group(TextSizeRepository, () {
    late _MockSharedPreferences prefs;
    late TextSizeRepository repository;

    setUp(() {
      prefs = _MockSharedPreferences();
      repository = TextSizeRepository(prefs);
    });

    group('load', () {
      test('follows the device when nothing is stored', () {
        when(() => prefs.getString('text_size_preference')).thenReturn(null);

        expect(repository.load(), TextSize.system);
      });

      test('returns the stored size', () {
        when(
          () => prefs.getString('text_size_preference'),
        ).thenReturn('extraLarge');

        expect(repository.load(), TextSize.extraLarge);
      });

      test('follows the device when the stored value is unknown', () {
        when(
          () => prefs.getString('text_size_preference'),
        ).thenReturn('gigantic');

        expect(repository.load(), TextSize.system);
      });
    });

    group('save', () {
      test('stores the enum name', () async {
        when(
          () => prefs.setString('text_size_preference', 'large'),
        ).thenAnswer((_) async => true);

        await repository.save(TextSize.large);

        verify(
          () => prefs.setString('text_size_preference', 'large'),
        ).called(1);
      });

      test('reports a rejected write', () {
        when(
          () => prefs.setString('text_size_preference', 'large'),
        ).thenAnswer((_) async => false);

        expect(() => repository.save(TextSize.large), throwsStateError);
      });
    });
  });
}
