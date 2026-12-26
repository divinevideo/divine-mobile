// ABOUTME: Tests AppCompositionRoot wiring, including background publish
// ABOUTME: services and restoring playback gates after a resume missed while
// ABOUTME: an account switch had AppLifecycleHandler unmounted.

import 'dart:async';

import 'package:app_update_repository/app_update_repository.dart';
import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:notification_repository/notification_repository.dart';
import 'package:openvine/app_update/app_update.dart';
import 'package:openvine/blocs/dm/conversation_list/protected_minor_inbox_gate.dart';
import 'package:openvine/blocs/email_confirmation/email_confirmation_cubit.dart';
import 'package:openvine/features/appearance/bloc/appearance_cubit.dart';
import 'package:openvine/features/appearance/providers/appearance_providers.dart';
import 'package:openvine/features/appearance/repositories/appearance_repository.dart';
import 'package:openvine/models/video_publish/video_publish_provider_state.dart';
import 'package:openvine/notifications/providers/notification_repository_provider.dart';
import 'package:openvine/notifications/services/notification_refresh_coordinator.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/account_sync_lifecycle_provider.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/creator_sync_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/email_confirmation_providers.dart';
import 'package:openvine/providers/install_source_provider.dart';
import 'package:openvine/providers/layer_rasterizer_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/providers/saved_sounds_provider.dart';
import 'package:openvine/providers/scheduled_posts_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/sound_requests_providers.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/repositories/scheduled_posts_repository.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/app_badge_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/geo_blocking_service.dart';
import 'package:openvine/services/performance_monitoring_service.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_dm_outbox.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:openvine/services/video_publish/published_series_episode.dart';
import 'package:openvine/services/video_publish/video_publish_service.dart';
import 'package:openvine/startup/app_composition_root.dart';
import 'package:openvine/widgets/app_lifecycle_handler.dart';
import 'package:openvine/widgets/geo_blocking_gate.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:people_lists_repository/people_lists_repository.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockScheduledPostsRepository extends Mock
    implements ScheduledPostsRepository {}

class _MockLayerRasterizer extends Mock implements LayerRasterizer {}

class _MockUploadManager extends Mock implements UploadManager {}

class _MockAuthService extends Mock implements AuthService {}

class _MockVideoEventPublisher extends Mock implements VideoEventPublisher {}

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockDraftStorageService extends Mock implements DraftStorageService {}

class _MockDmRepository extends Mock implements DmRepository {}

class _MockPerformanceMonitoringService extends Mock
    implements PerformanceMonitoringService {}

class _MockAppDatabase extends Mock implements AppDatabase {}

class _MockKeycastOAuth extends Mock implements KeycastOAuth {}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockNotificationRepository extends Mock
    implements NotificationRepository {}

class _MockPeopleListsRepository extends Mock
    implements PeopleListsRepository {}

class _MockVideoDmOutbox extends Mock implements VideoDmOutbox {}

class _MockGeoBlockingService extends Mock implements GeoBlockingService {}

class _MockClipLibraryService extends Mock implements ClipLibraryService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _NoopAppBadgeClearer implements AppBadgeClearer {
  @override
  Future<void> clear() async {}
}

class _NoopVideoPublishNotifier extends VideoPublishNotifier {
  static int resumeCalls = 0;

  @override
  VideoPublishProviderState build() => const VideoPublishProviderState();

  @override
  Future<void> resumePendingPublishes(BuildContext context) async {
    resumeCalls++;
  }
}

class _PassThroughInboxGate implements ProtectedMinorInboxGate {
  @override
  bool get isRestricted => false;

  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  void notifyRestrictionChanged() {}

  @override
  List<DmConversation> filter(
    List<DmConversation> conversations, {
    required String userPubkey,
  }) => conversations;
}

class _MockEmailConfirmationCubit extends Mock
    implements EmailConfirmationCubit {}

final _savedSoundsSelector = StateProvider<SavedSoundsService>((_) {
  throw StateError('must be overridden');
});

const _testPubkeyHex =
    'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2';

