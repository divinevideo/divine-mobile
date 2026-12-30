// ABOUTME: Tests for ShareActionButton widget
// ABOUTME: Verifies share icon renders, share sheet opens with correct sections,
// ABOUTME: and standard action items display in the unified share sheet.

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/email_confirmation/email_confirmation_cubit.dart';
import 'package:openvine/blocs/owner_video_actions/owner_video_actions_cubit.dart';
import 'package:openvine/blocs/share_sheet/share_sheet_bloc.dart';
import 'package:openvine/blocs/video_content_actions/video_content_actions_bloc.dart';
import 'package:openvine/blocs/video_crosspost/video_crosspost_cubit.dart';
import 'package:openvine/blocs/video_crosspost/video_crosspost_state.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/consumption_analytics/consumption_analytics_tracker.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/oauth/app_oauth_support.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crossposting_providers.dart';
import 'package:openvine/providers/instagram_story_share_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/thirty_days_quest_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/user_ranking_providers.dart';
import 'package:openvine/providers/video_clip_import_provider.dart';
import 'package:openvine/providers/watermark_download_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/router/share_delivery_host.dart';
import 'package:openvine/screens/inbox/widgets/moderation_identity.dart';
import 'package:openvine/services/content_deletion_service.dart';
import 'package:openvine/services/crossposting_api_client.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/instagram_story_share_service.dart';
import 'package:openvine/services/user_ranking/user_ranking_signals_loader.dart';
import 'package:openvine/services/video_clip_import_service.dart';
import 'package:openvine/services/video_sharing_service.dart';
import 'package:openvine/services/watermark_download_service.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/widgets/crosspost_sheet.dart';
import 'package:openvine/widgets/find_people_sheet.dart';
import 'package:openvine/widgets/instagram_story_share_sheet.dart';
import 'package:openvine/widgets/select_list_sheet/select_list_sheet.dart';
import 'package:openvine/widgets/video_feed_item/actions/share_action_button.dart';
import 'package:openvine/widgets/video_feed_item/actions/video_action_row.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:quest_repository/quest_repository.dart' show QuestAppAction;
import 'package:riverpod/misc.dart' show Override;
import 'package:user_ranking/user_ranking.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../../helpers/go_router.dart';
import '../../../helpers/late_signer_quests.dart';
import '../../../helpers/recording_consumption_analytics.dart';
import '../../../helpers/retired_key_custody.dart';
import '../../../helpers/scroll.dart';
import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockDmRepository extends Mock implements DmRepository {}

class _MockEmailConfirmationCubit extends MockCubit<EmailConfirmationState>
    implements EmailConfirmationCubit {}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockRankingSignalsLoader extends Mock
    implements UserRankingSignalsLoader {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockVideoSharingService extends Mock implements VideoSharingService {
  // Widget fixtures supply already-resolved recents through the snapshot.
  @override
  Future<void> warmRecents(String owner) async {}
}

class _MockVideoClipImportService extends Mock
    implements VideoClipImportService {}

class _MockBookmarksRepository extends Mock implements BookmarksRepository {}

class _MockContentDeletionService extends Mock
    implements ContentDeletionService {}

class _MockCrosspostingApiClient extends Mock
    implements CrosspostingApiClient {}

class _MockCuratedListService extends Mock implements CuratedListService {
  @override
  bool recoveryNeedsRepair = false;
}

/// Set before each test; read by [_FakeCuratedListsState].
_MockCuratedListService? _fakeListService;

/// Stands in for the real notifier, whose build would sync with relays.
class _FakeCuratedListsState extends CuratedListsState {
  @override
  CuratedListService? get service => _fakeListService;

  @override
  Future<List<CuratedList>> build() async => const [];
}

class _FakeVideoEvent extends Fake implements VideoEvent {}

class _MockInstagramStoryShareService extends Mock
    implements InstagramStoryShareService {}

class _MockWatermarkDownloadService extends Mock
    implements WatermarkDownloadService {}

class _RecordingAnalyticsSink extends NoOpAnalyticsEventSink {
  _RecordingAnalyticsSink({this.pending});

  final Future<void>? pending;
  final events = <({String name, Map<String, Object> parameters})>[];

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    events.add((name: name, parameters: parameters));
    await pending;
  }
}

