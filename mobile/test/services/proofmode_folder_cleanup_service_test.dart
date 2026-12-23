// ABOUTME: Tests for ProofModeFolderCleanupService with real folders on disk
// ABOUTME: Folders are laid out the way ProofMode writes them on each platform

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/proofmode_folder_cleanup_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/proofmode_folders.dart';
import '../mocks/mock_path_provider_platform.dart';

void main() {
  group(ProofModeFolderCleanupService, () {
    late PathProviderPlatform originalPathProvider;
    late Directory root;
    late Directory documents;
    late ProofModeFolders proofs;

    setUp(() {
      root = Directory.systemTemp.createTempSync('proofmode_folder_cleanup');
      documents = Directory(p.join(root.path, 'documents'))..createSync();
      final support = Directory(p.join(root.path, 'support'))..createSync();
      proofs = ProofModeFolders(documents: documents, support: support);
      originalPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = MockPathProviderPlatform()
        ..setApplicationDocumentsPath(documents.path)
        ..setApplicationSupportPath(support.path);
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      PathProviderPlatform.instance = originalPathProvider;
      root.deleteSync(recursive: true);
    });

    File media(String name, {String? bytes}) =>
        File(p.join(documents.path, name))..writeAsStringSync(bytes ?? name);

    Future<Iterable<String> Function()> captureWarnings() async {
      final logs = LogCaptureService();
      await logs.clearAllLogs();
      addTearDown(logs.clearAllLogs);
      return () => [
        for (final entry in logs.getRecentLogs(minLevel: LogLevel.warning))
          if (entry.name == '$ProofModeFolderCleanupService') entry.message,
      ];
    }

    group('findFoldersOf', () {
      for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
        test('finds both folders of a video that was signed after its first '
            'proof on ${platform.name}', () async {
          debugDefaultTargetPlatformOverride = platform;
          final video = media('VID_1.mp4', bytes: 'unsigned');
          final first = proofs.prove(video);
          video.writeAsStringSync('signed');
          final second = proofs.prove(video);
          proofs.prove(media('VID_2.mp4'));

          expect(
            await ProofModeFolderCleanupService.findFoldersOf({video.path}),
            {first.path, second.path},
          );
        });
      }

      test('finds a folder that names no file by the hash its clip '
          'remembers', () async {
        final video = media('VID_1.mp4', bytes: 'unsigned');
        final proof = ProofModeFolders.proofOf(video);
        final folder = proofs.prove(video, cutShort: true);
        video.writeAsStringSync('signed');

        expect(
          await ProofModeFolderCleanupService.findFoldersOf(
            {video.path},
            proofsByFileName: {'VID_1.mp4': proof},
          ),
          {folder.path},
        );
      });

      test('finds a folder that names no file by the bytes of the '
          'file', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video, cutShort: true);

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({video.path}),
          {folder.path},
        );
      });

      test('finds a folder with a damaged record by the bytes of the '
          'file', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video, cutShort: true);
        File(
          p.join(folder.path, '${ProofModeFolders.hashOf(video)}.proof.json'),
        ).writeAsStringSync('{"File Path": "VID_');

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({video.path}),
          {folder.path},
        );
      });

      test('still finds the folder by its file when the stored proof is '
          'damaged', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video);

        expect(
          await ProofModeFolderCleanupService.findFoldersOf(
            {video.path},
            proofsByFileName: {'VID_1.mp4': '{"videoHash": "12'},
          ),
          {folder.path},
        );
      });

      test('finds the folder of a file that is already gone', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video);
        video.deleteSync();

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({video.path}),
          {folder.path},
        );
      });

      // iOS moves Documents on an app update, so a stored path can be old.
      test('leaves out the folder of a file that is still in Documents when '
          'an old path to it goes', () async {
        final video = media('VID_1.mp4');
        proofs.prove(video);

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({
            p.join(root.path, 'old_container', 'VID_1.mp4'),
          }),
          isEmpty,
        );
      });

      test('leaves out the folder of a recording that is still there when an '
          'edit of it goes', () async {
        final recording = media('VID_1.mp4');
        proofs.prove(recording);
        final edit = media('stabilized.mp4');
        final editFolder = proofs.prove(edit);

        expect(
          await ProofModeFolderCleanupService.findFoldersOf(
            {edit.path},
            proofsByFileName: {
              'stabilized.mp4': ProofModeFolders.proofOf(recording),
            },
          ),
          {editFolder.path},
        );
      });

      test('leaves out the folder while a copy of the file is still '
          'there', () async {
        final original = media('VID_1.mp4', bytes: 'same');
        proofs.prove(original);
        media('copy.mp4', bytes: 'same');
        final unrelated = media('VID_2.mp4');
        final unrelatedFolder = proofs.prove(unrelated);

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({
            original.path,
            unrelated.path,
          }),
          {unrelatedFolder.path},
        );
      });

      test('leaves out the folder of a file that is already gone while a copy '
          'of it is still there', () async {
        final original = media('VID_1.mp4', bytes: 'same');
        proofs.prove(original);
        media('copy.mp4', bytes: 'same');
        final unrelated = media('VID_2.mp4');
        final unrelatedFolder = proofs.prove(unrelated);
        media('VID_3.mp4');
        original.deleteSync();
        unrelated.deleteSync();

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({
            original.path,
            unrelated.path,
          }),
          {unrelatedFolder.path},
        );
      });

      test('finds the folder with the last copy of a file', () async {
        final original = media('VID_1.mp4', bytes: 'same');
        final folder = proofs.prove(original);
        final copy = media('copy.mp4', bytes: 'same');
        original.deleteSync();

        expect(
          await ProofModeFolderCleanupService.findFoldersOf(
            {copy.path},
            proofsByFileName: {'copy.mp4': ProofModeFolders.proofOf(copy)},
          ),
          {folder.path},
        );
      });

      // Hashing a long imported video takes seconds on a phone.
      test('does not hash files while every folder names one', () async {
        final original = media('VID_1.mp4', bytes: 'same');
        proofs.prove(original);
        final copy = media('copy.mp4', bytes: 'same');
        original.deleteSync();

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({copy.path}),
          isEmpty,
        );
      });

      test('finds a second folder that was cut short beside the '
          'first', () async {
        final video = media('VID_1.mp4', bytes: 'unsigned');
        final first = proofs.prove(video);
        video.writeAsStringSync('signed');
        final second = proofs.prove(video, cutShort: true);

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({video.path}),
          {first.path, second.path},
        );
      });

      test('finds the folder when a file and its copy go together', () async {
        final original = media('VID_1.mp4', bytes: 'same');
        final folder = proofs.prove(original);
        final copy = media('copy.mp4', bytes: 'same');

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({
            original.path,
            copy.path,
          }),
          {folder.path},
        );
      });

      test('leaves out other folders in Documents on iOS', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video);
        final stickers = Directory(p.join(documents.path, 'VID_1.mp4_frames'))
          ..createSync();
        File(
          p.join(stickers.path, 'VID_1.mp4_frames.proof.json'),
        ).writeAsStringSync(jsonEncode({'File Path': 'VID_1.mp4'}));

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({video.path}),
          {folder.path},
        );
      });

      test('finds nothing where ProofMode does not run', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final video = media('VID_1.mp4');
        proofs.prove(video);
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({video.path}),
          isEmpty,
        );
      });

      test(
        'still finds the other folders when it cannot read a file',
        () async {
          final unreadable = media('imported.mp4', bytes: 'same length 1');
          final copyLike = media('kept.mp4', bytes: 'same length 2');
          final video = media('VID_1.mp4', bytes: 'same length 3');
          final folder = proofs.prove(video, cutShort: true);
          for (final file in [unreadable, copyLike]) {
            Process.runSync('chmod', ['000', file.path]);
          }

          expect(
            await ProofModeFolderCleanupService.findFoldersOf({
              unreadable.path,
              video.path,
            }),
            {folder.path},
          );
        },
        skip: !Platform.isMacOS && !Platform.isLinux,
      );

      test('finds a folder by its own path while there is no copy', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video, cutShort: true);
        final copied = media('VID_2.mp4');
        final copiedFolder = proofs.prove(copied, cutShort: true);
        copied.copySync(p.join(proofs.documents.path, 'copy.mp4'));
        video.deleteSync();
        copied.deleteSync();

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({
            folder.path,
            copiedFolder.path,
          }),
          {folder.path},
        );
      });

      test('logs a search that fails and says so', () async {
        final warnings = await captureWarnings();
        final video = media('VID_1.mp4');
        proofs.prove(video);
        PathProviderPlatform.instance = MockPathProviderPlatform();

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({video.path}),
          isNull,
        );

        expect(
          warnings(),
          contains(contains('Failed to find ProofMode folders')),
        );
      });

      // An isolate never answers inside a widget test's fake clock, so this
      // test hangs if the search starts one.
      testWidgets('starts no background work without proof folders', (
        tester,
      ) async {
        final video = media('VID_1.mp4');

        expect(
          await ProofModeFolderCleanupService.findFoldersOf({video.path}),
          isEmpty,
        );
      }, timeout: const Timeout(Duration(seconds: 10)));
    });

    group('deleteFolders', () {
      test('says nothing about a folder that is already gone', () async {
        final warnings = await captureWarnings();
        final gone = proofs.prove(media('VID_1.mp4'))
          ..deleteSync(recursive: true);
        final folder = proofs.prove(media('VID_2.mp4'));

        await ProofModeFolderCleanupService.deleteFolders({
          gone.path,
          folder.path,
        });

        expect(folder.existsSync(), isFalse);
        expect(warnings(), isEmpty);
      });

      test(
        'returns a folder it cannot delete and still deletes the others',
        () async {
          final warnings = await captureWarnings();
          final locked = proofs.prove(media('VID_1.mp4'));
          final folder = proofs.prove(media('VID_2.mp4'));
          Process.runSync('chmod', ['555', locked.path]);
          addTearDown(() => Process.runSync('chmod', ['755', locked.path]));

          final undeleted = await ProofModeFolderCleanupService.deleteFolders({
            locked.path,
            folder.path,
          });

          expect(undeleted, {locked.path});
          expect(locked.existsSync(), isTrue);
          expect(folder.existsSync(), isFalse);
          expect(warnings(), contains(contains(p.basename(locked.path))));
        },
        skip: !Platform.isMacOS && !Platform.isLinux,
      );
    });
  });
}
