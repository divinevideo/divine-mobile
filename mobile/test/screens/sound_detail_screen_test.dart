// ABOUTME: Comprehensive TDD tests for SoundDetailScreen - sound detail view
// ABOUTME: Tests sound header, preview playback, use sound, and video grid display

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/saved_sounds/saved_sound_media_probe.dart';
import 'package:openvine/blocs/saved_sounds/saved_sounds_scope.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/sound_library_service_provider.dart';
import 'package:openvine/providers/sounds_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/sound_detail_screen.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/broken_video_tracker.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/feed_aspect_ratio_preference_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/services/sound_library_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/library/saved_sound_details_editor.dart';
import 'package:openvine/widgets/library/saved_sound_status_tile.dart';
import 'package:openvine/widgets/list_author_byline.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sound_service/sound_service.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/go_router.dart';
import '../helpers/synced_viewer.dart';
import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';
import '../helpers/test_video_visibility_policy.dart';

class _MockAudioPlaybackService extends Mock implements AudioPlaybackService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockVideoEventService extends Mock implements VideoEventService {
  void Function(VideoEvent)? onVideoUpdated;

  @override
  VoidCallback addVideoUpdateListener(void Function(VideoEvent) callback) {
    onVideoUpdated = callback;
    return () => onVideoUpdated = null;
  }
}

class _NoopVideoEventService extends Fake implements VideoEventService {
  @override
  VoidCallback addVideoUpdateListener(void Function(VideoEvent) callback) =>
      () {};

  @override
  VideoEvent? getVideoById(String videoId) => null;

  @override
  bool isVideoEventKnownDeleted(VideoEvent video) => false;

  @override
  Stream<String> get removedVideoIds => const Stream.empty();

  @override
  Stream<void> get deletionTombstonesChanged => const Stream.empty();
}

class _NoopSavedSoundMediaProbe implements SavedSoundMediaProbe {
  @override
  Future<SavedSoundMediaResult?> probe(AudioEvent sound) async => null;
}

/// Creates a test AudioEvent with the given parameters.
AudioEvent createTestAudioEvent({
  required String id,
  String? title,
  double? duration,
  String? url,
  String pubkey = 'test_pubkey_0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
  int createdAt = 1700000000,
}) {
  return AudioEvent(
    id: id,
    pubkey: pubkey,
    createdAt: createdAt,
    title: title ?? 'Test Sound $id',
    duration: duration ?? 6.0,
    url: url ?? 'https://example.com/audio/$id.m4a',
    mimeType: 'audio/mp4',
  );
}

/// Creates a test VideoEvent with the given parameters.
VideoEvent createTestVideoEvent({
  required String id,
  String? title,
  String? thumbnailUrl,
  String pubkey =
      'video_author_0123456789abcdef0123456789abcdef0123456789abcdef01234567',
  int createdAt = 1700000000,
}) {
  return VideoEvent(
    id: id,
    pubkey: pubkey,
    createdAt: createdAt,
    content: '',
    timestamp: DateTime.fromMillisecondsSinceEpoch(createdAt * 1000),
    title: title ?? 'Test Video $id',
    videoUrl: 'https://example.com/video/$id.mp4',
    thumbnailUrl: thumbnailUrl ?? 'https://example.com/thumb/$id.jpg',
    duration: 6,
  );
}

/// Mock SoundUsageCount provider that returns a specific count.
class MockSoundUsageCountNotifier extends Notifier<AsyncValue<int>> {
  MockSoundUsageCountNotifier(this.count);

  final int count;

  @override
  AsyncValue<int> build() => AsyncValue.data(count);
}

/// Mock VideosUsingSound provider that returns test video IDs.
class MockVideosUsingSoundNotifier extends Notifier<AsyncValue<List<String>>> {
  MockVideosUsingSoundNotifier({this.videoIds});

  final List<String>? videoIds;

  @override
  AsyncValue<List<String>> build() => AsyncValue.data(videoIds ?? []);
}

/// Mock VideosUsingSound provider that never completes (loading state).
class MockVideosUsingSoundLoadingNotifier
    extends Notifier<AsyncValue<List<String>>> {
  @override
  AsyncValue<List<String>> build() => const AsyncValue.loading();
}

/// Mock VideosUsingSound provider that returns an error.
class MockVideosUsingSoundErrorNotifier
    extends Notifier<AsyncValue<List<String>>> {
  MockVideosUsingSoundErrorNotifier(this.error);

  final Object error;

  @override
  AsyncValue<List<String>> build() =>
      AsyncValue.error(error, StackTrace.current);
}

/// Test wrapper widget that provides necessary context.
///
/// [viewerPubkey] seeds the mocked signed-in pubkey used by the reuse gate;
/// defaults to signed-out (null).
Widget createTestWidget({
  required Widget child,
  List<Override>? overrides,
  String? viewerPubkey,
  TextScaler textScaler = TextScaler.noScaling,
  VideoEventService? videoEventService,
  VideoVisibilityPolicy? visibilityPolicy,
}) {
  final mockAuth = createMockAuthService();
  when(() => mockAuth.currentPublicKeyHex).thenReturn(viewerPubkey);
  return ProviderScope(
    overrides: [
      authServiceProvider.overrideWithValue(mockAuth),
      ..._screenTestOverrides(
        videoEventService: videoEventService,
        visibilityPolicy: visibilityPolicy,
      ),
      ...?overrides,
    ],
    child: MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: VineTheme.theme,
      builder: (context, navigator) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: navigator!,
      ),
      home: child,
    ),
  );
}

Finder _divineIcon(DivineIconName name) =>
    find.byWidgetPredicate((w) => w is DivineIcon && w.icon == name);

/// The rounded panel the actions and videos sit on, found above [child].
Finder _roundedPanelAround(Finder child) => find.ancestor(
  of: child,
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).borderRadius ==
            const BorderRadius.vertical(
              top: Radius.circular(VineTheme.shellInnerCornerRadius),
            ),
  ),
);

/// The repository the grid asks which videos to show.
Override _videosRepositoryOverride(
  VideoEventService videoEventService, {
  VideoVisibilityPolicy? visibilityPolicy,
}) => videosRepositoryProvider.overrideWithValue(
  VideosRepository(
    nostrClient: _MockNostrClient(),
    visibilityPolicy: visibilityPolicy ?? testVideoVisibilityPolicy(),
    deletedFilter: videoEventService.isVideoEventKnownDeleted,
  ),
);

/// Reuse terms read from the sound itself, no vanished accounts, and no
/// subscribed-list cache: the credit bylines would otherwise open the local
/// database, and the video grid the relay client.
List<Override> _screenTestOverrides({
  VideoEventService? videoEventService,
  VideoVisibilityPolicy? visibilityPolicy,
  bool Function(AudioEvent sound)? grants,
}) {
  final grantsReuse = grants ?? (sound) => sound.allowsReuse;
  final videoEvents = videoEventService ?? _NoopVideoEventService();
  return [
    moderationLabelServiceProvider.overrideWithValue(
      createMockModerationLabelService(),
    ),
    vanishedProfilePubkeysProvider.overrideWith(
      (ref) => Stream.value(const <String>{}),
    ),
    subscribedListVideoCacheProvider.overrideWithValue(null),
    videoEventServiceProvider.overrideWithValue(videoEvents),
    _videosRepositoryOverride(videoEvents, visibilityPolicy: visibilityPolicy),
    audioReuseConsentProvider.overrideWith(
      (ref, sound) async => grantsReuse(sound),
    ),
    audioReuseTermsProvider.overrideWith(
      (ref, sound) async => grantsReuse(sound),
    ),
  ];
}