void main() {
  group('createBackgroundPublishService', () {
    testWidgets(
      'gives a retried publish the scheduled-post outbox (#3538)',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repository = _MockScheduledPostsRepository();
        VideoPublishService? service;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              scheduledPostsRepositoryProvider.overrideWithValue(repository),
              layerRasterizerProvider.overrideWithValue(_MockLayerRasterizer()),
              uploadManagerProvider.overrideWithValue(_MockUploadManager()),
              authServiceProvider.overrideWithValue(_MockAuthService()),
              videoEventPublisherProvider.overrideWithValue(
                _MockVideoEventPublisher(),
              ),
              blossomUploadServiceProvider.overrideWithValue(
                _MockBlossomUploadService(),
              ),
              draftStorageServiceProvider.overrideWithValue(
                _MockDraftStorageService(),
              ),
              profileRepositoryProvider.overrideWithValue(null),
              dmRepositoryProvider.overrideWithValue(_MockDmRepository()),
              sharedPreferencesProvider.overrideWithValue(prefs),
              performanceMonitoringServiceProvider.overrideWithValue(
                _MockPerformanceMonitoringService(),
              ),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                service = createBackgroundPublishService(
                  ref,
                  onProgress: ({required draftId, required progress}) {},
                );
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        expect(service, isNotNull);
        expect(service!.scheduledPostsRepository, same(repository));
      },
    );

    testWidgets('gives a retried publish the series append', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var appendReads = 0;
      VideoPublishService? service;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            scheduledPostsRepositoryProvider.overrideWithValue(null),
            layerRasterizerProvider.overrideWithValue(_MockLayerRasterizer()),
            uploadManagerProvider.overrideWithValue(_MockUploadManager()),
            authServiceProvider.overrideWithValue(_MockAuthService()),
            videoEventPublisherProvider.overrideWithValue(
              _MockVideoEventPublisher(),
            ),
            blossomUploadServiceProvider.overrideWithValue(
              _MockBlossomUploadService(),
            ),
            draftStorageServiceProvider.overrideWithValue(
              _MockDraftStorageService(),
            ),
            profileRepositoryProvider.overrideWithValue(null),
            dmRepositoryProvider.overrideWithValue(_MockDmRepository()),
            sharedPreferencesProvider.overrideWithValue(prefs),
            performanceMonitoringServiceProvider.overrideWithValue(
              _MockPerformanceMonitoringService(),
            ),
            appendSeriesEpisodeProvider.overrideWith((ref) {
              appendReads++;
              return (seriesId, episodeCoordinate) async =>
                  SeriesEpisodeOutcome.settled;
            }),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              service = createBackgroundPublishService(
                ref,
                onProgress: ({required draftId, required progress}) {},
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(service, isNotNull);
      expect(appendReads, equals(1));
    });
  });

  group(AppCompositionRoot, () {
    testWidgets(
      'restores the foreground gate when a resume lands while an account '
      'switch has AppLifecycleHandler unmounted',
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

        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final authService = _MockAuthService();
        when(() => authService.isAuthenticated).thenReturn(true);
        when(() => authService.currentPublicKeyHex).thenReturn(_testPubkeyHex);
        when(
          () => authService.authStateStream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());
        _NoopVideoPublishNotifier.resumeCalls = 0;

        final dmRepository = _MockDmRepository();
        when(() => dmRepository.userPubkey).thenReturn(_testPubkeyHex);
        when(
          () => dmRepository.userPubkeyStream,
        ).thenAnswer((_) => const Stream<String>.empty());
        when(
          () => dmRepository.watchAcceptedConversations(unreadOnly: true),
        ).thenAnswer((_) => const Stream<List<DmConversation>>.empty());
        when(
          () => dmRepository.watchPotentialRequests(unreadOnly: true),
        ).thenAnswer((_) => const Stream<List<DmConversation>>.empty());

        final followRepository = _MockFollowRepository();
        when(() => followRepository.followingPubkeys).thenReturn(const []);
        when(
          () => followRepository.followingStream,
        ).thenAnswer((_) => const Stream<List<String>>.empty());
        when(() => followRepository.isFollowing(any())).thenReturn(false);

        final blocklistRepository = _MockContentBlocklistRepository();
        when(() => blocklistRepository.isBlocked(any())).thenReturn(false);
        when(
          () => blocklistRepository.changes,
        ).thenAnswer((_) => const Stream<BlocklistChange>.empty());
        when(
          () => blocklistRepository.stateStream,
        ).thenAnswer((_) => const Stream<ContentPolicyState>.empty());
        when(
          () => blocklistRepository.filterBlockedConversations(
            any(),
            userPubkey: any(named: 'userPubkey'),
          ),
        ).thenAnswer(
          (invocation) =>
              invocation.positionalArguments.first as List<DmConversation>,
        );

        final notificationRepository = _MockNotificationRepository();
        when(
          notificationRepository.watchUnreadCount,
        ).thenAnswer((_) => const Stream<int>.empty());

        final peopleListsRepository = _MockPeopleListsRepository();
        when(
          () => peopleListsRepository.watchLists(
            ownerPubkey: any(named: 'ownerPubkey'),
          ),
        ).thenAnswer((_) => const Stream<List<UserList>>.empty());

        final outbox = _MockVideoDmOutbox();
        when(
          () => outbox.outcomes,
        ).thenAnswer((_) => const Stream<VideoDmSendOutcome>.empty());

        final geoChecks = <Completer<GeoBlockResponse>>[];
        final geoService = _MockGeoBlockingService();
        when(geoService.checkGeoBlock).thenAnswer((_) {
          final check = Completer<GeoBlockResponse>();
          geoChecks.add(check);
          return check.future;
        });
        final allowed = GeoBlockResponse(
          blocked: false,
          country: 'US',
          region: 'CA',
          city: 'SF',
        );

        final clipLibraryService = _MockClipLibraryService();
        when(clipLibraryService.migrateOldClips).thenAnswer((_) async {});
        when(clipLibraryService.purgeExpiredTrash).thenAnswer((_) async => 0);
        when(
          clipLibraryService.purgeOrphanedDraftClips,
        ).thenAnswer((_) async => 0);

        final draftStorageService = _MockDraftStorageService();
        when(draftStorageService.migrateOldDrafts).thenAnswer((_) async {});

        final nostrClient = _MockNostrClient();
        when(() => nostrClient.publicKey).thenReturn('');
        when(
          nostrClient.forceReconnectAll,
        ).thenAnswer((_) async => ForceReconnectOutcome.completed);
        when(() => nostrClient.connectedRelayCount).thenReturn(1);
        when(() => nostrClient.configuredRelayCount).thenReturn(1);

        final emailConfirmationCubit = _MockEmailConfirmationCubit();
        when(
          () => emailConfirmationCubit.state,
        ).thenReturn(const EmailConfirmationState());
        when(
          () => emailConfirmationCubit.stream,
        ).thenAnswer((_) => const Stream<EmailConfirmationState>.empty());
        when(() => emailConfirmationCubit.loadFor(any())).thenAnswer(
          (_) async {},
        );
        when(emailConfirmationCubit.refresh).thenAnswer((_) async {});

        final appearanceCubit = AppearanceCubit(AppearanceRepository(prefs));
        addTearDown(appearanceCubit.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(_MockAppDatabase()),
              sharedPreferencesProvider.overrideWithValue(prefs),
              accountPreferenceStoreProvider.overrideWithValue(
                AccountPreferenceStore(prefs),
              ),
              accountPreferenceSyncProvider.overrideWithValue(null),
              accountSyncLifecycleProvider.overrideWithValue(null),
              oauthClientProvider.overrideWithValue(_MockKeycastOAuth()),
              authServiceProvider.overrideWithValue(authService),
              _savedSoundsSelector.overrideWith(
                (_) => SavedSoundsService(prefs),
              ),
              savedSoundsServiceProvider.overrideWith(
                (ref) => ref.watch(_savedSoundsSelector),
              ),
              soundSyncRepositoryStreamProvider.overrideWithValue(
                const Stream.empty(),
              ),
              dmRepositoryProvider.overrideWithValue(dmRepository),
              followRepositoryProvider.overrideWithValue(followRepository),
              contentBlocklistRepositoryProvider.overrideWithValue(
                blocklistRepository,
              ),
              protectedMinorInboxGateProvider.overrideWithValue(
                _PassThroughInboxGate(),
              ),
              notificationRepositoryProvider.overrideWithValue(
                notificationRepository,
              ),
              appearanceCubitProvider.overrideWithValue(appearanceCubit),
              draftStorageServiceProvider.overrideWithValue(
                draftStorageService,
              ),
              emailConfirmationCubitProvider.overrideWithValue(
                emailConfirmationCubit,
              ),
              emailConfirmationAccountProvider.overrideWithValue(null),
              installSourceProvider.overrideWithValue(InstallSource.sideload),
              peopleListsRepositoryProvider.overrideWithValue(
                peopleListsRepository,
              ),
              peopleListsRepositoryIdentityStreamProvider.overrideWithValue(
                const Stream.empty(),
              ),
              videoDmOutboxProvider.overrideWithValue(outbox),
              geoBlockingServiceProvider.overrideWithValue(geoService),
              appBadgeServiceProvider.overrideWithValue(_NoopAppBadgeClearer()),
              videoPublishProvider.overrideWith(_NoopVideoPublishNotifier.new),
              clipLibraryServiceProvider.overrideWithValue(clipLibraryService),
              nostrServiceProvider.overrideWithValue(nostrClient),
              notificationRefreshCoordinatorProvider.overrideWithValue(null),
              soundRequestsRepositoryProvider.overrideWithValue(null),
            ],
            child: AppCompositionRoot(
              packageInfo: PackageInfo(
                appName: 'Divine',
                packageName: 'co.openvine.app',
                version: '1.0.38',
                buildNumber: '932',
              ),
              child: const SizedBox(key: ValueKey('app-child')),
            ),
          ),
        );

        // AppLifecycleHandler stays behind GeoBlockingGate: its startup
        // recovery needs the app navigator and must not run while the check
        // is pending or on a geo-blocked launch.
        expect(find.byType(AppLifecycleHandler), findsNothing);
        expect(find.byKey(const ValueKey('app-child')), findsNothing);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(GeoBlockingGate)),
        );
        final updateBloc = tester
            .element(find.byType(GeoBlockingGate))
            .read<AppUpdateBloc>();
        final updateDialogListener = tester.state(
          find.byType(UpdateDialogListener),
        );

        geoChecks.single.complete(allowed);
        await tester.pump();
        await tester.pump();
        await tester.pump();
        await tester.pump();
        expect(find.byType(AppLifecycleHandler), findsOneWidget);
        expect(_NoopVideoPublishNotifier.resumeCalls, equals(1));

        // Hiding the window is observed and closes the foreground gate.
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        await tester.pump();
        expect(container.read(appForegroundProvider), isFalse);
        expect(container.read(playbackEligibleProvider), isFalse);

        // Auth restore switches the saved-sounds account bucket while hidden.
        // Frames resume at inactive on the way back, so the account-keyed
        // subtree remounts and GeoBlockingGate re-checks before resumed lands.
        container.read(_savedSoundsSelector.notifier).state =
            SavedSoundsService(prefs, pubkeyHex: _testPubkeyHex);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        expect(geoChecks, hasLength(2));
        expect(find.byType(AppLifecycleHandler), findsNothing);

        // The update check outlives the remount: a fresh bloc would find the
        // check already done today and drop the update it had announced.
        expect(
          tester.element(find.byType(GeoBlockingGate)).read<AppUpdateBloc>(),
          same(updateBloc),
        );
        // A pending dialog must survive along with the bloc while geo-blocking
        // temporarily removes the navigator during the remount.
        expect(
          tester.state(find.byType(UpdateDialogListener)),
          same(updateDialogListener),
        );

        // The resume lands while no AppLifecycleHandler is mounted.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(container.read(appForegroundProvider), isFalse);

        // The remounted handler reconciles the missed resume, redials relays
        // once, and reruns startup recovery for the new account bucket.
        geoChecks.last.complete(allowed);
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const ValueKey('app-child')), findsOneWidget);
        expect(container.read(appForegroundProvider), isTrue);
        expect(container.read(playbackWindowFocusedProvider), isTrue);
        expect(container.read(playbackEligibleProvider), isTrue);
        verify(nostrClient.forceReconnectAll).called(1);
        await tester.pump();
        await tester.pump();
        expect(_NoopVideoPublishNotifier.resumeCalls, equals(2));

        await tester.pump(const Duration(seconds: 31));
        debugDefaultTargetPlatformOverride = null;
      },
    );
  });
}
