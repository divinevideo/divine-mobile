// ABOUTME: Tests for recap_share_cache — per-share export folders and cleanup

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/utils/recap_share_cache.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePathProvider extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  _FakePathProvider(this.temporaryPath);

  final String temporaryPath;

  @override
  Future<String?> getTemporaryPath() async => temporaryPath;
}

void main() {
  group('recap share cache', () {
    late PathProviderPlatform original;
    late Directory temp;

    setUp(() {
      original = PathProviderPlatform.instance;
      temp = Directory.systemTemp.createTempSync('recap-share-test-');
      PathProviderPlatform.instance = _FakePathProvider(temp.path);
    });

    tearDown(() {
      PathProviderPlatform.instance = original;
      temp.deleteSync(recursive: true);
    });

    group('createRecapShareDirectory', () {
      test('gives each share its own folder in the cache', () async {
        final first = await createRecapShareDirectory();
        final second = await createRecapShareDirectory();

        expect(first.path, isNot(second.path));
        expect(first.existsSync(), isTrue);
        expect(second.existsSync(), isTrue);
        expect(path.isWithin(temp.path, first.path), isTrue);
      });
    });

    group('pruneRecapShareCache', () {
      test('keeps an export made within the last day', () async {
        final export = await createRecapShareDirectory();

        await pruneRecapShareCache();

        expect(export.existsSync(), isTrue);
      });
    });

    group('clearRecapShareCache', () {
      test('deletes every export, however recent', () async {
        final export = await createRecapShareDirectory();
        File(path.join(export.path, 'Divine-recap.mp4')).writeAsBytesSync([1]);

        await clearRecapShareCache();

        expect(export.existsSync(), isFalse);
      });

      test('completes when nothing was ever exported', () async {
        await expectLater(clearRecapShareCache(), completes);
      });
    });
  });
}
