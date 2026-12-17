import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/startup/startup_phases.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import '../mocks/mock_path_provider_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('sweepRetiredGreenlightFiles', () {
    test(
      'sweeps abandoned Greenlight files without deleting other media',
      () async {
        final temporary = await Directory.systemTemp.createTemp();
        addTearDown(() => temporary.delete(recursive: true));
        final originalPaths = PathProviderPlatform.instance;
        PathProviderPlatform.instance = MockPathProviderPlatform()
          ..setTemporaryPath(temporary.path);
        addTearDown(() => PathProviderPlatform.instance = originalPaths);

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