void main() {
  setUp(() {
    final controller = VisibilityDetectorController.instance;
    final previousInterval = controller.updateInterval;
    controller.updateInterval = Duration.zero;
    addTearDown(() => controller.updateInterval = previousInterval);
  });
  setUpAll(() {
    registerFallbackValue(_FakeVideoEvent());
    registerFallbackValue(DeleteReason.personalChoice);
  });

  group(ShareActionButton, () {
    final ownPubkey = testPubkeyFromSeed(70);

    late VideoEvent testVideo;
    late _MockFollowRepository mockFollowRepository;
    late _MockRankingSignalsLoader mockRankingSignalsLoader;
    late _MockProfileRepository mockProfileRepository;
    late _MockVideoSharingService mockVideoSharingService;

    setUp(() {
      mockFollowRepository = _MockFollowRepository();
      mockRankingSignalsLoader = _MockRankingSignalsLoader();
      when(() => mockRankingSignalsLoader.isEligible(any())).thenAnswer(
        (invocation) => invocation.positionalArguments.first != ownPubkey,
      );
      when(
        () => mockRankingSignalsLoader.load(
          any(),
          includeDmCounterparts: true,
        ),
      ).thenAnswer(
        (invocation) async => {
          for (final key
              in invocation.positionalArguments.first as Iterable<String>)
            key: UserRankingSignals(pubkey: key),
        },
      );
      mockVideoSharingService = _MockVideoSharingService();
      when(() => mockVideoSharingService.shortenExternalUrl(any()))
          .thenAnswer((call) async => call.positionalArguments.first as String);
      when(() => mockVideoSharingService.recentlySharedWith).thenReturn([]);
      when(() => mockFollowRepository.followingPubkeys).thenReturn([]);

      mockProfileRepository = _MockProfileRepository();
      when(
        () => mockProfileRepository.getCachedProfile(
          pubkey: any(named: 'pubkey'),
        ),
      ).thenAnswer((_) async => null);
      when(
        () => mockProfileRepository.fetchFreshProfile(
          pubkey: any(named: 'pubkey'),
        ),
      ).thenAnswer((_) async => null);
      when(
        () => mockProfileRepository.getCachedProfiles(
          pubkeys: any(named: 'pubkeys'),
        ),
      ).thenAnswer((_) async => <UserProfile>[]);
      when(
        () => mockProfileRepository.fetchBatchProfiles(
          pubkeys: any(named: 'pubkeys'),
        ),
      ).thenAnswer((_) async => <String, UserProfile>{});

      testVideo = VideoEvent(
        id: '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
        pubkey: ownPubkey,
        createdAt: 1757385263,
        content: 'Test video',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
        videoUrl: 'https://example.com/video.mp4',
        title: 'Test Video',
      );
    });

    testWidgets(
      'two pending copies preserve the source',
      (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final pending = Completer<String>();
        when(() => mockVideoSharingService.generateShareUrl(any()))
            .thenReturn('https://divine.video/video/synthetic');
        when(() => mockVideoSharingService.shortenExternalUrl(any()))
            .thenAnswer((_) => pending.future);
        final router = GoRouter(
          initialLocation: '/source',
          routes: [
            GoRoute(
              path: '/source',
              builder: (_, _) => const Scaffold(body: Text('origin')),
            ),
            GoRoute(
              path: '/video',
              builder: (_, _) =>
                  Scaffold(body: ShareActionButton(video: testVideo)),
            ),
          ],
        );
        await tester.pumpWidget(
          testProviderScope(
            additionalOverrides: [
              userRankingSignalsLoaderProvider.overrideWithValue(
                mockRankingSignalsLoader,
              ),
              videoSharingServiceProvider.overrideWith(
                (ref) => mockVideoSharingService,
              ),
            ],
            mockAuthService: createMockAuthService(),
            mockProfileRepository: mockProfileRepository,
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        await tester.pumpAndSettle();
        unawaited(router.push<void>('/video'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(ShareActionButton));
        await tester.pumpAndSettle();
        verifyNever(() => mockVideoSharingService.shortenExternalUrl(any()));
        await tester.tap(find.text(l10n.shareSheetCopy));
        await tester.pumpAndSettle();
        expect(find.text(l10n.shareSheetCopy), findsNothing);
        await tester.tap(find.byType(ShareActionButton));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.shareSheetCopy));
        await tester.pump();
        pending.complete('https://divine.video/l/Abc12345');
        await tester.pumpAndSettle();
        final sourcePresent = find
            .byType(ShareActionButton)
            .evaluate()
            .isNotEmpty;
        await tester.pumpWidget(const SizedBox());
        router.dispose();
        expect(
          sourcePresent,
          isTrue,
          reason: 'double Copy must only dismiss the share sheet',
        );
      },
    );

    testWidgets('copy completion after dismissal does not pop source', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final pending = Completer<String>();
      when(() => mockVideoSharingService.generateShareUrl(any()))
          .thenReturn('https://divine.video/video/synthetic');
      when(() => mockVideoSharingService.shortenExternalUrl(any()))
          .thenAnswer((_) => pending.future);
      final router = GoRouter(
        initialLocation: '/source',
        routes: [
          GoRoute(
            path: '/source',
            builder: (_, _) => const Scaffold(body: Text('origin')),
          ),
          GoRoute(
            path: '/video',
            builder: (_, _) =>
                Scaffold(body: ShareActionButton(video: testVideo)),
          ),
        ],
      );
      await tester.pumpWidget(
        testProviderScope(
          additionalOverrides: [
            userRankingSignalsLoaderProvider.overrideWithValue(
              mockRankingSignalsLoader,
            ),
            videoSharingServiceProvider.overrideWith(
              (ref) => mockVideoSharingService,
            ),
          ],
          mockAuthService: createMockAuthService(),
          mockProfileRepository: mockProfileRepository,
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      unawaited(router.push<void>('/video'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ShareActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.shareSheetCopy));
      await tester.pumpAndSettle();
      expect(find.text(l10n.shareSheetCopy), findsNothing);
      verify(() => mockVideoSharingService.shortenExternalUrl(any())).called(1);
      pending.complete('https://divine.video/l/Abc12345');
      await tester.pumpAndSettle();
      final sourcePresent = find
          .byType(ShareActionButton)
          .evaluate()
          .isNotEmpty;
      await tester.pumpWidget(const SizedBox());
      router.dispose();
      expect(
        sourcePresent,
        isTrue,
        reason: 'a copy finishing after dismissal must not pop the video',
      );
    });

    testWidgets('renders share icon button', (tester) async {
      await tester.pumpWidget(
        testMaterialApp(
          home: Scaffold(body: ShareActionButton(video: testVideo)),
        ),
      );

      expect(find.byType(ShareActionButton), findsOneWidget);
      expect(find.byType(GestureDetector), findsOneWidget);
    });

    testWidgets('renders $ShadowedDivineIcon with shareFatDuo icon', (
      tester,
    ) async {
      await tester.pumpWidget(
        testMaterialApp(
          home: Scaffold(body: ShareActionButton(video: testVideo)),
        ),
      );

      expect(
        tester.widget<ShadowedDivineIcon>(find.byType(ShadowedDivineIcon)).icon,
        equals(DivineIconName.shareFatDuo),
      );
    });

    testWidgets('has correct accessibility semantics', (tester) async {
      await tester.pumpWidget(
        testMaterialApp(
          home: Scaffold(body: ShareActionButton(video: testVideo)),
        ),
      );

      // Find Semantics widget with share button label
      final semanticsFinder = find.bySemanticsLabel('Share video');
      expect(semanticsFinder, findsOneWidget);
    });

    testWidgets('calls onInteracted before opening the share sheet', (
      tester,
    ) async {
      var interacted = false;
      final mockAuth = createMockAuthService();

      await tester.pumpWidget(
        testMaterialApp(
          home: Scaffold(
            body: ShareActionButton(
              video: testVideo,
              onInteracted: () => interacted = true,
            ),
          ),
          additionalOverrides: [
            userRankingSignalsLoaderProvider.overrideWithValue(
              mockRankingSignalsLoader,
            ),
            videoSharingServiceProvider.overrideWith(
              (ref) => mockVideoSharingService,
            ),
          ],
          mockAuthService: mockAuth,
          mockProfileRepository: mockProfileRepository,
        ),
      );

      await tester.tap(find.byType(GestureDetector));
      await tester.pump();

      expect(interacted, isTrue);
    });

    group('share menu', () {
      testWidgets(
        'opens the sheet without emitting content-attributed share analytics',
        (
          tester,
        ) async {
          final pending = Completer<void>();
          final analytics = RecordingConsumptionAnalytics(
            pending: pending.future,
          );
          addTearDown(analytics.dispose);
          final sink = _RecordingAnalyticsSink();
          await tester.pumpWidget(
            testMaterialApp(
              home: Scaffold(body: ShareActionButton(video: testVideo)),
              additionalOverrides: [
                videoSharingServiceProvider.overrideWith(
                  (ref) => mockVideoSharingService,
                ),
                consumptionAnalyticsTrackerProvider.overrideWithValue(
                  ConsumptionAnalyticsTracker(analytics: () => analytics),
                ),
                analyticsEventSinkProvider.overrideWithValue(sink),
              ],
              mockAuthService: createMockAuthService(),
              mockProfileRepository: mockProfileRepository,
            ),
          );
          await tester.tap(find.byType(ShareActionButton));
          await tester.pumpAndSettle();
          expect(find.text('Share with'), findsOneWidget);
          expect(analytics.eventNames, isEmpty);
          expect(
            sink.events.where((event) => event.name == 'share_tapped'),
            isEmpty,
          );
          pending.complete();
          await tester.pump();
        },
      );

      testWidgets('shows Share with section', (tester) async {
        final mockAuth = createMockAuthService();

        await tester.pumpWidget(
          testMaterialApp(
            home: Scaffold(body: ShareActionButton(video: testVideo)),
            additionalOverrides: [
              userRankingSignalsLoaderProvider.overrideWithValue(
                mockRankingSignalsLoader,
              ),
              videoSharingServiceProvider.overrideWith(
                (ref) => mockVideoSharingService,
              ),
            ],
            mockAuthService: mockAuth,
            mockProfileRepository: mockProfileRepository,
          ),
        );

        await tester.tap(find.byType(GestureDetector));
        await tester.pumpAndSettle();

        expect(find.text('Share with'), findsOneWidget);
        verify(
          () => mockRankingSignalsLoader.load(
            any(),
            includeDmCounterparts: true,
          ),
        ).called(1);
      });

      testWidgets('shows Find people button', (tester) async {
        final mockAuth = createMockAuthService();

        await tester.pumpWidget(
          testMaterialApp(
            home: Scaffold(body: ShareActionButton(video: testVideo)),
            additionalOverrides: [
              userRankingSignalsLoaderProvider.overrideWithValue(
                mockRankingSignalsLoader,
              ),
              videoSharingServiceProvider.overrideWith(
                (ref) => mockVideoSharingService,
              ),
            ],
            mockAuthService: mockAuth,
            mockProfileRepository: mockProfileRepository,
          ),
        );

        await tester.tap(find.byType(GestureDetector));
        await tester.pumpAndSettle();

        expect(find.text('Find\npeople'), findsOneWidget);
      });

      testWidgets('owner change closes the picker and its share sheet', (
        tester,
      ) async {
        await tester.pumpWidget(
          testMaterialApp(
            home: Scaffold(body: ShareActionButton(video: testVideo)),
            additionalOverrides: [
              userRankingSignalsLoaderProvider.overrideWithValue(
                mockRankingSignalsLoader,
              ),
              videoSharingServiceProvider.overrideWith(
                (ref) => mockVideoSharingService,
              ),
            ],
            mockAuthService: createMockAuthService(),
            mockProfileRepository: mockProfileRepository,
          ),
        );
        await tester.tap(find.byType(ShareActionButton));
        await tester.pumpAndSettle();
        final sheetContext = tester.element(find.text('Share with'));
        final route = ModalRoute.of(sheetContext)!;
        final bloc = sheetContext.read<ShareSheetBloc>();
        await tester.tap(find.text('Find\npeople'));
        await tester.pumpAndSettle();
        bloc.add(const ShareSheetOwnerChanged());
        await tester.pumpAndSettle();
        expect(find.byType(ShareActionButton).hitTestable(), findsOneWidget);
        expect(route.isActive, isFalse);
      });

      testWidgets('shows More actions section', (tester) async {
        final mockAuth = createMockAuthService();

        await tester.pumpWidget(
          testMaterialApp(
            home: Scaffold(body: ShareActionButton(video: testVideo)),
            additionalOverrides: [
              userRankingSignalsLoaderProvider.overrideWithValue(
                mockRankingSignalsLoader,
              ),
              videoSharingServiceProvider.overrideWith(
                (ref) => mockVideoSharingService,
              ),
            ],
            mockAuthService: mockAuth,
            mockProfileRepository: mockProfileRepository,
          ),
        );

        await tester.tap(find.byType(GestureDetector));
        await tester.pumpAndSettle();

        expect(find.text('More actions'), findsOneWidget);
      });

      testWidgets(
        'keeps owner actions aligned with provider scope when auth changes',
        (tester) async {
          final mockAuth = createMockAuthService();
          late StateSetter rebuildHost;
          await tester.pumpWidget(
            testMaterialApp(
              home: StatefulBuilder(
                builder: (context, setState) {
                  rebuildHost = setState;
                  return Scaffold(body: ShareActionButton(video: testVideo));
                },
              ),
              additionalOverrides: [
                userRankingSignalsLoaderProvider.overrideWithValue(
                  mockRankingSignalsLoader,
                ),
                videoSharingServiceProvider.overrideWith(
                  (ref) => mockVideoSharingService,
                ),
              ],
              mockAuthService: mockAuth,
              mockProfileRepository: mockProfileRepository,
            ),
          );
          await tester.tap(find.byType(GestureDetector));
          await tester.pumpAndSettle();
          expect(find.text('Delete video'), findsNothing);

          when(() => mockAuth.currentPublicKeyHex).thenReturn(ownPubkey);
          rebuildHost(() {});
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(find.text('Delete video'), findsNothing);
        },
      );

      testWidgets('shows standard action items', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final mockAuth = createMockAuthService();

        await tester.pumpWidget(
          testMaterialApp(
            home: Scaffold(body: ShareActionButton(video: testVideo)),
            additionalOverrides: [
              userRankingSignalsLoaderProvider.overrideWithValue(
                mockRankingSignalsLoader,
              ),
              videoSharingServiceProvider.overrideWith(
                (ref) => mockVideoSharingService,
              ),
            ],
            mockAuthService: mockAuth,
            mockProfileRepository: mockProfileRepository,
          ),
        );

        await tester.tap(find.byType(GestureDetector));
        await tester.pumpAndSettle();

        expect(find.text(l10n.shareSheetSave), findsOneWidget);
        expect(find.text(l10n.shareSheetSaveVideo), findsOneWidget);
        expect(find.text(l10n.shareSheetCopy), findsOneWidget);
        expect(find.text(l10n.shareSheetShareVia), findsOneWidget);
      });

      group('Share via and 30 Days of Divine', () {
        const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
        late String shareOutcome;
        late List<QuestAppAction> questActions;
        // Holds the sheet open until completed, like a person choosing an app.
        Completer<String>? openSheet;

        setUp(() {
          shareOutcome = 'com.apple.UIKit.activity.Message';
          questActions = [];
          openSheet = null;
          when(() => mockVideoSharingService.generateShareData(any()))
              .thenReturn(
                (
                  shareUrl: 'https://divine.video/video/synthetic',
                  title: 'Test Video',
                  thumbnailUrl: null,
                ),
              );
          when(
            () => mockVideoSharingService.cachedShortUrl(any()),
          ).thenReturn(null);
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(shareChannel, (call) async {
                if (call.method != 'share') return null;
                return openSheet?.future ?? shareOutcome;
              });
        });

        tearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(shareChannel, null);
        });

        Future<void> shareVia(
          WidgetTester tester, {
          List<Override>? questOverrides,
          MockAuthService? authService,
        }) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.pumpWidget(
            testMaterialApp(
              home: Scaffold(body: ShareActionButton(video: testVideo)),
              additionalOverrides: [
                userRankingSignalsLoaderProvider.overrideWithValue(
                  mockRankingSignalsLoader,
                ),
                videoSharingServiceProvider.overrideWith(
                  (ref) => mockVideoSharingService,
                ),
                ...questOverrides ??
                    [
                      reportQuestActionProvider.overrideWithValue(
                        questActions.add,
                      ),
                    ],
              ],
              mockAuthService: authService ?? createMockAuthService(),
              mockProfileRepository: mockProfileRepository,
            ),
          );
          await tester.tap(find.byType(GestureDetector));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.shareSheetShareVia));
          await tester.pumpAndSettle();
        }

        testWidgets('reports a confirmed share outside the app', (
          tester,
        ) async {
          await shareVia(tester);

          expect(questActions, equals([QuestAppAction.videoSharedOutside]));
        });

        testWidgets('credits a signer that became ready while sharing', (
          tester,
        ) async {
          openSheet = Completer();
          final quests = LateSignerQuests();
          await shareVia(tester, questOverrides: quests.overrides);

          quests.signerReady(tester.element(find.byType(Scaffold).first));
          openSheet!.complete('com.apple.UIKit.activity.Message');
          await tester.pumpAndSettle();

          expect(quests.reported, equals([QuestAppAction.videoSharedOutside]));
        });

        testWidgets('reports nothing when the account changed while sharing', (
          tester,
        ) async {
          openSheet = Completer();
          final auth = createMockAuthService();
          when(
            () => auth.currentPublicKeyHex,
          ).thenReturn(testPubkeyFromSeed(1));
          await shareVia(tester, authService: auth);

          when(
            () => auth.currentPublicKeyHex,
          ).thenReturn(testPubkeyFromSeed(2));
          openSheet!.complete('com.apple.UIKit.activity.Message');
          await tester.pumpAndSettle();

          expect(questActions, isEmpty);
        });

        testWidgets('reports nothing when the platform sheet is dismissed', (
          tester,
        ) async {
          shareOutcome = '';

          await shareVia(tester);

          expect(questActions, isEmpty);
        });
      });

      group('Instagram Stories', () {
        late _MockInstagramStoryShareService instagramStoryShareService;
        late _MockWatermarkDownloadService watermarkDownloadService;

        setUp(() {
          instagramStoryShareService = _MockInstagramStoryShareService();
          watermarkDownloadService = _MockWatermarkDownloadService();
        });

        Future<void> pumpSheet(
          WidgetTester tester, {
          required bool instagramAvailable,
        }) async {
          when(
            instagramStoryShareService.isAvailable,
          ).thenAnswer((_) async => instagramAvailable);

          await tester.pumpWidget(
            testMaterialApp(
              home: Scaffold(body: ShareActionButton(video: testVideo)),
              additionalOverrides: [
                userRankingSignalsLoaderProvider.overrideWithValue(
                  mockRankingSignalsLoader,
                ),
                videoSharingServiceProvider.overrideWith(
                  (ref) => mockVideoSharingService,
                ),
                instagramStoryShareServiceProvider.overrideWithValue(
                  instagramStoryShareService,
                ),
                watermarkDownloadServiceProvider.overrideWithValue(
                  watermarkDownloadService,
                ),
              ],
              mockAuthService: createMockAuthService(),
              mockProfileRepository: mockProfileRepository,
            ),
          );

          await tester.tap(find.byType(GestureDetector));
          await tester.pumpAndSettle();
        }

        testWidgets('offers the action when Instagram can take a story', (
          tester,
        ) async {
          final l10n = lookupAppLocalizations(const Locale('en'));

          await pumpSheet(tester, instagramAvailable: true);

          expect(find.text(l10n.shareSheetInstagramStories), findsOneWidget);
        });

        testWidgets('leaves the action out when Instagram cannot take a '
            'story', (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));

          await pumpSheet(tester, instagramAvailable: false);

          // The row itself rendered, so the absence is the availability's.
          expect(find.text(l10n.shareSheetShareVia), findsOneWidget);
          expect(find.text(l10n.shareSheetInstagramStories), findsNothing);
        });

        testWidgets('asks again each time the share sheet opens', (
          tester,
        ) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          await pumpSheet(tester, instagramAvailable: false);
          expect(find.text(l10n.shareSheetInstagramStories), findsNothing);

          Navigator.of(tester.element(find.text(l10n.shareSheetShareVia)))
              .pop();
          await tester.pumpAndSettle();
          // Instagram installed while the share sheet was closed.
          when(
            instagramStoryShareService.isAvailable,
          ).thenAnswer((_) async => true);
          await tester.tap(find.byType(GestureDetector));
          await tester.pumpAndSettle();

          expect(find.text(l10n.shareSheetInstagramStories), findsOneWidget);
        });

        testWidgets('tapping it closes the share sheet and prepares the '
            'video for Instagram', (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final render = Completer<WatermarkDownloadResult>();
          when(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: any(named: 'video'),
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).thenAnswer((_) => render.future);

          await pumpSheet(tester, instagramAvailable: true);
          // The share sheet is up, so its absence below is the tap's doing.
          expect(find.text(l10n.shareSheetMoreActions), findsOneWidget);
          await tester.tap(find.text(l10n.shareSheetInstagramStories));
          // The progress sheet spins until the render ends, so it never
          // settles: pump the dismissal and the new sheet's entrance.
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(find.byType(InstagramStoryShareView), findsOneWidget);
          expect(find.text(l10n.shareSheetMoreActions), findsNothing);
          verify(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: testVideo,
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).called(1);
          verifyNever(() => instagramStoryShareService.shareVideo(any()));

          // End the pending render so no work outlives the test.
          render.complete(const WatermarkDownloadFailure('stopped'));
          await tester.pump();
        });

        testWidgets('hands the prepared video to Instagram, then closes the '
            'progress sheet', (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final render = Completer<WatermarkDownloadResult>();
          when(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: any(named: 'video'),
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).thenAnswer((_) => render.future);
          when(
            () => instagramStoryShareService.shareVideo(any()),
          ).thenAnswer((_) async {});

          await pumpSheet(tester, instagramAvailable: true);
          await tester.tap(find.text(l10n.shareSheetInstagramStories));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.byType(InstagramStoryShareView), findsOneWidget);

          render.complete(
            const WatermarkDownloadSuccess('/tmp/watermarked.mp4'),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          verify(
            () => instagramStoryShareService.shareVideo(
              '/tmp/watermarked.mp4',
            ),
          ).called(1);
          expect(find.byType(InstagramStoryShareView), findsNothing);
          expect(find.byType(ShareActionButton), findsOneWidget);
        });

        testWidgets('starts no share when the share sheet is closed during '
            'the profile lookup', (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final lookup = Completer<UserProfile?>();
          when(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: any(named: 'video'),
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).thenAnswer((_) async => const WatermarkDownloadFailure('stopped'));

          await pumpSheet(tester, instagramAvailable: true);
          when(
            () => mockProfileRepository.getCachedProfile(
              pubkey: testVideo.pubkey,
            ),
          ).thenAnswer((_) => lookup.future);
          final action = find.text(l10n.shareSheetInstagramStories);
          await tester.tap(action);
          Navigator.of(tester.element(action)).pop();
          // Still mounted while it slides away, so `mounted` alone would let
          // the share through.
          await tester.pump();
          expect(action, findsOneWidget);

          lookup.complete(null);
          await tester.pumpAndSettle();

          expect(
            find.byType(InstagramStoryShareView, skipOffstage: false),
            findsNothing,
          );
          verifyNever(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: any(named: 'video'),
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
              isCancelled: any(named: 'isCancelled'),
            ),
          );
          expect(find.byType(ShareActionButton), findsOneWidget);
        });

        testWidgets('two taps during profile lookup start one share', (
          tester,
        ) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final lookup = Completer<UserProfile?>();
          final render = Completer<WatermarkDownloadResult>();
          when(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: any(named: 'video'),
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).thenAnswer((_) => render.future);

          await pumpSheet(tester, instagramAvailable: true);
          when(
            () => mockProfileRepository.getCachedProfile(
              pubkey: testVideo.pubkey,
            ),
          ).thenAnswer((_) => lookup.future);
          final action = find.text(l10n.shareSheetInstagramStories);
          await tester.tap(action);
          await tester.tap(action);
          expect(action, findsOneWidget);

          lookup.complete(null);
          await tester.pump();
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(
            find.byType(InstagramStoryShareView, skipOffstage: false),
            findsOneWidget,
          );
          verify(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: testVideo,
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).called(1);
          render.complete(const WatermarkDownloadFailure('stopped'));
          await tester.pumpAndSettle();
        });

        testWidgets("watermarks the creator's NIP-05 from the cached "
            'profile', (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          testVideo = testVideo.copyWith(authorName: 'Fixture Creator');
          when(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: any(named: 'video'),
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).thenAnswer((_) async => const WatermarkDownloadFailure('stopped'));

          await pumpSheet(tester, instagramAvailable: true);
          when(
            () => mockProfileRepository.getCachedProfile(
              pubkey: testVideo.pubkey,
            ),
          ).thenAnswer(
            (_) async => UserProfile(
              pubkey: testVideo.pubkey,
              createdAt: DateTime.utc(2026),
              eventId: 'e' * 64,
              rawData: const {},
              name: 'Carol',
              nip05: '_@carol.divine.video',
            ),
          );

          await tester.tap(find.text(l10n.shareSheetInstagramStories));
          await tester.pumpAndSettle();

          verify(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: testVideo,
              watermarkText: '@carol.divine.video',
              onProgress: any(named: 'onProgress'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).called(1);
        });

        testWidgets('uses the video author when the profile cache read fails', (
          tester,
        ) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          testVideo = testVideo.copyWith(authorName: 'Fixture Creator');
          when(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: any(named: 'video'),
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).thenAnswer((_) async => const WatermarkDownloadFailure('stopped'));

          await pumpSheet(tester, instagramAvailable: true);
          when(
            () => mockProfileRepository.getCachedProfile(
              pubkey: testVideo.pubkey,
            ),
          ).thenAnswer((_) async => throw StateError('Profile cache closed'));

          await tester.tap(find.text(l10n.shareSheetInstagramStories));
          await tester.pumpAndSettle();

          verify(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: testVideo,
              watermarkText: '@Fixture Creator',
              onProgress: any(named: 'onProgress'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).called(1);
        });
      });

      testWidgets('copy action responds when tapping the icon-label gap', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final mockAuth = createMockAuthService();
        when(
          () => mockVideoSharingService.generateShareUrl(any()),
        ).thenReturn('https://divine.video/v/test');

        await tester.pumpWidget(
          testMaterialApp(
            home: Scaffold(body: ShareActionButton(video: testVideo)),
            additionalOverrides: [
              userRankingSignalsLoaderProvider.overrideWithValue(
                mockRankingSignalsLoader,
              ),
              videoSharingServiceProvider.overrideWith(
                (ref) => mockVideoSharingService,
              ),
            ],
            mockAuthService: mockAuth,
            mockProfileRepository: mockProfileRepository,
          ),
        );

        await tester.tap(find.byType(GestureDetector));
        await tester.pumpAndSettle();

        final copyIcon = find.byWidgetPredicate(
          (widget) =>
              widget is DivineIcon && widget.icon == DivineIconName.linkSimple,
        );
        final copyLabel = find.text(l10n.shareSheetCopy);
        expect(copyIcon, findsOneWidget);
        expect(copyLabel, findsOneWidget);

        final iconRect = tester.getRect(copyIcon);
        final labelRect = tester.getRect(copyLabel);

        await tester.tapAt(
          Offset(iconRect.center.dx, (iconRect.bottom + labelRect.top) / 2),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.shareCopiedPostLink), findsOneWidget);
      });

      testWidgets('shows own-video download actions for owned content', (
        tester,
      ) async {
        final mockAuth = createMockAuthService(
          authState: AuthState.authenticated,
          currentPublicKeyHex: ownPubkey,
        );

        await tester.pumpWidget(
          testMaterialApp(
            home: Scaffold(body: ShareActionButton(video: testVideo)),
            additionalOverrides: [
              userRankingSignalsLoaderProvider.overrideWithValue(
                mockRankingSignalsLoader,
              ),
              videoSharingServiceProvider.overrideWith(
                (ref) => mockVideoSharingService,
              ),
            ],
            mockAuthService: mockAuth,
            mockProfileRepository: mockProfileRepository,
            mockFollowRepository: mockFollowRepository,
          ),
        );

        await tester.tap(find.byType(GestureDetector));
        await tester.pumpAndSettle();

        expect(find.text('Save to Gallery'), findsOneWidget);
        expect(find.text('Save with Watermark'), findsOneWidget);
      });

      group('content actions', () {
        late AppLocalizations l10n;
        late _MockBookmarksRepository bookmarksRepository;

        setUp(() {
          l10n = lookupAppLocalizations(const Locale('en'));
          bookmarksRepository = _MockBookmarksRepository();
        });

        /// The horizontal "More actions" row, found through its Save entry.
        Finder moreActionsRow(AppLocalizations l10n) => find
            .ancestor(
              of: find.text(l10n.shareSheetSave),
              matching: find.byType(Scrollable),
            )
            .first;

        void stubBookmarkStatus({required bool saved}) {
          when(
            bookmarksRepository.syncGlobalBookmarks,
          ).thenAnswer((_) async => true);
          when(
            () => bookmarksRepository.hasUnreadablePrivateItems,
          ).thenReturn(false);
          when(
            () => bookmarksRepository.isVideoBookmarkedGlobally(
              any(),
              addressableId: any(named: 'addressableId'),
            ),
          ).thenReturn(saved);
        }

        Future<void> pumpSheet(
          WidgetTester tester, {
          bool debugTools = false,
          BookmarksRepository Function(Ref ref)? bookmarks,
        }) async {
          await tester.pumpWidget(
            testMaterialApp(
              home: Scaffold(body: ShareActionButton(video: testVideo)),
              additionalOverrides: [
                userRankingSignalsLoaderProvider.overrideWithValue(
                  mockRankingSignalsLoader,
                ),
                videoSharingServiceProvider.overrideWith(
                  (ref) => mockVideoSharingService,
                ),
                if (bookmarks == null)
                  bookmarksRepositoryProvider.overrideWithValue(
                    bookmarksRepository,
                  )
                else
                  bookmarksRepositoryProvider.overrideWith(bookmarks),
                isFeatureEnabledProvider(
                  FeatureFlag.debugTools,
                ).overrideWith((ref) => debugTools),
              ],
              mockAuthService: createMockAuthService(),
              mockProfileRepository: mockProfileRepository,
            ),
          );
          await tester.tap(find.byType(ShareActionButton));
          await tester.pumpAndSettle();
        }

        testWidgets('provides the shared video actions bloc and closes it on '
            'dispose', (tester) async {
          stubBookmarkStatus(saved: false);
          await pumpSheet(tester);

          final bloc = tester
              .element(find.text(l10n.shareWithTitle))
              .read<VideoContentActionsBloc>();
          expect(bloc.isClosed, isFalse);

          await tester.pumpWidget(const SizedBox());

          expect(bloc.isClosed, isTrue);
        });

        testWidgets('labels Save from the reconciled bookmark status', (
          tester,
        ) async {
          stubBookmarkStatus(saved: true);
          await pumpSheet(tester);

          expect(find.text(l10n.shareSheetRemoveFromSaved), findsOneWidget);
          expect(find.text(l10n.shareSheetSave), findsNothing);
        });

        testWidgets('Save toggles the bookmark, closes the sheet and '
            'confirms', (tester) async {
          stubBookmarkStatus(saved: false);
          when(
            () => bookmarksRepository.toggleVideoInGlobalBookmarks(
              any(),
              addressableId: any(named: 'addressableId'),
            ),
          ).thenAnswer(
            (_) async => const BookmarkToggleResult(
              succeeded: true,
              wasBookmarked: false,
              isBookmarked: true,
            ),
          );
          await pumpSheet(tester);

          await tester.tap(find.text(l10n.shareSheetSave));
          await tester.pumpAndSettle();

          verify(
            () => bookmarksRepository.toggleVideoInGlobalBookmarks(
              testVideo.id,
              addressableId: any(named: 'addressableId'),
            ),
          ).called(1);
          expect(find.text(l10n.shareWithTitle), findsNothing);
          expect(find.text(l10n.shareAddedToBookmarks), findsOneWidget);
        });

        testWidgets(
          'saves through the bookmarks repository that replaced the one the '
          'sheet opened with',
          (tester) async {
            stubBookmarkStatus(saved: false);
            final replacement = _MockBookmarksRepository();
            when(
              replacement.syncGlobalBookmarks,
            ).thenAnswer((_) async => false);
            when(
              () => replacement.isVideoBookmarkedGlobally(
                any(),
                addressableId: any(named: 'addressableId'),
              ),
            ).thenReturn(false);
            when(
              () => replacement.toggleVideoInGlobalBookmarks(
                any(),
                addressableId: any(named: 'addressableId'),
              ),
            ).thenAnswer(
              (_) async => const BookmarkToggleResult(
                succeeded: true,
                wasBookmarked: false,
                isBookmarked: true,
              ),
            );
            final activeBookmarks = StateProvider<BookmarksRepository>(
              (ref) => bookmarksRepository,
            );
            await pumpSheet(
              tester,
              bookmarks: (ref) => ref.watch(activeBookmarks),
            );

            ProviderScope.containerOf(
              tester.element(find.text(l10n.shareWithTitle)),
            ).read(activeBookmarks.notifier).state = replacement;
            await tester.pumpAndSettle();
            await tester.tap(find.text(l10n.shareSheetSave));
            await tester.pumpAndSettle();

            verify(
              () => replacement.toggleVideoInGlobalBookmarks(
                testVideo.id,
                addressableId: any(named: 'addressableId'),
              ),
            ).called(1);
            verifyNever(
              () => bookmarksRepository.toggleVideoInGlobalBookmarks(
                any(),
                addressableId: any(named: 'addressableId'),
              ),
            );
          },
        );

        testWidgets('Add to clips prompts for a title on an own video', (
          tester,
        ) async {
          stubBookmarkStatus(saved: false);
          await tester.pumpWidget(
            testMaterialApp(
              home: Scaffold(body: ShareActionButton(video: testVideo)),
              additionalOverrides: [
                userRankingSignalsLoaderProvider.overrideWithValue(
                  mockRankingSignalsLoader,
                ),
                videoSharingServiceProvider.overrideWith(
                  (ref) => mockVideoSharingService,
                ),
                bookmarksRepositoryProvider.overrideWithValue(
                  bookmarksRepository,
                ),
              ],
              mockAuthService: createMockAuthService(
                authState: AuthState.authenticated,
                currentPublicKeyHex: ownPubkey,
              ),
              mockProfileRepository: mockProfileRepository,
              mockFollowRepository: mockFollowRepository,
            ),
          );
          await tester.tap(find.byType(ShareActionButton));
          await tester.pumpAndSettle();

          await scrollUntilTappable(
            tester,
            find.text(l10n.shareSheetAddToClips),
            200,
            scrollable: moreActionsRow(l10n),
          );
          await tester.tap(find.text(l10n.shareSheetAddToClips));
          await tester.pumpAndSettle();

          expect(find.text(l10n.shareSheetNameClipTitle), findsOneWidget);
          expect(find.text(testVideo.title!), findsWidgets);
        });

        testWidgets(
          'offers no Add to clips on a video that is not the viewer own, '
          'a classic Vine, or open to reuse',
          (tester) async {
            stubBookmarkStatus(saved: false);
            testVideo = VideoEvent(
              id: testVideo.id,
              pubkey: testVideo.pubkey,
              createdAt: testVideo.createdAt,
              content: testVideo.content,
              timestamp: testVideo.timestamp,
              videoUrl: testVideo.videoUrl,
              title: testVideo.title,
              nostrEventTags: const [
                ['allow_video_reuse', 'false'],
              ],
            );
            expect(testVideo.allowVideoReuse, isFalse);
            await pumpSheet(tester);

            expect(find.text(l10n.shareSheetAddToList), findsOneWidget);
            expect(find.text(l10n.shareSheetAddToClips), findsNothing);
          },
        );

        testWidgets('holds Delete while a clip imports', (
          tester,
        ) async {
          stubBookmarkStatus(saved: false);
          final importer = _MockVideoClipImportService();
          final importCompleter = Completer<VideoClipImportResult>();
          when(
            () => importer.importToLibrary(
              any(),
              libraryTitle: any(named: 'libraryTitle'),
            ),
          ).thenAnswer((_) => importCompleter.future);
          await tester.pumpWidget(
            testMaterialApp(
              home: Scaffold(body: ShareActionButton(video: testVideo)),
              additionalOverrides: [
                userRankingSignalsLoaderProvider.overrideWithValue(
                  mockRankingSignalsLoader,
                ),
                videoSharingServiceProvider.overrideWith(
                  (ref) => mockVideoSharingService,
                ),
                bookmarksRepositoryProvider.overrideWithValue(
                  bookmarksRepository,
                ),
                videoClipImportServiceProvider.overrideWithValue(importer),
              ],
              mockAuthService: createMockAuthService(
                authState: AuthState.authenticated,
                currentPublicKeyHex: ownPubkey,
              ),
              mockProfileRepository: mockProfileRepository,
              mockFollowRepository: mockFollowRepository,
            ),
          );
          await tester.tap(find.byType(ShareActionButton));
          await tester.pumpAndSettle();

          await scrollUntilTappable(
            tester,
            find.text(l10n.shareSheetAddToClips),
            200,
            scrollable: moreActionsRow(l10n),
          );
          await tester.tap(find.text(l10n.shareSheetAddToClips));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.shareSheetSaveClip));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          // On to the end of the row, where Delete is. The import spinner
          // never settles, so pump a fixed time rather than settling.
          await tester.drag(moreActionsRow(l10n), const Offset(-1000, 0));
          await tester.pump(const Duration(milliseconds: 500));
          await tester.tap(find.text(l10n.shareMenuDeleteVideo));
          await tester.pump(const Duration(seconds: 1));

          expect(find.text(l10n.shareMenuDelete), findsNothing);

          importCompleter.complete(
            const VideoClipImportFailure(
              VideoClipImportFailureReason.downloadFailed,
            ),
          );
          await tester.pumpAndSettle();
        });

        testWidgets('Add to clips shows a spinner while the clip imports', (
          tester,
        ) async {
          stubBookmarkStatus(saved: false);
          final importer = _MockVideoClipImportService();
          final importCompleter = Completer<VideoClipImportResult>();
          when(
            () => importer.importToLibrary(
              any(),
              libraryTitle: any(named: 'libraryTitle'),
            ),
          ).thenAnswer((_) => importCompleter.future);
          await tester.pumpWidget(
            testMaterialApp(
              home: Scaffold(body: ShareActionButton(video: testVideo)),
              additionalOverrides: [
                userRankingSignalsLoaderProvider.overrideWithValue(
                  mockRankingSignalsLoader,
                ),
                videoSharingServiceProvider.overrideWith(
                  (ref) => mockVideoSharingService,
                ),
                bookmarksRepositoryProvider.overrideWithValue(
                  bookmarksRepository,
                ),
                videoClipImportServiceProvider.overrideWithValue(importer),
              ],
              mockAuthService: createMockAuthService(
                authState: AuthState.authenticated,
                currentPublicKeyHex: ownPubkey,
              ),
              mockProfileRepository: mockProfileRepository,
              mockFollowRepository: mockFollowRepository,
            ),
          );
          await tester.tap(find.byType(ShareActionButton));
          await tester.pumpAndSettle();

          await scrollUntilTappable(
            tester,
            find.text(l10n.shareSheetAddToClips),
            200,
            scrollable: moreActionsRow(l10n),
          );
          await tester.tap(find.text(l10n.shareSheetAddToClips));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.shareSheetSaveClip));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          final addToClipsItem = find
              .ancestor(
                of: find.text(l10n.shareSheetAddToClips),
                matching: find.byType(GestureDetector),
              )
              .first;
          expect(
            find.descendant(
              of: addToClipsItem,
              matching: find.byType(DivineCircularProgressIndicator),
            ),
            findsOneWidget,
          );

          importCompleter.complete(
            const VideoClipImportFailure(
              VideoClipImportFailureReason.downloadFailed,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(l10n.shareWithTitle), findsNothing);
          expect(find.text(l10n.shareSheetAddToClipsFailed), findsOneWidget);
        });

        testWidgets('Event ID copies the nevent and closes the sheet', (
          tester,
        ) async {
          final copied = <String>[];
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            (call) async {
              if (call.method == 'Clipboard.setData') {
                copied.add((call.arguments as Map)['text'] as String);
              }
              return null;
            },
          );
          addTearDown(
            () =>
                tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
                  SystemChannels.platform,
                  null,
                ),
          );
          stubBookmarkStatus(saved: false);
          await pumpSheet(tester, debugTools: true);

          await scrollUntilTappable(
            tester,
            find.text(l10n.shareSheetEventId),
            200,
            scrollable: moreActionsRow(l10n),
          );
          await tester.tap(find.text(l10n.shareSheetEventId));
          await tester.pumpAndSettle();

          expect(copied.single, startsWith('nevent1'));
          expect(find.text(l10n.shareWithTitle), findsNothing);
          expect(find.text(l10n.shareCopiedEventId), findsOneWidget);
        });
      });

      group('owner actions', () {
        late AppLocalizations l10n;

        setUp(() {
          l10n = lookupAppLocalizations(const Locale('en'));
        });

        Future<void> pumpOwnerSheet(
          WidgetTester tester, {
          MockGoRouter? goRouter,
          List<Override>? additionalOverrides,
          bool canSign = true,
        }) async {
          final mockAuth = createMockAuthService(
            authState: AuthState.authenticated,
            currentPublicKeyHex: ownPubkey,
          );
          when(() => mockAuth.canPublishNostrWritesNow).thenReturn(canSign);
          final app = testMaterialApp(
            home: Scaffold(body: ShareActionButton(video: testVideo)),
            additionalOverrides: [
              userRankingSignalsLoaderProvider.overrideWithValue(
                mockRankingSignalsLoader,
              ),
              videoSharingServiceProvider.overrideWith(
                (ref) => mockVideoSharingService,
              ),
              curatedListsStateProvider.overrideWith(
                _FakeCuratedListsState.new,
              ),
              myListsWithThumbnailsProvider.overrideWith(
                (ref) async => const <CuratedList>[],
              ),
              if (goRouter != null)
                goRouterProvider.overrideWithValue(goRouter),
              ...?additionalOverrides,
            ],
            mockAuthService: mockAuth,
            mockProfileRepository: mockProfileRepository,
            mockFollowRepository: mockFollowRepository,
          );

          await tester.pumpWidget(
            goRouter == null
                ? app
                : MockGoRouterProvider(goRouter: goRouter, child: app),
          );

          await tester.tap(find.byType(ShareActionButton));
          await tester.pumpAndSettle();
        }

        testWidgets('tapping Edit Video pushes the metadata editor', (
          tester,
        ) async {
          final goRouter = MockGoRouter();
          when(
            () => goRouter.push<void>(any(), extra: any(named: 'extra')),
          ).thenAnswer((_) async {});

          await pumpOwnerSheet(tester, goRouter: goRouter);

          await tester.tap(find.text(l10n.shareMenuEditVideo));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          verify(
            () => goRouter.push<void>(
              RoutePaths.videoMetadataEditFor(testVideo.id),
              extra: testVideo,
            ),
          ).called(1);
        });

        testWidgets('tapping Add to List opens the list picker sheet', (
          tester,
        ) async {
          _fakeListService = _MockCuratedListService();
          when(
            () => _fakeListService!.pickerListsForOwner(any()),
          ).thenReturn(const []);
          when(() => _fakeListService!.isCurrentSession).thenReturn(true);
          await pumpOwnerSheet(tester);

          await tester.tap(find.text(l10n.shareSheetAddToList));
          await tester.pumpAndSettle();

          expect(find.byType(SelectListSheetBody), findsOneWidget);
        });

        testWidgets(
          'holds the other actions while the video is being deleted',
          (tester) async {
            final deletionService = _MockContentDeletionService();
            final deletion = Completer<DeleteResult>();
            when(
              () => deletionService.quickDelete(
                video: any(named: 'video'),
                reason: any(named: 'reason'),
              ),
            ).thenAnswer((_) => deletion.future);
            _fakeListService = _MockCuratedListService();
            when(
              () => _fakeListService!.pickerListsForOwner(any()),
            ).thenReturn(const []);
            when(() => _fakeListService!.isCurrentSession).thenReturn(true);
            await pumpOwnerSheet(
              tester,
              additionalOverrides: [
                contentDeletionServiceProvider.overrideWith(
                  (ref) async => deletionService,
                ),
              ],
            );

            final deleteAction = find.text(l10n.shareMenuDeleteVideo);
            await tester.scrollUntilVisible(
              deleteAction,
              150,
              scrollable: find.descendant(
                of: find.byType(ListView).last,
                matching: find.byType(Scrollable),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(deleteAction);
            await tester.pumpAndSettle();
            await tester.tap(find.text(l10n.shareMenuDelete));
            // The delete spinner never settles, so pump past the dialog's exit
            // and the sheet's would-be dismissal instead.
            await tester.pump(const Duration(seconds: 1));
            await tester.tap(find.text(l10n.shareSheetAddToList));
            await tester.pump(const Duration(seconds: 1));

            expect(find.byType(SelectListSheetBody), findsNothing);
            expect(find.text(l10n.shareWithTitle), findsOneWidget);

            deletion.complete(
              DeleteResult.failure('rejected', DeleteFailureKind.relayRejected),
            );
            await tester.pumpAndSettle();
          },
        );

        testWidgets(
          'Save with Watermark does nothing when the sheet closes before '
          'the profile lookup finishes',
          (tester) async {
            await pumpOwnerSheet(tester);
            final lookup = Completer<UserProfile?>();
            when(
              () => mockProfileRepository.getCachedProfile(
                pubkey: any(named: 'pubkey'),
              ),
            ).thenAnswer((_) => lookup.future);

            await tester.tap(find.text(l10n.shareSheetSaveWithWatermark));
            await tester.pump();
            Navigator.of(tester.element(find.text('Share with'))).pop();
            await tester.pumpAndSettle();
            expect(find.text('Share with'), findsNothing);

            lookup.complete(null);
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            expect(find.byType(BottomSheet), findsNothing);
          },
        );

        testWidgets('opening Share does not request crosspost signing', (
          tester,
        ) async {
          final client = _MockCrosspostingApiClient();
          when(client.getConnections).thenAnswer((_) async => const []);
          await pumpOwnerSheet(
            tester,
            additionalOverrides: [
              crosspostingApiClientProvider.overrideWithValue(client),
            ],
          );
          final cubit = tester
              .element(find.text('Share with'))
              .read<VideoCrosspostCubit>();
          expect(cubit.state.status, VideoCrosspostStatus.initial);
          verifyNever(client.getConnections);
        });

        testWidgets('dispose closes the owner and crosspost cubits', (
          tester,
        ) async {
          await pumpOwnerSheet(tester);

          final sheetContext = tester.element(find.text('Share with'));
          final ownerCubit = sheetContext.read<OwnerVideoActionsCubit>();
          final crosspostCubit = sheetContext.read<VideoCrosspostCubit>();
          expect(ownerCubit.isClosed, isFalse);
          expect(crosspostCubit.isClosed, isFalse);

          await tester.pumpWidget(const SizedBox());

          expect(ownerCubit.isClosed, isTrue);
          expect(crosspostCubit.isClosed, isTrue);
        });

        testWidgets('offers Crosspost when nothing is connected', (
          tester,
        ) async {
          await pumpOwnerSheet(tester);

          expect(find.text(l10n.shareSheetCrosspost), findsOneWidget);
        });

        testWidgets(
          'hides Crosspost for an identity the crossposter cannot serve',
          (tester) async {
            final sink = _RecordingAnalyticsSink();
            await pumpOwnerSheet(
              tester,
              canSign: false,
              additionalOverrides: [
                analyticsEventSinkProvider.overrideWithValue(sink),
              ],
            );

            expect(find.text(l10n.shareMenuEditVideo), findsOneWidget);
            expect(find.text(l10n.shareSheetCrosspost), findsNothing);
            expect(sink.events, isEmpty);
          },
        );

        testWidgets(
          'puts external share actions at the front of the mobile action row',
          (tester) async {
            tester.view.physicalSize = const Size(400, 900);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final instagram = _MockInstagramStoryShareService();
            when(instagram.isAvailable).thenAnswer((_) async => true);
            await pumpOwnerSheet(
              tester,
              additionalOverrides: [
                appOAuthSupportProvider.overrideWith((ref) async => true),
                instagramStoryShareServiceProvider.overrideWithValue(instagram),
              ],
            );

            final copyX = tester.getTopLeft(find.text(l10n.shareSheetCopy)).dx;
            final shareViaX = tester
                .getTopLeft(find.text(l10n.shareSheetShareVia))
                .dx;
            final instagramX = tester
                .getTopLeft(find.text(l10n.shareSheetInstagramStories))
                .dx;
            final crosspostX = tester
                .getTopLeft(find.text(l10n.shareSheetCrosspost))
                .dx;

            expect(copyX, lessThan(shareViaX));
            expect(shareViaX, lessThan(instagramX));
            expect(instagramX, lessThan(crosspostX));
            expect(crosspostX, lessThan(400));
            expect(
              tester
                  .widget<VideoActionRow>(find.byType(VideoActionRow))
                  .actions
                  .map((action) => action.label),
              equals([
                l10n.shareSheetCopy,
                l10n.shareSheetShareVia,
                l10n.shareSheetInstagramStories,
                l10n.shareSheetCrosspost,
                l10n.shareSheetSaveToGallery,
                l10n.shareSheetSaveWithWatermark,
                l10n.shareSheetSave,
                l10n.shareSheetAddToList,
                l10n.shareSheetAddToClips,
                l10n.shareMenuEditVideo,
                l10n.shareMenuDeleteVideo,
              ]),
            );
          },
        );

        testWidgets(
          'counts the Crosspost row only once when shown and scrolled',
          (
            tester,
          ) async {
            tester.view.physicalSize = const Size(400, 900);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final sink = _RecordingAnalyticsSink();
            final client = _MockCrosspostingApiClient();
            await pumpOwnerSheet(
              tester,
              additionalOverrides: [
                appOAuthSupportProvider.overrideWith((ref) async => true),
                analyticsEventSinkProvider.overrideWithValue(sink),
                crosspostingApiClientProvider.overrideWithValue(client),
              ],
            );
            expect(sink.events, hasLength(1));
            expect(sink.events.last.name, 'crosspost_cta_shown');
            expect(sink.events.last.parameters, {
              'surface': 'share_sheet',
              'cta': 'crosspost_row',
            });
            final actions = find.byType(ListView).last;
            await tester.drag(actions, const Offset(-500, 0));
            await tester.pumpAndSettle();
            await tester.drag(actions, const Offset(500, 0));
            await tester.pumpAndSettle();
            expect(sink.events, hasLength(1));
            verifyNever(client.getConnections);
          },
        );

        testWidgets(
          'Crosspost waits for connections instead of routing to setup',
          (tester) async {
            final goRouter = MockGoRouter();
            when(
              () => goRouter.push<void>(any(), extra: any(named: 'extra')),
            ).thenAnswer((_) async {});
            final client = _MockCrosspostingApiClient();
            final connections = Completer<List<CrosspostingConnection>>();
            when(client.getConnections).thenAnswer((_) => connections.future);
            when(client.getPlatforms).thenAnswer(
              (_) async => const [
                CrosspostingPlatformInfo(
                  platform: CrosspostingPlatform.instagram,
                  enabled: true,
                  supportsAutomatic: true,
                ),
              ],
            );
            final sink = _RecordingAnalyticsSink();

            await pumpOwnerSheet(
              tester,
              goRouter: goRouter,
              additionalOverrides: [
                crosspostingApiClientProvider.overrideWithValue(client),
                analyticsEventSinkProvider.overrideWithValue(sink),
              ],
            );

            await tester.tap(find.text(l10n.shareSheetCrosspost));
            await tester.pump();
            expect(sink.events.map((event) => event.name), [
              'crosspost_cta_shown',
              'crosspost_cta_tapped',
            ]);
            verifyNever(
              () => goRouter.push<void>(any(), extra: any(named: 'extra')),
            );

            connections.complete(const [
              CrosspostingConnection(
                id: 'connection-1',
                platform: CrosspostingPlatform.instagram,
                status: CrosspostingConnectionStatus.connected,
              ),
            ]);
            await tester.pumpAndSettle();

            expect(find.byType(CrosspostSheetView), findsOneWidget);
            verifyNever(
              () => goRouter.push<void>(any(), extra: any(named: 'extra')),
            );
            expect(sink.events.map((event) => event.name), [
              'crosspost_cta_shown',
              'crosspost_cta_tapped',
            ]);
            expect(
              sink.events.every(
                (event) => event.parameters['cta'] == 'crosspost_row',
              ),
              isTrue,
            );
          },
        );

        testWidgets('slow analytics does not block crosspost setup', (
          tester,
        ) async {
          final goRouter = MockGoRouter();
          when(
            () => goRouter.push<void>(any(), extra: any(named: 'extra')),
          ).thenAnswer((_) async {});
          final pending = Completer<void>();
          final client = _MockCrosspostingApiClient();
          when(client.getConnections).thenAnswer((_) async => const []);
          await pumpOwnerSheet(
            tester,
            goRouter: goRouter,
            additionalOverrides: [
              appOAuthSupportProvider.overrideWith((ref) async => true),
              analyticsEventSinkProvider.overrideWithValue(
                _RecordingAnalyticsSink(pending: pending.future),
              ),
              crosspostingApiClientProvider.overrideWithValue(client),
            ],
          );
          await tester.tap(find.text(l10n.shareSheetCrosspost));
          await tester.pumpAndSettle();
          verify(
            () => goRouter.push<void>(RoutePaths.crosspostingSettings),
          ).called(1);
          pending.complete();
          await tester.pump();
        });

        testWidgets(
          'a quick tap records exposure before visibility callbacks',
          (
            tester,
          ) async {
            final controller = VisibilityDetectorController.instance;
            controller.updateInterval = const Duration(minutes: 1);
            addTearDown(controller.notifyNow);
            final goRouter = MockGoRouter();
            when(
              () => goRouter.push<void>(any(), extra: any(named: 'extra')),
            ).thenAnswer((_) async {});
            final sink = _RecordingAnalyticsSink();
            final client = _MockCrosspostingApiClient();
            when(client.getConnections).thenAnswer((_) async => const []);
            await pumpOwnerSheet(
              tester,
              goRouter: goRouter,
              additionalOverrides: [
                appOAuthSupportProvider.overrideWith((ref) async => true),
                analyticsEventSinkProvider.overrideWithValue(sink),
                crosspostingApiClientProvider.overrideWithValue(client),
              ],
            );
            expect(sink.events, isEmpty);
            await tester.tap(find.text(l10n.shareSheetCrosspost));
            await tester.pumpAndSettle();
            expect(sink.events.map((event) => event.name), [
              'crosspost_cta_shown',
              'crosspost_cta_tapped',
            ]);
            controller.updateInterval = Duration.zero;
            controller.notifyNow();
            await tester.pumpWidget(const SizedBox());
            await tester.pump();
          },
        );

        testWidgets('Crosspost routes to settings with no connections', (
          tester,
        ) async {
          final goRouter = MockGoRouter();
          when(
            () => goRouter.push<void>(any(), extra: any(named: 'extra')),
          ).thenAnswer((_) async {});

          final sink = _RecordingAnalyticsSink();
          final client = _MockCrosspostingApiClient();
          when(client.getConnections).thenAnswer((_) async => const []);

          // Deliberately not pre-warmed: the async resolver must await the
          // support lookup and still route native on a cold read.
          await pumpOwnerSheet(
            tester,
            goRouter: goRouter,
            additionalOverrides: [
              appOAuthSupportProvider.overrideWith((ref) async => true),
              analyticsEventSinkProvider.overrideWithValue(sink),
              crosspostingApiClientProvider.overrideWithValue(client),
            ],
          );

          expect(sink.events, hasLength(1));
          expect(sink.events.last.name, 'crosspost_cta_shown');
          expect(
            sink.events.last.parameters,
            {'surface': 'share_sheet', 'cta': 'crosspost_row'},
          );
          verifyNever(client.getConnections);
          await tester.tap(find.text(l10n.shareSheetCrosspost));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          final shownEvents = sink.events
              .where((event) => event.name == 'crosspost_cta_shown')
              .toList();
          expect(shownEvents, hasLength(1));
          expect(
            shownEvents.single.parameters,
            equals({'surface': 'share_sheet', 'cta': 'crosspost_row'}),
          );

          verify(
            () => goRouter.push<void>(RoutePaths.crosspostingSettings),
          ).called(1);
          final tapEvents = sink.events
              .where((event) => event.name == 'crosspost_cta_tapped')
              .toList();
          expect(tapEvents, hasLength(1));
          expect(
            tapEvents.single.parameters,
            equals({'surface': 'share_sheet', 'cta': 'crosspost_row'}),
          );
        });

        testWidgets(
          'Crosspost records the row tap even when connections fail',
          (tester) async {
            final goRouter = MockGoRouter();
            when(
              () => goRouter.push<void>(any(), extra: any(named: 'extra')),
            ).thenAnswer((_) async {});
            final sink = _RecordingAnalyticsSink();
            final client = _MockCrosspostingApiClient();
            when(
              client.getConnections,
            ).thenThrow(const CrosspostingApiException('offline'));

            await pumpOwnerSheet(
              tester,
              goRouter: goRouter,
              additionalOverrides: [
                appOAuthSupportProvider.overrideWith((ref) async => true),
                analyticsEventSinkProvider.overrideWithValue(sink),
                crosspostingApiClientProvider.overrideWithValue(client),
              ],
            );

            await tester.tap(find.text(l10n.shareSheetCrosspost));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 100));

            verify(
              () => goRouter.push<void>(RoutePaths.crosspostingSettings),
            ).called(1);
            expect(sink.events.map((event) => event.name), [
              'crosspost_cta_shown',
              'crosspost_cta_tapped',
            ]);
            expect(
              sink.events.every(
                (event) => event.parameters['cta'] == 'crosspost_row',
              ),
              isTrue,
            );
          },
        );
      });

      group('recipient selection', () {
        const alice = ShareableUser(
          pubkey:
              'fedcba9876543210fedcba9876543210'
              'fedcba9876543210fedcba9876543210',
          displayName: 'Alice',
        );
        final bob = ShareableUser(
          pubkey: testPubkeyFromSeed(72),
          displayName: 'Bob',
        );

        late AppLocalizations l10n;

        setUp(() {
          l10n = lookupAppLocalizations(const Locale('en'));
          when(
            () => mockVideoSharingService.recentlySharedWith,
          ).thenReturn([alice, bob]);
        });

        // #8421: the "Share with" row is a DM send target — tapping a contact
        // hands it to ShareSheetBloc, which routes to DmRepository.sendMessage
        // — so it must name and picture its peer the way the inbox does.
        group('DM peer identity', () {
          const vanished = ShareableUser(
            pubkey:
                'b75b9a3131f4263add94ba20beb352a1'
                '1032684f2dac07a7e1af827c6f3c1505',
            displayName: 'Aeontropy',
            picture: 'https://example.invalid/aeontropy.png',
          );
          const moderation = ShareableUser(
            pubkey: kModerationPubkeyHex,
            displayName: 'moderation-bot-v2',
          );

          Future<void> pumpWithContact(
            WidgetTester tester,
            ShareableUser contact, {
            bool isVanished = false,
            List<Override> extraOverrides = const [],
          }) async {
            when(
              () => mockVideoSharingService.recentlySharedWith,
            ).thenReturn([contact]);

            await tester.pumpWidget(
              testMaterialApp(
                home: Scaffold(body: ShareActionButton(video: testVideo)),
                additionalOverrides: [
                  userRankingSignalsLoaderProvider.overrideWithValue(
                    mockRankingSignalsLoader,
                  ),
                  videoSharingServiceProvider.overrideWith(
                    (ref) => mockVideoSharingService,
                  ),
                  profileVanishedProvider(
                    contact.pubkey,
                  ).overrideWith((ref) => isVanished),
                  ...extraOverrides,
                ],
                mockAuthService: createMockAuthService(),
                mockProfileRepository: mockProfileRepository,
                mockFollowRepository: mockFollowRepository,
              ),
            );
            await tester.tap(find.byType(ShareActionButton));
            await tester.pumpAndSettle();
          }

          testWidgets('names a vanished peer "Deleted account"', (
            tester,
          ) async {
            await pumpWithContact(tester, vanished, isVanished: true);

            expect(find.text(l10n.profileDeletedAccountName), findsOneWidget);
            expect(find.text('Aeontropy'), findsNothing);
          });

          testWidgets('gives the moderation account its bundled brand mark and '
              'shared name', (tester) async {
            await pumpWithContact(tester, moderation);

            expect(find.byType(ModerationAvatar), findsOneWidget);
            expect(find.text(l10n.inboxSupportRowTitle), findsOneWidget);
            expect(find.text('moderation-bot-v2'), findsNothing);
          });

          testWidgets('announces the resolved name when a peer is selected', (
            tester,
          ) async {
            await pumpWithContact(tester, vanished, isVanished: true);

            await tester.longPress(find.text(l10n.profileDeletedAccountName));
            await tester.pumpAndSettle();

            // The selection chip in the composer header names the recipient
            // the row named, not the kind-0 identity behind it.
            expect(find.text('Aeontropy'), findsNothing);
          });

          group('a retired moderation key, by recorded custody', () {
            final retired = ShareableUser(
              pubkey: shippedRetiredKey,
              displayName: 'Looks Official',
              handle: '@looks.official',
            );

            for (final custody in [...keptCustodies, ...withdrawnCustodies]) {
              testWidgets(
                '${custody.name}: never offers the retired recipient',
                (
                  tester,
                ) async {
                  await pumpWithContact(
                    tester,
                    retired,
                    extraOverrides: [retiredKeyCustody(custody)],
                  );

                  expect(find.text(l10n.inboxSupportRowTitle), findsNothing);
                  expect(
                    find.text(l10n.dmFormerModerationAccountName),
                    findsNothing,
                  );
                  expect(find.text('Looks Official'), findsNothing);
                  expect(
                    tester
                        .element(find.text(l10n.shareWithTitle))
                        .read<ShareSheetBloc>()
                        .state
                        .contacts,
                    isEmpty,
                  );
                },
              );
            }
          });
        });

        final delivery = <String, StreamController<DmDeliveryState>>{};
        setUp(delivery.clear);

        Future<void> pumpOpenSheet(
          WidgetTester tester, {
          List<Override> extraOverrides = const [],
          EmailConfirmationCubit? confirmation,
        }) async {
          final mockAuth = createMockAuthService(
            authState: AuthState.authenticated,
            currentPublicKeyHex: testPubkeyFromSeed(71),
          );
          final identity = mockAuth.requireIdentity;
          when(() => mockAuth.currentIdentity).thenReturn(identity);
          final repository = _MockDmRepository();
          when(
            () => repository.watchDeliveryState(
              ownerPubkey: any(named: 'ownerPubkey'),
              rumorId: any(named: 'rumorId'),
            ),
          ).thenAnswer((call) {
            final id = call.namedArguments[#rumorId] as String;
            return delivery
                .putIfAbsent(id, StreamController<DmDeliveryState>.broadcast)
                .stream;
          });
          addTearDown(() async {
            for (final stream in delivery.values) {
              await stream.close();
            }
          });
          final app = testProviderScope(
            additionalOverrides: [
              dmRepositoryProvider.overrideWithValue(repository),
              userRankingSignalsLoaderProvider.overrideWithValue(
                mockRankingSignalsLoader,
              ),
              videoSharingServiceProvider.overrideWith(
                (ref) => mockVideoSharingService,
              ),
              ...extraOverrides,
            ],
            mockAuthService: mockAuth,
            mockProfileRepository: mockProfileRepository,
            mockFollowRepository: mockFollowRepository,
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (_, child) => ShareDeliveryHost(child: child!),
              home: Scaffold(body: ShareActionButton(video: testVideo)),
            ),
          );
          await tester.pumpWidget(
            confirmation == null
                ? app
                : BlocProvider.value(value: confirmation, child: app),
          );

          await tester.tap(find.byType(ShareActionButton));
          await tester.pumpAndSettle();
        }

        testWidgets(
          'offers a tappable resend in the share sheet when email is unconfirmed',
          (tester) async {
            final confirmation = _MockEmailConfirmationCubit();
            final states = StreamController<EmailConfirmationState>();
            addTearDown(states.close);
            final unconfirmed = EmailConfirmationState(
              account: ownPubkey,
              status: EmailConfirmationStatus.unconfirmed,
              email: 'you@example.com',
              resendStatus: EmailConfirmationResendStatus.sent,
            );
            whenListen(
              confirmation,
              states.stream,
              initialState: unconfirmed,
            );
            when(
              () => confirmation.resend(account: ownPubkey),
            ).thenAnswer((_) async {});

            await pumpOpenSheet(tester, confirmation: confirmation);

            expect(
              find.text(l10n.emailConfirmationSendBlocked),
              findsOneWidget,
            );
            expect(find.text(l10n.shareRecipientGestureHint), findsNothing);
            expect(find.text(l10n.emailConfirmationResendSent), findsNothing);

            await tester.tap(find.text('Alice'));
            await tester.pumpAndSettle();

            expect(
              find.descendant(
                of: find.byType(InputChip),
                matching: find.text('Alice'),
              ),
              findsOneWidget,
            );
            expect(
              find.text(l10n.emailConfirmationSendBlocked),
              findsOneWidget,
            );
            final resend = find.text(l10n.emailConfirmationResendButton);
            expect(resend.hitTestable(), findsOneWidget);
            await tester.tap(resend);
            states.add(
              unconfirmed.copyWith(
                resendStatus: EmailConfirmationResendStatus.failed,
              ),
            );
            await tester.pumpAndSettle();

            expect(
              find.text(l10n.emailConfirmationResendFailed),
              findsOneWidget,
            );
            verify(() => confirmation.resend(account: ownPubkey)).called(1);
            verifyNever(
              () => mockVideoSharingService.shareVideoWithMultipleUsers(
                video: any(named: 'video'),
                recipientPubkeys: any(named: 'recipientPubkeys'),
                personalMessage: any(named: 'personalMessage'),
              ),
            );
          },
        );

        testWidgets('tapping a contact sends the video to that person alone', (
          tester,
        ) async {
          when(
            () => mockVideoSharingService.shareVideoWithMultipleUsers(
              video: any(named: 'video'),
              recipientPubkeys: any(named: 'recipientPubkeys'),
              personalMessage: any(named: 'personalMessage'),
            ),
          ).thenAnswer(
            (_) async => {
              alice.pubkey: const ShareResult.queued('rumor-a', 'chat-a'),
            },
          );
          await pumpOpenSheet(tester);

          await tester.tap(find.text('Alice').first);
          await tester.pumpAndSettle();

          verify(
            () => mockVideoSharingService.shareVideoWithMultipleUsers(
              video: any(named: 'video'),
              recipientPubkeys: [alice.pubkey],
            ),
          ).called(1);
          expect(find.text(l10n.shareWithTitle), findsNothing);
          expect(find.text(l10n.dmPendingVideoSending), findsOneWidget);
        });

        testWidgets(
          'long-pressing a contact selects it and swaps more actions for the '
          'message composer without sending',
          (tester) async {
            await pumpOpenSheet(tester);
            expect(find.text('More actions'), findsOneWidget);
            expect(
              find.text(l10n.shareRecipientGestureHint),
              findsOneWidget,
            );

            await tester.longPress(find.text('Alice').first);
            await tester.pumpAndSettle();

            expect(
              find.text(l10n.shareRecipientGestureHint),
              findsNothing,
            );
            expect(find.byType(TextField), findsOneWidget);
            expect(tester.testTextInput.isVisible, isFalse);
            await tester.tap(find.byType(TextField));
            await tester.pump();
            expect(tester.testTextInput.isVisible, isTrue);
            expect(find.text('More actions'), findsNothing);
            verifyNever(
              () => mockVideoSharingService.shareVideoWithMultipleUsers(
                video: any(named: 'video'),
                recipientPubkeys: any(named: 'recipientPubkeys'),
                personalMessage: any(named: 'personalMessage'),
              ),
            );
          },
        );

        testWidgets(
          'a second tap while a send is in flight queues nothing more',
          (tester) async {
            final pending = Completer<Map<String, ShareResult>>();
            when(
              () => mockVideoSharingService.shareVideoWithMultipleUsers(
                video: any(named: 'video'),
                recipientPubkeys: any(named: 'recipientPubkeys'),
                personalMessage: any(named: 'personalMessage'),
              ),
            ).thenAnswer((_) => pending.future);
            await pumpOpenSheet(tester);
            final contact = find.text('Alice').first;
            await tester.tap(contact);
            await tester.pump();
            await tester.tap(contact, warnIfMissed: false);
            await tester.tap(find.text('Bob').first, warnIfMissed: false);
            await tester.pump();
            pending.complete({
              alice.pubkey: const ShareResult.failure(ShareRefusal.blocked),
            });
            await tester.pumpAndSettle();

            final recipients = verify(
              () => mockVideoSharingService.shareVideoWithMultipleUsers(
                video: any(named: 'video'),
                recipientPubkeys: captureAny(named: 'recipientPubkeys'),
                personalMessage: any(named: 'personalMessage'),
              ),
            ).captured;
            expect(recipients, [
              [alice.pubkey],
            ]);
            expect(find.byType(TextField), findsOneWidget);
          },
        );

        testWidgets('pending cache-miss rows are not selectable', (
          tester,
        ) async {
          const unknownPubkey =
              '22222222222222222222222222222222'
              '22222222222222222222222222222222';
          final hydration = Completer<Map<String, UserProfile>>();
          when(() => mockVideoSharingService.recentlySharedWith).thenReturn([]);
          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn([unknownPubkey]);
          when(
            () => mockProfileRepository.fetchBatchProfiles(
              pubkeys: [unknownPubkey],
            ),
          ).thenAnswer((_) => hydration.future);

          await pumpOpenSheet(tester);

          expect(find.text('Username'), findsOneWidget);

          await tester.tap(find.text('Username'), warnIfMissed: false);
          await tester.pump();

          final blocContext = tester.element(find.text('Share with'));
          expect(
            blocContext.read<ShareSheetBloc>().state.selectedRecipients,
            isEmpty,
          );
          expect(find.byType(TextField), findsNothing);
        });

        for (final removal in ['avatar', 'chip']) {
          testWidgets(
            'removing the last recipient via the $removal drops the draft',
            (tester) async {
              await pumpOpenSheet(tester);

              final contact = find.text('Alice').first;
              await tester.longPress(contact);
              await tester.pumpAndSettle();
              await tester.enterText(find.byType(TextField), 'draft text');

              final remove = removal == 'avatar'
                  ? contact
                  : find.byTooltip(
                      MaterialLocalizations.of(tester.element(contact))
                          .deleteButtonTooltip,
                    );
              await tester.tap(remove);
              await tester.pumpAndSettle();

              expect(find.byType(TextField), findsNothing);
              expect(find.text('More actions'), findsOneWidget);

              await tester.longPress(contact);
              await tester.pumpAndSettle();
              final field = tester.widget<TextField>(find.byType(TextField));
              expect(field.controller!.text, isEmpty);
            },
          );
        }

        testWidgets(
          'removing the last recipient in Find people drops the draft',
          (
            tester,
          ) async {
            await pumpOpenSheet(tester);

            final contact = find.text('Alice').first;
            await tester.longPress(contact);
            await tester.pumpAndSettle();
            await tester.enterText(find.byType(TextField), 'draft text');

            await tester.tap(find.text(l10n.shareFindPeopleMultiline));
            await tester.pumpAndSettle();
            await tester.tap(
              find.descendant(
                of: find.byType(FindPeopleSheet),
                matching: find.text('Alice'),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.byType(TextField), findsNothing);
            expect(find.text('More actions'), findsOneWidget);

            await tester.longPress(contact);
            await tester.pumpAndSettle();
            expect(
              tester.widget<TextField>(find.byType(TextField)).controller!.text,
              isEmpty,
            );
          },
        );

        testWidgets(
          'tapping more contacts adds them to the selection and keeps '
          'the draft',
          (tester) async {
            await pumpOpenSheet(tester);

            await tester.longPress(find.text('Alice').first);
            await tester.pumpAndSettle();
            await tester.enterText(find.byType(TextField), 'draft text');

            await tester.tap(find.text('Bob').first);
            await tester.pumpAndSettle();

            final blocContext = tester.element(find.text('Share with'));
            expect(
              blocContext.read<ShareSheetBloc>().state.selectedRecipients.map(
                (u) => u.pubkey,
              ),
              equals([alice.pubkey, bob.pubkey]),
            );
            final field = tester.widget<TextField>(find.byType(TextField));
            expect(field.controller!.text, equals('draft text'));
          },
        );

        testWidgets(
          'deselecting one of several recipients keeps the composer open',
          (tester) async {
            await pumpOpenSheet(tester);

            await tester.longPress(find.text('Alice').first);
            await tester.pumpAndSettle();
            await tester.tap(find.text('Bob').first);
            await tester.pumpAndSettle();
            await tester.enterText(find.byType(TextField), 'draft text');

            await tester.tap(find.text('Alice').first);
            await tester.pumpAndSettle();

            final blocContext = tester.element(find.text('Share with'));
            expect(
              blocContext.read<ShareSheetBloc>().state.selectedRecipients.map(
                (u) => u.pubkey,
              ),
              equals([bob.pubkey]),
            );
            final field = tester.widget<TextField>(find.byType(TextField));
            expect(field.controller!.text, equals('draft text'));
          },
        );

        group('tap to send', () {
          Future<void> tabTo(
            WidgetTester tester,
            bool Function(Widget) matches,
          ) async {
            bool hasFocus() {
              var found = false;
              FocusManager.instance.primaryFocus?.context
                  ?.visitAncestorElements((element) {
                    found = matches(element.widget);
                    return !found;
                  });
              return found;
            }

            for (var i = 0; i < 12 && !hasFocus(); i++) {
              await tester.sendKeyEvent(LogicalKeyboardKey.tab);
              await tester.pump();
            }
            expect(hasFocus(), isTrue);
          }

          testWidgets(
            'a contact can be focused and sent to from the keyboard',
            (
              tester,
            ) async {
              when(
                () => mockVideoSharingService.shareVideoWithMultipleUsers(
                  video: any(named: 'video'),
                  recipientPubkeys: any(named: 'recipientPubkeys'),
                  personalMessage: any(named: 'personalMessage'),
                ),
              ).thenAnswer(
                (_) async => {
                  alice.pubkey: const ShareResult.queued('rumor-a', 'chat-a'),
                },
              );
              await pumpOpenSheet(tester);

              await tabTo(
                tester,
                (widget) =>
                    widget is Semantics &&
                    widget.properties.label ==
                        l10n.shareRecipientSendTo('Alice'),
              );

              await tester.sendKeyEvent(LogicalKeyboardKey.enter);
              await tester.pumpAndSettle();

              verify(
                () => mockVideoSharingService.shareVideoWithMultipleUsers(
                  video: any(named: 'video'),
                  recipientPubkeys: [alice.pubkey],
                ),
              ).called(1);
              expect(find.text(l10n.shareWithTitle), findsNothing);
            },
          );

          testWidgets('shares with a message using the keyboard', (
            tester,
          ) async {
            when(
              () => mockVideoSharingService.shareVideoWithMultipleUsers(
                video: any(named: 'video'),
                recipientPubkeys: any(named: 'recipientPubkeys'),
                personalMessage: any(named: 'personalMessage'),
              ),
            ).thenAnswer(
              (_) async => {
                alice.pubkey: const ShareResult.queued('rumor-a', 'chat-a'),
              },
            );
            await pumpOpenSheet(tester);

            await tabTo(
              tester,
              (widget) =>
                  widget is Semantics &&
                  widget.properties.label == l10n.shareFindPeople,
            );
            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            await tester.pumpAndSettle();

            final picker = find.byType(FindPeopleSheet);
            expect(picker, findsOneWidget);
            await tabTo(
              tester,
              (widget) =>
                  widget is ListTile &&
                  widget.title is Text &&
                  (widget.title! as Text).data == 'Alice',
            );
            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            await tester.pumpAndSettle();

            expect(picker, findsNothing);
            expect(find.byType(TextField), findsOneWidget);
            verifyNever(
              () => mockVideoSharingService.shareVideoWithMultipleUsers(
                video: any(named: 'video'),
                recipientPubkeys: any(named: 'recipientPubkeys'),
                personalMessage: any(named: 'personalMessage'),
              ),
            );

            await tester.enterText(find.byType(TextField), 'For you');
            await tabTo(
              tester,
              (widget) =>
                  widget is Semantics &&
                  widget.properties.label == l10n.dmMessageSendLabel,
            );
            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            await tester.pumpAndSettle();

            verify(
              () => mockVideoSharingService.shareVideoWithMultipleUsers(
                video: any(named: 'video'),
                recipientPubkeys: [alice.pubkey],
                personalMessage: 'For you',
              ),
            ).called(1);
            expect(find.text(l10n.shareWithTitle), findsNothing);
          });

          testWidgets('announces which recipient a tap sends to and that a '
              'long-press adds a message', (tester) async {
            final semantics = tester.ensureSemantics();
            await pumpOpenSheet(tester);

            final node = tester.getSemantics(
              find.bySemanticsLabel(l10n.shareRecipientSendTo('Alice')),
            );

            expect(node.label, l10n.shareRecipientSendTo('Alice'));
            expect(node.flagsCollection.isButton, isTrue);
            expect(
              node.getSemanticsData().hasAction(SemanticsAction.tap),
              isTrue,
            );
            expect(
              node.getSemanticsData().hasAction(SemanticsAction.longPress),
              isTrue,
            );
            expect(
              node.hintOverrides?.onLongPressHint,
              l10n.shareMessageHint,
            );

            node.owner!.performAction(node.id, SemanticsAction.longPress);
            await tester.pumpAndSettle();

            expect(find.byType(TextField), findsOneWidget);
            expect(node.hintOverrides?.onLongPressHint, isNull);
            semantics.dispose();
          });

          testWidgets(
            'offers VoiceOver an add-message action that opens the composer',
            (tester) async {
              final semantics = tester.ensureSemantics();
              await pumpOpenSheet(tester);

              final contact = find.bySemanticsIdentifier(
                SemanticIds.shareContact(0),
              );
              final node = tester.getSemantics(contact);
              final initialNodeId = node.id;
              expect(node.label, l10n.shareRecipientSendTo('Alice'));
              final id = CustomSemanticsAction.getIdentifier(
                CustomSemanticsAction(label: l10n.shareMessageHint),
              );
              expect(
                node.getSemanticsData().customSemanticsActionIds,
                contains(id),
              );

              node.owner!.performAction(
                node.id,
                SemanticsAction.customAction,
                id,
              );
              await tester.pumpAndSettle();

              expect(find.byType(TextField), findsOneWidget);
              final selectedNode = tester.getSemantics(contact);
              expect(selectedNode.id, isNot(initialNodeId));
              expect(
                selectedNode.getSemanticsData().customSemanticsActionIds ??
                    const <int>[],
                isNot(contains(id)),
              );
              semantics.dispose();
            },
            variant: TargetPlatformVariant.only(TargetPlatform.iOS),
          );

          testWidgets(
            'a contact a live block disables cannot be sent to or selected',
            (tester) async {
              final blocklist = ContentBlocklistRepository();
              addTearDown(blocklist.dispose);
              await pumpOpenSheet(
                tester,
                extraOverrides: [
                  contentBlocklistRepositoryProvider.overrideWithValue(
                    blocklist,
                  ),
                ],
              );
              when(
                () => mockRankingSignalsLoader.isEligible(alice.pubkey),
              ).thenReturn(false);
              unawaited(blocklist.blockUser(alice.pubkey));
              await tester.pumpAndSettle();

              await tester.tap(find.text('Alice').first, warnIfMissed: false);
              await tester.longPress(
                find.text('Alice').first,
                warnIfMissed: false,
              );
              await tester.pumpAndSettle();
              verifyNever(
                () => mockVideoSharingService.shareVideoWithMultipleUsers(
                  video: any(named: 'video'),
                  recipientPubkeys: any(named: 'recipientPubkeys'),
                  personalMessage: any(named: 'personalMessage'),
                ),
              );
              final bloc = tester
                  .element(find.text(l10n.shareWithTitle))
                  .read<ShareSheetBloc>();
              expect(bloc.state.disabledPubkeys, {alice.pubkey});
              expect(bloc.state.attemptedRecipients, isEmpty);
              expect(find.byType(TextField), findsNothing);
            },
          );

          testWidgets(
            'keeps naming refused recipients through a background contact '
            'refresh',
            (tester) async {
              final unknownPubkey = testPubkeyFromSeed(73);
              final hydration = Completer<Map<String, UserProfile>>();
              when(
                () => mockFollowRepository.followingPubkeys,
              ).thenReturn([unknownPubkey]);
              when(
                () => mockProfileRepository.fetchBatchProfiles(
                  pubkeys: [unknownPubkey],
                ),
              ).thenAnswer((_) => hydration.future);
              when(
                () => mockVideoSharingService.shareVideoWithMultipleUsers(
                  video: any(named: 'video'),
                  recipientPubkeys: any(named: 'recipientPubkeys'),
                  personalMessage: any(named: 'personalMessage'),
                ),
              ).thenAnswer(
                (_) async => {
                  alice.pubkey: const ShareResult.failure(
                    ShareRefusal.blocked,
                  ),
                },
              );
              await pumpOpenSheet(tester);

              await tester.tap(find.text('Alice').first);
              await tester.pumpAndSettle();
              final refusal = find.text(l10n.shareCouldNotSendTo('Alice'));
              expect(refusal, findsOneWidget);

              hydration.complete({
                unknownPubkey: UserProfile(
                  pubkey: unknownPubkey,
                  createdAt: DateTime.utc(2026),
                  eventId: 'e' * 64,
                  rawData: const {},
                  name: 'Carol',
                ),
              });
              await tester.pumpAndSettle();

              expect(find.text('Carol'), findsOneWidget);
              expect(refusal, findsOneWidget);
            },
          );
        });

        group('share delivery feedback', () {
          List<String> captureAnnouncements(WidgetTester tester) {
            final announcements = <String>[];
            final messenger = tester.binding.defaultBinaryMessenger;
            messenger.setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              (message) async {
                if (message case {
                  'type': 'announce',
                  'data': {'message': final String text},
                }) {
                  announcements.add(text);
                }
                return null;
              },
            );
            addTearDown(
              () => messenger.setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility,
                null,
              ),
            );
            return announcements;
          }

          void stubSend(Map<String, ShareResult> outcomes) {
            when(
              () => mockVideoSharingService.shareVideoWithMultipleUsers(
                video: any(named: 'video'),
                recipientPubkeys: any(named: 'recipientPubkeys'),
                personalMessage: any(named: 'personalMessage'),
              ),
            ).thenAnswer((_) async => outcomes);
          }

          Future<void> send(
            WidgetTester tester,
            List<String> names, {
            String? note,
          }) async {
            await pumpOpenSheet(tester);
            for (final (index, name) in names.indexed) {
              if (index == 0) {
                await tester.longPress(find.text(name));
              } else {
                await tester.tap(find.text(name));
              }
              await tester.pumpAndSettle();
            }
            if (note != null) {
              await tester.enterText(find.byType(TextField), note);
            }
            await tester.tap(
              find.byWidgetPredicate(
                (widget) =>
                    widget is DivineIcon &&
                    widget.icon == DivineIconName.arrowUp,
              ),
            );
            await tester.pumpAndSettle();
          }

          testWidgets(
            'pressed send waits for commit before one haptic and dismissal',
            (tester) async {
              final commit = Completer<Map<String, ShareResult>>();
              when(
                () => mockVideoSharingService.shareVideoWithMultipleUsers(
                  video: any(named: 'video'),
                  recipientPubkeys: any(named: 'recipientPubkeys'),
                  personalMessage: any(named: 'personalMessage'),
                ),
              ).thenAnswer((_) => commit.future);
              await pumpOpenSheet(tester);
              await tester.longPress(find.text('Alice').first);
              await tester.pumpAndSettle();
              final haptics = <Object?>[];
              final messenger = tester.binding.defaultBinaryMessenger;
              messenger.setMockMethodCallHandler(SystemChannels.platform, (
                call,
              ) async {
                if (call.method == 'HapticFeedback.vibrate') {
                  haptics.add(call.arguments);
                }
                return null;
              });
              addTearDown(
                () => messenger.setMockMethodCallHandler(
                  SystemChannels.platform,
                  null,
                ),
              );
              await tester.tap(
                find.byWidgetPredicate(
                  (widget) =>
                      widget is DivineIcon &&
                      widget.icon == DivineIconName.arrowUp,
                ),
              );
              await tester.pump();
              expect(find.text(l10n.shareWithTitle), findsOneWidget);
              expect(find.text(l10n.dmPendingVideoSending), findsNothing);
              expect(
                haptics,
                isNot(contains('HapticFeedbackType.lightImpact')),
              );
              commit.complete({
                alice.pubkey: const ShareResult.queued('rumor-a', 'chat-a'),
              });
              await tester.pumpAndSettle();
              expect(find.text(l10n.shareWithTitle), findsNothing);
              expect(
                haptics.where(
                  (type) => type == 'HapticFeedbackType.lightImpact',
                ),
                hasLength(1),
              );
              delivery['rumor-a']!.add(DmDeliveryState.accepted);
              await tester.pumpAndSettle();
              expect(
                haptics.where(
                  (type) => type == 'HapticFeedbackType.lightImpact',
                ),
                hasLength(1),
              );
            },
          );

          for (final dismissBeforeCommit in [false, true]) {
            testWidgets('keeps the committed delivery watch when the sheet is '
                '${dismissBeforeCommit ? 'dismissed' : 'covered'}', (
              tester,
            ) async {
              final commit = Completer<Map<String, ShareResult>>();
              when(
                () => mockVideoSharingService.shareVideoWithMultipleUsers(
                  video: any(named: 'video'),
                  recipientPubkeys: any(named: 'recipientPubkeys'),
                  personalMessage: any(named: 'personalMessage'),
                ),
              ).thenAnswer((_) => commit.future);
              await pumpOpenSheet(tester);
              await tester.tap(find.text('Alice').first);
              await tester.pump();
              final sheetContext = tester.element(
                find.text(l10n.shareWithTitle),
              );
              final sheetRoute = ModalRoute.of(sheetContext)!;
              final navigator = sheetRoute.navigator!;
              if (dismissBeforeCommit) navigator.pop();
              final covering = MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('Covering route')),
              );
              navigator.push(covering);
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 400));
              commit.complete({
                alice.pubkey: const ShareResult.queued('rumor-a', 'chat-a'),
              });
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 400));
              expect(covering.isCurrent, isTrue);
              expect(sheetRoute.isActive, isFalse);
              expect(delivery, contains('rumor-a'));
              delivery['rumor-a']!.add(DmDeliveryState.accepted);
              navigator.pop();
              await tester.pumpAndSettle();
              expect(find.text(l10n.shareSent), findsOneWidget);
              expect(find.text(l10n.shareWithTitle), findsNothing);
            });
          }

          testWidgets(
            'a durable send dismisses the sheet with Sending and View chat until ACK',
            (tester) async {
              stubSend({
                alice.pubkey: const ShareResult.queued('rumor-a', 'chat-a'),
              });
              await send(tester, ['Alice']);
              expect(find.text(l10n.shareWithTitle), findsNothing);
              expect(find.text(l10n.dmPendingVideoSending), findsOneWidget);
              expect(find.text(l10n.shareSent), findsNothing);
              expect(find.text(l10n.dmReelReplyViewChat), findsOneWidget);

              delivery['rumor-a']!.add(DmDeliveryState.accepted);
              await tester.pumpAndSettle();
              expect(find.text(l10n.shareSent), findsOneWidget);
              expect(find.text(l10n.dmPendingVideoSending), findsNothing);
              expect(find.byType(DivineSnackbarContainer), findsOneWidget);
            },
          );

          testWidgets(
            'partial refusal names both people and offers the queued chat only',
            (tester) async {
              final announcements = captureAnnouncements(tester);
              stubSend({
                alice.pubkey: const ShareResult.queued('rumor-a', 'chat-a'),
                bob.pubkey: const ShareResult.failure(ShareRefusal.blocked),
              });
              await send(tester, ['Alice', 'Bob']);
              final refused = l10n.shareCouldNotSendTo('Bob');
              expect(find.text(l10n.shareWithTitle), findsNothing);
              expect(find.text(l10n.dmReelReplyViewChat), findsOneWidget);
              expect(
                find.text(
                  '${l10n.shareDeliveryForRecipient('Alice', l10n.dmPendingVideoSending)}\n$refused',
                ),
                findsOneWidget,
              );
              expect(announcements, contains(contains(refused)));
              delivery['rumor-a']!.add(DmDeliveryState.accepted);
              await tester.pumpAndSettle();
              expect(
                find.text(
                  '${l10n.shareDeliveryForRecipient('Alice', l10n.shareSent)}\n$refused',
                ),
                findsOneWidget,
              );
              expect(
                tester
                    .widget<DivineSnackbarContainer>(
                      find.byType(DivineSnackbarContainer),
                    )
                    .error,
                isTrue,
              );
            },
          );

          testWidgets(
            'one ACK in a two-recipient batch only confirms its recipient',
            (tester) async {
              stubSend({
                alice.pubkey: const ShareResult.queued('rumor-a', 'chat-a'),
                bob.pubkey: const ShareResult.queued('rumor-b', 'chat-b'),
              });
              await send(tester, ['Bob', 'Alice']);
              expect(find.text(l10n.dmReelReplyViewChat), findsNothing);
              delivery['rumor-a']!.add(DmDeliveryState.accepted);
              await tester.pumpAndSettle();
              expect(
                find.text(
                  '${l10n.shareDeliveryForRecipient('Bob', l10n.dmPendingVideoSending)}\n${l10n.shareDeliveryForRecipient('Alice', l10n.shareSent)}',
                ),
                findsOneWidget,
              );
            },
          );

          testWidgets(
            'zero queued preserves note and selection and reports both refusals',
            (tester) async {
              stubSend({
                alice.pubkey: const ShareResult.failure(ShareRefusal.blocked),
                bob.pubkey: const ShareResult.failure(
                  ShareRefusal.recipientRefused,
                ),
              });
              await send(tester, ['Alice', 'Bob'], note: 'Keep this draft');
              expect(find.text(l10n.shareWithTitle), findsOneWidget);
              expect(
                tester
                    .widget<TextField>(find.byType(TextField))
                    .controller!
                    .text,
                'Keep this draft',
              );
              final context = tester.element(find.text(l10n.shareWithTitle));
              expect(context.read<ShareSheetBloc>().state.selectedRecipients, [
                alice,
                bob,
              ]);
              expect(
                find.textContaining(l10n.shareCouldNotSendTo('Alice')),
                findsOneWidget,
              );
              expect(
                find.textContaining(l10n.shareCouldNotSendTo('Bob')),
                findsOneWidget,
              );
              expect(find.text(l10n.dmReelReplyViewChat), findsNothing);
              expect(delivery, isEmpty);
            },
          );
        });
      });

      testWidgets(
        'lifts message field above the keyboard when a recipient is selected',
        (tester) async {
          // Tall surface + dpr 1 so the short sheet stays bottom-anchored and
          // logical pixels equal physical pixels for the inset math.
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(1200, 6000);
          addTearDown(tester.view.reset);

          final mockAuth = createMockAuthService();

          await tester.pumpWidget(
            testMaterialApp(
              home: Scaffold(body: ShareActionButton(video: testVideo)),
              additionalOverrides: [
                userRankingSignalsLoaderProvider.overrideWithValue(
                  mockRankingSignalsLoader,
                ),
                videoSharingServiceProvider.overrideWith(
                  (ref) => mockVideoSharingService,
                ),
              ],
              mockAuthService: mockAuth,
              mockProfileRepository: mockProfileRepository,
            ),
          );

          await tester.tap(find.byType(GestureDetector));
          await tester.pumpAndSettle();

          // Select a recipient so the message TextField is shown.
          final blocContext = tester.element(find.text('Share with'));
          blocContext.read<ShareSheetBloc>().add(
            const ShareSheetRecipientToggled(
              ShareableUser(
                pubkey:
                    'fedcba9876543210fedcba9876543210'
                    'fedcba9876543210fedcba9876543210',
                displayName: 'Alice',
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(TextField), findsOneWidget);

          // Simulate the keyboard opening.
          const keyboardHeight = 320.0;
          tester.view.viewInsets = const FakeViewPadding(
            bottom: keyboardHeight,
          );
          await tester.pumpAndSettle();

          final logicalHeight =
              tester.view.physicalSize.height / tester.view.devicePixelRatio;
          final keyboardTop = logicalHeight - keyboardHeight;

          // The field must sit above the keyboard, not behind it.
          expect(
            tester.getBottomLeft(find.byType(TextField)).dy,
            lessThanOrEqualTo(keyboardTop),
          );
        },
      );
    });

    group('in the desktop layout', () {
      const link = 'https://divine.video/video/synthetic';
      final l10n = lookupAppLocalizations(const Locale('en'));
      final friends = [
        for (var i = 1; i <= 8; i++)
          ShareableUser(
            pubkey: testPubkeyFromSeed(i),
            displayName: 'Friend $i',
          ),
      ];

      setUp(() {
        when(
          () => mockVideoSharingService.generateShareUrl(any()),
        ).thenReturn(link);
        when(
          () => mockVideoSharingService.cachedShortUrl(any()),
        ).thenReturn(null);
        when(
          () => mockVideoSharingService.recentlySharedWith,
        ).thenReturn(friends);
      });

      Future<void> openDialog(
        WidgetTester tester, {
        VideoEvent? video,
      }) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          testMaterialApp(
            home: DesktopLayoutScope(
              isActive: true,
              child: Scaffold(
                body: ShareActionButton(video: video ?? testVideo),
              ),
            ),
            additionalOverrides: [
              userRankingSignalsLoaderProvider.overrideWithValue(
                mockRankingSignalsLoader,
              ),
              videoSharingServiceProvider.overrideWith(
                (ref) => mockVideoSharingService,
              ),
            ],
            mockAuthService: createMockAuthService(),
            mockProfileRepository: mockProfileRepository,
          ),
        );
        await tester.tap(find.byType(ShareActionButton));
        await tester.pumpAndSettle();
      }

      testWidgets('opens a dialog with the video, its link and the ways to '
          'share', (tester) async {
        await openDialog(tester);

        expect(find.byType(BottomSheet), findsNothing);
        expect(find.text(l10n.desktopShareTitle), findsOneWidget);
        expect(find.text('Test Video'), findsOneWidget);
        expect(find.text('divine.video/video/synthetic'), findsOneWidget);
        for (final label in [
          l10n.desktopCopyLink,
          l10n.shareSheetAddToList,
          l10n.shareSheetShareVia,
        ]) {
          expect(find.text(label), findsOneWidget, reason: label);
        }
        // Saving a video for later is in its own menu, not here.
        expect(find.text(l10n.shareSheetSave), findsNothing);
      });

      testWidgets('shares the link without loading a separate poster', (
        tester,
      ) async {
        await openDialog(
          tester,
          video: testVideo.copyWith(
            thumbnailUrl: 'https://example.com/poster.jpg',
          ),
        );

        expect(find.text('Test Video'), findsOneWidget);
        expect(find.text(l10n.desktopCopyLink), findsOneWidget);
        expect(find.byType(VideoThumbnailWidget), findsNothing);
      });

      testWidgets('offers Save to Library, under that name', (tester) async {
        await openDialog(
          tester,
          video: testVideo.copyWith(pubkey: testPubkeyFromSeed(71)),
        );

        expect(find.text(l10n.desktopShareSaveToLibrary), findsOneWidget);
        expect(find.text(l10n.shareSheetAddToClips), findsNothing);
      });

      testWidgets('offers no Save to Library where the creator declined '
          'remixes', (tester) async {
        await openDialog(
          tester,
          video: testVideo.copyWith(
            pubkey: testPubkeyFromSeed(71),
            rawTags: const {'allow_video_reuse': 'false'},
          ),
        );

        expect(find.text(l10n.shareSheetShareVia), findsOneWidget);
        expect(find.text(l10n.desktopShareSaveToLibrary), findsNothing);
      });

      testWidgets(
        'keeps contacts and Search reachable after a narrow desktop resize',
        (tester) async {
          await openDialog(tester);
          tester.view.physicalSize = const Size(500, 900);
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Friend 6').hitTestable(), findsOneWidget);
          await tester.tap(find.bySemanticsLabel(l10n.shareFindPeople));
          await tester.pumpAndSettle();
          expect(find.byType(FindPeopleSheet), findsOneWidget);
        },
      );

      testWidgets('shows six people and a search for the rest', (
        tester,
      ) async {
        await openDialog(tester);

        expect(find.text('Friend 6'), findsOneWidget);
        expect(find.text('Friend 7'), findsNothing);

        await tester.tap(find.bySemanticsLabel(l10n.shareFindPeople));
        await tester.pumpAndSettle();

        expect(find.byType(FindPeopleSheet), findsOneWidget);
      });

      testWidgets('picking someone swaps the actions for a message', (
        tester,
      ) async {
        await openDialog(tester);

        await tester.longPress(find.text('Friend 1'));
        await tester.pumpAndSettle();

        expect(find.byType(TextField), findsOneWidget);
        expect(find.text(l10n.desktopCopyLink), findsNothing);
        expect(find.text(l10n.desktopShareTitle), findsOneWidget);
      });

      testWidgets('Copy copies the link, closes and says so', (tester) async {
        final copied = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData') {
              copied.add((call.arguments as Map)['text'] as String);
            }
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        await openDialog(tester);

        await tester.tap(find.text(l10n.shareSheetCopy));
        await tester.pumpAndSettle();

        expect(copied, equals([link]));
        expect(find.text(l10n.desktopShareTitle), findsNothing);
        expect(find.text(l10n.shareCopiedPostLink), findsOneWidget);
      });

      testWidgets('shows the short link once there is one', (tester) async {
        when(
          () => mockVideoSharingService.cachedShortUrl(link),
        ).thenReturn('https://divine.video/l/Abc12345');

        await openDialog(tester);

        expect(find.text('divine.video/l/Abc12345'), findsOneWidget);
      });

      testWidgets('Esc and the close button close it', (tester) async {
        await openDialog(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text(l10n.desktopShareTitle), findsNothing);

        await tester.tap(find.byType(ShareActionButton));
        await tester.pumpAndSettle();
        expect(find.text(l10n.desktopShareTitle), findsOneWidget);
        await tester.tap(find.bySemanticsLabel(l10n.commonClose));
        await tester.pumpAndSettle();
        expect(find.text(l10n.desktopShareTitle), findsNothing);
      });
    });
  });
}
