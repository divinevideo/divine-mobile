// ABOUTME: Regression tests for app-level startup and lifecycle transitions
// ABOUTME: Verifies auth waiting, badge clearing, and pending autosave handling

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_publish/video_publish_provider_state.dart';
import 'package:openvine/notifications/services/notification_refresh_coordinator.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/services/app_badge_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/widgets/app_lifecycle_handler.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockClipLibraryService extends Mock implements ClipLibraryService {}

class _MockDraftStorageService extends Mock implements DraftStorageService {}

class _CountingAppBadgeClearer implements AppBadgeClearer {
  _CountingAppBadgeClearer({this.throwOnClear = false});

  final bool throwOnClear;
  int clearCalls = 0;

  @override
  Future<void> clear() async {
    clearCalls++;
    if (throwOnClear) {
      throw Exception('badge clear failed');
    }
  }
}

class _NoopVideoPublishNotifier extends VideoPublishNotifier {
  @override
  VideoPublishProviderState build() => const VideoPublishProviderState();

  @override
  Future<void> resumePendingPublishes(BuildContext context) async {}
}

class _PendingVideoPublishNotifier extends _NoopVideoPublishNotifier {
  final started = Completer<void>();
  final completed = Completer<void>();

  @override
  Future<void> resumePendingPublishes(BuildContext context) {
    started.complete();
    return completed.future;
  }
}

class _FlushTrackingVideoEditorNotifier extends VideoEditorNotifier {
  int flushCalls = 0;

  @override
  VideoEditorProviderState build() => VideoEditorProviderState();

  @override
  Future<bool> flushPendingAutosave() async {
    flushCalls++;
    return true;
  }
}

Future<ProviderContainer> _pumpHandler(
  WidgetTester tester, {
  NostrClient? nostrClient,
}) async {
  final authService = _MockAuthService();
  when(() => authService.isAuthenticated).thenReturn(true);
  when(
    () => authService.authStateStream,
  ).thenAnswer((_) => const Stream<AuthState>.empty());
  final clipLibraryService = _MockClipLibraryService();
  when(clipLibraryService.migrateOldClips).thenAnswer((_) async {});
  when(clipLibraryService.purgeExpiredTrash).thenAnswer((_) async => 0);
  when(
    clipLibraryService.purgeOrphanedDraftClips,
  ).thenAnswer((_) async => 0);
  final draftStorageService = _MockDraftStorageService();
  when(draftStorageService.migrateOldDrafts).thenAnswer((_) async {});
  final client = nostrClient ?? _MockNostrClient();
  if (nostrClient == null) {
    when(
      client.forceReconnectAll,
    ).thenAnswer((_) async => ForceReconnectOutcome.completed);
    when(() => client.connectedRelayCount).thenReturn(0);
    when(() => client.configuredRelayCount).thenReturn(0);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        nostrServiceProvider.overrideWithValue(client),
        notificationRefreshCoordinatorProvider.overrideWithValue(null),
        authServiceProvider.overrideWithValue(authService),
        videoPublishProvider.overrideWith(_NoopVideoPublishNotifier.new),
        clipLibraryServiceProvider.overrideWithValue(clipLibraryService),
        draftStorageServiceProvider.overrideWithValue(draftStorageService),
      ],
      child: const MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AppLifecycleHandler(child: SizedBox.shrink()),
      ),
    ),
  );
  return ProviderScope.containerOf(
    tester.element(find.byType(AppLifecycleHandler)),
  );
}

