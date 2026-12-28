// ABOUTME: Tests that the stickers used last are kept newest first, each once,
// ABOUTME: and only as many as the sheet shows.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/repositories/recent_stickers_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group(RecentStickersRepository, () {
    Future<RecentStickersRepository> buildRepository([
      List<String>? stored,
    ]) async {
      SharedPreferences.setMockInitialValues({
        RecentStickersRepository.recentKey: ?stored,
      });
      return RecentStickersRepository(await SharedPreferences.getInstance());
    }

    group('assetPaths', () {
      test('are empty before any sticker is used', () async {
        expect((await buildRepository()).assetPaths, isEmpty);
      });
    });

    group('remember', () {
      test('puts the sticker first', () async {
        final repository = await buildRepository(['a', 'b']);

        await repository.remember('c');

        expect(repository.assetPaths, equals(['c', 'a', 'b']));
      });

      test('moves a sticker used before to the front', () async {
        final repository = await buildRepository(['a', 'b', 'c']);

        await repository.remember('c');

        expect(repository.assetPaths, equals(['c', 'a', 'b']));
      });

      test('forgets the oldest one past the limit', () async {
        final full = [
          for (var i = 0; i < RecentStickersRepository.maxCount; i++) '$i',
        ];
        final repository = await buildRepository(full);

        await repository.remember('new');

        expect(
          repository.assetPaths,
          equals(['new', ...full.take(full.length - 1)]),
        );
      });
    });
  });
}