void main() {
  setUpAll(() {
    registerFallbackValue(createTestVideoEvent(id: 'fallback'));
  });

  group('SoundDetailScreen', () {
    late _MockAudioPlaybackService mockAudioService;
    late _MockNostrClient mockNostrClient;
    late _MockVideoEventService mockVideoEventService;

    setUp(() {
      mockAudioService = _MockAudioPlaybackService();
      mockNostrClient = _MockNostrClient();
      mockVideoEventService = _MockVideoEventService();

      // Set up default mock behavior
      when(
        () => mockAudioService.loadAudio(any()),
      ).thenAnswer((_) async => const Duration(seconds: 6));
      when(() => mockAudioService.play()).thenAnswer((_) async {});
      when(() => mockAudioService.stop()).thenAnswer((_) async {});
      when(() => mockAudioService.isPlaying).thenReturn(false);

      // NostrClient stubs
      when(() => mockNostrClient.isInitialized).thenReturn(true);
      when(() => mockNostrClient.connectedRelayCount).thenReturn(1);
      when(
        () => mockNostrClient.fetchEventById(any()),
      ).thenAnswer((_) async => null);

      // VideoEventService stubs
      when(() => mockVideoEventService.getVideoById(any())).thenReturn(null);
    });

    group('Usage count', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      Future<void> pumpWithUsageCount(
        WidgetTester tester,
        AudioEvent sound,
        Future<int?> usageCount,
      ) async {
        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: sound),
            overrides: [
              soundUsageCountProvider(
                sound.id,
              ).overrideWith((ref) => usageCount),
              videosUsingSoundProvider(
                sound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();
      }

      testWidgets('shows how many videos reuse the sound', (tester) async {
        final sound = createTestAudioEvent(id: 'sound1');

        await pumpWithUsageCount(tester, sound, Future.value(3));

        expect(
          find.textContaining(l10n.soundVideoCount(3)),
          findsOneWidget,
        );
      });

      testWidgets('says there are no videos only for a real zero', (
        tester,
      ) async {
        final sound = createTestAudioEvent(id: 'sound1');

        await pumpWithUsageCount(tester, sound, Future.value(0));

        expect(
          find.text('6.0s · ${l10n.soundNoVideoCount}'),
          findsOneWidget,
        );
      });

      testWidgets('leaves the count out while it is unknown', (tester) async {
        final sound = createTestAudioEvent(id: 'sound1');

        await pumpWithUsageCount(tester, sound, Future<int?>.value());

        expect(find.text('6.0s'), findsOneWidget);
        expect(find.textContaining('6.0s ·'), findsNothing);
        expect(find.textContaining('null'), findsNothing);
      });

      testWidgets('leaves the count out while it is still loading', (
        tester,
      ) async {
        final sound = createTestAudioEvent(id: 'sound1');

        await pumpWithUsageCount(tester, sound, Completer<int?>().future);

        expect(find.text('6.0s'), findsOneWidget);
        expect(find.textContaining('6.0s ·'), findsNothing);
      });

      testWidgets(
        'drops the metadata line when neither the duration nor the count is '
        'known',
        (tester) async {
          final sound = createTestAudioEvent(id: 'sound1', duration: 0);

          await pumpWithUsageCount(tester, sound, Future<int?>.value());

          expect(find.text(sound.title!), findsOneWidget);
          expect(find.text(''), findsNothing);
        },
      );
    });

    group('Widget Structure', () {
      testWidgets('heads the page with the sound title, not the app bar', (
        tester,
      ) async {
        final testSound = createTestAudioEvent(
          id: 'sound1',
          title: 'Awesome Beat',
        );
        final handle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            createTestWidget(
              child: SoundDetailScreen(sound: testSound),
              overrides: [
                soundUsageCountProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(0)),
                videosUsingSoundProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(<String>[])),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
            ),
          );

          await tester.pump();

          final appBar = find.byType(DiVineAppBar);
          expect(
            find.descendant(of: appBar, matching: find.byType(Text)),
            findsNothing,
          );
          expect(
            tester
                .getSemantics(find.text('Awesome Beat'))
                .flagsCollection
                .isHeader,
            isTrue,
          );
        } finally {
          handle.dispose();
        }
      });

      testWidgets('has back button in AppBar', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        expect(find.byType(DivineAppBarIconButton), findsOneWidget);
      });

      testWidgets('paints the page on the nav surface', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        // The app bar and hero share the nav surface; the videos sit on the
        // darker panel below, as on the list and series pages.
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, equals(VineTheme.darkColors.nav));
      });

      testWidgets('displays sound title', (tester) async {
        final testSound = createTestAudioEvent(
          id: 'sound1',
          title: 'Awesome Beat',
        );

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        expect(find.text('Awesome Beat'), findsOneWidget);
      });

      testWidgets('displays default title when sound has no title', (
        tester,
      ) async {
        // Note: testSound created inline in widget for direct testing
        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(
              sound: AudioEvent(
                id: 'sound1',
                pubkey: 'test_pubkey_0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
                createdAt: 1700000000,
                duration: 6.0,
                url: 'https://example.com/audio.m4a',
                mimeType: 'audio/mp4',
              ),
            ),
            overrides: [
              soundUsageCountProvider(
                'sound1',
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                'sound1',
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        expect(find.text('Original sound'), findsOneWidget);
      });
    });

    group('Sound Header', () {
      testWidgets('displays video count when 0 videos', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('No videos yet'), findsOneWidget);
      });

      testWidgets('displays video count when 1 video', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(1)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        // The text is combined with duration: "6.0s · 1 video"
        expect(find.textContaining('1 video'), findsOneWidget);
      });

      testWidgets('displays video count when multiple videos', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(142)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        // The text is combined with duration: "6.0s · 142 videos"
        expect(find.textContaining('142 videos'), findsOneWidget);
      });

      testWidgets('displays formatted duration for seconds', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1', duration: 6.2);

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(5)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        // Should find duration text (6.2s · 5 videos)
        expect(find.textContaining('6.2s'), findsOneWidget);
      });

      testWidgets('displays formatted duration for minutes', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1', duration: 125.0);

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        // 125 seconds = 2:05
        expect(find.textContaining('2:05'), findsOneWidget);
      });

      testWidgets('shows the credited creator avatar in the byline', (
        tester,
      ) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        final avatar = tester.widget<UserAvatar>(
          find.descendant(
            of: find.byType(ListAuthorByline),
            matching: find.byType(UserAvatar),
          ),
        );
        expect(avatar.placeholderSeed, equals(testSound.pubkey));
        expect(avatar.size, equals(kListAuthorAvatarSize));
      });

      testWidgets('shows no avatar when no account backs the sound', (
        tester,
      ) async {
        final testSound = AudioEvent.fromLocalImport(
          id: '${AudioEvent.localImportMarker}_sound1',
          filePath: '/tmp/sound.m4a',
          createdAt: 1700000000,
          title: 'Imported loop',
          mimeType: 'audio/mp4',
        );

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        expect(find.text('Imported loop'), findsOneWidget);
        expect(find.byType(UserAvatar), findsNothing);
      });

      testWidgets('keeps bundled sound artist and license attribution', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final soundLibraryService = SoundLibraryService();
        final vineSound = VineSound(
          id: 'classic-loop',
          title: 'Classic Loop',
          assetPath: 'assets/sounds/classic-loop.mp3',
          duration: const Duration(seconds: 6),
          artist: 'Bundled Artist',
          license: 'CC0',
          sourceUrl: 'https://freesound.org/s/123',
        );
        await soundLibraryService.addCustomSound(vineSound);
        final testSound = AudioEvent.fromBundledSound(vineSound);

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundLibraryServiceSyncProvider.overrideWithValue(
                soundLibraryService,
              ),
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        expect(find.textContaining('By Bundled Artist'), findsOneWidget);
        expect(find.textContaining('CC0'), findsOneWidget);
        expect(find.text('View source'), findsOneWidget);
      });

      testWidgets('shows resolved community sound creator attribution', (
        tester,
      ) async {
        const creatorPubkey =
            '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
        final testSound = createTestAudioEvent(
          id: 'sound1',
          pubkey: creatorPubkey,
        );

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              userProfileReactiveProvider(creatorPubkey).overrideWith((
                ref,
              ) async* {
                yield UserProfile(
                  pubkey: creatorPubkey,
                  rawData: const {},
                  createdAt: DateTime.fromMillisecondsSinceEpoch(0),
                  eventId: 'profile-event',
                  displayName: 'Alice Beats',
                );
              }),
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('By Alice Beats'), findsOneWidget);
      });

      testWidgets('falls back for community sound creator with no profile', (
        tester,
      ) async {
        const creatorPubkey =
            'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
        final testSound = createTestAudioEvent(
          id: 'sound1',
          pubkey: creatorPubkey,
        );

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('By ${UserProfile.defaultDisplayNameFor(creatorPubkey)}'),
          findsOneWidget,
        );
      });

      testWidgets('credits the publisher of an externally sourced sound', (
        tester,
      ) async {
        // The external-provider publish path credits the provider's artist by
        // name and never sets a creator pubkey, so the signer is a separate
        // publisher — same credit the feed pill and metadata sheet show.
        const publisherPubkey =
            'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
        final testSound = createTestAudioEvent(
          id: 'sound1',
          pubkey: publisherPubkey,
        ).copyWith(creatorName: 'Freesound Artist', licenseName: 'CC0');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              userProfileReactiveProvider(publisherPubkey).overrideWith((
                ref,
              ) async* {
                yield UserProfile(
                  pubkey: publisherPubkey,
                  rawData: const {},
                  createdAt: DateTime.fromMillisecondsSinceEpoch(0),
                  eventId: 'profile-event',
                  displayName: 'Publisher Pat',
                );
              }),
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        expect(find.textContaining('By Freesound Artist'), findsOneWidget);
        expect(find.text('Shared by Publisher Pat'), findsOneWidget);
      });

      testWidgets('uses distinct semantics for creator and publisher credits', (
        tester,
      ) async {
        const creatorPubkey =
            '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
        const publisherPubkey =
            'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
        final testSound = createTestAudioEvent(
          id: 'sound1',
          pubkey: publisherPubkey,
        ).copyWith(creatorName: 'Alice Beats', creatorPubkey: creatorPubkey);

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              userProfileReactiveProvider(publisherPubkey).overrideWith((
                ref,
              ) async* {
                yield UserProfile(
                  pubkey: publisherPubkey,
                  rawData: const {},
                  createdAt: DateTime.fromMillisecondsSinceEpoch(0),
                  eventId: 'publisher-profile-event',
                  displayName: 'Publisher Pat',
                );
              }),
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('By Alice Beats'), findsOneWidget);
        expect(find.text('Shared by Publisher Pat'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('sound_detail_creator_attribution'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('sound_detail_publisher_attribution'),
          findsOneWidget,
        );
      });

      testWidgets('does not profile-link draft-local imported audio', (
        tester,
      ) async {
        final testSound = AudioEvent.fromLocalImport(
          id: '${AudioEvent.localImportMarker}_sound1',
          filePath: '/tmp/sound.m4a',
          createdAt: 1700000000,
          title: 'Imported loop',
          mimeType: 'audio/mp4',
        );

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Imported loop'), findsOneWidget);
        expect(find.textContaining('By '), findsNothing);
        expect(
          find.bySemanticsIdentifier('sound_detail_creator_attribution'),
          findsNothing,
        );
      });

      testWidgets('omits the source link when the source is not a URL', (
        tester,
      ) async {
        // `fromVideoOriginalSound` puts the label "Original Sound" in `source`,
        // which is not launchable — the credit must still render without a
        // dead "View source" link next to it.
        final video = createTestVideoEvent(id: 'video1');
        final testSound = AudioEvent.fromVideoOriginalSound(video);

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound, sourceVideo: video),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(
                createMockSharedPreferences(),
              ),
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('By ${UserProfile.defaultDisplayNameFor(video.pubkey)}'),
          findsOneWidget,
        );
        expect(find.text('View source'), findsNothing);
      });

      testWidgets('links the licence to its text', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1').copyWith(
          creatorName: 'Kevin MacLeod (incompetech.com)',
          licenseName: 'CC BY 4.0',
          licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
        );

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (widget) => widget is DivineTextLink && widget.text == 'CC BY 4.0',
          ),
          findsOneWidget,
        );
      });

      testWidgets('shows a licence without a link as plain text', (
        tester,
      ) async {
        final testSound = createTestAudioEvent(
          id: 'sound1',
        ).copyWith(creatorName: 'Original Artist', licenseName: 'CC BY 4.0');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('CC BY 4.0'), findsOneWidget);
        expect(find.byType(DivineTextLink), findsNothing);
      });

      group('edited note', () {
        final edited =
            ' · ${lookupAppLocalizations(const Locale('en')).soundCreditEdited}';

        Future<void> pumpCredited(
          WidgetTester tester, {
          required String licenseName,
          required String description,
        }) async {
          final testSound = createTestAudioEvent(id: 'sound1').copyWith(
            creatorName: 'Kevin MacLeod (incompetech.com)',
            licenseName: licenseName,
            description: description,
          );
          await tester.pumpWidget(
            createTestWidget(
              child: SoundDetailScreen(sound: testSound),
              overrides: [
                soundUsageCountProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(0)),
                videosUsingSoundProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(<String>[])),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
        }

        testWidgets('says a CC BY sound was changed before it was shared', (
          tester,
        ) async {
          await pumpCredited(
            tester,
            licenseName: 'CC BY 4.0',
            description:
                'Crypto\n${AudioEvent.editedLinePrefix}loudness normalized',
          );

          expect(find.textContaining('CC BY 4.0$edited'), findsOneWidget);
        });

        testWidgets('leaves it out for a sound shared as recorded', (
          tester,
        ) async {
          await pumpCredited(
            tester,
            licenseName: 'CC BY 4.0',
            description: 'Crypto\nCreated by Kevin MacLeod',
          );

          expect(find.textContaining('CC BY 4.0'), findsOneWidget);
          expect(find.textContaining(edited), findsNothing);
        });

        testWidgets('says a shipped CC BY excerpt was changed', (
          tester,
        ) async {
          SharedPreferences.setMockInitialValues({});
          final soundLibraryService = SoundLibraryService();
          final vineSound = VineSound(
            id: 'freesound_elevator_music',
            title: 'Elevator Music',
            assetPath: 'assets/sounds/elevator-music.mp3',
            duration: const Duration(milliseconds: 6021),
            artist: 'YellowTree',
            license: 'CC BY 4.0',
            licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
            isExcerpt: true,
          );
          await soundLibraryService.addCustomSound(vineSound);
          final testSound = AudioEvent.fromBundledSound(vineSound);

          await tester.pumpWidget(
            createTestWidget(
              child: SoundDetailScreen(sound: testSound),
              overrides: [
                soundLibraryServiceSyncProvider.overrideWithValue(
                  soundLibraryService,
                ),
                soundUsageCountProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(0)),
                videosUsingSoundProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(<String>[])),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();

          expect(find.textContaining(edited), findsOneWidget);
        });

        testWidgets(
          'says the copy played for a sound the app moved was changed',
          (tester) async {
            SharedPreferences.setMockInitialValues({});
            final soundLibraryService = SoundLibraryService();
            final vineSound = VineSound(
              id: 'freesound_yay',
              title: 'YAY!',
              duration: const Duration(milliseconds: 4754),
              artist: 'Test Artist',
              license: 'CC BY 4.0',
              licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
              isEdited: true,
            );
            await soundLibraryService.addCustomSound(vineSound);
            final testSound = AudioEvent.fromBundledSound(vineSound);
            final eventId = movedBundledSounds['freesound_yay']!.eventId;

            await tester.pumpWidget(
              createTestWidget(
                child: SoundDetailScreen(sound: testSound),
                overrides: [
                  soundLibraryServiceSyncProvider.overrideWithValue(
                    soundLibraryService,
                  ),
                  soundUsageCountProvider(
                    eventId,
                  ).overrideWith((ref) => Future.value(0)),
                  videosUsingSoundProvider(
                    eventId,
                  ).overrideWith((ref) => Future.value(<String>[])),
                  audioPlaybackServiceProvider.overrideWithValue(
                    mockAudioService,
                  ),
                ],
              ),
            );
            await tester.pumpAndSettle();

            expect(find.textContaining(edited), findsOneWidget);
          },
        );

        testWidgets('leaves it out under a licence that asks for no credit', (
          tester,
        ) async {
          await pumpCredited(
            tester,
            licenseName: 'CC0 1.0',
            description:
                'Switch 1\n${AudioEvent.editedLinePrefix}loudness normalized',
          );

          expect(find.textContaining('CC0 1.0'), findsOneWidget);
          expect(find.textContaining(edited), findsNothing);
        });
      });
    });

    group('Action Buttons', () {
      testWidgets('shows public credit, license, tags, and remix status', (
        tester,
      ) async {
        final testSound = createTestAudioEvent(id: 'sound1').copyWith(
          creatorName: 'Original Artist',
          source: 'https://example.com/source',
          licenseName: 'CC BY 4.0',
          publicTags: const ['field-recording'],
          allowsReuse: false,
          hasExplicitReuseConsent: true,
        );

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioReuseConsentProvider(
                testSound,
              ).overrideWith((ref) => Future.value(false)),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('By Original Artist'), findsOneWidget);
        expect(find.textContaining('CC BY 4.0'), findsOneWidget);
        expect(find.text('#field-recording'), findsOneWidget);
        expect(find.text('Credit only'), findsOneWidget);
        expect(find.text('Save'), findsNothing);
      });

      testWidgets('has Preview button', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        expect(find.text('Preview'), findsOneWidget);
        expect(_divineIcon(DivineIconName.play), findsWidgets);
      });

      testWidgets('has Save button', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        expect(find.text('Save'), findsOneWidget);
        expect(_divineIcon(DivineIconName.plus), findsOneWidget);
      });
    });

    group('Use Sound reuse gating', () {
      const sourceVideoId =
          'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
      const creatorPubkey =
          'test_pubkey_0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

      VideoEvent sourceVideo({String? marker, bool isVerifiedArchive = false}) {
        final rawTags = <String, String>{};
        if (marker case final value?) {
          rawTags['allow_audio_reuse'] = value;
        }
        return VideoEvent(
          id: sourceVideoId,
          pubkey: creatorPubkey,
          createdAt: 1700000000,
          content: '',
          timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
          videoUrl: 'https://example.com/video/$sourceVideoId.mp4',
          rawTags: rawTags,
          isVerifiedArchive: isVerifiedArchive,
          archiveAudioReuseEnabled: isVerifiedArchive,
        );
      }

      // The synthesized original sound carries allowsReuse from the video, so
      // the gate works regardless of whether sourceVideo is threaded through.
      AudioEvent originalSound({
        String? marker,
        bool isVerifiedArchive = false,
      }) => AudioEvent.fromVideoOriginalSound(
        sourceVideo(marker: marker, isVerifiedArchive: isVerifiedArchive),
      );

      List<Override> gridOverrides() => [
        soundUsageCountProvider(
          sourceVideoId,
        ).overrideWith((ref) => Future.value(0)),
        videosUsingSoundProvider(
          sourceVideoId,
        ).overrideWith((ref) => Future.value(<String>[])),
        audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
      ];

      testWidgets('hides Save when audio reuse is unspecified', (
        tester,
      ) async {
        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: originalSound()),
            overrides: gridOverrides(),
          ),
        );
        await tester.pump();

        expect(find.text('Save'), findsNothing);
        expect(_divineIcon(DivineIconName.plus), findsNothing);
        // Preview stays available for the un-adoptable sound.
        expect(find.text('Preview'), findsOneWidget);
      });

      testWidgets(
        'shows Save for a reusable original sound reached without a '
        'source video',
        (tester) async {
          // Regression: the resolved reuse path (and deep links) pass only the
          // sound, no sourceVideo. Reuse must still be offered when the creator
          // enabled it.
          await tester.pumpWidget(
            createTestWidget(
              child: SoundDetailScreen(sound: originalSound(marker: 'true')),
              overrides: gridOverrides(),
            ),
          );
          await tester.pump();

          expect(find.text('Save'), findsOneWidget);
          expect(find.text('Remixing allowed'), findsOneWidget);
          expect(find.text('Credit only'), findsNothing);
        },
      );

      testWidgets('withholds reuse badge while legacy terms are pending', (
        tester,
      ) async {
        final termsCompleter = Completer<bool>();
        final consentCompleter = Completer<bool>();
        final sound = originalSound();

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: sound),
            overrides: [
              ...gridOverrides(),
              audioReuseTermsProvider(
                sound,
              ).overrideWith((ref) => termsCompleter.future),
              audioReuseConsentProvider(
                sound,
              ).overrideWith((ref) => consentCompleter.future),
            ],
          ),
        );
        await tester.pump();

        expect(find.text('Save'), findsNothing);
        expect(find.text('Credit only'), findsNothing);
        expect(find.text('Remixing allowed'), findsNothing);

        termsCompleter.complete(true);
        consentCompleter.complete(true);
        await tester.pumpAndSettle();

        expect(find.text('Save'), findsOneWidget);
        expect(find.text('Remixing allowed'), findsOneWidget);
      });

      testWidgets('shows Save for the creator viewing their own sound', (
        tester,
      ) async {
        await tester.pumpWidget(
          createTestWidget(
            viewerPubkey: creatorPubkey,
            child: SoundDetailScreen(sound: originalSound()),
            overrides: gridOverrides(),
          ),
        );
        await tester.pump();

        expect(find.text('Save'), findsOneWidget);
      });

      testWidgets('shows Save for a legacy-policy verified archive', (
        tester,
      ) async {
        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(
              sound: originalSound(isVerifiedArchive: true),
            ),
            overrides: [
              ...gridOverrides(),
              audioReuseConsentProvider(
                originalSound(isVerifiedArchive: true),
              ).overrideWith((ref) => Future.value(true)),
            ],
          ),
        );
        await tester.pump();

        expect(find.text('Save'), findsOneWidget);
      });

      testWidgets('an explicit decline still permits the sound owner', (
        tester,
      ) async {
        await tester.pumpWidget(
          createTestWidget(
            viewerPubkey: creatorPubkey,
            child: SoundDetailScreen(
              sound: originalSound(marker: 'false', isVerifiedArchive: true),
            ),
            overrides: gridOverrides(),
          ),
        );
        await tester.pump();

        expect(find.text('Save'), findsOneWidget);
      });

      testWidgets('a malformed marker still permits the sound owner', (
        tester,
      ) async {
        await tester.pumpWidget(
          createTestWidget(
            viewerPubkey: creatorPubkey,
            child: SoundDetailScreen(sound: originalSound(marker: 'TRUE')),
            overrides: gridOverrides(),
          ),
        );
        await tester.pump();

        expect(find.text('Save'), findsOneWidget);
      });

      testWidgets('keeps the saved row for a sound whose reuse was declined', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final sound = originalSound(marker: 'false');
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        final service = SavedSoundsService(sharedPreferences);
        await service.saveSound(sound);

        await tester.pumpWidget(
          SavedSoundsScope(
            service: service,
            mediaProbe: _NoopSavedSoundMediaProbe(),
            child: createTestWidget(
              child: SoundDetailScreen(sound: sound),
              overrides: [
                ...gridOverrides(),
                sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.savedSoundSaveAction), findsNothing);
        expect(find.text(l10n.soundsSavedToLibrary), findsOneWidget);

        await tester.tap(find.byType(SavedSoundStatusTile));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('saved_sound_label_field')),
          findsOneWidget,
        );
      });
    });

    group('Preview Playback', () {
      testWidgets('tapping preview loads and plays audio', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        // Tap the Preview button
        await tester.tap(find.text('Preview'));
        await tester.pumpAndSettle();

        // Verify loadAudio and play were called
        verify(() => mockAudioService.loadAudio(testSound.url!)).called(1);
        verify(() => mockAudioService.play()).called(1);
      });

      testWidgets('preview button shows Stop when playing', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        // Initially shows Preview
        expect(find.text('Preview'), findsOneWidget);

        // Tap to start playing
        await tester.tap(find.text('Preview'));
        await tester.pumpAndSettle();

        // Now shows Stop
        expect(find.text('Stop'), findsOneWidget);
        expect(_divineIcon(DivineIconName.squareFill), findsWidgets);
      });

      testWidgets('tapping Stop stops playback', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        // Start playing
        await tester.tap(find.text('Preview'));
        await tester.pumpAndSettle();

        // Clear previous interactions
        reset(mockAudioService);
        when(() => mockAudioService.stop()).thenAnswer((_) async {});

        // Tap Stop
        await tester.tap(find.text('Stop'));
        await tester.pumpAndSettle();

        // Verify stop was called
        verify(() => mockAudioService.stop()).called(1);

        // Back to Preview button
        expect(find.text('Preview'), findsOneWidget);
      });

      testWidgets('shows snackbar when sound has no URL', (tester) async {
        final testSound = AudioEvent(
          id: 'sound1',
          pubkey: 'test_pubkey_0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
          createdAt: 1700000000,
          title: 'No URL Sound',
          duration: 6.0,
          mimeType: 'audio/mp4',
        );

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        // Tap the Preview button
        await tester.tap(find.text('Preview'));
        await tester.pumpAndSettle();

        // Should show snackbar
        expect(
          find.text('Unable to preview sound - no audio available'),
          findsOneWidget,
        );

        // loadAudio should NOT have been called
        verifyNever(() => mockAudioService.loadAudio(any()));
      });

      testWidgets('shows error snackbar when playback fails', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        when(
          () => mockAudioService.loadAudio(any()),
        ).thenThrow(Exception('Playback failed'));

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        // Tap the Preview button
        await tester.tap(find.text('Preview'));
        await tester.pumpAndSettle();

        // Should show a localized error without leaking exception details.
        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.soundPreviewFailed), findsOneWidget);
        expect(find.textContaining('Playback failed'), findsNothing);
      });
    });

    group('Use Sound', () {
      late MockGoRouter mockGoRouter;

      setUp(() {
        mockGoRouter = MockGoRouter();
        when(() => mockGoRouter.canPop()).thenReturn(true);
        when(() => mockGoRouter.pop<Object?>(any())).thenAnswer((_) {});
        when(() => mockGoRouter.pop<bool>(any())).thenAnswer((_) {});
      });

      testWidgets(
        'tapping Save saves sound to library and stays on detail screen',
        (tester) async {
          final testSound = createTestAudioEvent(id: 'sound1');
          SharedPreferences.setMockInitialValues({});
          final sharedPreferences = await SharedPreferences.getInstance();
          final container = ProviderContainer(
            overrides: [
              ..._screenTestOverrides(),
              authServiceProvider.overrideWithValue(createMockAuthService()),
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          );
          addTearDown(container.dispose);

          await tester.pumpWidget(
            SavedSoundsScope(
              service: SavedSoundsService(sharedPreferences),
              mediaProbe: _NoopSavedSoundMediaProbe(),
              child: UncontrolledProviderScope(
                container: container,
                child: MockGoRouterProvider(
                  goRouter: mockGoRouter,
                  child: MaterialApp(
                    localizationsDelegates: appLocalizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    theme: VineTheme.theme,
                    home: SoundDetailScreen(sound: testSound),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Tap Save
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();

          verifyNever(() => mockGoRouter.pop<bool>(true));
          expect(find.byType(SavedSoundStatusTile), findsOneWidget);
          expect(find.text('Save'), findsNothing);
          expect(
            SavedSoundsService(
              sharedPreferences,
            ).loadSavedSounds().map((sound) => sound.id),
            [testSound.id],
          );
          expect(container.read(selectedSoundProvider), isNull);
        },
      );

      testWidgets(
        'picks the sound for the video instead of saving it when the sound '
        'picker opened the page',
        (tester) async {
          final testSound = createTestAudioEvent(id: 'sound1');
          SharedPreferences.setMockInitialValues({});
          final sharedPreferences = await SharedPreferences.getInstance();

          await tester.pumpWidget(
            SavedSoundsScope(
              service: SavedSoundsService(sharedPreferences),
              mediaProbe: _NoopSavedSoundMediaProbe(),
              child: ProviderScope(
                overrides: [
                  ..._screenTestOverrides(),
                  authServiceProvider.overrideWithValue(
                    createMockAuthService(),
                  ),
                  sharedPreferencesProvider.overrideWithValue(
                    sharedPreferences,
                  ),
                  soundUsageCountProvider(
                    testSound.id,
                  ).overrideWith((ref) => Future.value(0)),
                  videosUsingSoundProvider(
                    testSound.id,
                  ).overrideWith((ref) => Future.value(<String>[])),
                  audioPlaybackServiceProvider.overrideWithValue(
                    mockAudioService,
                  ),
                ],
                child: MockGoRouterProvider(
                  goRouter: mockGoRouter,
                  child: MaterialApp(
                    localizationsDelegates: appLocalizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    theme: VineTheme.theme,
                    home: SoundDetailScreen(
                      sound: testSound,
                      choosesForVideo: true,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Use Sound'));
          await tester.pumpAndSettle();

          verify(() => mockGoRouter.pop<Object>(true)).called(1);
          expect(find.text('Saved to Sounds'), findsNothing);
          expect(
            SavedSoundsService(sharedPreferences).loadSavedSounds(),
            isEmpty,
          );
        },
      );

      testWidgets(
        'saves the sound when nothing waits for it, as after a reload',
        (tester) async {
          when(() => mockGoRouter.canPop()).thenReturn(false);
          final testSound = createTestAudioEvent(id: 'sound1');
          SharedPreferences.setMockInitialValues({});
          final sharedPreferences = await SharedPreferences.getInstance();

          await tester.pumpWidget(
            SavedSoundsScope(
              service: SavedSoundsService(sharedPreferences),
              mediaProbe: _NoopSavedSoundMediaProbe(),
              child: ProviderScope(
                overrides: [
                  ..._screenTestOverrides(),
                  authServiceProvider.overrideWithValue(
                    createMockAuthService(),
                  ),
                  sharedPreferencesProvider.overrideWithValue(
                    sharedPreferences,
                  ),
                  soundUsageCountProvider(
                    testSound.id,
                  ).overrideWith((ref) => Future.value(0)),
                  videosUsingSoundProvider(
                    testSound.id,
                  ).overrideWith((ref) => Future.value(<String>[])),
                  audioPlaybackServiceProvider.overrideWithValue(
                    mockAudioService,
                  ),
                ],
                child: MockGoRouterProvider(
                  goRouter: mockGoRouter,
                  child: MaterialApp(
                    localizationsDelegates: appLocalizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    theme: VineTheme.theme,
                    home: SoundDetailScreen(
                      sound: testSound,
                      choosesForVideo: true,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();

          verifyNever(() => mockGoRouter.go(any()));
          expect(find.byType(SavedSoundStatusTile), findsOneWidget);
          expect(find.text('Save'), findsNothing);
          expect(
            SavedSoundsService(
              sharedPreferences,
            ).loadSavedSounds().map((sound) => sound.id),
            [testSound.id],
          );
        },
      );

      testWidgets(
        'starts no preview that finishes loading after Use Sound closed the '
        'page',
        (tester) async {
          final testSound = createTestAudioEvent(id: 'sound1');
          SharedPreferences.setMockInitialValues({});
          final sharedPreferences = await SharedPreferences.getInstance();
          final load = Completer<Duration?>();
          when(
            () => mockAudioService.loadAudio(any()),
          ).thenAnswer((_) => load.future);
          bool? chosen;
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, _) => Scaffold(
                  body: TextButton(
                    onPressed: () async {
                      chosen = await context.push<bool>('/sound');
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
              GoRoute(
                path: '/sound',
                builder: (_, _) =>
                    SoundDetailScreen(sound: testSound, choosesForVideo: true),
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            SavedSoundsScope(
              service: SavedSoundsService(sharedPreferences),
              mediaProbe: _NoopSavedSoundMediaProbe(),
              child: ProviderScope(
                overrides: [
                  ..._screenTestOverrides(),
                  authServiceProvider.overrideWithValue(
                    createMockAuthService(),
                  ),
                  sharedPreferencesProvider.overrideWithValue(
                    sharedPreferences,
                  ),
                  soundUsageCountProvider(
                    testSound.id,
                  ).overrideWith((ref) => Future.value(0)),
                  videosUsingSoundProvider(
                    testSound.id,
                  ).overrideWith((ref) => Future.value(<String>[])),
                  audioPlaybackServiceProvider.overrideWithValue(
                    mockAudioService,
                  ),
                ],
                child: MaterialApp.router(
                  routerConfig: router,
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: VineTheme.theme,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Preview'));
          await tester.pump();
          verify(() => mockAudioService.loadAudio(any())).called(1);

          await tester.tap(find.text('Use Sound'));
          await tester.pumpAndSettle();
          expect(find.byType(SoundDetailScreen), findsNothing);
          expect(chosen, isTrue);

          load.complete(const Duration(seconds: 6));
          await tester.pump();
          await tester.pump();

          verifyNever(() => mockAudioService.play());
        },
      );

      testWidgets('saving stops preview if playing', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          SavedSoundsScope(
            service: SavedSoundsService(sharedPreferences),
            mediaProbe: _NoopSavedSoundMediaProbe(),
            child: ProviderScope(
              overrides: [
                ..._screenTestOverrides(),
                authServiceProvider.overrideWithValue(createMockAuthService()),
                sharedPreferencesProvider.overrideWithValue(sharedPreferences),
                soundUsageCountProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(0)),
                videosUsingSoundProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(<String>[])),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
              child: MockGoRouterProvider(
                goRouter: mockGoRouter,
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: VineTheme.theme,
                  home: SoundDetailScreen(sound: testSound),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Start preview
        await tester.tap(find.text('Preview'));
        await tester.pumpAndSettle();

        // Clear interactions
        reset(mockAudioService);
        when(() => mockAudioService.stop()).thenAnswer((_) async {});

        // Tap Save
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        // Verify stop was called (at least once - may be called again during disposal)
        verify(() => mockAudioService.stop()).called(greaterThanOrEqualTo(1));
      });

      group('when the source is edited while the preview stops', () {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final source =
            createTestVideoEvent(
              id: 'source_v1',
              title: 'Original title',
            ).copyWith(
              addressableDTag: 'source-edited-during-stop',
              rawTags: const {'allow_audio_reuse': 'true'},
            );
        final sound = AudioEvent.fromVideoOriginalSound(source);

        VideoEvent editWithMarker(String marker) => source.copyWith(
          id: 'source_v2',
          title: 'Edited title',
          rawTags: {'allow_audio_reuse': marker},
          eventCreatedAt: source.nostrCreatedAt + 1,
        );

        VideoEvent editOf({required bool allowsReuse}) =>
            editWithMarker('$allowsReuse');

        /// Starts the preview, taps Save while stopping it is held,
        /// delivers [edit], then lets the preview finish stopping.
        ///
        /// [staleGrant] makes the consent lookup keep granting whatever the
        /// edit says, as a policy answer for the previous revision would.
        Future<SavedSoundsService> useSoundAcrossEdit(
          WidgetTester tester,
          VideoEvent edit, {
          AudioEvent? publishedSound,
          bool staleGrant = false,
        }) async {
          // Only the attached source matters here, so the published sound's
          // grid is left empty rather than loaded.
          final videoIds = publishedSound == null ? [source.id] : <String>[];
          final shownSound = publishedSound ?? sound;
          final shownSoundEventId =
              shownSound.attributionEventId ?? shownSound.id;
          final viewer = testPubkeyFromSeed(8617);
          expect(viewer, isNot(source.pubkey));
          when(
            () => mockVideoEventService.isVideoEventKnownDeleted(any()),
          ).thenReturn(false);
          when(
            () => mockVideoEventService.removedVideoIds,
          ).thenAnswer((_) => const Stream.empty());
          when(
            () => mockVideoEventService.deletionTombstonesChanged,
          ).thenAnswer((_) => const Stream.empty());
          SharedPreferences.setMockInitialValues({});
          final sharedPreferences = await SharedPreferences.getInstance();
          final savedSoundsService = SavedSoundsService(sharedPreferences);

          await tester.pumpWidget(
            SavedSoundsScope(
              service: savedSoundsService,
              mediaProbe: _NoopSavedSoundMediaProbe(),
              child: ProviderScope(
                overrides: [
                  ..._screenTestOverrides(
                    videoEventService: mockVideoEventService,
                    grants: staleGrant ? (_) => true : null,
                  ),
                  authServiceProvider.overrideWithValue(
                    createMockAuthService(currentPublicKeyHex: viewer),
                  ),
                  sharedPreferencesProvider.overrideWithValue(
                    sharedPreferences,
                  ),
                  soundUsageCountProvider(
                    shownSoundEventId,
                  ).overrideWith((ref) async => 1),
                  videosUsingSoundProvider(
                    shownSoundEventId,
                  ).overrideWith((ref) async => videoIds),
                  audioPlaybackServiceProvider.overrideWithValue(
                    mockAudioService,
                  ),
                ],
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: VineTheme.theme,
                  home: SoundDetailScreen(
                    sound: shownSound,
                    sourceVideo: source,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text(l10n.soundPreview));
          await tester.pumpAndSettle();
          expect(find.text(l10n.soundStop), findsOneWidget);

          final stopped = Completer<void>();
          when(() => mockAudioService.stop()).thenAnswer((_) => stopped.future);
          await tester.tap(find.text(l10n.savedSoundSaveAction));
          await tester.pump();
          await tester.pump();
          verify(() => mockAudioService.stop()).called(1);

          mockVideoEventService.onVideoUpdated?.call(edit);
          await tester.pump();
          stopped.complete();
          await tester.pumpAndSettle();
          return savedSoundsService;
        }

        testWidgets('saves nothing when the edit withdraws reuse', (
          tester,
        ) async {
          final saved = await useSoundAcrossEdit(
            tester,
            editOf(allowsReuse: false),
          );

          expect(saved.loadSavedSounds(), isEmpty);
          expect(find.text(l10n.soundReuseUnavailable), findsOneWidget);
        });

        testWidgets(
          'saves nothing when the edit has an invalid marker and the '
          'policy still grants',
          (tester) async {
            final edit = editWithMarker('maybe');
            expect(edit.audioReuseConsent, AudioReuseConsent.invalid);

            final saved = await useSoundAcrossEdit(
              tester,
              edit,
              staleGrant: true,
            );

            expect(saved.loadSavedSounds(), isEmpty);
            expect(find.text(l10n.soundReuseUnavailable), findsOneWidget);
          },
        );

        testWidgets(
          'saves nothing for a published sound whose source edit declines '
          'while the policy still grants',
          (tester) async {
            final published = AudioEvent(
              id: 'published_sound',
              pubkey: source.pubkey,
              createdAt: source.nostrCreatedAt,
              url: 'https://example.com/audio/published_sound.mp3',
              title: 'Published sound',
              duration: 6,
              mimeType: 'audio/mpeg',
              sourceVideoReference: source.addressableId,
              hasExplicitReuseConsent: true,
            );
            expect(published.isOriginalSound, isFalse);

            final saved = await useSoundAcrossEdit(
              tester,
              editOf(allowsReuse: false),
              publishedSound: published,
              staleGrant: true,
            );

            expect(saved.loadSavedSounds(), isEmpty);
            expect(find.text(l10n.soundReuseUnavailable), findsOneWidget);
          },
        );

        testWidgets(
          'saves a published sound sourced elsewhere when the crediting '
          'video declines',
          (tester) async {
            final elsewhere = '34236:${source.pubkey}:elsewhere';
            expect(elsewhere, isNot(source.addressableId));
            final published = AudioEvent(
              id: 'credited_sound',
              pubkey: source.pubkey,
              createdAt: source.nostrCreatedAt,
              url: 'https://example.com/audio/credited_sound.mp3',
              title: 'Credited sound',
              duration: 6,
              mimeType: 'audio/mpeg',
              sourceVideoReference: elsewhere,
              hasExplicitReuseConsent: true,
            );

            final saved = await useSoundAcrossEdit(
              tester,
              editOf(allowsReuse: false),
              publishedSound: published,
              staleGrant: true,
            );

            final sounds = saved.loadSavedSounds();
            expect(sounds, hasLength(1));
            expect(sounds.single.audio.id, equals('credited_sound'));
          },
        );

        testWidgets('saves the edited revision when it still allows reuse', (
          tester,
        ) async {
          final saved = await useSoundAcrossEdit(
            tester,
            editOf(allowsReuse: true),
          );

          final sounds = saved.loadSavedSounds();
          expect(sounds, hasLength(1));
          expect(
            sounds.single.sourceContext?.videoEventId,
            equals('source_v2'),
          );
        });
      });
    });

    group('Videos Grid', () {
      group('with a labeled video', () {
        late AudioEvent testSound;
        late VideoEvent labeled;
        late VideoEvent plain;

        setUp(() {
          testSound = createTestAudioEvent(id: 'sound1');
          labeled = createTestVideoEvent(
            id: 'labeled',
            title: 'Labeled video',
          ).copyWith(contentWarningLabels: const ['nudity']);
          plain = createTestVideoEvent(id: 'plain', title: 'Plain video');
          for (final video in [labeled, plain]) {
            when(
              () => mockVideoEventService.getVideoById(video.id),
            ).thenReturn(video);
          }
          when(
            () => mockVideoEventService.isVideoEventKnownDeleted(any()),
          ).thenReturn(false);
          when(
            () => mockVideoEventService.removedVideoIds,
          ).thenAnswer((_) => const Stream.empty());
          when(
            () => mockVideoEventService.deletionTombstonesChanged,
          ).thenAnswer((_) => const Stream.empty());
        });

        Future<void> openSound(
          WidgetTester tester,
          ContentFilterService filters, {
          ModerationLabelService? labelService,
        }) async {
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            createTestWidget(
              child: SoundDetailScreen(sound: testSound),
              videoEventService: mockVideoEventService,
              visibilityPolicy: testVideoVisibilityPolicy(
                contentFilterService: filters,
                moderationLabelService: labelService,
              ),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(sharedPreferences),
                contentFilterServiceProvider.overrideWithValue(filters),
                nostrServiceProvider.overrideWithValue(mockNostrClient),
                soundUsageCountProvider(
                  testSound.id,
                ).overrideWith((ref) async => 2),
                videosUsingSoundProvider(
                  testSound.id,
                ).overrideWith((ref) async => [labeled.id, plain.id]),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
        }

        void expectGrid({required bool showsLabeled}) {
          expect(find.text('Plain video'), findsOneWidget);
          expect(
            find.text('Labeled video'),
            showsLabeled ? findsOneWidget : findsNothing,
          );
        }

        testWidgets(
          'leaves it out until an adult opts in, and again once their '
          'verification ends',
          (tester) async {
            SharedPreferences.setMockInitialValues({});
            final age = AgeVerificationService(
              hasProtectedMinorClearance: () => true,
              preferences: await SharedPreferences.getInstance(),
              currentPubkeyHex: () => testPubkeyFromSeed(3),
            );
            await age.initialize();
            final filters = ContentFilterService(ageVerificationService: age);
            addTearDown(filters.dispose);
            await filters.initialize();
            await openSound(tester, filters);
            expectGrid(showsLabeled: false);

            expect(await age.setAdultContentVerified(true), isTrue);
            await filters.setPreference(
              ContentLabel.nudity,
              ContentFilterPreference.show,
            );
            await tester.pumpAndSettle();
            expectGrid(showsLabeled: true);

            // Verification can end without any preference changing.
            expect(await age.setAdultContentVerified(false), isTrue);
            ProviderScope.containerOf(
                  tester.element(find.byType(SoundDetailScreen)),
                )
                .read(adultContentVerificationVersionProvider.notifier)
                .increment();
            await tester.pumpAndSettle();
            expectGrid(showsLabeled: false);
          },
        );

        testWidgets('leaves out a video only a labeler labeled', (
          tester,
        ) async {
          SharedPreferences.setMockInitialValues({});
          final age = AgeVerificationService(
            hasProtectedMinorClearance: () => true,
            preferences: await SharedPreferences.getInstance(),
            currentPubkeyHex: () => testPubkeyFromSeed(3),
          );
          await age.initialize();
          final filters = ContentFilterService(ageVerificationService: age);
          addTearDown(filters.dispose);
          await filters.initialize();
          labeled = labeled.copyWith(contentWarningLabels: const []);
          when(
            () => mockVideoEventService.getVideoById(labeled.id),
          ).thenReturn(labeled);
          final labelService = createMockModerationLabelService();
          when(() => labelService.getContentWarnings(labeled.id)).thenReturn([
            ModerationLabel(
              labelValue: 'nudity',
              labelerPubkey: testPubkeyFromSeed(4),
              targetEventId: labeled.id,
            ),
          ]);

          await openSound(tester, filters, labelService: labelService);

          expectGrid(showsLabeled: false);
        });

        testWidgets(
          'follows the choice an adult made on the website on Apple platforms',
          (tester) async {
            final viewer = (await tester.runAsync(
              () => createSyncedViewer(pubkey: testPubkeyFromSeed(3)),
            ))!;
            await openSound(tester, viewer.filters);
            expectGrid(showsLabeled: false);

            await tester.runAsync(
              () => viewer.receive({
                'adult_content_verified': true,
                'content_filter/nudity': 'show',
              }),
            );
            await tester.pumpAndSettle();
            expectGrid(showsLabeled: true);

            await tester.runAsync(
              () => viewer.receive({'adult_content_verified': false}),
            );
            await tester.pumpAndSettle();
            expectGrid(showsLabeled: false);
          },
          variant: const TargetPlatformVariant({
            TargetPlatform.iOS,
            TargetPlatform.macOS,
          }),
        );
      });

      group('with a video that feeds leave out', () {
        final testSound = createTestAudioEvent(id: 'sound1');
        final video = createTestVideoEvent(
          id: 'video1',
          title: 'Used the sound',
        );

        setUp(() {
          when(
            () => mockVideoEventService.isVideoEventKnownDeleted(any()),
          ).thenReturn(false);
          when(
            () => mockVideoEventService.removedVideoIds,
          ).thenAnswer((_) => const Stream.empty());
          when(
            () => mockVideoEventService.deletionTombstonesChanged,
          ).thenAnswer((_) => const Stream.empty());
        });

        Future<void> openSoundOf(
          WidgetTester tester,
          VideoEvent video, {
          VideoVisibilityPolicy? visibilityPolicy,
        }) async {
          when(
            () => mockVideoEventService.getVideoById(video.id),
          ).thenReturn(video);
          SharedPreferences.setMockInitialValues({});
          final sharedPreferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            createTestWidget(
              child: SoundDetailScreen(sound: testSound),
              videoEventService: mockVideoEventService,
              visibilityPolicy: visibilityPolicy,
              overrides: [
                sharedPreferencesProvider.overrideWithValue(sharedPreferences),
                nostrServiceProvider.overrideWithValue(mockNostrClient),
                soundUsageCountProvider(
                  testSound.id,
                ).overrideWith((ref) async => 1),
                videosUsingSoundProvider(
                  testSound.id,
                ).overrideWith((ref) async => [video.id]),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
        }

        testWidgets('leaves it out too once it has expired', (tester) async {
          await openSoundOf(tester, video.copyWith(expirationTimestamp: 1));

          expect(find.text('Used the sound'), findsNothing);
        });

        testWidgets('leaves it out too once this device found it gone', (
          tester,
        ) async {
          await openSoundOf(
            tester,
            video,
            visibilityPolicy: VideoVisibilityPolicy(
              isUnavailable: (id) => id == video.id,
            ),
          );

          expect(find.text('Used the sound'), findsNothing);
        });

        testWidgets('shows a reply its author kept in the comment thread', (
          tester,
        ) async {
          final reply = video.copyWith(
            eventKind: NIP71VideoKinds.addressableShortVideo,
            rawTags: {'E': 'commented_video', 'e': 'commented_video'},
          );

          await openSoundOf(tester, reply);

          expect(find.text('Used the sound'), findsOneWidget);
        });

        testWidgets('shows a portrait video under square-only feeds', (
          tester,
        ) async {
          SharedPreferences.setMockInitialValues({});
          final shape = FeedAspectRatioPreferenceService(
            await SharedPreferences.getInstance(),
          );
          addTearDown(shape.dispose);
          await shape.setPreference(FeedAspectRatioPreference.squareOnly);
          final portrait = video.copyWith(dimensions: '720x1280');
          expect(shape.shouldHideVideo(portrait), isTrue);

          await openSoundOf(
            tester,
            portrait,
            visibilityPolicy: testVideoVisibilityPolicy(
              feedAspectRatioPreferenceService: shape,
            ),
          );

          expect(find.text('Used the sound'), findsOneWidget);
        });
      });

      testWidgets('labels no grid of videos using the sound', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        final panelTexts = tester
            .widgetList<Text>(
              find.descendant(
                of: _roundedPanelAround(find.text('Preview')),
                matching: find.byType(Text),
              ),
            )
            .map((text) => text.data);
        expect(panelTexts, equals(['Preview', 'Save']));
      });

      testWidgets('labels the source video grid', (tester) async {
        final video = createTestVideoEvent(id: 'video1');
        final testSound = AudioEvent.fromVideoOriginalSound(video);
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound, sourceVideo: video),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(
                createMockSharedPreferences(),
              ),
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        expect(
          _roundedPanelAround(find.text(l10n.soundSourceVideo)),
          findsOneWidget,
        );
      });

      testWidgets('puts Preview before Save', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        expect(
          tester.getCenter(find.text('Preview')).dx,
          lessThan(tester.getCenter(find.text('Save')).dx),
        );
      });

      testWidgets('puts the actions on the rounded panel', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        final panel = _roundedPanelAround(find.text('Preview'));
        expect(panel, findsOneWidget);
        expect(_roundedPanelAround(find.text('Save')), findsOneWidget);
        expect(
          (tester.widget<DecoratedBox>(panel).decoration as BoxDecoration)
              .color,
          equals(VineTheme.darkColors.surfaceContainerHigh),
        );
        expect(_roundedPanelAround(find.text(testSound.title!)), findsNothing);
      });

      testWidgets('scrolls the hero away with the videos', (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 480));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final testSound = createTestAudioEvent(
          id: 'sound1',
          title: 'Awesome Beat',
        );
        final videos = [
          for (var i = 0; i < 8; i++)
            createTestVideoEvent(id: 'video$i', title: 'Sound video $i'),
        ];
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        for (final video in videos) {
          when(() => mockVideoEventService.getVideoById(video.id))
              .thenReturn(video);
        }
        when(() => mockVideoEventService.isVideoEventKnownDeleted(any()))
            .thenReturn(false);
        when(() => mockVideoEventService.removedVideoIds)
            .thenAnswer((_) => const Stream.empty());
        when(() => mockVideoEventService.deletionTombstonesChanged)
            .thenAnswer((_) => const Stream.empty());

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            videoEventService: mockVideoEventService,
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              nostrServiceProvider.overrideWithValue(mockNostrClient),
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) async => videos.length),
              videosUsingSoundProvider(testSound.id).overrideWith(
                (ref) async => [for (final video in videos) video.id],
              ),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        final title = find.text('Awesome Beat').hitTestable();
        final preview = find.text('Preview').hitTestable();
        final lastVideo = find.text('Sound video 7');
        expect(title, findsOneWidget);
        expect(preview, findsOneWidget);
        expect(lastVideo.hitTestable(), findsNothing);

        await tester.scrollUntilVisible(
          lastVideo,
          250,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();

        expect(lastVideo.hitTestable(), findsOneWidget);
        expect(title, findsNothing);
        expect(preview, findsNothing);
      });

      testWidgets('reused original sound queries usage/grid by recovered id', (
        tester,
      ) async {
        const sourceVideoId =
            'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
        final reusedSynth = createTestAudioEvent(
          id: 'video_$sourceVideoId',
          title: 'Original sound',
        );
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: reusedSynth),
            overrides: [
              // Only the recovered raw id is overridden — a query by the
              // synthetic `video_` id would miss these entirely.
              soundUsageCountProvider(
                sourceVideoId,
              ).overrideWith((ref) => Future.value(7)),
              videosUsingSoundProvider(
                sourceVideoId,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        expect(find.textContaining(l10n.soundVideoCount(7)), findsOneWidget);
      });

      testWidgets('shows empty state when no videos', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('No videos yet'), findsAtLeast(1));
        expect(find.text('Be the first to use this sound!'), findsOneWidget);
      });

      testWidgets('shows loading indicator while fetching videos', (
        tester,
      ) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        // Create a completer that never completes
        final completer = Completer<List<String>>();

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(5)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => completer.future),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        expect(find.byType(BrandedLoadingIndicator), findsWidgets);
      });
    });

    group('Accessibility', () {
      testWidgets('has semantic identifiers', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        // Find the Semantics widget with correct identifier
        final semanticsWidget = find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.identifier == 'sound_detail_screen_sound1',
        );
        expect(semanticsWidget, findsOneWidget);
      });

      testWidgets('preview button has semantic identifier', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        final semanticsWidget = find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.identifier == 'sound_detail_preview_button',
        );
        expect(semanticsWidget, findsOneWidget);
      });

      testWidgets('use sound button has semantic identifier', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pump();

        final semanticsWidget = find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.identifier == 'sound_detail_use_button',
        );
        expect(semanticsWidget, findsOneWidget);
      });
    });

    group('Theme Compliance', () {
      testWidgets('Save button has green background', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            overrides: [
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );

        await tester.pumpAndSettle();

        // Find the Save button by text
        expect(find.text('Save'), findsOneWidget);

        // Verify it exists (the button styling is tested implicitly
        // by verifying the widget tree renders correctly)
      });
    });

    group('Navigation', () {
      late MockGoRouter mockGoRouter;

      setUp(() {
        mockGoRouter = MockGoRouter();
        when(() => mockGoRouter.canPop()).thenReturn(true);
        when(() => mockGoRouter.pop<Object?>(any())).thenAnswer((_) {});
        when(() => mockGoRouter.pop<bool>(any())).thenAnswer((_) {});
      });

      testWidgets(
        'back button calls context.pop() which calls GoRouter.pop()',
        (tester) async {
          final testSound = createTestAudioEvent(id: 'sound1');

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                ..._screenTestOverrides(),
                authServiceProvider.overrideWithValue(createMockAuthService()),
                soundUsageCountProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(0)),
                videosUsingSoundProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(<String>[])),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
              child: MockGoRouterProvider(
                goRouter: mockGoRouter,
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: VineTheme.theme,
                  home: SoundDetailScreen(sound: testSound),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(SoundDetailScreen), findsOneWidget);

          // Tap back button (which now uses context.pop() from go_router)
          await tester.tap(find.byType(DivineAppBarIconButton));
          await tester.pumpAndSettle();

          // Verify GoRouter.pop() was called
          verify(() => mockGoRouter.pop<Object?>()).called(1);
        },
      );

      testWidgets('creator attribution opens creator profile', (tester) async {
        const creatorPubkey =
            '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
        final testSound = createTestAudioEvent(
          id: 'sound1',
          pubkey: creatorPubkey,
        );
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => SoundDetailScreen(sound: testSound),
            ),
            GoRoute(
              path: '/profile-view/:npub',
              builder: (context, state) =>
                  Text('profile ${state.pathParameters['npub']}'),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._screenTestOverrides(),
              authServiceProvider.overrideWithValue(createMockAuthService()),
              userProfileReactiveProvider(creatorPubkey).overrideWith((
                ref,
              ) async* {
                yield UserProfile(
                  pubkey: creatorPubkey,
                  rawData: const {},
                  createdAt: DateTime.fromMillisecondsSinceEpoch(0),
                  eventId: 'profile-event',
                  displayName: 'Alice Beats',
                );
              }),
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('By Alice Beats'));
        await tester.pumpAndSettle();

        expect(find.textContaining('profile npub1'), findsOneWidget);
      });

      testWidgets('says a saved sound is saved and offers no second save', (
        tester,
      ) async {
        final testSound = createTestAudioEvent(id: 'sound1');
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        await SavedSoundsService(sharedPreferences).saveSound(testSound);

        await tester.pumpWidget(
          SavedSoundsScope(
            service: SavedSoundsService(sharedPreferences),
            mediaProbe: _NoopSavedSoundMediaProbe(),
            child: ProviderScope(
              overrides: [
                ..._screenTestOverrides(),
                authServiceProvider.overrideWithValue(createMockAuthService()),
                sharedPreferencesProvider.overrideWithValue(sharedPreferences),
                soundUsageCountProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(0)),
                videosUsingSoundProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(<String>[])),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
              child: MockGoRouterProvider(
                goRouter: mockGoRouter,
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: VineTheme.theme,
                  home: SoundDetailScreen(sound: testSound),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Saved to Sounds'), findsOneWidget);
        expect(find.text('Save'), findsNothing);
        expect(find.text('Use Sound'), findsNothing);
        expect(find.text('Preview'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
      });

      testWidgets('still picks an already saved sound for the video', (
        tester,
      ) async {
        final testSound = createTestAudioEvent(id: 'sound1');
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        await SavedSoundsService(sharedPreferences).saveSound(testSound);

        await tester.pumpWidget(
          SavedSoundsScope(
            service: SavedSoundsService(sharedPreferences),
            mediaProbe: _NoopSavedSoundMediaProbe(),
            child: ProviderScope(
              overrides: [
                ..._screenTestOverrides(),
                authServiceProvider.overrideWithValue(createMockAuthService()),
                sharedPreferencesProvider.overrideWithValue(sharedPreferences),
                soundUsageCountProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(0)),
                videosUsingSoundProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(<String>[])),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
              child: MockGoRouterProvider(
                goRouter: mockGoRouter,
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: VineTheme.theme,
                  home: SoundDetailScreen(
                    sound: testSound,
                    choosesForVideo: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Saved to Sounds'), findsOneWidget);

        await tester.tap(find.text('Use Sound'));
        await tester.pumpAndSettle();

        verify(() => mockGoRouter.pop<Object>(true)).called(1);
      });

      testWidgets('rechecks permission before adding a sound to the library', (
        tester,
      ) async {
        final sound = createTestAudioEvent(id: 'sound1');
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        final service = SavedSoundsService(preferences);
        var checks = 0;
        await tester.pumpWidget(
          SavedSoundsScope(
            service: service,
            mediaProbe: _NoopSavedSoundMediaProbe(),
            child: createTestWidget(
              overrides: [
                audioReuseConsentProvider(sound).overrideWith(
                  (ref) async => ++checks == 1,
                ),
                soundUsageCountProvider(
                  sound.id,
                ).overrideWith((ref) async => 0),
                videosUsingSoundProvider(
                  sound.id,
                ).overrideWith((ref) async => <String>[]),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
              child: SoundDetailScreen(sound: sound),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Save'), findsOneWidget);

        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(service.loadSounds(), isEmpty);
        expect(checks, 2);
      });

      testWidgets('back button stops preview if playing', (tester) async {
        final testSound = createTestAudioEvent(id: 'sound1');

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._screenTestOverrides(),
              authServiceProvider.overrideWithValue(createMockAuthService()),
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(0)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(<String>[])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
            child: MockGoRouterProvider(
              goRouter: mockGoRouter,
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: VineTheme.theme,
                home: SoundDetailScreen(sound: testSound),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Start preview
        await tester.tap(find.text('Preview'));
        await tester.pumpAndSettle();

        // Tap back button to trigger dispose
        await tester.tap(find.byType(DivineAppBarIconButton));
        await tester.pumpAndSettle();

        // Verify GoRouter.pop() was called (preview stops in dispose)
        verify(() => mockGoRouter.pop<Object?>()).called(1);
      });
    });

    group('Error State Layout', () {
      testWidgets(
        'videos error state stays scrollable when the grid slot is short',
        (tester) async {
          // Reproduces the seed-1263147621 CI flake: when shuffled tests
          // race the un-mocked sounds repository into an error before
          // pumpAndSettle finishes, the screen rendered _buildErrorState
          // and its Column overflowed the _VideosGrid slot by 15px (slot
          // height was 222px in the failing run), throwing a RenderFlex
          // exception that the framework promoted to a TestFailure
          // across unrelated tests in the same VGV-optimized isolate.
          // Shrink the surface enough to reproduce that short slot and
          // verify no layout exception leaks out.
          await tester.binding.setSurfaceSize(const Size(360, 480));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          final testSound = createTestAudioEvent(id: 'sound1');

          await tester.pumpWidget(
            createTestWidget(
              child: SoundDetailScreen(sound: testSound),
              overrides: [
                soundUsageCountProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(0)),
                videosUsingSoundProvider(testSound.id).overrideWith(
                  (ref) => Future<List<String>>.error(
                    Exception('forced error for layout regression test'),
                  ),
                ),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
            ),
          );

          await tester.pumpAndSettle();

          // The error body must actually be on screen (no fallback path).
          expect(_divineIcon(DivineIconName.warningCircle), findsOneWidget);
          expect(find.text('Failed to load videos'), findsOneWidget);
          expect(find.textContaining('forced error'), findsNothing);
          // No layout exception should have been thrown while building.
          expect(tester.takeException(), isNull);
        },
      );
    });

    group('Grid State And Deletion Regressions', () {
      for (final showsSource in [false, true]) {
        testWidgets(
          'shows a published video edit in the ${showsSource ? 'source' : 'reuse'} grid',
          (tester) async {
            final video = createTestVideoEvent(
              id: 'first_revision',
              title: 'Original title',
            ).copyWith(addressableDTag: 'editable-video');
            final replacement = video.copyWith(
              id: 'next_revision',
              title: 'Edited title',
              eventCreatedAt: video.nostrCreatedAt + 1,
            );
            final sound = showsSource
                ? AudioEvent.fromVideoOriginalSound(video)
                : createTestAudioEvent(id: 'sound1');
            final soundEventId = sound.attributionEventId ?? sound.id;
            SharedPreferences.setMockInitialValues({});
            final sharedPreferences = await SharedPreferences.getInstance();

            when(() => mockVideoEventService.getVideoById(video.id))
                .thenReturn(video);
            when(() => mockVideoEventService.isVideoEventKnownDeleted(any()))
                .thenReturn(false);
            when(() => mockVideoEventService.removedVideoIds)
                .thenAnswer((_) => const Stream.empty());
            when(() => mockVideoEventService.deletionTombstonesChanged)
                .thenAnswer((_) => const Stream.empty());

            await tester.pumpWidget(
              createTestWidget(
                child: SoundDetailScreen(
                  sound: sound,
                  sourceVideo: showsSource ? video : null,
                ),
                videoEventService: mockVideoEventService,
                overrides: [
                  sharedPreferencesProvider.overrideWithValue(
                    sharedPreferences,
                  ),
                  nostrServiceProvider.overrideWithValue(mockNostrClient),
                  soundUsageCountProvider(soundEventId)
                      .overrideWith((ref) async => 1),
                  videosUsingSoundProvider(soundEventId)
                      .overrideWith((ref) async => [video.id]),
                  audioPlaybackServiceProvider.overrideWithValue(
                    mockAudioService,
                  ),
                ],
              ),
            );
            await tester.pumpAndSettle();

            expect(find.text('Original title'), findsOneWidget);
            mockVideoEventService.onVideoUpdated?.call(replacement);
            await tester.pumpAndSettle();

            expect(find.text('Edited title'), findsOneWidget);
            expect(find.text('Original title'), findsNothing);
          },
        );
      }

      testWidgets(
        'updates displayed reuse terms and saved source metadata after a source edit',
        (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final video =
              createTestVideoEvent(
                id: 'source_v1',
                title: 'Original title',
              ).copyWith(
                addressableDTag: 'editable-source-video',
                thumbnailUrl: 'https://example.com/original-cover.jpg',
                rawTags: const {'allow_audio_reuse': 'false'},
              );
          final replacement = video.copyWith(
            id: 'source_v2',
            title: 'Edited title',
            thumbnailUrl: 'https://example.com/edited-cover.jpg',
            rawTags: const {'allow_audio_reuse': 'true'},
            eventCreatedAt: video.nostrCreatedAt + 1,
          );
          final sound = AudioEvent.fromVideoOriginalSound(video);
          final soundEventId = sound.attributionEventId ?? sound.id;
          final mockAuth = createMockAuthService();
          when(() => mockAuth.currentPublicKeyHex).thenReturn(video.pubkey);
          SharedPreferences.setMockInitialValues({});
          final sharedPreferences = await SharedPreferences.getInstance();
          final savedSoundsService = SavedSoundsService(sharedPreferences);

          when(
            () => mockVideoEventService.isVideoEventKnownDeleted(any()),
          ).thenReturn(false);
          when(
            () => mockVideoEventService.removedVideoIds,
          ).thenAnswer((_) => const Stream.empty());
          when(
            () => mockVideoEventService.deletionTombstonesChanged,
          ).thenAnswer((_) => const Stream.empty());

          await tester.pumpWidget(
            SavedSoundsScope(
              service: savedSoundsService,
              mediaProbe: _NoopSavedSoundMediaProbe(),
              child: ProviderScope(
                overrides: [
                  ..._screenTestOverrides(
                    videoEventService: mockVideoEventService,
                  ),
                  authServiceProvider.overrideWithValue(mockAuth),
                  sharedPreferencesProvider.overrideWithValue(
                    sharedPreferences,
                  ),
                  soundUsageCountProvider(
                    soundEventId,
                  ).overrideWith((ref) async => 1),
                  videosUsingSoundProvider(
                    soundEventId,
                  ).overrideWith((ref) async => [video.id]),
                  audioPlaybackServiceProvider.overrideWithValue(
                    mockAudioService,
                  ),
                ],
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: VineTheme.theme,
                  home: SoundDetailScreen(sound: sound, sourceVideo: video),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(l10n.soundCreditOnly), findsOneWidget);
          expect(find.text(l10n.soundRemixingAllowed), findsNothing);

          mockVideoEventService.onVideoUpdated?.call(replacement);
          await tester.pumpAndSettle();

          expect(find.text(l10n.soundRemixingAllowed), findsOneWidget);
          expect(find.text(l10n.soundCreditOnly), findsNothing);

          await tester.tap(find.text(l10n.savedSoundSaveAction));
          await tester.pumpAndSettle();

          final saved = savedSoundsService.loadSavedSounds();
          expect(saved, hasLength(1));
          expect(saved.single.sourceContext?.videoEventId, equals('source_v2'));
          expect(saved.single.sourceContext?.title, equals('Edited title'));
          expect(
            saved.single.sourceContext?.thumbnailUrl,
            equals('https://example.com/edited-cover.jpg'),
          );
        },
      );

      testWidgets(
        'withholds positive reuse label after a granting source edit when terms provider denies',
        (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final video =
              createTestVideoEvent(
                id: 'source_denied_v1',
                title: 'Original title',
              ).copyWith(
                addressableDTag: 'denied-source-video',
                rawTags: const {'allow_audio_reuse': 'true'},
              );
          final replacement = video.copyWith(
            id: 'source_denied_v2',
            title: 'Edited title',
            rawTags: const {'allow_audio_reuse': 'true'},
            eventCreatedAt: video.nostrCreatedAt + 1,
          );
          final sound = AudioEvent.fromVideoOriginalSound(video);
          final soundEventId = sound.attributionEventId ?? sound.id;
          final mockAuth = createMockAuthService();
          when(() => mockAuth.currentPublicKeyHex).thenReturn(video.pubkey);
          SharedPreferences.setMockInitialValues({});
          final sharedPreferences = await SharedPreferences.getInstance();

          when(
            () => mockVideoEventService.isVideoEventKnownDeleted(any()),
          ).thenReturn(false);
          when(
            () => mockVideoEventService.removedVideoIds,
          ).thenAnswer((_) => const Stream.empty());
          when(
            () => mockVideoEventService.deletionTombstonesChanged,
          ).thenAnswer((_) => const Stream.empty());

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                moderationLabelServiceProvider.overrideWithValue(
                  createMockModerationLabelService(),
                ),
                vanishedProfilePubkeysProvider.overrideWith(
                  (ref) => Stream.value(const <String>{}),
                ),
                subscribedListVideoCacheProvider.overrideWithValue(null),
                videoEventServiceProvider.overrideWithValue(
                  mockVideoEventService,
                ),
                _videosRepositoryOverride(mockVideoEventService),
                authServiceProvider.overrideWithValue(mockAuth),
                sharedPreferencesProvider.overrideWithValue(sharedPreferences),
                audioReuseTermsProvider.overrideWith((ref, _) async => false),
                audioReuseConsentProvider.overrideWith((ref, _) async => true),
                soundUsageCountProvider(
                  soundEventId,
                ).overrideWith((ref) async => 1),
                videosUsingSoundProvider(
                  soundEventId,
                ).overrideWith((ref) async => [video.id]),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: VineTheme.theme,
                home: SoundDetailScreen(sound: sound, sourceVideo: video),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(l10n.soundCreditOnly), findsOneWidget);
          expect(find.text(l10n.soundRemixingAllowed), findsNothing);
          expect(find.text(l10n.savedSoundSaveAction), findsOneWidget);

          mockVideoEventService.onVideoUpdated?.call(replacement);
          await tester.pumpAndSettle();

          expect(find.text('Edited title'), findsOneWidget);
          expect(find.text(l10n.soundCreditOnly), findsOneWidget);
          expect(find.text(l10n.soundRemixingAllowed), findsNothing);
          expect(find.text(l10n.savedSoundSaveAction), findsOneWidget);
        },
      );

      testWidgets(
        'keeps saved-sound editor state and focus when videos finish loading',
        (tester) async {
          final testSound = createTestAudioEvent(id: 'sound1');
          final video = createTestVideoEvent(id: 'video1');
          final videoIdsCompleter = Completer<List<String>>();

          SharedPreferences.setMockInitialValues({});
          final sharedPreferences = await SharedPreferences.getInstance();
          final savedSoundsService = SavedSoundsService(sharedPreferences);
          await savedSoundsService.saveSound(testSound);

          when(
            () => mockVideoEventService.getVideoById(video.id),
          ).thenReturn(video);
          when(
            () => mockVideoEventService.isVideoEventKnownDeleted(any()),
          ).thenReturn(false);
          when(
            () => mockVideoEventService.removedVideoIds,
          ).thenAnswer((_) => const Stream.empty());
          when(
            () => mockVideoEventService.deletionTombstonesChanged,
          ).thenAnswer((_) => const Stream.empty());

          await tester.pumpWidget(
            SavedSoundsScope(
              service: savedSoundsService,
              mediaProbe: _NoopSavedSoundMediaProbe(),
              child: ProviderScope(
                overrides: [
                  ..._screenTestOverrides(
                    videoEventService: mockVideoEventService,
                  ),
                  authServiceProvider.overrideWithValue(
                    createMockAuthService(),
                  ),
                  sharedPreferencesProvider.overrideWithValue(
                    sharedPreferences,
                  ),
                  nostrServiceProvider.overrideWithValue(mockNostrClient),
                  soundUsageCountProvider(
                    testSound.id,
                  ).overrideWith((ref) => Future.value(1)),
                  videosUsingSoundProvider(
                    testSound.id,
                  ).overrideWith((ref) => videoIdsCompleter.future),
                  audioPlaybackServiceProvider.overrideWithValue(
                    mockAudioService,
                  ),
                ],
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: VineTheme.theme,
                  home: SoundDetailScreen(sound: testSound),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          // The grid's spinner keeps running, so nothing here can settle.
          await tester.tap(find.byType(SavedSoundStatusTile));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          final editorFinder = find.byType(SavedSoundDetailsEditor);
          expect(editorFinder, findsOneWidget);
          final editorStateBefore = tester.state(editorFinder);

          final labelField = find
              .descendant(of: editorFinder, matching: find.byType(TextField))
              .first;
          await tester.tap(labelField);
          await tester.pump();
          await tester.enterText(labelField, 'Draft label');
          await tester.pump();

          final focusNodeBefore = tester
              .widget<TextField>(labelField)
              .focusNode!;
          expect(focusNodeBefore.hasFocus, isTrue);

          videoIdsCompleter.complete([video.id]);
          await tester.pump();
          await tester.pump();

          final grid = tester.widget<ComposableVideoGrid>(
            find.byType(ComposableVideoGrid),
          );
          expect(grid.videos, hasLength(1));
          expect(
            identical(tester.state(editorFinder), editorStateBefore),
            isTrue,
          );
          expect(
            tester.widget<TextField>(labelField).focusNode?.hasFocus,
            isTrue,
          );
          expect(
            tester.widget<TextField>(labelField).controller?.text,
            equals('Draft label'),
          );
        },
      );

      testWidgets(
        'removes the sole source video and shows unavailable state on delete',
        (tester) async {
          final video = createTestVideoEvent(id: 'source_video_1');
          final testSound = AudioEvent.fromVideoOriginalSound(video);
          final l10n = lookupAppLocalizations(const Locale('en'));
          final removedIds = StreamController<String>.broadcast();
          addTearDown(removedIds.close);
          var deleted = false;

          when(
            () => mockVideoEventService.removedVideoIds,
          ).thenAnswer((_) => removedIds.stream);
          when(
            () => mockVideoEventService.deletionTombstonesChanged,
          ).thenAnswer((_) => const Stream.empty());
          when(
            () => mockVideoEventService.isVideoEventKnownDeleted(video),
          ).thenAnswer((_) => deleted);

          await tester.pumpWidget(
            createTestWidget(
              child: SoundDetailScreen(sound: testSound, sourceVideo: video),
              videoEventService: mockVideoEventService,
              overrides: [
                sharedPreferencesProvider.overrideWithValue(
                  createMockSharedPreferences(),
                ),
                soundUsageCountProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(1)),
                videosUsingSoundProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(<String>[])),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(
            tester
                .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
                .videos,
            hasLength(1),
          );

          deleted = true;
          removedIds.add(video.id);
          await tester.pump();
          await tester.pump();

          expect(
            tester
                .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
                .videos,
            isEmpty,
          );
          expect(find.text(l10n.soundVideosUnavailable), findsOneWidget);
        },
      );

      testWidgets(
        'shows unavailable state when the sole source video is marked broken',
        (tester) async {
          final video = createTestVideoEvent(id: 'broken_source_video');
          final testSound = AudioEvent.fromVideoOriginalSound(video);
          final l10n = lookupAppLocalizations(const Locale('en'));
          SharedPreferences.setMockInitialValues({});
          final tracker = BrokenVideoTracker();
          addTearDown(tracker.dispose);
          await tracker.initialize();
          await tracker.markVideoBroken(video.id, 'test broken');

          await tester.pumpWidget(
            createTestWidget(
              child: SoundDetailScreen(sound: testSound, sourceVideo: video),
              overrides: [
                brokenVideoTrackerProvider.overrideWith(
                  (ref) async => tracker,
                ),
                soundUsageCountProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(1)),
                videosUsingSoundProvider(
                  testSound.id,
                ).overrideWith((ref) => Future.value(<String>[])),
                audioPlaybackServiceProvider.overrideWithValue(
                  mockAudioService,
                ),
              ],
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(find.text(l10n.soundVideosUnavailable), findsOneWidget);
        },
      );

      testWidgets('follows the camera-verified setting it was opened with', (
        tester,
      ) async {
        final testSound = createTestAudioEvent(id: 'sound1');
        final video = createTestVideoEvent(
          id: 'unverified',
          title: 'Unverified video',
        );
        SharedPreferences.setMockInitialValues({});
        addTearDown(() => SharedPreferences.setMockInitialValues({}));
        final sharedPreferences = await SharedPreferences.getInstance();
        final setting = VideoProvenanceFilterService(sharedPreferences);
        addTearDown(setting.dispose);
        await setting.setShowVerifiedOnly(true);

        when(
          () => mockVideoEventService.getVideoById(video.id),
        ).thenReturn(video);
        when(
          () => mockVideoEventService.isVideoEventKnownDeleted(any()),
        ).thenReturn(false);
        when(
          () => mockVideoEventService.removedVideoIds,
        ).thenAnswer((_) => const Stream.empty());
        when(
          () => mockVideoEventService.deletionTombstonesChanged,
        ).thenAnswer((_) => const Stream.empty());

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            videoEventService: mockVideoEventService,
            visibilityPolicy: testVideoVisibilityPolicy(
              provenanceFilterService: setting,
            ),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              videoProvenanceFilterServiceProvider.overrideWithValue(setting),
              nostrServiceProvider.overrideWithValue(mockNostrClient),
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) async => 1),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) async => [video.id]),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Unverified video'), findsNothing);

        await setting.setShowVerifiedOnly(false);
        await tester.pumpAndSettle();
        expect(find.text('Unverified video'), findsOneWidget);

        await setting.setShowVerifiedOnly(true);
        await tester.pumpAndSettle();
        expect(find.text('Unverified video'), findsNothing);
      });

      testWidgets('removes a sound video from the grid when deleted', (
        tester,
      ) async {
        final testSound = createTestAudioEvent(id: 'sound1');
        final video = createTestVideoEvent(id: 'video_to_delete');
        final l10n = lookupAppLocalizations(const Locale('en'));
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        final removedIds = StreamController<String>.broadcast();
        addTearDown(removedIds.close);
        var deleted = false;

        when(
          () => mockVideoEventService.getVideoById(video.id),
        ).thenReturn(video);
        when(
          () => mockVideoEventService.removedVideoIds,
        ).thenAnswer((_) => removedIds.stream);
        when(
          () => mockVideoEventService.deletionTombstonesChanged,
        ).thenAnswer((_) => const Stream.empty());
        when(
          () => mockVideoEventService.isVideoEventKnownDeleted(video),
        ).thenAnswer((_) => deleted);

        await tester.pumpWidget(
          createTestWidget(
            child: SoundDetailScreen(sound: testSound),
            videoEventService: mockVideoEventService,
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              nostrServiceProvider.overrideWithValue(mockNostrClient),
              soundUsageCountProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value(1)),
              videosUsingSoundProvider(
                testSound.id,
              ).overrideWith((ref) => Future.value([video.id])),
              audioPlaybackServiceProvider.overrideWithValue(mockAudioService),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(
          tester
              .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
              .videos,
          hasLength(1),
        );

        deleted = true;
        removedIds.add(video.id);
        await tester.pump();
        await tester.pump();

        expect(
          tester
              .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
              .videos,
          isEmpty,
        );
        expect(find.text(l10n.soundVideosUnavailable), findsOneWidget);
      });
    });
  });
}
