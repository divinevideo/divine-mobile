import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/storage/storage_cubit.dart';
import 'package:openvine/constants/storage_cache_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/settings/storage/video_cache_settings_page.dart';
import 'package:openvine/services/storage_management_service.dart';
import 'package:openvine/utils/byte_size_format.dart';

class _MockService extends Mock implements StorageManagementService {}

const int _mb = 1024 * 1024;

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  Widget wrap(StorageCubit cubit) => MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: BlocProvider.value(
      value: cubit,
      child: const VideoCacheSettingsView(),
    ),
  );

  late _MockService service;

  setUp(() {
    service = _MockService();
    when(service.videoCacheLimitBytes).thenReturn(kCacheLimitDefaultBytes);
    when(service.isVideoCacheLimitAutomatic).thenReturn(false);
    when(service.cacheUsage).thenAnswer((_) async => CacheUsage.empty);
  });

  /// A cubit with the caches measured.
  Future<StorageCubit> loadedCubit() async {
    final cubit = StorageCubit(service: service);
    addTearDown(cubit.close);
    await cubit.loadCacheSize();
    return cubit;
  }

  group('renders', () {
    testWidgets('a fixed size shows the switch off and the slider', (
      tester,
    ) async {
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(
        tester.widget<DivineSwitch>(find.byType(DivineSwitch)).value,
        isFalse,
      );
      expect(find.text(l10n.settingsStorageMaxVideoCacheLabel), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
      // Default 2 GB budget / ~4 MB per video ≈ 512 videos.
      expect(find.text(l10n.settingsStorageApproxVideos(512)), findsOneWidget);
    });

    testWidgets('automatic sizing shows the budget it chose instead of the '
        'slider', (tester) async {
      when(service.isVideoCacheLimitAutomatic).thenReturn(true);
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(
        tester.widget<DivineSwitch>(find.byType(DivineSwitch)).value,
        isTrue,
      );
      expect(
        find.text(
          l10n.settingsStorageAutoCacheUsing(
            formatByteSize(kCacheLimitDefaultBytes),
          ),
        ),
        findsOneWidget,
      );
      expect(find.byType(Slider), findsNothing);
      expect(find.text(l10n.settingsStorageAutoCacheLowSpace), findsNothing);
    });

    testWidgets('says why when automatic sizing shrank the cache', (
      tester,
    ) async {
      when(service.isVideoCacheLimitAutomatic).thenReturn(true);
      when(service.videoCacheLimitBytes).thenReturn(64 * _mb);
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.settingsStorageAutoCacheUsing(formatByteSize(64 * _mb))),
        findsOneWidget,
      );
      expect(find.text(l10n.settingsStorageAutoCacheLowSpace), findsOneWidget);
    });
  });

  group('interactions', () {
    setUpAll(() => registerFallbackValue(0));

    testWidgets('dragging the slider commits a new limit', (tester) async {
      when(() => service.setVideoCacheLimit(any())).thenAnswer((_) async {});
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Slider), const Offset(120, 0));
      await tester.pumpAndSettle();

      verify(() => service.setVideoCacheLimit(any())).called(1);
    });

    testWidgets('turning automatic sizing on hands the cache back to it', (
      tester,
    ) async {
      when(service.useAutomaticVideoCacheLimit).thenAnswer((_) async {
        when(service.isVideoCacheLimitAutomatic).thenReturn(true);
      });
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageAutoCacheTitle));
      await tester.pumpAndSettle();

      verify(service.useAutomaticVideoCacheLimit).called(1);
      expect(find.byType(Slider), findsNothing);
    });

    testWidgets('turning automatic sizing on says measuring, not low space, '
        'while it resizes', (tester) async {
      const oneGb = 1024 * _mb;
      when(service.videoCacheLimitBytes).thenReturn(oneGb);
      final handBack = Completer<void>();
      when(
        service.useAutomaticVideoCacheLimit,
      ).thenAnswer((_) => handBack.future);
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageAutoCacheTitle));
      await tester.pump();

      expect(find.text(l10n.settingsStorageMeasuring), findsOneWidget);
      expect(find.text(l10n.settingsStorageAutoCacheLowSpace), findsNothing);

      when(service.isVideoCacheLimitAutomatic).thenReturn(true);
      when(service.videoCacheLimitBytes).thenReturn(kCacheLimitDefaultBytes);
      handBack.complete();
      await tester.pumpAndSettle();

      expect(
        find.text(
          l10n.settingsStorageAutoCacheUsing(
            formatByteSize(kCacheLimitDefaultBytes),
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a failed hand-back to automatic sizing does not claim low '
        'space', (tester) async {
      when(service.videoCacheLimitBytes).thenReturn(1024 * _mb);
      when(service.useAutomaticVideoCacheLimit).thenAnswer((_) async {
        // The preference write failed after its in-memory cache dropped the
        // key, so the service already reads as automatic.
        when(service.isVideoCacheLimitAutomatic).thenReturn(true);
        throw Exception('prefs write failed');
      });
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageAutoCacheTitle));
      await tester.pumpAndSettle();

      expect(cubit.state.cacheStatus, StorageCacheStatus.failure);
      expect(find.text(l10n.settingsStorageAutoCacheLowSpace), findsNothing);
    });

    testWidgets('the switch itself toggles automatic sizing once', (
      tester,
    ) async {
      when(service.useAutomaticVideoCacheLimit).thenAnswer((_) async {
        when(service.isVideoCacheLimitAutomatic).thenReturn(true);
      });
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DivineSwitch));
      await tester.pumpAndSettle();

      verify(service.useAutomaticVideoCacheLimit).called(1);
      expect(
        tester.widget<DivineSwitch>(find.byType(DivineSwitch)).value,
        isTrue,
      );
    });

    testWidgets('taps while a change is applied are ignored', (tester) async {
      final handBack = Completer<void>();
      when(
        service.useAutomaticVideoCacheLimit,
      ).thenAnswer((_) => handBack.future);
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageAutoCacheTitle));
      await tester.pump();
      await tester.tap(find.text(l10n.settingsStorageAutoCacheTitle));
      await tester.pump();

      verify(service.useAutomaticVideoCacheLimit).called(1);
      verifyNever(() => service.setVideoCacheLimit(any()));

      handBack.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('turning automatic sizing off fixes a size', (tester) async {
      when(service.isVideoCacheLimitAutomatic).thenReturn(true);
      when(() => service.setVideoCacheLimit(any())).thenAnswer((_) async {
        when(service.isVideoCacheLimitAutomatic).thenReturn(false);
      });
      final cubit = await loadedCubit();

      await tester.pumpWidget(wrap(cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsStorageAutoCacheTitle));
      await tester.pumpAndSettle();

      verify(
        () => service.setVideoCacheLimit(kCacheLimitDefaultBytes),
      ).called(1);
      expect(find.byType(Slider), findsOneWidget);
    });
  });
}
