import 'dart:io';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/blocs/storage/storage_cubit.dart';
import 'package:openvine/constants/storage_cache_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/screens/settings/storage/storage_fix_problems_page.dart';
import 'package:openvine/services/storage_management_service.dart';
import 'package:openvine/utils/byte_size_format.dart';
import 'package:pro_video_editor/pro_video_editor.dart' as editor;

class _MockService extends Mock implements StorageManagementService {}

DivineVideoClip _clip(String id) => DivineVideoClip(
  id: id,
  video: editor.EditorVideo.file(File('/tmp/$id.mp4')),
  duration: const Duration(seconds: 3),
  recordedAt: DateTime(2024),
  targetAspectRatio: model.AspectRatio.square,
  originalAspectRatio: 1,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  Widget wrap(StorageCubit cubit) => MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: BlocProvider.value(
      value: cubit,
      child: const StorageFixProblemsView(),
    ),
  );

  late _MockService service;

  setUpAll(() => registerFallbackValue(<DivineVideoClip>[]));

  setUp(() {
    service = _MockService();
    when(service.videoCacheLimitBytes).thenReturn(kCacheLimitDefaultBytes);
    when(service.isVideoCacheLimitAutomatic).thenReturn(false);
    when(service.cacheUsage).thenAnswer((_) async => CacheUsage.empty);
  });

  /// Opens the reset confirmation sheet.
  Future<void> openResetSheet(WidgetTester tester) async {
    await tester.tap(find.text(l10n.settingsStorageRepairButton));
    await tester.pumpAndSettle();
  }

  group('check library', () {
    testWidgets('starts unchecked and explains what the check does', (
      tester,
    ) async {
      final cubit = StorageCubit(service: service);
      addTearDown(cubit.close);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsStorageScanButton), findsOneWidget);
      expect(find.text(l10n.settingsStorageLibraryDescription), findsOneWidget);
      verifyNever(service.findBrokenClips);
    });

    testWidgets('a check with no broken clips reports a healthy library', (
      tester,
    ) async {
      when(service.findBrokenClips).thenAnswer((_) async => []);
      final cubit = StorageCubit(service: service);
      addTearDown(cubit.close);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageScanButton));
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsStorageLibraryHealthy), findsOneWidget);
    });

    testWidgets('a check with broken clips offers and performs removal', (
      tester,
    ) async {
      when(
        service.findBrokenClips,
      ).thenAnswer((_) async => [_clip('a'), _clip('b')]);
      when(() => service.removeBrokenClips(any())).thenAnswer((_) async {});
      final cubit = StorageCubit(service: service);
      addTearDown(cubit.close);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageScanButton));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.settingsStorageBrokenClipsTitle(2)),
        findsOneWidget,
      );

      await tester.tap(find.text(l10n.settingsStorageBrokenClipsTitle(2)));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.settingsStorageRemoveBrokenConfirmTitle),
        findsOneWidget,
      );
      verifyNever(() => service.removeBrokenClips(any()));

      await tester.tap(find.text(l10n.commonDelete));
      await tester.pumpAndSettle();

      verify(() => service.removeBrokenClips(any())).called(1);
      expect(find.text(l10n.settingsStorageLibraryHealthy), findsOneWidget);
    });

    testWidgets('a failed check says so', (tester) async {
      when(service.findBrokenClips).thenThrow(Exception('db closed'));
      final cubit = StorageCubit(service: service);
      addTearDown(cubit.close);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageScanButton));
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsStorageError), findsOneWidget);
    });
  });

  group('unclaimed recordings', () {
    const recordingBytes = 300 * 1024 * 1024;
    const withRecordings = DocumentsUsage(
      contentBytes: 8192,
      orphanedFileCount: 0,
      orphanedBytes: 0,
      unclaimedRecordingCount: 2,
      unclaimedRecordingBytes: recordingBytes,
    );
    const withoutRecordings = DocumentsUsage(
      contentBytes: 8192,
      orphanedFileCount: 0,
      orphanedBytes: 0,
    );

    /// A cubit that has measured [usage], as the page does on entry.
    Future<StorageCubit> measuredCubit(DocumentsUsage usage) async {
      when(service.documentsUsage).thenAnswer((_) async => usage);
      final cubit = StorageCubit(service: service);
      addTearDown(cubit.close);
      await cubit.loadDocumentsUsage();
      return cubit;
    }

    Future<void> openDeleteSheet(WidgetTester tester) async {
      await tester.tap(
        find.text(l10n.settingsStorageUnclaimedRecordingsTitle(2)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows no row when every recording is in the library', (
      tester,
    ) async {
      final cubit = await measuredCubit(withoutRecordings);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      // Check library and Reset app data only.
      expect(find.byType(DivineListTile), findsNWidgets(2));
    });

    testWidgets('shows how many recordings there are and their size', (
      tester,
    ) async {
      final cubit = await measuredCubit(withRecordings);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.settingsStorageUnclaimedRecordingsTitle(2)),
        findsOneWidget,
      );
      expect(
        find.text(
          l10n.settingsStorageUnclaimedRecordingsSubtitle(
            formatByteSize(recordingBytes),
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('warns that deleting cannot be undone before deleting', (
      tester,
    ) async {
      final announcements = <String>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
            message,
          ) async {
            if (message is Map) {
              final data = message['data'] as Map<Object?, Object?>?;
              final text = data?['message'];
              if (text is String) announcements.add(text);
            }
            return null;
          });
      addTearDown(
        () async => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
      );
      final cubit = await measuredCubit(withRecordings);
      when(service.removeUnclaimedRecordings).thenAnswer((_) async {
        when(
          service.documentsUsage,
        ).thenAnswer((_) async => withoutRecordings);
        return recordingBytes;
      });

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await openDeleteSheet(tester);

      expect(
        find.text(l10n.settingsStorageRemoveRecordingsConfirmTitle(2)),
        findsOneWidget,
      );
      expect(
        find.text(
          l10n.settingsStorageRemoveRecordingsConfirmMessage(
            2,
            formatByteSize(recordingBytes),
          ),
        ),
        findsOneWidget,
      );
      final deleteButton = tester.widget<DivineButton>(
        find.widgetWithText(DivineButton, l10n.commonDelete),
      );
      expect(deleteButton.type, DivineButtonType.error);
      verifyNever(service.removeUnclaimedRecordings);

      await tester.tap(find.text(l10n.commonDelete));
      await tester.pumpAndSettle();

      verify(service.removeUnclaimedRecordings).called(1);
      expect(
        find.text(l10n.settingsStorageUnclaimedRecordingsTitle(2)),
        findsNothing,
      );
      expect(announcements, [l10n.settingsStorageRecordingsRemoved]);
    });

    testWidgets('cancelling deletes nothing', (tester) async {
      final cubit = await measuredCubit(withRecordings);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await openDeleteSheet(tester);
      await tester.tap(find.text(l10n.settingsCancel));
      await tester.pumpAndSettle();

      verifyNever(service.removeUnclaimedRecordings);
      expect(
        find.text(l10n.settingsStorageUnclaimedRecordingsTitle(2)),
        findsOneWidget,
      );
    });

    testWidgets('a failed delete says so on the row', (tester) async {
      final cubit = await measuredCubit(withRecordings);
      when(
        service.removeUnclaimedRecordings,
      ).thenThrow(const FileSystemException('busy'));

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await openDeleteSheet(tester);
      await tester.tap(find.text(l10n.commonDelete));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.settingsStorageUnclaimedRecordingsTitle(2)),
        findsOneWidget,
      );
      expect(find.text(l10n.settingsStorageError), findsOneWidget);
    });
  });

  group('reset app data', () {
    testWidgets('the reset is gated behind a confirmation', (tester) async {
      var recovered = false;
      final cubit = StorageCubit(
        service: service,
        recoverAllCaches: () async {
          recovered = true;
          return true;
        },
        measureRecoveryFootprint: () async => 42 * 1024 * 1024,
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await openResetSheet(tester);

      expect(find.text(l10n.settingsStorageRepairConfirmTitle), findsOneWidget);
      expect(recovered, isFalse);

      await tester.tap(find.text(l10n.settingsStorageRepairConfirmAction));
      await tester.pumpAndSettle();

      expect(recovered, isTrue);
      expect(find.text(l10n.settingsStorageRepairSuccess), findsOneWidget);
    });

    testWidgets('cancelling the confirmation resets nothing', (tester) async {
      var recovered = false;
      final cubit = StorageCubit(
        service: service,
        recoverAllCaches: () async {
          recovered = true;
          return true;
        },
        measureRecoveryFootprint: () async => 0,
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await openResetSheet(tester);
      await tester.tap(find.text(l10n.settingsCancel));
      await tester.pumpAndSettle();

      expect(recovered, isFalse);
      expect(find.text(l10n.settingsStorageRepairDescription), findsOneWidget);
    });

    testWidgets('the confirmation sheet reports what the reset frees', (
      tester,
    ) async {
      final cubit = StorageCubit(
        service: service,
        measureRecoveryFootprint: () async => 42 * 1024 * 1024,
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      // The size belongs to the decision, not to the screen — nothing is
      // measured or shown until the sheet opens.
      expect(
        find.text(l10n.settingsStorageRepairFootprint('42 MB')),
        findsNothing,
      );

      await openResetSheet(tester);

      expect(
        find.text(l10n.settingsStorageRepairFootprint('42 MB')),
        findsOneWidget,
      );
    });

    testWidgets('a failed measurement leaves the sheet usable without a size', (
      tester,
    ) async {
      var recovered = false;
      final cubit = StorageCubit(
        service: service,
        recoverAllCaches: () async {
          recovered = true;
          return true;
        },
        measureRecoveryFootprint: () async => throw Exception('boom'),
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await openResetSheet(tester);

      expect(find.text(l10n.settingsStorageRepairConfirmTitle), findsOneWidget);
      expect(find.text(l10n.settingsStorageMeasuring), findsNothing);

      await tester.tap(find.text(l10n.settingsStorageRepairConfirmAction));
      await tester.pumpAndSettle();

      expect(recovered, isTrue);
    });

    testWidgets('a failed reset says so on the screen', (tester) async {
      final cubit = StorageCubit(
        service: service,
        recoverAllCaches: () async => false,
        measureRecoveryFootprint: () async => 0,
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await openResetSheet(tester);
      await tester.tap(find.text(l10n.settingsStorageRepairConfirmAction));
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsStorageRepairFailure), findsOneWidget);
    });

    // The statuses are sticky, so a listener that matched the library branch
    // first would keep re-announcing it for every later outcome.
    testWidgets('announces the reset outcome after removing broken clips', (
      tester,
    ) async {
      final announcements = <String>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
            message,
          ) async {
            if (message is Map) {
              final data = message['data'] as Map<Object?, Object?>?;
              final text = data?['message'];
              if (text is String) announcements.add(text);
            }
            return null;
          });
      addTearDown(
        () async => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
      );
      when(service.findBrokenClips).thenAnswer((_) async => [_clip('a')]);
      when(() => service.removeBrokenClips(any())).thenAnswer((_) async {});
      final cubit = StorageCubit(
        service: service,
        recoverAllCaches: () async => true,
        measureRecoveryFootprint: () async => 0,
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageScanButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageBrokenClipsTitle(1)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.commonDelete));
      await tester.pumpAndSettle();

      expect(announcements, [l10n.settingsStorageBrokenClipsRemoved]);

      await openResetSheet(tester);
      await tester.tap(find.text(l10n.settingsStorageRepairConfirmAction));
      await tester.pumpAndSettle();

      expect(announcements.last, l10n.settingsStorageRepairSuccess);
    });
  });
}
