// ABOUTME: Tests for recap_share_cache — per-share export folders and cleanup

import 'dart:io';

import 'package:flutter/foundation.dart';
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
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      PathProviderPlatform.instance = original;
      temp.deleteSync(recursive: true);
    });

    File androidShareCopy(String name) =>
        File(path.join(temp.path, 'share_plus', name))
          ..createSync(recursive: true)
          ..writeAsBytesSync([1]);

    group('createRecapShareFile', () {
      test('gives each share its own folder in the cache', () async {
        final first = await createRecapShareFile();
        final second = await createRecapShareFile();

        expect(first.path, isNot(second.path));
        expect(first.parent.existsSync(), isTrue);
        expect(second.parent.existsSync(), isTrue);
        expect(path.isWithin(temp.path, first.path), isTrue);
      });
    });

    group('discardRecapShareFile', () {
      test('discards both copies of the dismissed export', () async {
        final export = await createRecapShareFile();
        export.writeAsBytesSync([1]);
        final copy = androidShareCopy(path.basename(export.path));
        final other = androidShareCopy('Divine-recap-export-OTHER.mp4');

        await discardRecapShareFile(export);

        expect(export.parent.existsSync(), isFalse);
        expect(copy.existsSync(), isFalse);
        expect(other.existsSync(), isTrue);
      });
    });

    group('pruneRecapShareCache', () {
      test('keeps an export made within the last day', () async {
        final export = await createRecapShareFile();

        await pruneRecapShareCache();

        expect(export.parent.existsSync(), isTrue);
      });

      test(
        'prunes expired Android recap copies and keeps recent shares',
        () async {
          final expired = androidShareCopy('Divine-recap-export-OLD.mp4')
            ..setLastModifiedSync(
              DateTime.now().subtract(const Duration(days: 2)),
            );
          final recent = androidShareCopy('Divine-recap-export-NEW.mp4');
          final other = androidShareCopy('video.mp4')
            ..setLastModifiedSync(expired.lastModifiedSync());

          await pruneRecapShareCache();

          expect(expired.existsSync(), isFalse);
          expect(recent.existsSync(), isTrue);
          expect(other.existsSync(), isTrue);
        },
      );
    });

    group('clearRecapShareCache', () {
      test('deletes every export, however recent', () async {
        final export = await createRecapShareFile();
        export.writeAsBytesSync([1]);

        await clearRecapShareCache();

        expect(export.existsSync(), isFalse);
      });

      test('clears Android recap copies alongside app exports', () async {
        final recap = androidShareCopy('Divine-recap-export-RECENT.mp4');
        final other = androidShareCopy('video.mp4');

        await clearRecapShareCache();

        expect(recap.existsSync(), isFalse);
        expect(other.existsSync(), isTrue);
      });

      test('completes when nothing was ever exported', () async {
        await expectLater(clearRecapShareCache(), completes);
      });
    });
  });
}
