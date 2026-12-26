import 'dart:io';

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/blocs/storage/storage_cubit.dart';
import 'package:openvine/constants/storage_cache_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_trash_usage.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/settings/storage/storage_management_page.dart';
import 'package:openvine/services/device_storage_service.dart';
import 'package:openvine/services/storage_management_service.dart';
import 'package:openvine/utils/byte_size_format.dart';
import 'package:pro_video_editor/pro_video_editor.dart' as editor;

import '../../../helpers/scroll.dart';

class _MockService extends Mock implements StorageManagementService {}

DivineVideoClip _clip(String id) => DivineVideoClip(
  id: id,
  video: editor.EditorVideo.file(File('/tmp/$id.mp4')),
  duration: const Duration(seconds: 3),
  recordedAt: DateTime(2024),
  targetAspectRatio: model.AspectRatio.square,
  originalAspectRatio: 1,
);

const int _mb = 1024 * 1024;

const Key _contentSegment = ValueKey('storage-bar-content');
const Key _cacheSegment = ValueKey('storage-bar-cache');
const Key _otherSegment = ValueKey('storage-bar-other');

CacheUsage _cacheUsage(int videoBytes) => CacheUsage(
  video: CacheUsageCategory(
    usedBytes: videoBytes,
    limitBytes: kCacheLimitDefaultBytes,
  ),
  player: const CacheUsageCategory(
    usedBytes: 0,
    limitBytes: kDefaultCacheMaxSizeBytes,
  ),
  images: const CacheUsageCategory(usedBytes: 0),
  transitionSeams: const CacheUsageCategory(
    usedBytes: 0,
    limitBytes: kSeamCacheLimitBytes,
  ),
  tempRenders: const CacheUsageCategory(usedBytes: 0),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  Widget wrap(StorageCubit cubit) => MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: BlocProvider.value(
      value: cubit,
      child: const StorageManagementView(),
    ),
  );

  late _MockService service;

  setUpAll(() => registerFallbackValue(<DivineVideoClip>[]));

  setUp(() {
    service = _MockService();
    when(service.videoCacheLimitBytes).thenReturn(kCacheLimitDefaultBytes);
    when(service.isVideoCacheLimitAutomatic).thenReturn(false);
    when(service.cacheUsage).thenAnswer((_) async => _cacheUsage(3 * _mb));
    when(service.documentsUsage).thenAnswer(
      (_) async => const DocumentsUsage(
        contentBytes: 5 * _mb,
        orphanedFileCount: 2,
        orphanedBytes: _mb,
      ),
    );
    when(service.findBrokenClips).thenAnswer((_) async => []);
    when(service.trashUsage).thenAnswer((_) async => .empty);
  });

  /// A cubit with the caches, the content and the library measured.
  Future<StorageCubit> loadedCubit({DeviceStorageSpace? phone}) async {
    final cubit = StorageCubit(
      service: service,
      readDeviceStorage: () async => phone,
    );
    addTearDown(cubit.close);
    await cubit.loadAll();
    return cubit;
  }

  group('renders', () {
    testWidgets('the total, both parts of it and what can be freed', (
      tester,
    ) async {
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      // 3 MB of cache + 5 MB of content + 1 MB of leftovers.
      expect(find.text('9.0 MB'), findsOneWidget);
      expect(
        find.text(l10n.settingsStorageContentSectionTitle),
        findsOneWidget,
      );
      expect(find.text('5.0 MB'), findsOneWidget);
      expect(find.text(l10n.settingsStorageCacheLegend), findsOneWidget);
      // The cache and the leftovers are what Free up removes.
      expect(find.text('4.0 MB'), findsOneWidget);
      expect(
        find.text(l10n.settingsStorageFreeUpButton('4.0 MB')),
        findsOneWidget,
      );
    });

    testWidgets('counts recordings no clip uses as content, not as freeable', (
      tester,
    ) async {
      when(service.documentsUsage).thenAnswer(
        (_) async => const DocumentsUsage(
          contentBytes: 5 * _mb,
          orphanedFileCount: 2,
          orphanedBytes: _mb,
          unclaimedRecordingCount: 1,
          unclaimedRecordingBytes: 2 * _mb,
        ),
      );
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      // 3 MB of cache + 5 MB of content + 1 MB of leftovers + 2 MB recording.
      expect(find.text('11 MB'), findsOneWidget);
      expect(find.text('7.0 MB'), findsOneWidget);
      expect(
        find.text(l10n.settingsStorageFreeUpButton('4.0 MB')),
        findsOneWidget,
      );
    });

    testWidgets('the bar splits its width between content and the rest', (
      tester,
    ) async {
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      // 5 MB of content against 4 MB that Free up removes.
      final content = tester.getSize(find.byKey(_contentSegment));
      final cache = tester.getSize(find.byKey(_cacheSegment));
      expect(content.height, greaterThan(0));
      expect(cache.height, content.height);
      expect(
        content.width / (content.width + cache.width),
        closeTo(5 / 9, 0.01),
      );
      expect(find.text(l10n.settingsStorageOtherLegend), findsNothing);
      expect(find.text(l10n.settingsStorageFreeLegend), findsNothing);
    });

    testWidgets('against the whole phone the bar leaves the free space '
        'empty and names the rest', (tester) async {
      // 100 MB phone: 9 MB Divine, 31 MB other apps, 60 MB free.
      final cubit = await loadedCubit(
        phone: const DeviceStorageSpace(
          totalBytes: 100 * _mb,
          freeBytes: 60 * _mb,
        ),
      );

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsStorageOtherLegend), findsOneWidget);
      expect(find.text('31 MB'), findsOneWidget);
      expect(find.text(l10n.settingsStorageFreeLegend), findsOneWidget);
      expect(find.text('60 MB'), findsOneWidget);

      final bar = tester.getSize(
        find.ancestor(
          of: find.byKey(_contentSegment),
          matching: find.byType(LayoutBuilder),
        ),
      );
      final filled =
          [
                _contentSegment,
                _cacheSegment,
                _otherSegment,
              ]
              .map((key) => tester.getSize(find.byKey(key)).width)
              .reduce((a, b) => a + b);
      expect(filled / bar.width, closeTo(0.4, 0.01));
    });

    testWidgets("Divine's parts stay visible on a large phone", (
      tester,
    ) async {
      final cubit = await loadedCubit(
        phone: const DeviceStorageSpace(
          totalBytes: 256 * 1024 * _mb,
          freeBytes: 100 * 1024 * _mb,
        ),
      );

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byKey(_contentSegment)).width,
        greaterThanOrEqualTo(4),
      );
      expect(
        tester.getSize(find.byKey(_cacheSegment)).width,
        greaterThanOrEqualTo(4),
      );
    });

    testWidgets('says it is measuring until both parts are known', (
      tester,
    ) async {
      final cubit = StorageCubit(service: service);
      addTearDown(cubit.close);
      await cubit.loadCacheSize();

      await tester.pumpWidget(wrap(cubit));
      await tester.pump();

      expect(find.text(l10n.settingsStorageMeasuring), findsOneWidget);
      final button = tester.widget<DivineButton>(find.byType(DivineButton));
      expect(button.label, l10n.settingsStorageFreeUpSpace);
      expect(button.onPressed, isNull);
    });

    testWidgets('a failed content measurement says so and still frees the '
        'cache', (tester) async {
      when(service.documentsUsage).thenThrow(Exception('db closed'));
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsStorageError), findsOneWidget);
      expect(
        find.text(l10n.settingsStorageFreeUpButton('3.0 MB')),
        findsOneWidget,
      );
    });

    testWidgets('nothing to free leaves the button disabled', (tester) async {
      when(
        service.cacheUsage,
      ).thenAnswer((_) async => _cacheUsage(0));
      when(service.documentsUsage).thenAnswer(
        (_) async => const DocumentsUsage(
          contentBytes: 5 * _mb,
          orphanedFileCount: 0,
          orphanedBytes: 0,
        ),
      );
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      final button = tester.widget<DivineButton>(find.byType(DivineButton));
      expect(button.label, l10n.settingsStorageFreeUpSpace);
      expect(button.onPressed, isNull);
    });

    testWidgets('the video cache row summarises a fixed limit', (tester) async {
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(
        find.text(
          l10n.settingsStorageVideoCacheFixed(
            formatByteSize(kCacheLimitDefaultBytes),
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the video cache row summarises automatic sizing', (
      tester,
    ) async {
      when(service.isVideoCacheLimitAutomatic).thenReturn(true);
      when(service.videoCacheLimitBytes).thenReturn(64 * _mb);
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.settingsStorageVideoCacheAutomatic('64 MB')),
        findsOneWidget,
      );
    });

    testWidgets('names the deleted clips and the space they still take', (
      tester,
    ) async {
      when(service.trashUsage).thenAnswer(
        (_) async => const ClipTrashUsage(clipCount: 3, bytes: 2 * _mb),
      );
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsStorageTrashTitle(3)), findsOneWidget);
      expect(
        find.text(l10n.settingsStorageTrashSubtitle('2.0 MB')),
        findsOneWidget,
      );
    });

    testWidgets('leaves the trash out when it is empty', (tester) async {
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsStorageTrashTitle(0)), findsNothing);
    });

    testWidgets('shows no clip warning when every clip plays', (tester) async {
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsStorageBrokenClipsSubtitle), findsNothing);
    });
  });

  group('interactions', () {
    testWidgets('freeing up space is gated behind a confirmation', (
      tester,
    ) async {
      when(service.clearCaches).thenAnswer((_) async {
        when(service.cacheUsage).thenAnswer((_) async => _cacheUsage(0));
      });
      when(service.removeOrphanedFiles).thenAnswer((_) async {
        when(service.documentsUsage).thenAnswer(
          (_) async => const DocumentsUsage(
            contentBytes: 5 * _mb,
            orphanedFileCount: 0,
            orphanedBytes: 0,
          ),
        );
        return _mb;
      });
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageFreeUpButton('4.0 MB')));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.settingsStorageFreeUpConfirmTitle('4.0 MB')),
        findsOneWidget,
      );
      verifyNever(service.clearCaches);

      await tester.tap(find.text(l10n.settingsStorageFreeUpConfirmAction));
      await tester.pumpAndSettle();

      verify(service.clearCaches).called(1);
      verify(service.removeOrphanedFiles).called(1);
      expect(find.text(l10n.settingsStorageFreedUp('4.0 MB')), findsOneWidget);
      // Only the user's own content is left.
      expect(find.text('5.0 MB'), findsNWidgets(2));
    });

    testWidgets('cancelling the confirmation frees nothing', (tester) async {
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageFreeUpButton('4.0 MB')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsCancel));
      await tester.pumpAndSettle();

      verifyNever(service.clearCaches);
      verifyNever(service.removeOrphanedFiles);
    });

    testWidgets('a failed clear says so', (tester) async {
      when(service.clearCaches).thenThrow(Exception('boom'));
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageFreeUpButton('4.0 MB')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageFreeUpConfirmAction));
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsStorageError), findsOneWidget);
    });

    testWidgets('emptying the trash is gated behind a confirmation', (
      tester,
    ) async {
      when(service.trashUsage).thenAnswer(
        (_) async => const ClipTrashUsage(clipCount: 3, bytes: 2 * _mb),
      );
      when(service.emptyTrash).thenAnswer((_) async {
        when(service.trashUsage).thenAnswer((_) async => .empty);
        when(service.documentsUsage).thenAnswer(
          (_) async => const DocumentsUsage(
            contentBytes: 3 * _mb,
            orphanedFileCount: 2,
            orphanedBytes: _mb,
          ),
        );
      });
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageTrashTitle(3)));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.libraryTrashEmptyConfirmMessage(3)),
        findsOneWidget,
      );
      expect(find.text(l10n.settingsStorageTrashOtherAccounts), findsNothing);
      verifyNever(service.emptyTrash);

      await tester.tap(find.text(l10n.libraryTrashEmptyAllLabel));
      await tester.pumpAndSettle();

      verify(service.emptyTrash).called(1);
      expect(find.text(l10n.settingsStorageFreedUp('2.0 MB')), findsOneWidget);
      expect(find.text(l10n.settingsStorageTrashTitle(3)), findsNothing);
    });

    testWidgets('says when the trash holds clips of other accounts', (
      tester,
    ) async {
      when(service.trashUsage).thenAnswer(
        (_) async => const ClipTrashUsage(
          clipCount: 1,
          bytes: _mb,
          includesOtherAccounts: true,
        ),
      );
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageTrashTitle(1)));
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsStorageTrashOtherAccounts), findsOneWidget);

      await tester.tap(find.text(l10n.settingsCancel));
      await tester.pumpAndSettle();

      verifyNever(service.emptyTrash);
    });

    testWidgets('clips without a video file are flagged and can be removed', (
      tester,
    ) async {
      when(service.findBrokenClips).thenAnswer((_) async => [_clip('a')]);
      when(() => service.removeBrokenClips(any())).thenAnswer((_) async {});
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.settingsStorageBrokenClipsTitle(1)),
        findsOneWidget,
      );

      await tester.tap(find.text(l10n.settingsStorageBrokenClipsTitle(1)));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.settingsStorageRemoveBrokenConfirmTitle),
        findsOneWidget,
      );
      verifyNever(() => service.removeBrokenClips(any()));

      await tester.tap(find.text(l10n.commonDelete));
      await tester.pumpAndSettle();

      verify(() => service.removeBrokenClips(any())).called(1);
      expect(find.text(l10n.settingsStorageBrokenClipsTitle(1)), findsNothing);
    });
  });

  group('navigation', () {
    testWidgets('coming back from the video cache measures again', (
      tester,
    ) async {
      final cubit = await loadedCubit();
      final router = GoRouter(
        initialLocation: RoutePaths.storageManagement,
        routes: [
          GoRoute(
            path: RoutePaths.storageManagement,
            builder: (_, _) => BlocProvider.value(
              value: cubit,
              child: const StorageManagementView(),
            ),
            routes: [
              GoRoute(
                path: RoutePaths.storageVideoCacheSubpath,
                builder: (_, _) => const Text('video cache screen'),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();
      clearInteractions(service);
      when(service.cacheUsage).thenAnswer((_) async => _cacheUsage(_mb));

      await tester.tap(find.text(l10n.settingsStorageVideoCacheTitle));
      await tester.pumpAndSettle();
      expect(find.text('video cache screen'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();

      verify(service.cacheUsage).called(1);
      expect(
        find.text(l10n.settingsStorageFreeUpButton('2.0 MB')),
        findsOneWidget,
      );
    });
  });

  group('library backup', () {
    Widget routed(StorageCubit cubit) {
      final router = GoRouter(
        initialLocation: StorageManagementPage.path,
        routes: [
          GoRoute(
            path: StorageManagementPage.path,
            builder: (_, _) => BlocProvider.value(
              value: cubit,
              child: const StorageManagementView(),
            ),
          ),
          GoRoute(
            path: RoutePaths.libraryBackup,
            builder: (_, _) => const Scaffold(body: Text('Library backup')),
          ),
        ],
      );
      addTearDown(router.dispose);
      return MaterialApp.router(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      );
    }

    testWidgets(
      'opens the backup screen',
      (tester) async {
        final cubit = StorageCubit(service: service);
        addTearDown(cubit.close);

        await tester.pumpWidget(routed(cubit));
        await tester.pumpAndSettle();
        final button = find.text(l10n.settingsStorageBackupButton);
        await scrollUntilTappable(tester, button, 200);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(find.text('Library backup'), findsOneWidget);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );

    testWidgets(
      'is not offered where no file picker answers it',
      (tester) async {
        final cubit = StorageCubit(service: service);
        addTearDown(cubit.close);

        await tester.pumpWidget(routed(cubit));
        await tester.pumpAndSettle();
        // The last row, so the whole list was built.
        await scrollUntilTappable(
          tester,
          find.text(l10n.settingsStorageFixProblemsTitle),
          200,
        );

        expect(find.text(l10n.settingsStorageBackupButton), findsNothing);
      },
      variant: TargetPlatformVariant.desktop(),
    );
  });
}
