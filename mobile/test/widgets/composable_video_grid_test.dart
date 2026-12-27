// ABOUTME: Tests for ComposableVideoGrid widget
// ABOUTME: Verifies grid rendering, video filtering, interactions, and disposal
//
// NOTE: Tests that render video tiles are skipped because ComposableVideoGrid
// uses UserName widget, which triggers the Nostr provider chain
// (userProfileReactive -> userProfileService -> nostrService) that attempts
// real WebSocket connections to relays.
//
// Flutter's TestWidgetsFlutterBinding automatically intercepts and mocks all
// HTTP/WebSocket connections, returning "Mocked response" errors. This is built
// into Flutter's test framework, not something we control.
//
// For tests with real Nostr connections, see the integration test version at:
// test/integration/composable_video_grid_test.dart
//
// That version uses IntegrationTestWidgetsFlutterBinding which allows real
// network connections and tests the widget in the context of the running app.
//
// The skipped tile tests are kept for reference and potential future
// refactoring where ComposableVideoGrid could accept profile data as props
// instead of fetching via providers, which would allow isolated widget testing.

import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:bloc/bloc.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/blocs/owner_video_actions/owner_video_actions_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/creator_delete_enforcement_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/repositories/creator_delete_enforcement_repository.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/broken_video_tracker.dart' as broken_tracker;
import 'package:openvine/services/content_deletion_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/subscribed_list_video_cache.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/owner_video_actions_tile.dart';
import 'package:openvine/widgets/video_grid_preview.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
// Override lives in riverpod's misc barrel; flutter_riverpod does not
// re-export the type name even though it accepts List<Override>.
import 'package:riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/contrast.dart';
import '../helpers/decoded_images.dart';
import '../helpers/large_screen_layout.dart';
import '../helpers/semantics_nodes.dart';
import '../helpers/test_provider_overrides.dart';

const _ownPubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

/// A session that knows the [_ownPubkey] account.
const _ownSession = NostrSessionReadiness.identityKnown(pubkey: _ownPubkey);

final _deletionEvent = Event.fromJson({
  'id': 'delete-event-id',
  'pubkey': _ownPubkey,
  'created_at': 1757385263,
  'kind': 5,
  'tags': <List<String>>[],
  'content': '',
  'sig': '12' * 64,
});

class _MockContentFilterService extends Mock implements ContentFilterService {}

class _MockContentDeletionService extends Mock
    implements ContentDeletionService {}

class _MockEnforcementRepository extends Mock
    implements CreatorDeleteEnforcementRepository {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockSubscribedListVideoCache extends Mock
    implements SubscribedListVideoCache {}

/// Captures the grid's [OwnerVideoActionsCubit] and can fail its close:
/// `close()` calls the observer's `onClose` before anything else.
class _CubitObserver extends BlocObserver {
  bool failOnClose = false;
  final created = <OwnerVideoActionsCubit>[];

  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);
    if (bloc is OwnerVideoActionsCubit) created.add(bloc);
  }

  @override
  void onClose(BlocBase<dynamic> bloc) {
    if (failOnClose && bloc is OwnerVideoActionsCubit) {
      throw StateError('observer rejected close');
    }
    super.onClose(bloc);
  }
}

