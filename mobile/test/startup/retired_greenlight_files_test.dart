import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/startup/startup_phases.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:unified_logger/unified_logger.dart';

import '../mocks/mock_path_provider_platform.dart';

/// A retired Greenlight directory that is present but cannot be deleted.
class _UndeletableDirectory extends Fake implements Directory {
  _UndeletableDirectory(this.path);

  @override
  final String path;

  @override
  bool existsSync() => true;

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) async =>
      throw FileSystemException(
        'Operation not permitted',
        path,
        const OSError('Operation not permitted', 1),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('sweepRetiredGreenlightFiles', () {
    late PathProviderPlatform originalPaths;
    late LogCaptureService logCapture;

    setUp(() async {
      originalPaths = PathProviderPlatform.instance;
      logCapture = LogCaptureService();
      await logCapture.clearAllLogs();
    });

    tearDown(() async {
      PathProviderPlatform.instance = originalPaths;
      await logCapture.clearAllLogs();
    });

    LogEntry sweepWarning() => logCapture.getRecentLogs().singleWhere(
      (entry) =>
          entry.message ==
          'Could not remove retired Greenlight temporary files',
    );

    test(
      'logs and completes when the temporary directory is unavailable',
      () async {
        // No temporary path: path_provider throws MissingPlatformDirectoryException.
        PathProviderPlatform.instance = MockPathProviderPlatform();

        await expectLater(sweepRetiredGreenlightFiles(), completes);

        final warning = sweepWarning();
        expect(warning.level, LogLevel.warning);
        expect(warning.category, LogCategory.storage);
        expect(warning.error, contains('MissingPlatformDirectoryException'));
        expect(warning.stackTrace, isNotNull);
      },
    );

    test(
      'logs and completes when the retired files cannot be deleted',
      () async {
        final temporary = await Directory.systemTemp.createTemp();
        addTearDown(() => temporary.delete(recursive: true));
        PathProviderPlatform.instance = MockPathProviderPlatform()
          ..setTemporaryPath(temporary.path);
        final legacyPath = p.join(temporary.path, 'divine-parent-consent');

        await IOOverrides.runZoned(
          () => expectLater(sweepRetiredGreenlightFiles(), completes),
          createDirectory: (path) => path == legacyPath
              ? _UndeletableDirectory(path)
              : Directory.fromRawPath(Uint8List.fromList(utf8.encode(path))),
        );

        final warning = sweepWarning();
        expect(warning.level, LogLevel.warning);
        expect(warning.error, 'FileSystemException (OS error 1)');
        expect(warning.error, isNot(contains(legacyPath)));
        expect(warning.stackTrace, isNotNull);
      },
    );

    test(
      'sweeps abandoned Greenlight files without deleting other media',
      () async {
        final temporary = await Directory.systemTemp.createTemp();
        addTearDown(() => temporary.delete(recursive: true));
        PathProviderPlatform.instance = MockPathProviderPlatform()
          ..setTemporaryPath(temporary.path);

        final legacy = Directory(
          p.join(temporary.path, 'divine-parent-consent'),
        );
        final clip = File(p.join(legacy.path, 'session-test', 'clip.mp4'));
        final snapshot = File(p.join(legacy.path, 'session-test', 'upload'));
        final unrelatedClip = File(p.join(temporary.path, 'draft.mp4'));
        await clip.create(recursive: true);
        await snapshot.create();
        await unrelatedClip.create();

        await sweepRetiredGreenlightFiles();
        expect(legacy.existsSync(), isFalse);
        expect(unrelatedClip.existsSync(), isTrue);

        await sweepRetiredGreenlightFiles();
        expect(legacy.existsSync(), isFalse);
      },
    );
  });
}
