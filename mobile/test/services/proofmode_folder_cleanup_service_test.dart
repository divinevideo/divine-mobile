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

    group('deleteFoldersOf', () {
      for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
        test('deletes both folders of a video that was signed after its first '
            'proof on ${platform.name}', () async {
          debugDefaultTargetPlatformOverride = platform;
          final video = media('VID_1.mp4', bytes: 'unsigned');
          final first = proofs.prove(video);
          video.writeAsStringSync('signed');
          final second = proofs.prove(video);
          final other = proofs.prove(media('VID_2.mp4'));

          await ProofModeFolderCleanupService.deleteFoldersOf({video.path});

          expect(first.existsSync(), isFalse);
          expect(second.existsSync(), isFalse);
          expect(other.existsSync(), isTrue);
        });
      }

      test('deletes a folder that names no file by the hash its clip '
          'remembers', () async {
        final video = media('VID_1.mp4', bytes: 'unsigned');
        final proof = ProofModeFolders.proofOf(video);
        final folder = proofs.prove(video, cutShort: true);
        video.writeAsStringSync('signed');

        await ProofModeFolderCleanupService.deleteFoldersOf(
          {video.path},
          proofsByFileName: {'VID_1.mp4': proof},
        );

        expect(folder.existsSync(), isFalse);
      });

      test('deletes a folder that names no file by the bytes of the '
          'file', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video, cutShort: true);

        await ProofModeFolderCleanupService.deleteFoldersOf({video.path});

        expect(folder.existsSync(), isFalse);
      });

      test('deletes a folder with a damaged record by the bytes of the '
          'file', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video, cutShort: true);
        File(
          p.join(folder.path, '${ProofModeFolders.hashOf(video)}.proof.json'),
        ).writeAsStringSync('{"File Path": "VID_');

        await ProofModeFolderCleanupService.deleteFoldersOf({video.path});

        expect(folder.existsSync(), isFalse);
      });

      test('still finds the folder by its file when the stored proof is '
          'damaged', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video);

        await ProofModeFolderCleanupService.deleteFoldersOf(
          {video.path},
          proofsByFileName: {'VID_1.mp4': '{"videoHash": "12'},
        );

        expect(folder.existsSync(), isFalse);
      });

      test('deletes the folder of a file that is already gone', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video);
        video.deleteSync();

        await ProofModeFolderCleanupService.deleteFoldersOf({video.path});

        expect(folder.existsSync(), isFalse);
      });

      // iOS moves Documents on an app update, so a stored path can be old.
      test('keeps the folder of a file that is still in Documents when an old '
          'path to it goes', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video);

        await ProofModeFolderCleanupService.deleteFoldersOf({
          p.join(root.path, 'old_container', 'VID_1.mp4'),
        });

        expect(folder.existsSync(), isTrue);
      });

      test('keeps the folder of a recording that is still there when an edit '
          'of it goes', () async {
        final recording = media('VID_1.mp4');
        final recordingFolder = proofs.prove(recording);
        final edit = media('stabilized.mp4');
        final editFolder = proofs.prove(edit);

        await ProofModeFolderCleanupService.deleteFoldersOf(
          {edit.path},
          proofsByFileName: {
            'stabilized.mp4': ProofModeFolders.proofOf(recording),
          },
        );

        expect(editFolder.existsSync(), isFalse);
        expect(recordingFolder.existsSync(), isTrue);
      });

      test('keeps the folder while a copy of the file is still '
          'there', () async {
        final original = media('VID_1.mp4', bytes: 'same');
        final folder = proofs.prove(original);
        media('copy.mp4', bytes: 'same');
        final unrelated = media('VID_2.mp4');
        final unrelatedFolder = proofs.prove(unrelated);

        await ProofModeFolderCleanupService.deleteFoldersOf({
          original.path,
          unrelated.path,
        });

        expect(folder.existsSync(), isTrue);
        expect(unrelatedFolder.existsSync(), isFalse);
      });

      test('deletes the folder with the last copy of a file', () async {
        final original = media('VID_1.mp4', bytes: 'same');
        final folder = proofs.prove(original);
        final copy = media('copy.mp4', bytes: 'same');
        original.deleteSync();

        await ProofModeFolderCleanupService.deleteFoldersOf(
          {copy.path},
          proofsByFileName: {'copy.mp4': ProofModeFolders.proofOf(copy)},
        );

        expect(folder.existsSync(), isFalse);
      });

      // Hashing a long imported video takes seconds on a phone.
      test('does not hash files while every folder names one', () async {
        final original = media('VID_1.mp4', bytes: 'same');
        final folder = proofs.prove(original);
        final copy = media('copy.mp4', bytes: 'same');
        original.deleteSync();

        await ProofModeFolderCleanupService.deleteFoldersOf({copy.path});

        expect(folder.existsSync(), isTrue);
      });

      test('deletes a second folder that was cut short beside the '
          'first', () async {
        final video = media('VID_1.mp4', bytes: 'unsigned');
        final first = proofs.prove(video);
        video.writeAsStringSync('signed');
        final second = proofs.prove(video, cutShort: true);

        await ProofModeFolderCleanupService.deleteFoldersOf({video.path});

        expect(first.existsSync(), isFalse);
        expect(second.existsSync(), isFalse);
      });

      test('deletes the folder when a file and its copy go '
          'together', () async {
        final original = media('VID_1.mp4', bytes: 'same');
        final folder = proofs.prove(original);
        final copy = media('copy.mp4', bytes: 'same');

        await ProofModeFolderCleanupService.deleteFoldersOf({
          original.path,
          copy.path,
        });

        expect(folder.existsSync(), isFalse);
      });

      test('leaves other folders in Documents alone on iOS', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video);
        final stickers = Directory(p.join(documents.path, 'VID_1.mp4_frames'))
          ..createSync();
        final record = File(
          p.join(stickers.path, 'VID_1.mp4_frames.proof.json'),
        )..writeAsStringSync(jsonEncode({'File Path': 'VID_1.mp4'}));

        await ProofModeFolderCleanupService.deleteFoldersOf({video.path});

        expect(folder.existsSync(), isFalse);
        expect(record.existsSync(), isTrue);
      });

      test('leaves everything alone where ProofMode does not run', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video);
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

        await ProofModeFolderCleanupService.deleteFoldersOf({video.path});

        expect(folder.existsSync(), isTrue);
      });

      test(
        'logs a folder it cannot delete and still deletes the others',
        () async {
          final logs = LogCaptureService();
          await logs.clearAllLogs();
          addTearDown(logs.clearAllLogs);
          final locked = media('VID_1.mp4');
          final lockedFolder = proofs.prove(locked);
          final video = media('VID_2.mp4');
          final folder = proofs.prove(video);
          Process.runSync('chmod', ['555', lockedFolder.path]);
          addTearDown(
            () => Process.runSync('chmod', ['755', lockedFolder.path]),
          );

          await ProofModeFolderCleanupService.deleteFoldersOf({
            locked.path,
            video.path,
          });

          expect(lockedFolder.existsSync(), isTrue);
          expect(folder.existsSync(), isFalse);
          expect(
            logs
                .getRecentLogs(minLevel: LogLevel.warning)
                .map((entry) => entry.message),
            contains(contains(p.basename(lockedFolder.path))),
          );
        },
        skip: !Platform.isMacOS && !Platform.isLinux,
      );

      test(
        'still deletes the other folders when it cannot read a file',
        () async {
          final unreadable = media('imported.mp4', bytes: 'same length 1');
          final copyLike = media('kept.mp4', bytes: 'same length 2');
          final video = media('VID_1.mp4', bytes: 'same length 3');
          final folder = proofs.prove(video, cutShort: true);
          for (final file in [unreadable, copyLike]) {
            Process.runSync('chmod', ['000', file.path]);
          }

          await ProofModeFolderCleanupService.deleteFoldersOf({
            unreadable.path,
            video.path,
          });

          expect(folder.existsSync(), isFalse);
        },
        skip: !Platform.isMacOS && !Platform.isLinux,
      );

      // An isolate never answers inside a widget test's fake clock, so this
      // test hangs if the cleanup starts one.
      testWidgets('starts no background work without proof folders', (
        tester,
      ) async {
        final video = media('VID_1.mp4');

        await ProofModeFolderCleanupService.deleteFoldersOf({video.path});

        expect(video.existsSync(), isTrue);
      }, timeout: const Timeout(Duration(seconds: 10)));
    });
  });
}