class _RecordingCrashReporter implements CrashReporter {
  final recordedErrors = <Object>[];
  final reasons = <String?>[];

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  void log(String message) {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async {
    recordedErrors.add(error);
    reasons.add(reason);
  }
}

/// Provider overrides every scope in this file needs.
///
/// [ComposableVideoGrid] renders `UserName`, which reaches the user-profile
/// provider chain and transitively requires SharedPreferences. Without the
/// override the scope throws `UnimplementedError: sharedPreferencesProvider
/// must be overridden`, which is why this file's tile-rendering tests were
/// previously disabled with `skip: true`.
List<Override> _gridOverrides(
  broken_tracker.BrokenVideoTracker tracker, {
  MockNostrClient? nostrService,
  MockAuthService? authService,
  NostrSessionReadiness session = const NostrSessionReadiness.signedOut(),
  Future<broken_tracker.BrokenVideoTracker>? trackerFuture,
  Override? subscribedListCacheOverride,
  List<Override> extra = const [],
}) => [
  sharedPreferencesProvider.overrideWithValue(createMockSharedPreferences()),
  authServiceProvider.overrideWithValue(authService ?? createMockAuthService()),
  nostrServiceProvider.overrideWithValue(
    nostrService ?? createMockNostrService(),
  ),
  nostrSessionProvider.overrideWith(() => FixedNostrSession(session)),
  brokenVideoTrackerProvider.overrideWith(
    (ref) => trackerFuture ?? Future.value(tracker),
  ),
  subscribedListCacheOverride ??
      subscribedListVideoCacheProvider.overrideWithValue(null),
  userProfileReactiveProvider.overrideWith((ref, pubkey) => Stream.value(null)),
  ...extra,
];

/// A mock auth service reporting a signed-in session for [pubkey].
///
/// `createMockAuthService` stubs `authState` and `isAuthenticated`
/// independently, so both are set here: the grid reads the bool, and leaving
/// them inconsistent would make a "signed in" fixture behave as signed out.
MockAuthService _authenticatedAuthService(String pubkey) {
  final authService = createMockAuthService();
  when(() => authService.authState).thenReturn(AuthState.authenticated);
  when(() => authService.isAuthenticated).thenReturn(true);
  when(() => authService.currentPublicKeyHex).thenReturn(pubkey);
  return authService;
}

void main() {
  group('ComposableVideoGrid', () {
    late List<VideoEvent> testVideos;
    late broken_tracker.BrokenVideoTracker mockTracker;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});

      final now = DateTime.now();
      final nowTimestamp = now.millisecondsSinceEpoch ~/ 1000;
      testVideos = [
        VideoEvent(
          id: 'video1',
          pubkey: 'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2', // 64-char hex pubkey
          content: 'Test video 1',
          title: 'Video 1',
          videoUrl: 'https://example.com/video1.mp4',
          thumbnailUrl: 'https://example.com/thumb1.jpg',
          duration: 5,
          originalLikes: 10,
          originalLoops: 100,
          createdAt: nowTimestamp,
          timestamp: now,
        ),
        VideoEvent(
          id: 'video2',
          pubkey: 'b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3', // 64-char hex pubkey
          content: 'Test video 2',
          title: 'Video 2',
          videoUrl: 'https://example.com/video2.mp4',
          thumbnailUrl: 'https://example.com/thumb2.jpg',
          duration: 3,
          originalLikes: 5,
          originalLoops: 50,
          createdAt: nowTimestamp,
          timestamp: now,
        ),
        VideoEvent(
          id: 'broken_video',
          pubkey: 'c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4', // 64-char hex pubkey
          content: 'Broken video',
          title: 'Broken Video',
          videoUrl: 'https://example.com/broken.mp4',
          duration: 4,
          createdAt: nowTimestamp,
          timestamp: now,
        ),
      ];

      // Create mock tracker with no broken videos
      mockTracker = broken_tracker.BrokenVideoTracker();
      await mockTracker.initialize();
    });

    testWidgets('covers warned thumbnails in Explore with a legible title', (
      tester,
    ) async {
      final warned = testVideos.first.copyWith(
        warnLabels: ['violence'],
        dimensions: '1280x720',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            theme: VineTheme.lightTheme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: [warned, testVideos.last],
                onVideoTap: (videos, index, _) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        tester
            .widget<VideoThumbnailWidget>(find.byType(VideoThumbnailWidget))
            .video
            .id,
        testVideos.last.id,
      );
      final preview = find.byWidgetPredicate(
        (widget) => widget is VideoGridPreview && widget.video == warned,
      );
      expect(tester.getSize(preview).aspectRatio, closeTo(16 / 9, 0.01));
      final cover = tester.widget<ColoredBox>(
        find.descendant(of: preview, matching: find.byType(ColoredBox)),
      );
      final title = tester.widget<Text>(find.text(warned.title!));
      expect(
        contrastRatio(title.style!.color!, cover.color),
        greaterThanOrEqualTo(4.5),
      );
    });

    testWidgets('renders grid with provided videos', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: testVideos.take(2).toList(), // Only non-broken videos
                onVideoTap: (videos, index, _) {},
              ),
            ),
          ),
        ),
      );

      // Wait for widget to build
      await tester.pump();

      // Should render 2 video tiles
      expect(find.byType(GestureDetector), findsNWidgets(2));
    });

    testWidgets('filters out broken videos using BrokenVideoTracker', (
      tester,
    ) async {
      // Mark video as broken
      await mockTracker.markVideoBroken('broken_video', 'Test broken');

      // Reload from storage so the grid sees the persisted mark
      final persistedTracker = broken_tracker.BrokenVideoTracker();
      await persistedTracker.initialize();
      expect(persistedTracker.isVideoBroken('broken_video'), isTrue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _gridOverrides(persistedTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: testVideos, // All 3 videos including broken one
                onVideoTap: (videos, index, _) {},
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      // Should only render 2 tiles (broken_video filtered out)
      expect(find.byType(GestureDetector), findsNWidgets(2));
    });

    testWidgets('shows empty state when no videos after filtering', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: const [],
                onVideoTap: (videos, index, _) {},
                emptyBuilder: () => const Text('No videos available'),
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('No videos available'), findsOneWidget);
    });

    testWidgets('keeps empty state refreshable when refresh callback is set', (
      tester,
    ) async {
      var refreshCount = 0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: const [],
                onVideoTap: (videos, index, _) {},
                onRefresh: () async {
                  refreshCount++;
                },
                emptyBuilder: () => const Text('No videos available'),
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('No videos available'), findsOneWidget);
      expect(find.byType(RefreshIndicator), findsOneWidget);
      expect(find.byType(Scrollable), findsOneWidget);

      final refreshIndicator = tester.widget<RefreshIndicator>(
        find.byType(RefreshIndicator),
      );
      await refreshIndicator.onRefresh();

      expect(refreshCount, 1);
    });

    testWidgets('refreshes empty state from top-edge pointer scroll down', (
      tester,
    ) async {
      var refreshCount = 0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: const [],
                onVideoTap: (videos, index, _) {},
                onRefresh: () async {
                  refreshCount++;
                },
                emptyBuilder: () => const Text('No videos available'),
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      final pointer = TestPointer(1, PointerDeviceKind.trackpad);
      pointer.hover(tester.getCenter(find.byType(Scrollable)));

      await tester.sendEventToBinding(pointer.scroll(const Offset(0, -120)));
      await tester.pumpAndSettle();

      expect(refreshCount, 1);
    });

    testWidgets('opens a tile without its origin under reduced motion', (
      tester,
    ) async {
      int? tappedIndex;
      VideoTileOrigin? tappedOrigin;

      await tester.pumpWidget(
        ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: testVideos.take(2).toList(),
                onVideoTap: (videos, index, captureOrigin) {
                  tappedIndex = index;
                  tappedOrigin = captureOrigin();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byType(GestureDetector).at(1));
      await tester.pump();

      // The video still opens, but with no tile for the player to grow out
      // of, so the route keeps its plain page transition.
      expect(tappedIndex, equals(1));
      expect(tappedOrigin, isNull);
    });

    testWidgets('drops a captured tile when the grid reuses its slot', (
      tester,
    ) async {
      final videos = ValueNotifier(testVideos.take(2).toList());
      addTearDown(videos.dispose);
      VideoTileOrigin? origin;

      await tester.pumpWidget(
        ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ValueListenableBuilder(
                valueListenable: videos,
                builder: (context, current, _) => ComposableVideoGrid(
                  videos: current,
                  onVideoTap: (_, _, captureOrigin) => origin = captureOrigin(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final firstTile = find.byType(VideoTileThumbnailBoundary).first;
      await tester.tap(firstTile);
      expect(origin?.rect, tester.getRect(firstTile));
      addTearDown(() => origin?.takeImage()?.dispose());

      videos.value = videos.value.reversed.toList();
      await tester.pumpAndSettle();

      expect(find.byType(VideoTileThumbnailBoundary), findsNWidgets(2));
      expect(origin!.rect, isNull);
    });

    testWidgets('opens a warned tile without enlarging its thumbnail', (
      tester,
    ) async {
      final videos = [
        testVideos[0].copyWith(contentWarningLabels: ['profanity']),
        testVideos[1].copyWith(
          contentWarningLabels: ['profanity'],
          warnLabels: ['profanity'],
        ),
      ];
      final filters = _MockContentFilterService();
      when(
        () => filters.getCreatorSelfLabelPreference(
          ContentLabel.profanity,
          isOwner: false,
        ),
      ).thenReturn(ContentFilterPreference.show);
      final tappedOrigins = <String, VideoTileOrigin?>{};

      await tester.pumpWidget(
        ProviderScope(
          overrides: _gridOverrides(
            mockTracker,
            extra: [
              contentFilterServiceProvider.overrideWithValue(filters),
            ],
          ),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: videos,
                onVideoTap: (videos, index, captureOrigin) {
                  tappedOrigins[videos[index].id] = captureOrigin();
                },
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.byType(VideoTileThumbnailBoundary), findsOneWidget);
      final tiles = find.byType(VideoTileScrimBoundary);
      await tester.tap(tiles.at(0));
      await tester.tap(tiles.at(1));

      expect(tappedOrigins, containsPair(videos[0].id, isA<VideoTileOrigin>()));
      expect(tappedOrigins, containsPair(videos[1].id, isNull));
      tappedOrigins[videos[0].id]?.takeImage()?.dispose();
    });

    testWidgets('calls onVideoTap with correct params when tile tapped', (
      tester,
    ) async {
      List<VideoEvent>? tappedVideos;
      int? tappedIndex;
      VideoTileOrigin? tappedOrigin;

      await tester.pumpWidget(
        ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: testVideos.take(2).toList(),
                onVideoTap: (videos, index, captureOrigin) {
                  tappedVideos = videos;
                  tappedIndex = index;
                  tappedOrigin = captureOrigin();
                },
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      // Tap the second video
      await tester.tap(find.byType(GestureDetector).at(1));
      await tester.pump();

      expect(tappedIndex, equals(1));
      expect(tappedVideos, isNotNull);
      expect(tappedVideos!.length, equals(2));
      // The player grows out of the tapped tile's thumbnail.
      expect(
        tappedOrigin?.rect,
        equals(tester.getRect(find.byType(VideoTileThumbnailBoundary).at(1))),
      );
      // ...and its scrim out of the tile's.
      expect(
        tappedOrigin?.scrimRect,
        equals(tester.getRect(find.byType(VideoTileScrimBoundary).at(1))),
      );
    });

    testWidgets('uses correct grid parameters', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: testVideos.take(2).toList(),
                onVideoTap: (videos, index, _) {},
                crossAxisCount: 3,
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      // The grid is built from slivers inside a CustomScrollView, so the
      // delegate hangs off SliverGrid rather than a GridView.
      final sliverGrid = tester.widget<SliverGrid>(find.byType(SliverGrid));
      final delegate =
          sliverGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;

      expect(delegate.crossAxisCount, equals(3));
      expect(delegate.childAspectRatio, equals(1.0));
    });

    group('column count', () {
      /// The grid [gridWidth] wide at the start of a [windowWidth] wide
      /// window, and its column count.
      Future<int> columnsOf(
        WidgetTester tester, {
        required double windowWidth,
        required double gridWidth,
      }) async {
        setTestWindowSize(tester, windowWidth);
        await tester.pumpWidget(
          largeScreenLayoutApp(
            overrides: _gridOverrides(mockTracker),
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: gridWidth,
                  child: ComposableVideoGrid(
                    videos: testVideos.take(2).toList(),
                    onVideoTap: (videos, index, _) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final delegate =
            tester.widget<SliverGrid>(find.byType(SliverGrid)).gridDelegate
                as SliverGridDelegateWithFixedCrossAxisCount;
        return delegate.crossAxisCount;
      }

      testWidgets('follows its own width', (tester) async {
        // Beside the side navigation and a comments panel the grid is far
        // narrower than the window: 676 pt between its padding is one
        // breakpoint, not the window's three.
        expect(
          await columnsOf(tester, windowWidth: 1300, gridWidth: 700),
          equals(3),
        );
      });
    });

    testWidgets('renders the video title over the thumbnail', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: [testVideos.first],
                onVideoTap: (videos, index, _) {},
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      // The info overlay carries the author and the title. Engagement counts
      // and the duration badge are no longer rendered here.
      expect(find.text('Video 1'), findsOneWidget);
    });

    group('delete confirmation copy', () {
      testWidgets(
        'uses the shared owner-delete confirmation copy for owned videos',
        (tester) async {
          final mockNostr = createMockNostrService();
          when(() => mockNostr.publicKey).thenReturn(_ownPubkey);
          final l10n = lookupAppLocalizations(const Locale('en'));
          final video = VideoEvent(
            id: 'owned-video',
            pubkey: _ownPubkey,
            content: 'Owned video',
            title: 'Owned video',
            authorName: 'Creator',
            videoUrl: 'https://example.com/owned.mp4',
            thumbnailUrl: 'https://example.com/owned.jpg',
            duration: 5,
            createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
            timestamp: DateTime(2026),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: _gridOverrides(
                mockTracker,
                nostrService: mockNostr,
                authService: _authenticatedAuthService(_ownPubkey),
                session: _ownSession,
              ),
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: ComposableVideoGrid(
                    videos: [video],
                    onVideoTap: (videos, index, _) {},
                  ),
                ),
              ),
            ),
          );

          await tester.pump();
          await tester.longPress(
            find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1)),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.videoGridDeleteVideo));
          await tester.pumpAndSettle();

          final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
          expect(dialog.title, isA<Text>());
          expect((dialog.title! as Text).data, l10n.shareMenuDeleteVideo);
          expect(dialog.content, isA<Text>());
          expect(
            (dialog.content! as Text).data,
            l10n.shareMenuDeleteConfirmation,
          );
          expect(dialog.actions, hasLength(2));
          expect(find.text(l10n.shareMenuDeleteConfirmation), findsOneWidget);
        },
      );
      testWidgets('shows the relay failure result after delete', (
        tester,
      ) async {
        final mockNostr = createMockNostrService();
        when(() => mockNostr.publicKey).thenReturn(_ownPubkey);
        final l10n = lookupAppLocalizations(const Locale('en'));
        final deletionService = _MockContentDeletionService();
        final enforcementRepository = _MockEnforcementRepository();
        final videoEventService = _MockVideoEventService();
        final relayCompleter = Completer<DeleteResult>();
        final video = VideoEvent(
          id: 'owned-video',
          pubkey: _ownPubkey,
          content: 'Owned video',
          title: 'Owned video',
          authorName: 'Creator',
          videoUrl: 'https://example.com/owned.mp4',
          thumbnailUrl: 'https://example.com/owned.jpg',
          duration: 5,
          createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
          timestamp: DateTime(2026),
        );
        when(
          () => deletionService.quickDelete(
            video: video,
            reason: DeleteReason.personalChoice,
          ),
        ).thenAnswer((_) => relayCompleter.future);

        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(
              mockTracker,
              nostrService: mockNostr,
              authService: _authenticatedAuthService(_ownPubkey),
              session: _ownSession,
              extra: [
                contentDeletionServiceProvider.overrideWith(
                  (ref) async => deletionService,
                ),
                creatorDeleteEnforcementRepositoryProvider.overrideWithValue(
                  enforcementRepository,
                ),
                videoEventServiceProvider.overrideWithValue(videoEventService),
              ],
            ),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ComposableVideoGrid(
                  videos: [video],
                  onVideoTap: (videos, index, _) {},
                ),
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.longPress(
          find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1)),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoGridDeleteVideo));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.shareMenuDelete));
        await tester.pump();

        await tester.longPress(
          find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1)),
        );
        await tester.pump(const Duration(milliseconds: 500));
        final editTile = tester.widget<ListTile>(
          find.ancestor(
            of: find.text(l10n.videoGridEditVideo),
            matching: find.byType(ListTile),
          ),
        );
        expect(editTile.enabled, isFalse);

        relayCompleter.complete(
          DeleteResult.failure(
            'relay rejected',
            DeleteFailureKind.relayRejected,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.shareMenuDeleteFailedRelayRejected),
          findsOneWidget,
        );
      });
      testWidgets('keeps Edit and Delete blocked until cleanup finishes', (
        tester,
      ) async {
        final mockNostr = createMockNostrService();
        final deletionService = _MockContentDeletionService();
        final enforcementRepository = _MockEnforcementRepository();
        final videoEventService = _MockVideoEventService();
        final cleanupCompleter = Completer<CreatorDeleteEnforcementResult>();
        when(() => mockNostr.publicKey).thenReturn(_ownPubkey);
        final l10n = lookupAppLocalizations(const Locale('en'));
        final video = VideoEvent(
          id: 'owned-video',
          pubkey: _ownPubkey,
          content: 'Owned video',
          title: 'Owned video',
          authorName: 'Creator',
          videoUrl: 'https://example.com/owned.mp4',
          thumbnailUrl: 'https://example.com/owned.jpg',
          duration: 5,
          createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
          timestamp: DateTime(2026),
        );
        when(
          () => deletionService.quickDelete(
            video: video,
            reason: DeleteReason.personalChoice,
          ),
        ).thenAnswer(
          (_) async => DeleteResult.createSuccess(
            'delete-event-id',
            acceptance: DeleteAcceptance.everyRelay,
            deleteEvent: _deletionEvent,
          ),
        );
        when(
          () => enforcementRepository.enforce(
            'delete-event-id',
            deletionEvent: _deletionEvent,
          ),
        ).thenAnswer((_) => cleanupCompleter.future);

        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(
              mockTracker,
              nostrService: mockNostr,
              authService: _authenticatedAuthService(_ownPubkey),
              session: _ownSession,
              extra: [
                contentDeletionServiceProvider.overrideWith(
                  (ref) async => deletionService,
                ),
                creatorDeleteEnforcementRepositoryProvider.overrideWithValue(
                  enforcementRepository,
                ),
                videoEventServiceProvider.overrideWithValue(videoEventService),
              ],
            ),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ComposableVideoGrid(
                  videos: [video],
                  onVideoTap: (videos, index, _) {},
                ),
              ),
            ),
          ),
        );

        await tester.pump();
        final tile = find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1));
        await tester.longPress(tile);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoGridDeleteVideo));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.shareMenuDelete));
        await tester.pumpAndSettle();

        // The sheet closed on Delete; reopened mid-cleanup it disables both
        // entries, and stays that way until it is opened again.
        await tester.longPress(tile);
        await tester.pump(const Duration(milliseconds: 500));
        var deleteTile = tester.widget<ListTile>(
          find.ancestor(
            of: find.text(l10n.videoGridDeleteVideo),
            matching: find.byType(ListTile),
          ),
        );
        expect(deleteTile.enabled, isFalse);
        var editTile = tester.widget<ListTile>(
          find.ancestor(
            of: find.text(l10n.videoGridEditVideo),
            matching: find.byType(ListTile),
          ),
        );
        expect(editTile.enabled, isFalse);

        cleanupCompleter.complete(
          const CreatorDeleteEnforcementResult.confirmed(),
        );
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        await tester.longPress(tile);
        await tester.pumpAndSettle();

        deleteTile = tester.widget<ListTile>(
          find.ancestor(
            of: find.text(l10n.videoGridDeleteVideo),
            matching: find.byType(ListTile),
          ),
        );
        expect(deleteTile.enabled, isTrue);
        editTile = tester.widget<ListTile>(
          find.ancestor(
            of: find.text(l10n.videoGridEditVideo),
            matching: find.byType(ListTile),
          ),
        );
        expect(editTile.enabled, isTrue);
      });
    });

    group('selection mode', () {
      Widget buildGrid({required Set<String> selectedVideoIds}) {
        return ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: testVideos.take(2).toList(),
                selectedVideoIds: selectedVideoIds,
                onVideoTap: (videos, index, _) {},
              ),
            ),
          ),
        );
      }

      Finder selectedBadges() => find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.constraints?.maxWidth == 24 &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).color == VineTheme.vineGreen,
      );

      Finder unselectedBadges() => find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.constraints?.maxWidth == 24 &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).color ==
                VineTheme.whiteText.withValues(alpha: 0.25),
      );

      testWidgets('passes no tile origin, since a tap toggles the tile', (
        tester,
      ) async {
        final origins = <VideoTileOrigin?>[];
        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(mockTracker),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ComposableVideoGrid(
                  videos: testVideos.take(2).toList(),
                  selectedVideoIds: const {'video1'},
                  onVideoTap: (videos, index, captureOrigin) =>
                      origins.add(captureOrigin()),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byType(GestureDetector).at(1));
        await tester.pump();

        expect(origins, equals([null]));
      });

      testWidgets('marks only the selected tile with the filled badge', (
        tester,
      ) async {
        await tester.pumpWidget(buildGrid(selectedVideoIds: {'video1'}));
        await tester.pump();

        expect(selectedBadges(), findsOneWidget);
        expect(unselectedBadges(), findsOneWidget);
      });

      testWidgets('paints the selected badge per the design', (tester) async {
        // Figma: the two-tone selected checkbox asset, untinted, and the
        // selected thumbnail dimmed to half opacity.
        await tester.pumpWidget(buildGrid(selectedVideoIds: {'video1'}));
        await tester.pump();

        final check = tester.widget<DivineIcon>(
          find.descendant(
            of: selectedBadges(),
            matching: find.byType(DivineIcon),
          ),
        );
        expect(check.icon, DivineIconName.checkboxSelected);
        expect(check.color, isNull, reason: 'the asset carries its own ink');
        expect(
          find.byWidgetPredicate(
            (widget) => widget is Opacity && widget.opacity == 0.5,
          ),
          findsOneWidget,
        );

        final unselected =
            tester.widget<Container>(unselectedBadges()).decoration!
                as BoxDecoration;
        expect(
          unselected.border,
          Border.all(color: VineTheme.whiteText, width: 2),
        );
      });

      testWidgets('announces per-tile selection state to assistive tech', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(buildGrid(selectedVideoIds: {'video1'}));
        await tester.pump();

        expect(
          tester.getSemantics(find.bySemanticsIdentifier('video_thumbnail_0')),
          isSemantics(isSelected: true),
        );
        expect(
          tester.getSemantics(find.bySemanticsIdentifier('video_thumbnail_1')),
          isSemantics(isSelected: false),
        );
        semantics.dispose();
      });

      testWidgets('shows no selection circles outside selection mode', (
        tester,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(mockTracker),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ComposableVideoGrid(
                  videos: testVideos.take(2).toList(),
                  onVideoTap: (videos, index, _) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(selectedBadges(), findsNothing);
        expect(unselectedBadges(), findsNothing);
      });
    });

    group('episode numbers', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      Widget buildGrid({int? Function(VideoEvent video)? episodeNumberOf}) {
        return ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: testVideos.take(2).toList(),
                episodeNumberOf: episodeNumberOf,
                onVideoTap: (videos, index, _) {},
              ),
            ),
          ),
        );
      }

      Finder episodeBadges() => find.textContaining(RegExp('^Ep '));

      testWidgets('shows its number on each tile that is an episode', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildGrid(
            episodeNumberOf: (video) => video.id == 'video2' ? 3 : null,
          ),
        );
        await tester.pump();

        final badge = find.text(l10n.videoSeriesEpisodeBadge('3'));
        expect(badge, findsOneWidget);
        expect(episodeBadges(), findsOneWidget);
        final tile = tester.widget<OwnerVideoActionsTile>(
          find.ancestor(
            of: badge,
            matching: find.byType(OwnerVideoActionsTile),
          ),
        );
        expect(tile.video.id, equals('video2'));
      });

      testWidgets('shows no numbers without episodeNumberOf', (tester) async {
        await tester.pumpWidget(buildGrid());
        await tester.pump();

        expect(episodeBadges(), findsNothing);
      });

      testWidgets('reads the episode as part of its tile', (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            buildGrid(
              episodeNumberOf: (video) => video.id == 'video1' ? 3 : null,
            ),
          );
          await tester.pump();

          final label = tester
              .getSemantics(find.bySemanticsIdentifier('video_thumbnail_0'))
              .label;
          expect(
            label,
            contains(l10n.videoSeriesEpisodeBadgeSemanticLabel('3')),
          );
          expect(label, isNot(contains(l10n.videoSeriesEpisodeBadge('3'))));
        } finally {
          semantics.dispose();
        }
      });
    });

    group('top outer radius', () {
      // Resolved to physical corners per direction: the grid hands the tile
      // a directional radius so RTL mirrors it with the mirrored columns.
      BorderRadius tileRadius(
        WidgetTester tester,
        int index, {
        TextDirection direction = TextDirection.ltr,
      }) => tester
          .widget<ClipRRect>(
            find
                .descendant(
                  of: find.byWidgetPredicate(
                    (widget) =>
                        widget is Semantics &&
                        widget.properties.identifier ==
                            'video_thumbnail_$index',
                  ),
                  matching: find.byType(ClipRRect),
                )
                .first,
          )
          .borderRadius
          .resolve(direction);

      double tileDx(WidgetTester tester, int index) => tester
          .getTopLeft(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.properties.identifier == 'video_thumbnail_$index',
            ),
          )
          .dx;

      testWidgets("enlarges only the first row's outer top corners", (
        tester,
      ) async {
        // Phone-width surface pins the responsive column count to 2, so the
        // top row is exactly items 0 and 1.
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(mockTracker),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ComposableVideoGrid(
                  videos: testVideos,
                  useMasonryLayout: true,
                  topOuterRadius: 32,
                  onVideoTap: (videos, index, _) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        const inner = Radius.circular(4);
        const outer = Radius.circular(32);
        expect(
          tileRadius(tester, 0),
          const BorderRadius.only(
            topLeft: outer,
            topRight: inner,
            bottomLeft: inner,
            bottomRight: inner,
          ),
        );
        expect(
          tileRadius(tester, 1),
          const BorderRadius.only(
            topLeft: inner,
            topRight: outer,
            bottomLeft: inner,
            bottomRight: inner,
          ),
        );
        // Second row keeps the default small radius on every corner.
        expect(tileRadius(tester, 2), const BorderRadius.all(inner));
      });

      testWidgets('mirrors the outer corners with the columns under RTL', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(mockTracker),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(
                  body: ComposableVideoGrid(
                    videos: testVideos,
                    useMasonryLayout: true,
                    topOuterRadius: 32,
                    onVideoTap: (videos, index, _) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // The masonry render object mirrors columns under RTL: tile 0 paints
        // on the right. Its enlarged corner must follow it there — a physical
        // topLeft would bite mid-edge instead (#8453 review).
        expect(tileDx(tester, 0), greaterThan(tileDx(tester, 1)));

        const inner = Radius.circular(4);
        const outer = Radius.circular(32);
        const rtl = TextDirection.rtl;
        expect(
          tileRadius(tester, 0, direction: rtl),
          const BorderRadius.only(
            topRight: outer,
            topLeft: inner,
            bottomLeft: inner,
            bottomRight: inner,
          ),
        );
        expect(
          tileRadius(tester, 1, direction: rtl),
          const BorderRadius.only(
            topRight: inner,
            topLeft: outer,
            bottomLeft: inner,
            bottomRight: inner,
          ),
        );
      });

      testWidgets('grows the player out of the tile with its own corners', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        VideoTileOrigin? origin;
        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(mockTracker),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(
                  body: ComposableVideoGrid(
                    videos: testVideos,
                    useMasonryLayout: true,
                    topOuterRadius: 32,
                    onVideoTap: (videos, index, captureOrigin) =>
                        origin = captureOrigin(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byType(VideoTileThumbnailBoundary).first);
        await tester.pump();

        // Tile 0 paints on the right under RTL, its enlarged corner with it.
        expect(
          origin?.borderRadius,
          const BorderRadius.only(
            topRight: Radius.circular(32),
            topLeft: Radius.circular(4),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(4),
          ),
        );
      });

      testWidgets('keeps every corner small when not set', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(mockTracker),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ComposableVideoGrid(
                  videos: testVideos.take(2).toList(),
                  useMasonryLayout: true,
                  onVideoTap: (videos, index, _) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        const inner = Radius.circular(4);
        expect(tileRadius(tester, 0), const BorderRadius.all(inner));
        expect(tileRadius(tester, 1), const BorderRadius.all(inner));
      });
    });

    group('screen reader', () {
      Finder thumbnails() => find.descendant(
        of: find.byType(VideoThumbnailWidget),
        matching: find.byType(Image),
      );

      SemanticsData firstTile(WidgetTester tester) => tester
          .getSemantics(find.bySemanticsIdentifier('video_thumbnail_0'))
          .getSemanticsData();

      testWidgets(
        'announces a tile as a button, not an image, once its thumbnail '
        'loads',
        (tester) async {
          final semantics = tester.ensureSemantics();
          try {
            await pumpWithDecodedImages(
              tester,
              ProviderScope(
                overrides: _gridOverrides(mockTracker),
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: Scaffold(
                    body: ComposableVideoGrid(
                      videos: testVideos.take(2).toList(),
                      onVideoTap: (videos, index, _) {},
                    ),
                  ),
                ),
              ),
              images: thumbnails(),
            );

            expect(firstTile(tester).flagsCollection.isButton, isTrue);
            expect(firstTile(tester).flagsCollection.isImage, isFalse);
          } finally {
            semantics.dispose();
          }
        },
      );
    });

    group('subscribed-list videos', () {
      var cacheInitialized = false;

      Finder badgeFinder() => find.byWidgetPredicate(
        (widget) =>
            widget is DivineIcon && widget.icon == DivineIconName.images,
      );

      Widget buildGrid() {
        cacheInitialized = false;
        final cache = _MockSubscribedListVideoCache();
        when(() => cache.getListsForVideo(any())).thenReturn({'some-list'});
        return ProviderScope(
          overrides: _gridOverrides(
            mockTracker,
            subscribedListCacheOverride: subscribedListVideoCacheProvider
                .overrideWith((ref) {
                  cacheInitialized = true;
                  return cache;
                }),
          ),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: testVideos.take(2).toList(),
                onVideoTap: (videos, index, _) {},
              ),
            ),
          ),
        );
      }

      testWidgets('does not mark videos from subscribed lists with a badge', (
        tester,
      ) async {
        // A populated subscription cache must not add list icons to tiles.
        await tester.pumpWidget(buildGrid());
        await tester.pump();

        expect(find.byType(VideoThumbnailWidget), findsNWidgets(2));
        expect(badgeFinder(), findsNothing);
      });

      testWidgets('initializes the subscribed-list video cache', (
        tester,
      ) async {
        await tester.pumpWidget(buildGrid());
        await tester.pump();

        expect(find.byType(VideoThumbnailWidget), findsNWidgets(2));
        expect(cacheInitialized, isTrue);
      });
    });

    group('header slivers', () {
      testWidgets('keeps the header usable while checking for broken videos', (
        tester,
      ) async {
        final tracker = Completer<broken_tracker.BrokenVideoTracker>();
        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(
              mockTracker,
              trackerFuture: tracker.future,
            ),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ComposableVideoGrid(
                  videos: [testVideos.first],
                  headerSlivers: const [SliverToBoxAdapter(child: TextField())],
                  onVideoTap: (_, _, _) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final field = find.byType(TextField);
        expect(field, findsOneWidget);
        expect(find.byType(VideoThumbnailWidget), findsNothing);
        await tester.enterText(field, 'Draft label');

        tracker.complete(mockTracker);
        await tester.pump();
        await tester.pump();

        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
        expect(find.text('Draft label'), findsOneWidget);
        expect(
          tester
              .widget<EditableText>(find.byType(EditableText))
              .focusNode
              .hasFocus,
          isTrue,
        );
      });

      testWidgets('renders header slivers above the grid', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(mockTracker),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ComposableVideoGrid(
                  videos: testVideos.take(2).toList(),
                  headerSlivers: const [
                    SliverToBoxAdapter(child: Text('HEADER')),
                  ],
                  onVideoTap: (videos, index, _) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('HEADER'), findsOneWidget);
        expect(find.byType(GestureDetector), findsNWidgets(2));
      });

      testWidgets('keeps header slivers above the empty state', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(mockTracker),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ComposableVideoGrid(
                  videos: const [],
                  headerSlivers: const [
                    SliverToBoxAdapter(child: Text('HEADER')),
                  ],
                  onVideoTap: (videos, index, _) {},
                  emptyBuilder: () => const Text('EMPTY'),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('HEADER'), findsOneWidget);
        expect(find.text('EMPTY'), findsOneWidget);
      });
    });

    group('background panel', () {
      Widget buildGrid({
        List<VideoEvent> videos = const [],
        Color? backgroundColor,
        double? topOuterRadius,
        Widget Function()? emptyBuilder,
        List<Widget> headerSlivers = const [],
      }) {
        return ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: videos,
                backgroundColor: backgroundColor,
                topOuterRadius: topOuterRadius,
                emptyBuilder: emptyBuilder,
                headerSlivers: headerSlivers,
                onVideoTap: (videos, index, _) {},
              ),
            ),
          ),
        );
      }

      testWidgets('paints a rounded panel behind the grid and fills below it', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildGrid(
            videos: testVideos.take(2).toList(),
            backgroundColor: const Color(0xFF112233),
            topOuterRadius: 32,
          ),
        );
        await tester.pump();

        final panel = tester.widget<DecoratedSliver>(
          find.byType(DecoratedSliver),
        );
        final decoration = panel.decoration as BoxDecoration;
        expect(decoration.color, const Color(0xFF112233));
        expect(
          decoration.borderRadius,
          const BorderRadius.vertical(top: Radius.circular(32)),
        );
        // The panel continues to the bottom of the viewport when the grid
        // content is shorter than the screen.
        final filler = tester.widget<SliverFillRemaining>(
          find.byType(SliverFillRemaining),
        );
        expect((filler.child! as ColoredBox).color, const Color(0xFF112233));
      });

      testWidgets('defaults to no panel', (tester) async {
        await tester.pumpWidget(
          buildGrid(videos: testVideos.take(2).toList()),
        );
        await tester.pump();

        expect(find.byType(DecoratedSliver), findsNothing);
      });

      testWidgets('paints the panel behind the empty state', (tester) async {
        await tester.pumpWidget(
          buildGrid(
            backgroundColor: const Color(0xFF112233),
            topOuterRadius: 32,
            headerSlivers: const [SliverToBoxAdapter(child: Text('HEADER'))],
            emptyBuilder: () => const Text('EMPTY'),
          ),
        );
        await tester.pump();

        final box = tester.widget<DecoratedBox>(
          find
              .ancestor(
                of: find.text('EMPTY'),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final decoration = box.decoration as BoxDecoration;
        expect(decoration.color, const Color(0xFF112233));
        expect(
          decoration.borderRadius,
          const BorderRadius.vertical(top: Radius.circular(32)),
        );
      });
    });

    group('load-more footer', () {
      // Renders the grid path with no tiles (empty list + no emptyBuilder) so
      // the footer can be exercised without the video-tile Nostr/network chain.
      Widget buildGrid({
        required bool isLoadingMore,
        required bool hasMoreContent,
        Future<void> Function()? onLoadMore,
      }) {
        return ProviderScope(
          overrides: _gridOverrides(mockTracker),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ComposableVideoGrid(
                videos: const [],
                onVideoTap: (videos, index, _) {},
                isLoadingMore: isLoadingMore,
                hasMoreContent: hasMoreContent,
                onLoadMore: onLoadMore,
              ),
            ),
          ),
        );
      }

      testWidgets(
        'shows a centered $BrandedLoadingIndicator below the scrolling grid '
        'while loading more',
        (tester) async {
          await tester.pumpWidget(
            buildGrid(
              isLoadingMore: true,
              hasMoreContent: true,
              onLoadMore: () async {},
            ),
          );
          await tester.pump(); // resolve broken-tracker future

          expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
          // The footer is no longer a grid cell: the grid is a sliver scroll
          // view and the legacy box-scrolling GridView is gone.
          expect(find.byType(CustomScrollView), findsOneWidget);
          expect(find.byType(GridView), findsNothing);

          // Horizontally centered across the full scrollable width.
          final indicatorCenter = tester.getCenter(
            find.byType(BrandedLoadingIndicator),
          );
          final scrollViewCenter = tester.getCenter(
            find.byType(CustomScrollView),
          );
          expect(
            indicatorCenter.dx,
            moreOrLessEquals(scrollViewCenter.dx, epsilon: 1),
          );
        },
      );

      testWidgets('does not show the loading indicator when not loading more', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildGrid(
            isLoadingMore: false,
            hasMoreContent: true,
            onLoadMore: () async {},
          ),
        );
        await tester.pump();

        // Footer slot exists (more content available) but stays empty until
        // a load actually starts.
        expect(find.byType(BrandedLoadingIndicator), findsNothing);
      });

      testWidgets('omits the loading indicator when there is no more content', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildGrid(isLoadingMore: false, hasMoreContent: false),
        );
        await tester.pump();

        expect(find.byType(BrandedLoadingIndicator), findsNothing);
      });
    });

    group('fillViewport', () {
      testWidgets(
        'loads the next page when thumbnails shrink a full grid',
        // Semantics would ask for the next frame and hide a missing request.
        semanticsEnabled: false,
        (tester) async {
          tester.view
            ..devicePixelRatio = 1
            ..physicalSize = const Size(390, 844);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          var requests = 0;
          await tester.pumpWidget(
            ProviderScope(
              overrides: _gridOverrides(mockTracker),
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: ComposableVideoGrid(
                    videos: [
                      for (var i = 0; i < 6; i++)
                        testVideos.first.copyWith(id: 'video-$i'),
                    ],
                    useMasonryLayout: true,
                    onVideoTap: (_, _, _) {},
                    hasMoreContent: true,
                    fillViewport: true,
                    onLoadMore: () async => requests++,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(requests, isZero);

          // Without known dimensions a tile starts tall, then takes the shape
          // of its picture.
          for (final image in tester.widgetList<VineCachedImage>(
            find.byType(VineCachedImage),
          )) {
            image.onImageDimensionsResolved!(480, 480);
          }
          await tester.pumpAndSettle();

          expect(requests, equals(1));
        },
      );
    });

    group('owner action affordance', () {
      const otherPubkey =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

      VideoEvent videoBy(String pubkey) => VideoEvent(
        id: 'video-by-$pubkey',
        pubkey: pubkey,
        content: 'A video',
        title: 'A video',
        authorName: 'Creator',
        videoUrl: 'https://example.com/v.mp4',
        thumbnailUrl: 'https://example.com/v.jpg',
        duration: 5,
        createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
        timestamp: DateTime(2026),
      );

      Future<void> pumpGridFor(
        WidgetTester tester, {
        required VideoEvent video,
        required String nostrClientPubkey,
        String? authServicePubkey,
        Set<String>? selectedVideoIds,
      }) async {
        final mockNostr = createMockNostrService();
        when(() => mockNostr.publicKey).thenReturn(nostrClientPubkey);
        final mockAuth = createMockAuthService();
        when(() => mockAuth.currentPublicKeyHex).thenReturn(authServicePubkey);
        final signedIn = authServicePubkey != null;
        when(() => mockAuth.authState).thenReturn(
          signedIn ? AuthState.authenticated : AuthState.unauthenticated,
        );
        when(() => mockAuth.isAuthenticated).thenReturn(signedIn);

        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(
              mockTracker,
              nostrService: mockNostr,
              authService: mockAuth,
              session: signedIn
                  ? NostrSessionReadiness.identityKnown(
                      pubkey: authServicePubkey,
                    )
                  : const NostrSessionReadiness.signedOut(),
            ),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ComposableVideoGrid(
                  videos: [video],
                  selectedVideoIds: selectedVideoIds,
                  onVideoTap: (videos, index, _) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();
      }

      SemanticsNode tileNode(WidgetTester tester) {
        final l10n = lookupAppLocalizations(const Locale('en'));
        return tester.getSemantics(
          find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1)),
        );
      }

      testWidgets(
        'does not advertise a long-press action on a video the viewer '
        'does not own',
        (tester) async {
          final handle = tester.ensureSemantics();

          await pumpGridFor(
            tester,
            video: videoBy(otherPubkey),
            nostrClientPubkey: _ownPubkey,
            authServicePubkey: _ownPubkey,
          );

          expect(
            tileNode(
              tester,
            ).getSemanticsData().hasAction(SemanticsAction.longPress),
            isFalse,
            reason:
                'Advertising a long-press on a video the viewer does not own '
                'invites assistive-tech users to perform an action that '
                'silently does nothing.',
          );
          handle.dispose();
        },
      );

      testWidgets(
        'resolves current ownership when the broken tracker finishes loading',
        (tester) async {
          final handle = tester.ensureSemantics();
          try {
            final tracker = Completer<broken_tracker.BrokenVideoTracker>();
            final auth = createMockAuthService();
            when(() => auth.currentPublicKeyHex).thenReturn(null);
            when(() => auth.authState).thenReturn(AuthState.unauthenticated);
            when(() => auth.isAuthenticated).thenReturn(false);
            await tester.pumpWidget(
              ProviderScope(
                overrides: _gridOverrides(
                  mockTracker,
                  authService: auth,
                  session: _ownSession,
                  trackerFuture: tracker.future,
                ),
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: Scaffold(
                    body: ComposableVideoGrid(
                      videos: [videoBy(_ownPubkey)],
                      onVideoTap: (_, _, _) {},
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();
            when(() => auth.currentPublicKeyHex).thenReturn(_ownPubkey);
            when(() => auth.authState).thenReturn(AuthState.authenticated);
            when(() => auth.isAuthenticated).thenReturn(true);
            tracker.complete(mockTracker);
            await tester.pumpAndSettle();
            expect(
              tileNode(
                tester,
              ).getSemanticsData().hasAction(SemanticsAction.longPress),
              isTrue,
            );
          } finally {
            handle.dispose();
          }
        },
      );

      testWidgets('labels the owner long-press action with the options hint', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final l10n = lookupAppLocalizations(const Locale('en'));

        await pumpGridFor(
          tester,
          video: videoBy(_ownPubkey),
          nostrClientPubkey: _ownPubkey,
          authServicePubkey: _ownPubkey,
        );

        expect(
          tileNode(
            tester,
          ).getSemanticsData().hasAction(SemanticsAction.longPress),
          isTrue,
        );
        expect(
          tileNode(tester),
          isSemantics(onLongPressHint: l10n.videoGridOptionsTitle),
          reason:
              'Without a hint, assistive tech announces that a long-press '
              'exists but cannot say what it does.',
        );
        handle.dispose();
      });

      testWidgets(
        'opens the owner sheet when the Nostr client public-key cache is '
        'still empty but the session knows the owner',
        (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));

          // NostrClient.publicKey is a plain cache read that starts empty and
          // notifies nobody when it fills (#6813, #8321), so ownership must
          // not depend on it.
          await pumpGridFor(
            tester,
            video: videoBy(_ownPubkey),
            nostrClientPubkey: '',
            authServicePubkey: _ownPubkey,
          );

          await tester.longPress(
            find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1)),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.videoGridDeleteVideo),
            findsOneWidget,
            reason:
                'The signed-in owner must keep the edit/delete affordance even '
                'while the Nostr client key cache is empty.',
          );
        },
      );

      testWidgets(
        'shows the owner actions once the session knows the signed-in account',
        (tester) async {
          final handle = tester.ensureSemantics();
          try {
            final mockNostr = createMockNostrService();
            // The client's key cache is still '' (#8321).
            when(() => mockNostr.publicKey).thenReturn('');
            await tester.pumpWidget(
              ProviderScope(
                overrides: _gridOverrides(
                  mockTracker,
                  nostrService: mockNostr,
                  authService: createMockAuthService(
                    authState: AuthState.authenticated,
                  ),
                ),
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: Scaffold(
                    body: ComposableVideoGrid(
                      videos: [videoBy(_ownPubkey)],
                      onVideoTap: (_, _, _) {},
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();
            expect(
              tileNode(
                tester,
              ).getSemanticsData().hasAction(SemanticsAction.longPress),
              isFalse,
            );

            ProviderScope.containerOf(
              tester.element(find.byType(ComposableVideoGrid)),
            ).read(nostrSessionProvider.notifier).update(_ownSession);
            await tester.pump();

            expect(
              tileNode(
                tester,
              ).getSemanticsData().hasAction(SemanticsAction.longPress),
              isTrue,
            );
          } finally {
            handle.dispose();
          }
        },
      );

      testWidgets('advertises no long-press action when signed out', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();

        await pumpGridFor(
          tester,
          video: videoBy(_ownPubkey),
          // Client replacement is queued during sign-out, so the old client
          // can still expose its cached key for a rebuild. Auth state must win.
          nostrClientPubkey: _ownPubkey,
        );

        expect(
          tileNode(
            tester,
          ).getSemanticsData().hasAction(SemanticsAction.longPress),
          isFalse,
        );
        handle.dispose();
      });

      testWidgets(
        'lets a screen reader open an owned tile from its labelled node',
        (tester) async {
          final handle = tester.ensureSemantics();
          try {
            await pumpGridFor(
              tester,
              video: videoBy(_ownPubkey),
              nostrClientPubkey: _ownPubkey,
              authServicePubkey: _ownPubkey,
            );

            final node = tileNode(tester);
            expect(
              node.getSemanticsData().hasAction(SemanticsAction.tap),
              isTrue,
              reason:
                  'The labelled button must open the video; a tap action on an '
                  'unlabelled twin node is announced as a second, nameless '
                  'control.',
            );
            expect(
              countSemanticsNodesWithAction(node, SemanticsAction.tap),
              equals(1),
            );
          } finally {
            handle.dispose();
          }
        },
      );

      for (final selected in [true, false]) {
        testWidgets(
          'advertises no long-press action in selection mode when an owned '
          'video is ${selected ? 'selected' : 'unselected'}',
          (tester) async {
            final handle = tester.ensureSemantics();
            try {
              final video = videoBy(_ownPubkey);
              await pumpGridFor(
                tester,
                video: video,
                nostrClientPubkey: _ownPubkey,
                authServicePubkey: _ownPubkey,
                selectedVideoIds: selected ? {video.id} : <String>{},
              );

              expect(
                tileNode(tester),
                isSemantics(isSelected: selected, hasLongPressAction: false),
              );
            } finally {
              handle.dispose();
            }
          },
        );
      }
    });

    group('revealedVideo', () {
      late ValueNotifier<VideoEvent?> revealed;

      List<VideoEvent> manyVideos() => [
        for (var index = 0; index < 80; index++)
          VideoEvent(
            id: 'many-$index',
            pubkey: _ownPubkey,
            content: '',
            title: 'Clip $index',
            videoUrl: 'https://example.com/$index.mp4',
            createdAt: 1767225600,
            timestamp: DateTime.utc(2026),
          ),
      ];

      setUp(() => revealed = ValueNotifier(null));
      tearDown(() => revealed.dispose());

      Future<ScrollPosition> pumpGrid(
        WidgetTester tester,
        List<VideoEvent> videos,
      ) async {
        setTestWindowSize(tester, 402, height: 874);
        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(mockTracker),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ComposableVideoGrid(
                  videos: videos,
                  revealedVideo: revealed,
                  onVideoTap: (videos, index, _) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        return tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
      }

      void expectInFullView(WidgetTester tester, String title) {
        final tile = tester.getRect(find.text(title));
        expect(tile.top, greaterThanOrEqualTo(0));
        expect(tile.bottom, lessThanOrEqualTo(874));
      }

      testWidgets('scrolls down to a tile far below, then back up', (
        tester,
      ) async {
        final videos = manyVideos();
        final position = await pumpGrid(tester, videos);
        expect(find.text('Clip 70', skipOffstage: false), findsNothing);

        revealed.value = videos[70];
        await tester.pumpAndSettle();
        expectInFullView(tester, 'Clip 70');
        final below = position.pixels;
        expect(below, greaterThan(0));

        revealed.value = videos[2];
        await tester.pumpAndSettle();
        expectInFullView(tester, 'Clip 2');
        expect(position.pixels, lessThan(below));
      });

      testWidgets('leaves a tile already in full view where it is', (
        tester,
      ) async {
        final videos = manyVideos();
        final position = await pumpGrid(tester, videos);
        position.jumpTo(600);
        await tester.pump();
        final visible = videos.indexWhere((video) {
          final title = find.text(video.title!);
          if (title.evaluate().isEmpty) return false;
          final top = tester.getRect(title).top;
          return top > 350 && top < 700;
        });
        expect(visible, greaterThan(0));

        revealed.value = videos[visible];
        await tester.pumpAndSettle();

        expect(position.pixels, 600);
      });

      testWidgets('shows the last video again on release when the list grew '
          'above it', (tester) async {
        final videos = manyVideos();
        await pumpGrid(tester, videos.sublist(40));
        revealed.value = videos[60];
        await tester.pumpAndSettle();
        expectInFullView(tester, 'Clip 60');

        await pumpGrid(tester, videos);
        await tester.pumpAndSettle();
        expect(find.text('Clip 60').hitTestable(), findsNothing);

        revealed.value = null;
        await tester.pumpAndSettle();
        expectInFullView(tester, 'Clip 60');
      });

      testWidgets('stays put for a video it does not hold', (tester) async {
        final videos = manyVideos();
        final position = await pumpGrid(tester, videos.sublist(0, 60));
        position.jumpTo(600);
        await tester.pump();

        revealed.value = videos[70];
        await tester.pumpAndSettle();

        expect(position.pixels, 600);
      });
    });

    group('disposal', () {
      late _CubitObserver observer;

      setUp(() {
        final originalObserver = Bloc.observer;
        observer = _CubitObserver();
        Bloc.observer = observer;
        addTearDown(() => Bloc.observer = originalObserver);
      });

      Future<void> pumpGrid(WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: _gridOverrides(mockTracker),
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ComposableVideoGrid(
                  videos: const [],
                  onVideoTap: (videos, index, _) {},
                  emptyBuilder: () => const Text('No videos available'),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
      }

      testWidgets('closes the $OwnerVideoActionsCubit', (tester) async {
        await pumpGrid(tester);
        final cubit = observer.created.single;
        expect(cubit.isClosed, isFalse);

        await tester.pumpWidget(const SizedBox.shrink());

        expect(cubit.isClosed, isTrue);
      });

      testWidgets('reports a failing cubit close instead of leaking it', (
        tester,
      ) async {
        final originalReporter = detachedFailureReporter;
        final reporter = _RecordingCrashReporter();
        detachedFailureReporter = reporter;
        addTearDown(() => detachedFailureReporter = originalReporter);
        observer.failOnClose = true;
        await pumpGrid(tester);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(reporter.recordedErrors, hasLength(1));
        expect(reporter.reasons.single, contains('ComposableVideoGrid'));
      });
    });
  });
}