void main() {
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  group('startup', () {
    testWidgets('stops startup if unmounted during the pending publish scan', (
      tester,
    ) async {
      final authService = _MockAuthService();
      when(() => authService.isAuthenticated).thenReturn(true);
      final publishNotifier = _PendingVideoPublishNotifier();
      final clipLibraryService = _MockClipLibraryService();
      when(clipLibraryService.migrateOldClips).thenAnswer((_) async {});
      final draftStorageService = _MockDraftStorageService();
      when(draftStorageService.migrateOldDrafts).thenAnswer((_) async {});

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(authService),
            appBadgeServiceProvider.overrideWithValue(
              _CountingAppBadgeClearer(),
            ),
            videoPublishProvider.overrideWith(() => publishNotifier),
            clipLibraryServiceProvider.overrideWithValue(clipLibraryService),
            draftStorageServiceProvider.overrideWithValue(draftStorageService),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLifecycleHandler(child: SizedBox.shrink()),
          ),
        ),
      );
      await tester.pump();
      expect(publishNotifier.started.isCompleted, isTrue);
      verifyNever(clipLibraryService.migrateOldClips);

      await tester.pumpWidget(const SizedBox.shrink());
      publishNotifier.completed.complete();
      await tester.pump();

      expect(tester.takeException(), isNull);
      verifyNever(clipLibraryService.migrateOldClips);
      verifyNever(draftStorageService.migrateOldDrafts);
    });

    testWidgets('runs the startup migrations once the pending publish scan '
        'finishes', (tester) async {
      final authService = _MockAuthService();
      when(() => authService.isAuthenticated).thenReturn(true);
      final publishNotifier = _PendingVideoPublishNotifier();
      final clipLibraryService = _MockClipLibraryService();
      when(clipLibraryService.migrateOldClips).thenAnswer((_) async {});
      when(clipLibraryService.purgeExpiredTrash).thenAnswer((_) async => 0);
      when(
        clipLibraryService.purgeOrphanedDraftClips,
      ).thenAnswer((_) async => 0);
      final draftStorageService = _MockDraftStorageService();
      when(draftStorageService.migrateOldDrafts).thenAnswer((_) async {});

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(authService),
            appBadgeServiceProvider.overrideWithValue(
              _CountingAppBadgeClearer(),
            ),
            videoPublishProvider.overrideWith(() => publishNotifier),
            clipLibraryServiceProvider.overrideWithValue(clipLibraryService),
            draftStorageServiceProvider.overrideWithValue(draftStorageService),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLifecycleHandler(child: SizedBox.shrink()),
          ),
        ),
      );
      await tester.pump();
      expect(publishNotifier.started.isCompleted, isTrue);
      verifyNever(clipLibraryService.migrateOldClips);

      publishNotifier.completed.complete();
      await tester.pump();

      verify(clipLibraryService.migrateOldClips).called(1);
      verify(draftStorageService.migrateOldDrafts).called(1);
      verify(clipLibraryService.purgeExpiredTrash).called(1);
      verify(clipLibraryService.purgeOrphanedDraftClips).called(1);
    });

    testWidgets('sweeps orphaned draft clips even when the trash purge '
        'fails', (tester) async {
      final authService = _MockAuthService();
      when(() => authService.isAuthenticated).thenReturn(true);
      final publishNotifier = _PendingVideoPublishNotifier();
      final clipLibraryService = _MockClipLibraryService();
      when(clipLibraryService.migrateOldClips).thenAnswer((_) async {});
      when(
        clipLibraryService.purgeExpiredTrash,
      ).thenThrow(StateError('database is locked'));
      when(
        clipLibraryService.purgeOrphanedDraftClips,
      ).thenAnswer((_) async => 0);
      final draftStorageService = _MockDraftStorageService();
      when(draftStorageService.migrateOldDrafts).thenAnswer((_) async {});

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(authService),
            appBadgeServiceProvider.overrideWithValue(
              _CountingAppBadgeClearer(),
            ),
            videoPublishProvider.overrideWith(() => publishNotifier),
            clipLibraryServiceProvider.overrideWithValue(clipLibraryService),
            draftStorageServiceProvider.overrideWithValue(draftStorageService),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLifecycleHandler(child: SizedBox.shrink()),
          ),
        ),
      );
      await tester.pump();
      publishNotifier.completed.complete();
      await tester.pump();

      expect(tester.takeException(), isNull);
      verify(clipLibraryService.purgeOrphanedDraftClips).called(1);
    });

    testWidgets('handles auth stream closing before authentication', (
      tester,
    ) async {
      final authService = _MockAuthService();
      final authStates = StreamController<AuthState>();
      when(() => authService.isAuthenticated).thenReturn(false);
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => authStates.stream);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(authService),
            appBadgeServiceProvider.overrideWithValue(
              _CountingAppBadgeClearer(),
            ),
            notificationRefreshCoordinatorProvider.overrideWithValue(null),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLifecycleHandler(child: SizedBox.shrink()),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await authStates.close();
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  group('lifecycle transitions', () {
    testWidgets('flushes pending autosave before background lifecycle states', (
      tester,
    ) async {
      final authService = _MockAuthService();
      addTearDown(() {
        BackgroundActivityManager().onAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      });

      when(() => authService.isAuthenticated).thenReturn(true);
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
      final clipLibraryService = _MockClipLibraryService();
      when(clipLibraryService.migrateOldClips).thenAnswer((_) async {});
      when(clipLibraryService.purgeExpiredTrash).thenAnswer((_) async => 0);
      when(
        clipLibraryService.purgeOrphanedDraftClips,
      ).thenAnswer((_) async => 0);
      final draftStorageService = _MockDraftStorageService();
      when(draftStorageService.migrateOldDrafts).thenAnswer((_) async {});

      final editorNotifier = _FlushTrackingVideoEditorNotifier();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(authService),
            videoEditorProvider.overrideWith(() => editorNotifier),
            videoPublishProvider.overrideWith(_NoopVideoPublishNotifier.new),
            clipLibraryServiceProvider.overrideWithValue(clipLibraryService),
            draftStorageServiceProvider.overrideWithValue(draftStorageService),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLifecycleHandler(child: SizedBox.shrink()),
          ),
        ),
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);

      // Do not simulate detached here: flutter_tester treats it as shell teardown.
      expect(editorNotifier.flushCalls, 3);
      // Drain BackgroundActivityManager's private 30-second suspension timer.
      await tester.pump(const Duration(seconds: 31));
    });

    testWidgets('treats inactive as non-foreground on iOS', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final authService = _MockAuthService();
      addTearDown(() {
        BackgroundActivityManager().onAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      });

      when(() => authService.isAuthenticated).thenReturn(true);
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
      final clipLibraryService = _MockClipLibraryService();
      when(clipLibraryService.migrateOldClips).thenAnswer((_) async {});
      when(clipLibraryService.purgeExpiredTrash).thenAnswer((_) async => 0);
      when(
        clipLibraryService.purgeOrphanedDraftClips,
      ).thenAnswer((_) async => 0);
      final draftStorageService = _MockDraftStorageService();
      when(draftStorageService.migrateOldDrafts).thenAnswer((_) async {});

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(authService),
            videoPublishProvider.overrideWith(_NoopVideoPublishNotifier.new),
            clipLibraryServiceProvider.overrideWithValue(clipLibraryService),
            draftStorageServiceProvider.overrideWithValue(draftStorageService),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLifecycleHandler(child: SizedBox.shrink()),
          ),
        ),
      );

      final context = tester.element(find.byType(AppLifecycleHandler));
      final container = ProviderScope.containerOf(context);
      expect(container.read(appForegroundProvider), isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();

      expect(container.read(appForegroundProvider), isFalse);
      await tester.pump(const Duration(seconds: 31));
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets(
      'preserves readiness on macOS focus loss and stays paused after unlock',
      (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        final authService = _MockAuthService();
        addTearDown(() {
          BackgroundActivityManager().onAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        });

        when(() => authService.isAuthenticated).thenReturn(true);
        when(
          () => authService.authStateStream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());
        final clipLibraryService = _MockClipLibraryService();
        when(clipLibraryService.migrateOldClips).thenAnswer((_) async {});
        when(clipLibraryService.purgeExpiredTrash).thenAnswer((_) async => 0);
        when(
          clipLibraryService.purgeOrphanedDraftClips,
        ).thenAnswer((_) async => 0);
        final draftStorageService = _MockDraftStorageService();
        when(draftStorageService.migrateOldDrafts).thenAnswer((_) async {});

        final nostrClient = _MockNostrClient();
        when(nostrClient.forceReconnectAll).thenAnswer(
          (_) async => ForceReconnectOutcome.completed,
        );
        when(() => nostrClient.connectedRelayCount).thenReturn(0);
        when(() => nostrClient.configuredRelayCount).thenReturn(0);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrServiceProvider.overrideWithValue(nostrClient),
              notificationRefreshCoordinatorProvider.overrideWithValue(null),
              authServiceProvider.overrideWithValue(authService),
              videoPublishProvider.overrideWith(_NoopVideoPublishNotifier.new),
              clipLibraryServiceProvider.overrideWithValue(clipLibraryService),
              draftStorageServiceProvider.overrideWithValue(
                draftStorageService,
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: AppLifecycleHandler(child: SizedBox.shrink()),
            ),
          ),
        );

        final context = tester.element(find.byType(AppLifecycleHandler));
        final container = ProviderScope.containerOf(context);
        expect(container.read(appForegroundProvider), isTrue);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();

        expect(container.read(appForegroundProvider), isTrue);
        expect(container.read(appReadyProvider), isTrue);
        expect(container.read(playbackEligibleProvider), isFalse);
        expect(
          TickerMode.valuesOf(tester.element(find.byType(SizedBox).last))
              .enabled,
          isTrue,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(container.read(appReadyProvider), isTrue);
        expect(container.read(playbackEligibleProvider), isTrue);

        // Unlocking while another app has focus leaves Divine inactive.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        expect(container.read(appForegroundProvider), isFalse);
        expect(container.read(playbackEligibleProvider), isFalse);
        // Playback becomes eligible again only when Divine regains focus.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(container.read(appForegroundProvider), isTrue);
        await tester.pump(const Duration(seconds: 31));
        debugDefaultTargetPlatformOverride = null;
      },
    );
  });

  group('macOS window focus', () {
    tearDown(() {
      BackgroundActivityManager().onAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
    });

    testWidgets('keeps playback paused when focus was lost before mount', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      // Focus left during bootstrap, before the handler was listening.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      final container = await _pumpHandler(tester);

      expect(container.read(playbackEligibleProvider), isFalse);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(container.read(playbackEligibleProvider), isTrue);
      await tester.pump(const Duration(seconds: 31));
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('pauses playback while the Mac sleeps', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final container = await _pumpHandler(tester);
      expect(container.read(playbackEligibleProvider), isTrue);

      Future<void> hostForeground({required bool foreground}) async {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'divine_video_player',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('onHostPlaybackForegroundChanged', foreground),
          ),
          (_) {},
        );
        await tester.pump();
      }

      // A sleep reports no Flutter lifecycle change, only the native signal.
      await hostForeground(foreground: false);
      expect(container.read(playbackEligibleProvider), isFalse);

      await hostForeground(foreground: true);
      expect(container.read(playbackEligibleProvider), isTrue);
      await tester.pump(const Duration(seconds: 31));
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('desktop window focus outside macOS', () {
    tearDown(() {
      BackgroundActivityManager().onAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
    });

    for (final platform in [TargetPlatform.windows, TargetPlatform.linux]) {
      testWidgets('keeps playing on $platform when the window goes inactive', (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = platform;
        final container = await _pumpHandler(tester);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();

        expect(container.read(playbackEligibleProvider), isTrue);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump(const Duration(seconds: 31));
        debugDefaultTargetPlatformOverride = null;
      });
    }
  });

  group('app badge', () {
    testWidgets('clears the app badge on launch and resume', (tester) async {
      final authService = _MockAuthService();
      addTearDown(() {
        BackgroundActivityManager().onAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      });

      when(() => authService.isAuthenticated).thenReturn(true);
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
      final clipLibraryService = _MockClipLibraryService();
      when(clipLibraryService.migrateOldClips).thenAnswer((_) async {});
      when(clipLibraryService.purgeExpiredTrash).thenAnswer((_) async => 0);
      when(
        clipLibraryService.purgeOrphanedDraftClips,
      ).thenAnswer((_) async => 0);
      final draftStorageService = _MockDraftStorageService();
      when(draftStorageService.migrateOldDrafts).thenAnswer((_) async {});

      final appBadgeClearer = _CountingAppBadgeClearer();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appBadgeServiceProvider.overrideWithValue(appBadgeClearer),
            authServiceProvider.overrideWithValue(authService),
            notificationRefreshCoordinatorProvider.overrideWithValue(null),
            videoPublishProvider.overrideWith(_NoopVideoPublishNotifier.new),
            clipLibraryServiceProvider.overrideWithValue(clipLibraryService),
            draftStorageServiceProvider.overrideWithValue(draftStorageService),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLifecycleHandler(child: SizedBox.shrink()),
          ),
        ),
      );

      await tester.pump();
      expect(appBadgeClearer.clearCalls, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(appBadgeClearer.clearCalls, 2);
    });

    testWidgets('badge clear failure does not break resume handling', (
      tester,
    ) async {
      final authService = _MockAuthService();
      addTearDown(() {
        BackgroundActivityManager().onAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      });

      when(() => authService.isAuthenticated).thenReturn(true);
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
      final clipLibraryService = _MockClipLibraryService();
      when(clipLibraryService.migrateOldClips).thenAnswer((_) async {});
      when(clipLibraryService.purgeExpiredTrash).thenAnswer((_) async => 0);
      when(
        clipLibraryService.purgeOrphanedDraftClips,
      ).thenAnswer((_) async => 0);
      final draftStorageService = _MockDraftStorageService();
      when(draftStorageService.migrateOldDrafts).thenAnswer((_) async {});

      final appBadgeClearer = _CountingAppBadgeClearer(throwOnClear: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appBadgeServiceProvider.overrideWithValue(appBadgeClearer),
            authServiceProvider.overrideWithValue(authService),
            notificationRefreshCoordinatorProvider.overrideWithValue(null),
            videoPublishProvider.overrideWith(_NoopVideoPublishNotifier.new),
            clipLibraryServiceProvider.overrideWithValue(clipLibraryService),
            draftStorageServiceProvider.overrideWithValue(draftStorageService),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLifecycleHandler(child: SizedBox.shrink()),
          ),
        ),
      );
      await tester.pump();

      final context = tester.element(find.byType(AppLifecycleHandler));
      final container = ProviderScope.containerOf(context);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(container.read(appForegroundProvider), isTrue);
      expect(appBadgeClearer.clearCalls, 2);
      await tester.pump(const Duration(seconds: 31));
    });
  });

  group('relay reconnect on resume', () {
    Future<List<String>> resumeLogs(
      WidgetTester tester, {
      required ForceReconnectOutcome outcome,
      required int connected,
    }) async {
      final authService = _MockAuthService();
      addTearDown(() {
        BackgroundActivityManager().onAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      });
      when(() => authService.isAuthenticated).thenReturn(true);
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
      final clipLibraryService = _MockClipLibraryService();
      when(clipLibraryService.migrateOldClips).thenAnswer((_) async {});
      when(clipLibraryService.purgeExpiredTrash).thenAnswer((_) async => 0);
      when(
        clipLibraryService.purgeOrphanedDraftClips,
      ).thenAnswer((_) async => 0);
      final draftStorageService = _MockDraftStorageService();
      when(draftStorageService.migrateOldDrafts).thenAnswer((_) async {});
      final nostrClient = _MockNostrClient();
      when(nostrClient.forceReconnectAll).thenAnswer((_) async => outcome);
      when(() => nostrClient.connectedRelayCount).thenReturn(connected);
      when(() => nostrClient.configuredRelayCount).thenReturn(2);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appBadgeServiceProvider.overrideWithValue(
              _CountingAppBadgeClearer(),
            ),
            authServiceProvider.overrideWithValue(authService),
            notificationRefreshCoordinatorProvider.overrideWithValue(null),
            videoPublishProvider.overrideWith(_NoopVideoPublishNotifier.new),
            clipLibraryServiceProvider.overrideWithValue(clipLibraryService),
            draftStorageServiceProvider.overrideWithValue(draftStorageService),
            nostrServiceProvider.overrideWithValue(nostrClient),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AppLifecycleHandler(child: SizedBox.shrink()),
          ),
        ),
      );
      await tester.pump();
      unawaited(LogCaptureService().clearAllLogs());

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      verify(nostrClient.forceReconnectAll).called(1);
      final messages = [
        for (final entry in LogCaptureService().getRecentLogs()) entry.message,
      ];
      await tester.pump(const Duration(seconds: 31));
      return messages;
    }

    testWidgets('logs how many relays connected when the reconnect '
        'finishes', (tester) async {
      final messages = await resumeLogs(
        tester,
        outcome: ForceReconnectOutcome.completed,
        connected: 1,
      );

      expect(
        messages,
        contains(
          '📱 Relay reconnect after app resume finished: 1 of 2 relays '
          'connected',
        ),
      );
      expect(
        messages,
        isNot(contains('📱 Relay connections restored after app resume')),
      );
    });

    testWidgets('says relays are still connecting when the wait ends '
        'first', (tester) async {
      final messages = await resumeLogs(
        tester,
        outcome: ForceReconnectOutcome.stillDialling,
        connected: 0,
      );

      expect(
        messages,
        contains(
          '📱 Relay reconnect after app resume ended with relays still '
          'connecting (0 of 2 connected)',
        ),
      );
      expect(
        messages,
        isNot(contains('📱 Relay connections restored after app resume')),
      );
    });

    Future<_MockNostrClient> pumpWithClient(WidgetTester tester) async {
      final nostrClient = _MockNostrClient();
      when(
        nostrClient.forceReconnectAll,
      ).thenAnswer((_) async => ForceReconnectOutcome.completed);
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      await _pumpHandler(tester, nostrClient: nostrClient);
      await tester.pump();
      return nostrClient;
    }

    for (final platform in [
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    ]) {
      testWidgets('keeps relay sockets when an alert closes on $platform, '
          'and reconnects after a real background', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        final nostrClient = await pumpWithClient(tester);

        // A system alert, the notification shade or a window losing focus
        // takes the app to inactive and back, nothing more.
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        verifyNever(nostrClient.forceReconnectAll);

        // The framework walks a real background through hidden and paused.
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
          ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
          ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        verify(nostrClient.forceReconnectAll).called(1);

        // That resume cleared the background, so the next alert is inert.
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        verifyNever(nostrClient.forceReconnectAll);
        await tester.pump(const Duration(seconds: 31));
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('suspends idle relay sockets only after extended background', (
      tester,
    ) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final nostrClient = await pumpWithClient(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AppLifecycleHandler)),
      );
      expect(container.read(nostrServiceProvider), same(nostrClient));
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 29));
      verifyNever(nostrClient.suspendIdleRelayConnections);
      await tester.pump(const Duration(seconds: 1));
      verify(nostrClient.suspendIdleRelayConnections).called(1);

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      verifyInOrder([
        nostrClient.resumeIdleRelayConnections,
        nostrClient.forceReconnectAll,
      ]);
    });

    testWidgets('reconnects when a hidden window comes back without '
        'pausing', (tester) async {
      final nostrClient = await pumpWithClient(tester);

      // A macOS window unlocked behind another app is hidden, never paused.
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      verify(nostrClient.forceReconnectAll).called(1);
      await tester.pump(const Duration(seconds: 31));
    });

    testWidgets('reconnects on the first resume when it mounts outside the '
        'foreground', (tester) async {
      // A silent push launches the app straight into the background: it
      // mounts while inactive and never sees hidden or paused before iOS
      // suspends it, so the first resume is all there is to go on.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      final nostrClient = await pumpWithClient(tester);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      verify(nostrClient.forceReconnectAll).called(1);
      await tester.pump(const Duration(seconds: 31));
    });
  });

  group('reconciliation on mount', () {
    testWidgets(
      'restores foreground and focus gates when remounting after a missed '
      'resume on macOS',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        addTearDown(() {
          debugDefaultTargetPlatformOverride = null;
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          BackgroundActivityManager().onAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        });

        final authService = _MockAuthService();
        when(() => authService.isAuthenticated).thenReturn(true);
        when(
          () => authService.authStateStream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());
        final clipLibraryService = _MockClipLibraryService();
        when(clipLibraryService.migrateOldClips).thenAnswer((_) async {});
        when(clipLibraryService.purgeExpiredTrash).thenAnswer((_) async => 0);
        when(
          clipLibraryService.purgeOrphanedDraftClips,
        ).thenAnswer((_) async => 0);
        final draftStorageService = _MockDraftStorageService();
        when(draftStorageService.migrateOldDrafts).thenAnswer((_) async {});
        final nostrClient = _MockNostrClient();
        when(
          nostrClient.forceReconnectAll,
        ).thenAnswer((_) async => ForceReconnectOutcome.completed);
        when(() => nostrClient.connectedRelayCount).thenReturn(1);
        when(() => nostrClient.configuredRelayCount).thenReturn(1);

        final showHandler = ValueNotifier<bool>(true);
        addTearDown(showHandler.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrServiceProvider.overrideWithValue(nostrClient),
              notificationRefreshCoordinatorProvider.overrideWithValue(null),
              authServiceProvider.overrideWithValue(authService),
              videoPublishProvider.overrideWith(_NoopVideoPublishNotifier.new),
              clipLibraryServiceProvider.overrideWithValue(clipLibraryService),
              draftStorageServiceProvider.overrideWithValue(
                draftStorageService,
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: ValueListenableBuilder<bool>(
                valueListenable: showHandler,
                builder: (_, mounted, _) => mounted
                    ? const AppLifecycleHandler(child: SizedBox.shrink())
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        );

        final container = ProviderScope.containerOf(
          tester.element(find.byType(MaterialApp)),
        );
        expect(container.read(appForegroundProvider), isTrue);
        expect(container.read(playbackEligibleProvider), isTrue);

        // Background the app so appForegroundProvider and focus go false.
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        await tester.pump();
        expect(container.read(appForegroundProvider), isFalse);
        expect(container.read(playbackEligibleProvider), isFalse);

        // Return to inactive (still not resumed, frames re-enabled) and unmount
        // AppLifecycleHandler (e.g. ancestor rekey or gate spinner).
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        showHandler.value = false;
        await tester.pump();
        expect(find.byType(AppLifecycleHandler), findsNothing);
        expect(container.read(appForegroundProvider), isFalse);

        // Resume arrives while AppLifecycleHandler is unmounted.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );

        // Remount AppLifecycleHandler after resume has already happened.
        showHandler.value = true;
        await tester.pump();
        await tester.pump();

        expect(container.read(appForegroundProvider), isTrue);
        expect(container.read(playbackWindowFocusedProvider), isTrue);
        expect(container.read(playbackEligibleProvider), isTrue);
        verify(nostrClient.forceReconnectAll).called(1);
        await tester.pump(const Duration(seconds: 31));
        debugDefaultTargetPlatformOverride = null;
      },
    );

    testWidgets(
      'disables foreground gates and tickers when mounting while inactive on '
      'iOS',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() {
          debugDefaultTargetPlatformOverride = null;
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          BackgroundActivityManager().onAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        });

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        final container = await _pumpHandler(tester);
        await tester.pump();

        expect(container.read(appForegroundProvider), isFalse);
        expect(container.read(playbackEligibleProvider), isFalse);
        expect(
          TickerMode.valuesOf(tester.element(find.byType(SizedBox).last))
              .enabled,
          isFalse,
        );
        await tester.pump(const Duration(seconds: 31));
        debugDefaultTargetPlatformOverride = null;
      },
    );
  });

  group('performance tracker resets on resume', () {
    tearDown(() {
      BackgroundActivityManager().onAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
    });

    testWidgets(
      'preserves in-flight feed, screen, and surface tracker sessions across '
      'a transient inactive -> resumed transition (e.g. OS permission modal)',
      (tester) async {
        final container = await _pumpHandler(tester);
        await tester.pump();

        final feedTracker = container.read(feedPerformanceTrackerProvider);
        final screenTracker = container.read(screenAnalyticsServiceProvider);
        final surfaceTracker = container.read(
          surfacePerformanceTrackerProvider,
        );

        final handle = feedTracker.startFeedLoad('classic');
        screenTracker.startScreenLoad('home_feed');
        surfaceTracker.startSurfaceLoad('home_feed');

        expect(feedTracker.activeSessionCount, 1);
        expect(screenTracker.activeSessionCount, 1);
        expect(surfaceTracker.activeSessionCount, 1);

        // Dismissing a system dialog transitions inactive -> resumed without
        // ever entering paused or hidden.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        expect(feedTracker.activeSessionCount, 1);
        expect(screenTracker.activeSessionCount, 1);
        expect(surfaceTracker.activeSessionCount, 1);

        // Clean up the active handles before tearing down.
        feedTracker.markFirstVisibleContent(handle, 5, servedFromCache: false);
        feedTracker.abandonFeedLoad(handle);
        screenTracker.resetAllSessions();
        surfaceTracker.resetAllSessions();
        await tester.pump(const Duration(seconds: 31));
      },
    );

    testWidgets(
      'resets in-flight feed, screen, and surface tracker sessions after a '
      'real backgrounding (paused -> resumed)',
      (tester) async {
        final container = await _pumpHandler(tester);
        await tester.pump();

        final feedTracker = container.read(feedPerformanceTrackerProvider);
        final screenTracker = container.read(screenAnalyticsServiceProvider);
        final surfaceTracker = container.read(
          surfacePerformanceTrackerProvider,
        );

        feedTracker.startFeedLoad('classic');
        screenTracker.startScreenLoad('home_feed');
        surfaceTracker.startSurfaceLoad('home_feed');

        expect(feedTracker.activeSessionCount, 1);
        expect(screenTracker.activeSessionCount, 1);
        expect(surfaceTracker.activeSessionCount, 1);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        expect(feedTracker.activeSessionCount, 0);
        expect(screenTracker.activeSessionCount, 0);
        expect(surfaceTracker.activeSessionCount, 0);
        await tester.pump(const Duration(seconds: 31));
      },
    );
  });
}
