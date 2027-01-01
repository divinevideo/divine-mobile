// ABOUTME: Tests for MetadataExpandedSheet and all metadata section widgets.
// ABOUTME: Verifies each section renders when data is present and hides when
// ABOUTME: data is absent. Covers badges, title, stats, creator, tags,
// ABOUTME: collaborators, inspired by, reposted by, and sounds sections.

import 'dart:async';
import 'dart:math' as math;

import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:collaborator_repository/collaborator_repository.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/overlay_visibility_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/sounds_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/video_clip_import_provider.dart';
import 'package:openvine/repositories/remix_consent_repository.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/screens/video_engagement/video_engagement_list_screen.dart';
import 'package:openvine/services/stats_visibility_preferences.dart';
import 'package:openvine/services/video_clip_import_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/utils/public_identifier_normalizer.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_widgets.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_actions_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_badges_row.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_expanded_sheet.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_lists_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_remixes_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_sounds_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_stats_row.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_tags_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_user_chips.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_verification_info_sheet.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_verification_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_reposters_cubit.dart';
import 'package:openvine/widgets/video_recorder/modes/upload/upload_explainer_constants.dart';
import 'package:reposts_repository/reposts_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:video_responses_repository/video_responses_repository.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';
import '../../../helpers/url_launcher_test_double.dart';

class _MockVideoInteractionsBloc extends Mock
    implements VideoInteractionsBloc {}

class _MockVideoRepostersCubit extends Mock implements VideoRepostersCubit {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockCollaboratorConfirmationRepository extends Mock
    implements CollaboratorConfirmationRepository {}

class _MockBookmarksRepository extends Mock implements BookmarksRepository {}

class _MockVideoClipImportService extends Mock
    implements VideoClipImportService {}

class _MockRemixConsentRepository extends Mock
    implements RemixConsentRepository {}

class _MockRepostsRepository extends Mock implements RepostsRepository {}

class _MockVideoResponsesRepository extends Mock
    implements VideoResponsesRepository {}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockVideoEventService extends Mock implements VideoEventService {
  @override
  Stream<void> get deletionTombstonesChanged => const Stream<void>.empty();
}

/// Signs in a viewer who is neither the creator nor a collaborator.
List<Override> _thirdPartyViewerOverrides({
  required CollaboratorConfirmationRepository? repository,
}) => [
  authServiceProvider.overrideWithValue(
    createMockAuthService(currentPublicKeyHex: _thirdPartyViewer),
  ),
  collaboratorConfirmationRepositoryProvider.overrideWithValue(repository),
];

/// A repository reporting that every collaborator on [video] has accepted.
CollaboratorConfirmationRepository _confirmingRepository(VideoEvent video) {
  final repository = _MockCollaboratorConfirmationRepository();
  when(() => repository.release(any())).thenReturn(null);
  when(
    () => repository.watch(
      any(),
      creatorPubkey: any(named: 'creatorPubkey'),
      taggedPubkeys: any(named: 'taggedPubkeys'),
    ),
  ).thenAnswer(
    (_) => Stream.value(
      VideoCollaboratorStatus(
        videoAddress: video.addressableId!,
        statusByPubkey: {
          for (final pubkey in video.collaboratorPubkeys)
            pubkey: CollaboratorStatus.confirmed,
        },
        isResolved: true,
      ),
    ),
  );
  return repository;
}

/// A third-party viewer whose collaborators have all accepted, so every
/// tagged pubkey renders without the pending decoration.
CollaboratorVisibility _allConfirmed(List<String> pubkeys) =>
    CollaboratorVisibility(
      taggedPubkeys: pubkeys,
      statusByPubkey: {
        for (final pubkey in pubkeys) pubkey: CollaboratorStatus.confirmed,
      },
      currentUserPubkey: _thirdPartyViewer,
      creatorPubkey: _creatorPubkey,
      isResolved: true,
    );

// Stable 64-char hex pubkeys for deterministic tests.
const _creatorPubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _thirdPartyViewer =
    '9999999999999999999999999999999999999999999999999999999999999999';
const String _collaborator1 = syntheticTestPubkey;
const String _collaborator2 = syntheticOtherTestPubkey;
const _inspiredByPubkey =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _reposterPubkey =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
const _audioPubkey =
    'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';
const _audioEventId =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _parentEventId =
    '32e8069cb2f468548236bf743563bfd930b96fe2e5731a4b2f58e38d24df82b2';
const _parentAddressableId =
    '34236:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb:parent-d-tag';

/// Chips dimmed by [Opacity]. Deliberately ignores fully opaque wrappers so
/// the assertion means "nothing is dimmed" rather than "nothing anywhere
/// uses Opacity".
Finder _dimmed() =>
    find.byWidgetPredicate((widget) => widget is Opacity && widget.opacity < 1);

/// Placeholder pills painted by `Skeletonizer` while chip names resolve.
Finder _skeletonChips() =>
    find.byWidgetPredicate((widget) => widget is Skeleton);

AppLocalizations _l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(Scaffold).first));

UserProfile _makeProfile(String pubkey, String name) => UserProfile(
  pubkey: pubkey,
  displayName: name,
  name: name.toLowerCase(),
  rawData: const {},
  createdAt: DateTime(2025),
  eventId: 'evt_$pubkey',
);

const _verifiedMobile = ProofVerificationSummary(
  status: 'verified',
  level: 'verified_mobile',
  version: 1,
);

VideoEvent _makeVideo({
  String id =
      'test_video_id_00000000000000000000000000000000000000000000000000',
  List<String> hashtags = const [],
  List<String> categories = const [],
  List<String> collaboratorPubkeys = const [],
  InspiredByInfo? inspiredByVideo,
  String? inspiredByNpub,
  List<String> inspiredByPubkeys = const [],
  List<ClipSourceCredit> clipSourceCredits = const [],
  List<String>? reposterPubkeys,
  int? nostrRepostCount,
  String? audioEventId,
  String? title,
  String content = '',
  Map<String, String> rawTags = const {},
  int originalLoops = 1500,
  int createdAt = 1700000000,
  String? publishedAt,
  List<List<String>> nostrEventTags = const [],
  String? addressableDTag,
  ProofVerificationSummary? proofSummary,
}) => VideoEvent(
  id: id,
  pubkey: _creatorPubkey,
  createdAt: createdAt,
  content: content,
  timestamp: DateTime.fromMillisecondsSinceEpoch(createdAt * 1000),
  title: title,
  videoUrl: 'https://example.com/video.mp4',
  hashtags: hashtags,
  categories: categories,
  collaboratorPubkeys: collaboratorPubkeys,
  inspiredByVideo: inspiredByVideo,
  inspiredByNpub: inspiredByNpub,
  inspiredByPubkeys: inspiredByPubkeys,
  clipSourceCredits: clipSourceCredits,
  reposterPubkeys: reposterPubkeys,
  nostrRepostCount: nostrRepostCount,
  audioEventId: audioEventId,
  originalLoops: originalLoops,
  rawTags: rawTags,
  proofSummary: proofSummary,
  publishedAt: publishedAt,
  nostrEventTags: nostrEventTags,
  addressableDTag: addressableDTag,
);

final _testAudio = AudioEvent(
  id: _audioEventId,
  pubkey: _audioPubkey,
  createdAt: 1700000000,
  title: 'Test Sound',
  source: 'Test Artist',
  url: 'https://example.com/audio.aac',
);

void main() {
  late _MockVideoInteractionsBloc mockInteractionsBloc;
  late _MockVideoRepostersCubit mockRepostersCubit;
  late _MockVideosRepository mockVideosRepository;
  late UrlLauncherPlatform originalUrlLauncherPlatform;
  late UrlLauncherTestDouble urlLauncher;
  late SharedPreferences statsPrefs;

  setUp(() async {
    originalUrlLauncherPlatform = UrlLauncherPlatform.instance;
    urlLauncher = UrlLauncherTestDouble();
    UrlLauncherPlatform.instance = urlLauncher;

    // Stats visibility defaults to total loops only; these suites exercise the
    // sheet's date and loops content, so all three switches are turned on.
    SharedPreferences.setMockInitialValues({
      StatsVisibilityPreferences.showTotalLoopsKey: true,
      StatsVisibilityPreferences.showVideoLoopsKey: true,
      StatsVisibilityPreferences.showPublishedDateKey: true,
    });
    statsPrefs = await SharedPreferences.getInstance();

    mockVideosRepository = _MockVideosRepository();
    mockInteractionsBloc = _MockVideoInteractionsBloc();
    when(
      () => mockInteractionsBloc.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(() => mockInteractionsBloc.state).thenReturn(
      const VideoInteractionsState(
        status: VideoInteractionsStatus.success,
        likeCount: 250,
        commentCount: 42,
        repostCount: 15,
      ),
    );

    mockRepostersCubit = _MockVideoRepostersCubit();
    when(
      () => mockRepostersCubit.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(
      () => mockRepostersCubit.state,
    ).thenReturn(const VideoRepostersState(isLoading: false));
    when(() => mockRepostersCubit.close()).thenAnswer((_) async {});
    when(
      () => mockVideosRepository.fetchVideoWithStatsForRouteId(any()),
    ).thenAnswer((_) async => null);
  });

  tearDown(() {
    UrlLauncherPlatform.instance = originalUrlLauncherPlatform;
  });

  /// Pumps a metadata widget inside the required provider tree.
  Widget buildSubject({
    required Widget child,
    ThemeData? theme,
    List<Override> providerOverrides = const [],
    VideoRepostersState? repostersState,
    SharedPreferences? sharedPreferences,
  }) {
    if (repostersState != null) {
      when(() => mockRepostersCubit.state).thenReturn(repostersState);
    }

    return UncontrolledProviderScope(
      container: ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(
            sharedPreferences ?? statsPrefs,
          ),
          videosRepositoryProvider.overrideWithValue(mockVideosRepository),
          ...providerOverrides,
        ],
      ),
      child: MaterialApp(
        theme: theme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider<VideoInteractionsBloc>.value(
                value: mockInteractionsBloc,
              ),
              BlocProvider<VideoRepostersCubit>.value(
                value: mockRepostersCubit,
              ),
            ],
            child: child,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Overview section
  // ---------------------------------------------------------------------------
  group('_OverviewSection (via $MetadataExpandedSheet)', () {
    testWidgetsWithSurfaceSize(
      'shows the Classic Vine chip in the sheet without other badges',
      (tester) async {
        final video =
            _makeVideo(
              publishedAt: '1451606400',
              rawTags: const {'platform': 'vine'},
            ).copyWith(
              videoUrl: 'https://media.divine.video/${'a' * 64}.mp4',
              isArchiveVerificationUnknown: true,
            );

        await tester.pumpWidget(
          buildSubject(
            child: MetadataExpandedSheet(video: video),
            theme: VineTheme.theme,
          ),
        );

        final l10n = _l10n(tester);
        expect(find.byType(MetadataBadgesRow), findsOneWidget);
        expect(find.text(l10n.commentsEmptyClassicVineTitle), findsOneWidget);
        expect(find.text(l10n.metadataBadgeNotDivine), findsNothing);
        expect(
          find.textContaining(l10n.metadataBadgeHumanMade),
          findsNothing,
        );
      },
    );

    testWidgetsWithSurfaceSize(
      'hides the Classic Vine chip when the server rejected the archive',
      (tester) async {
        final video =
            _makeVideo(
              publishedAt: '1451606400',
              rawTags: const {'platform': 'vine'},
            ).copyWith(
              videoUrl: 'https://media.divine.video/${'a' * 64}.mp4',
              isVerifiedArchive: false,
              isArchiveVerificationUnknown: false,
            );

        await tester.pumpWidget(
          buildSubject(
            child: MetadataExpandedSheet(video: video),
            theme: VineTheme.theme,
          ),
        );

        expect(
          find.text(_l10n(tester).commentsEmptyClassicVineTitle),
          findsNothing,
        );
      },
    );

    testWidgetsWithSurfaceSize(
      'renders fetched parent context for a video reply',
      (tester) async {
        final video = _makeVideo(
          title: 'Comment video',
          rawTags: const {
            'A': _parentAddressableId,
            'E': _parentEventId,
            'K': '34236',
            'a': _parentAddressableId,
          },
          inspiredByVideo: const InspiredByInfo(
            addressableId: _parentAddressableId,
          ),
        );
        final parentVideo = _makeVideo(
          title: 'Original cat video',
          content: 'where the reply belongs',
        );
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            _parentAddressableId,
          ),
        ).thenAnswer((_) async => parentVideo);

        await tester.pumpWidget(
          buildSubject(child: MetadataExpandedSheet(video: video)),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('In reply to'), findsOneWidget);
        expect(find.text('Reply to Original cat video'), findsOneWidget);
        expect(find.textContaining('Inspired by'), findsNothing);
        verify(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            _parentAddressableId,
          ),
        ).called(1);
      },
    );

    testWidgetsWithSurfaceSize('renders title and description when present', (
      tester,
    ) async {
      final video = _makeVideo(title: 'Who knew?', content: 'A description');

      await tester.pumpWidget(
        buildSubject(child: MetadataExpandedSheet(video: video)),
      );

      expect(find.text('Who knew?'), findsOneWidget);
      expect(find.text('A description'), findsOneWidget);
    });

    testWidgetsWithSurfaceSize('renders description with clickable rich text', (
      tester,
    ) async {
      final video = _makeVideo(
        title: 'Who knew?',
        content: 'Read more at https://example.com/docs #proof',
      );

      await tester.pumpWidget(
        buildSubject(child: MetadataExpandedSheet(video: video)),
      );

      expect(find.text('Who knew?'), findsOneWidget);
      expect(find.byType(LinkifiedText), findsNWidgets(2));
    });

    testWidgetsWithSurfaceSize('renders title with clickable rich text', (
      tester,
    ) async {
      final video = _makeVideo(title: '@shutupphia FOLLOW HER');

      await tester.pumpWidget(
        buildSubject(child: MetadataExpandedSheet(video: video)),
      );

      expect(find.text('@shutupphia FOLLOW HER'), findsOneWidget);
      expect(find.byType(LinkifiedText), findsOneWidget);
    });

    for (final (name, theme, colors) in [
      ('dark', VineTheme.theme, VineTheme.darkColors),
      ('light', VineTheme.lightTheme, VineTheme.lightColors),
    ]) {
      testWidgetsWithSurfaceSize('underlines links inside a bold $name title', (
        tester,
      ) async {
        final video = _makeVideo(
          title: 'Read #topic https://example.com @creator',
        );
        await tester.pumpWidget(
          buildSubject(
            theme: theme,
            child: MetadataExpandedSheet(video: video),
          ),
        );

        final text = tester.widget<Text>(
          find.descendant(
            of: find.byType(LinkifiedText),
            matching: find.byType(Text),
          ),
        );
        final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
        final links = spans.where((span) => span.recognizer != null);
        expect(links, hasLength(3));
        for (final link in links) {
          expect(link.style?.fontWeight, FontWeight.w700);
          expect(link.style?.color, colors.link);
          expect(link.style?.decoration, TextDecoration.underline);
          expect(link.style?.decorationColor, colors.link);
        }
      });
    }

    testWidgetsWithSurfaceSize(
      'still renders the section without title or description',
      (tester) async {
        final video = _makeVideo();

        await tester.pumpWidget(
          buildSubject(child: MetadataExpandedSheet(video: video)),
        );

        // Stats row is always visible.
        expect(find.byType(MetadataStatsRow), findsOneWidget);
        // The title text must not appear since the video has no title.
        expect(find.text('Who knew?'), findsNothing);
        // The date renders even with no title or description. The visible
        // text is just the date — "Posted on …" is the screen-reader label.
        final expectedDate = DateFormat.yMMMMd('en').format(
          DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000, isUtc: true),
        );
        expect(find.text(expectedDate), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize('renders posted date for a recent post', (
      tester,
    ) async {
      final video = _makeVideo(title: 'Who knew?', content: 'A description');

      await tester.pumpWidget(
        buildSubject(child: MetadataExpandedSheet(video: video)),
      );

      final expectedDate = DateFormat.yMMMMd('en').format(
        DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000, isUtc: true),
      );
      expect(find.text(expectedDate), findsOneWidget);
    });

    testWidgetsWithSurfaceSize(
      'prefers published_at for the visible posted date',
      (tester) async {
        const publishedAt = 1700604800;
        final video = _makeVideo(
          title: 'Who knew?',
          content: 'A description',
          publishedAt: '$publishedAt',
        );

        await tester.pumpWidget(
          buildSubject(child: MetadataExpandedSheet(video: video)),
        );

        final expectedDate = DateFormat.yMMMMd('en').format(
          DateTime.fromMillisecondsSinceEpoch(publishedAt * 1000, isUtc: true),
        );
        expect(find.text(expectedDate), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'hides posted date when an original Vine has no original date',
      (tester) async {
        const importedAt = 1777489813;
        final video = _makeVideo(
          id: '0e5e24db5148c7eda48b874dd44d5365071020e131a4f399f3ea6c7b996d3196',
          title: 'Classic vine',
          content: 'From the archive',
          createdAt: importedAt,
          rawTags: {'platform': 'vine'},
        );

        await tester.pumpWidget(
          buildSubject(child: MetadataExpandedSheet(video: video)),
        );

        final importedDate = DateFormat.yMMMMd('en').format(
          DateTime.fromMillisecondsSinceEpoch(importedAt * 1000, isUtc: true),
        );
        expect(find.text(importedDate), findsNothing);
        expect(
          find.descendant(
            of: find.byType(LinkifiedText),
            matching: find.text('From the archive'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgetsWithSurfaceSize('shows the caption once for an original Vine', (
      tester,
    ) async {
      final video = _makeVideo(
        title: 'Same caption',
        content: 'Same caption',
        rawTags: const {'platform': 'vine'},
      );

      await tester.pumpWidget(
        buildSubject(child: MetadataExpandedSheet(video: video)),
      );

      expect(
        find.descendant(
          of: find.byType(LinkifiedText),
          matching: find.text('Same caption'),
        ),
        findsOneWidget,
      );
    });

    testWidgetsWithSurfaceSize(
      'shows only the description when an original Vine caption is followed '
      'by stats',
      (tester) async {
        final video = _makeVideo(
          title: 'Same caption',
          content: 'Same caption\n\nOriginal stats: 3 loops - 2 likes',
          rawTags: const {'platform': 'vine'},
        );

        await tester.pumpWidget(
          buildSubject(child: MetadataExpandedSheet(video: video)),
        );

        // Exact match: only a separate headline renders the bare caption.
        expect(
          find.descendant(
            of: find.byType(LinkifiedText),
            matching: find.text('Same caption'),
          ),
          findsNothing,
        );
        expect(
          find.text('Same caption\n\nOriginal stats: 3 loops - 2 likes'),
          findsOneWidget,
        );
      },
    );

    testWidgetsWithSurfaceSize(
      'shows an original Vine hashtag caption only as chips',
      (tester) async {
        final video = _makeVideo(
          title: '#windowsxp #glenn',
          content:
              '#windowsxp #glenn\n\nOriginal stats: 3 loops - 2 likes'
              '\n\n#windowsxp #glenn',
          hashtags: const ['windowsxp', 'glenn'],
          rawTags: const {'platform': 'vine'},
        );

        await tester.pumpWidget(
          buildSubject(child: MetadataExpandedSheet(video: video)),
        );

        expect(
          find.descendant(
            of: find.byType(LinkifiedText),
            matching: find.text('Original stats: 3 loops - 2 likes'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(LinkifiedText),
            matching: find.textContaining('#windowsxp'),
          ),
          findsNothing,
        );
        expect(find.text('windowsxp'), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'shows an original Vine sentence without the hashtags its import '
      'repeats',
      (tester) async {
        final video = _makeVideo(
          title: 'Two startup sounds together. #windowsxp #outoftune',
          content:
              'Two startup sounds together. #windowsxp #outoftune'
              '\n\nOriginal stats: 3 loops - 2 likes'
              '\n\n#windowsxp #outoftune',
          hashtags: const ['windowsxp', 'outoftune'],
          rawTags: const {'platform': 'vine'},
        );

        await tester.pumpWidget(
          buildSubject(child: MetadataExpandedSheet(video: video)),
        );

        expect(
          find.text(
            'Two startup sounds together.\n\n'
            'Original stats: 3 loops - 2 likes',
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(LinkifiedText),
            matching: find.textContaining('#windowsxp'),
          ),
          findsNothing,
        );
        expect(find.text('windowsxp'), findsOneWidget);
        expect(find.text('outoftune'), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'keeps a hashtag too long to be a chip in the description',
      (tester) async {
        final pastedList = 'VineHashtagsMasterList' * 10;
        final video = _makeVideo(
          title: 'Vine video',
          content: 'Caption\n#$pastedList',
          hashtags: [pastedList],
        );

        await tester.pumpWidget(
          buildSubject(child: MetadataExpandedSheet(video: video)),
        );

        expect(find.text('Caption\n#$pastedList'), findsOneWidget);
        expect(find.text(pastedList), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize('trims blank lines around the description', (
      tester,
    ) async {
      final video = _makeVideo(
        title: 'Vine video',
        content: '\n\nOriginal stats: 3 loops - 2 likes\n',
        rawTags: const {'platform': 'vine'},
      );

      await tester.pumpWidget(
        buildSubject(child: MetadataExpandedSheet(video: video)),
      );

      expect(
        find.descendant(
          of: find.byType(LinkifiedText),
          matching: find.text('Original stats: 3 loops - 2 likes'),
        ),
        findsOneWidget,
      );
    });

    testWidgetsWithSurfaceSize('omits a whitespace-only description', (
      tester,
    ) async {
      final video = _makeVideo(title: 'Who knew?', content: ' \n\n ');

      await tester.pumpWidget(
        buildSubject(child: MetadataExpandedSheet(video: video)),
      );

      // Only the title is a LinkifiedText; a blank description adds no row.
      expect(find.byType(LinkifiedText), findsOneWidget);
    });

    testWidgetsWithSurfaceSize(
      'renders farewell-day date when original Vine has a published_at tag',
      (tester) async {
        const publishedAt = 1484627482;
        final video = _makeVideo(
          title: 'Final vine',
          content: 'Thanks for everything',
          createdAt: 1777489813,
          publishedAt: '$publishedAt',
          rawTags: const {'platform': 'vine', 'published_at': '1484627482'},
        );

        await tester.pumpWidget(
          buildSubject(child: MetadataExpandedSheet(video: video)),
        );

        final expectedDate = DateFormat.yMMMMd('en').format(
          DateTime.fromMillisecondsSinceEpoch(publishedAt * 1000, isUtc: true),
        );
        expect(find.text(expectedDate), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'renders Vine-era date for a classic vine timestamp',
      (tester) async {
        // 2012-12-11 21:38 UTC — a classic Vine-era timestamp.
        final video = _makeVideo(
          title: 'Classic vine',
          content: 'From the archives',
          createdAt: 1355261891,
        );

        await tester.pumpWidget(
          buildSubject(child: MetadataExpandedSheet(video: video)),
        );

        // Year 2012 must be visible regardless of locale-specific month name.
        expect(find.textContaining('2012'), findsWidgets);
      },
    );

    testWidgetsWithSurfaceSize(
      'applies labelSmall typography with onSurfaceVariant color',
      (tester) async {
        final video = _makeVideo(title: 'Who knew?');

        await tester.pumpWidget(
          buildSubject(child: MetadataExpandedSheet(video: video)),
        );

        final expectedDate = DateFormat.yMMMMd('en').format(
          DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000, isUtc: true),
        );
        final dateText = tester.widget<Text>(find.text(expectedDate));
        expect(dateText.style?.fontSize, equals(11));
        expect(dateText.style?.fontWeight, equals(FontWeight.w600));
        expect(dateText.style?.color, equals(VineTheme.onSurfaceVariant));
      },
    );

    testWidgetsWithSurfaceSize(
      'wraps the date in a Semantics with the localized label',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          final video = _makeVideo(title: 'Who knew?');

          await tester.pumpWidget(
            buildSubject(child: MetadataExpandedSheet(video: video)),
          );

          final expectedDate = DateFormat.yMMMMd('en').format(
            DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000, isUtc: true),
          );
          final l10n = _l10n(tester);
          final node = tester.getSemantics(find.text(expectedDate));
          expect(
            node.label,
            contains(l10n.metadataPostedDateSemantics(expectedDate)),
          );
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgetsWithSurfaceSize(
      'shows the posted date once the viewer turns publish date on',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          StatsVisibilityPreferences.showPublishedDateKey: false,
        });
        final dateOffPrefs = await SharedPreferences.getInstance();
        final video = _makeVideo(title: 'Who knew?');

        await tester.pumpWidget(
          buildSubject(
            child: MetadataExpandedSheet(video: video),
            sharedPreferences: dateOffPrefs,
          ),
        );
        final settings = ProviderScope.containerOf(
          tester.element(find.byType(MetadataExpandedSheet)),
        ).read(statsVisibilityPreferencesProvider);
        final expectedDate = DateFormat.yMMMMd('en').format(
          DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000, isUtc: true),
        );
        expect(find.text(expectedDate), findsNothing);

        await tester.runAsync(() => settings.setShowPublishedDate(true));
        await tester.pump();

        expect(find.text(expectedDate), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'hides the posted date when the viewer turns publish date off',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          StatsVisibilityPreferences.showPublishedDateKey: false,
        });
        final dateOffPrefs = await SharedPreferences.getInstance();
        final video = _makeVideo(title: 'Who knew?');

        await tester.pumpWidget(
          buildSubject(
            child: MetadataExpandedSheet(video: video),
            sharedPreferences: dateOffPrefs,
          ),
        );

        final expectedDate = DateFormat.yMMMMd('en').format(
          DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000, isUtc: true),
        );
        expect(find.text(expectedDate), findsNothing);
        // The rest of the overview still renders.
        expect(find.text('Who knew?'), findsOneWidget);
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Stats row
  // ---------------------------------------------------------------------------
  group(MetadataStatsRow, () {
    testWidgetsWithSurfaceSize('renders all four stat columns with counts', (
      tester,
    ) async {
      final video = _makeVideo();

      await tester.pumpWidget(
        buildSubject(child: MetadataStatsRow(video: video)),
      );

      expect(find.text('1.5K'), findsOneWidget); // originalLoops
      expect(find.text('250'), findsOneWidget); // likeCount
      expect(find.text('42'), findsOneWidget); // commentCount
      expect(find.text('15'), findsOneWidget); // repostCount
      final l10n = _l10n(tester);
      expect(
        find.text(l10n.metadataLoopsLabel(video.totalLoops)),
        findsOneWidget,
      );
      expect(find.text(l10n.metadataLikesLabel), findsOneWidget);
      expect(find.text(l10n.metadataCommentsLabel), findsOneWidget);
      expect(find.text(l10n.metadataRepostsLabel), findsOneWidget);
    });

    testWidgetsWithSurfaceSize('uses singular Loop label when count is 1', (
      tester,
    ) async {
      final video = _makeVideo(originalLoops: 1);

      await tester.pumpWidget(
        buildSubject(child: MetadataStatsRow(video: video)),
      );

      final l10n = _l10n(tester);
      expect(find.text(l10n.metadataLoopsLabel(1)), findsOneWidget);
    });

    testWidgetsWithSurfaceSize('shows dash when loading', (tester) async {
      when(() => mockInteractionsBloc.state).thenReturn(
        const VideoInteractionsState(status: VideoInteractionsStatus.loading),
      );

      final video = _makeVideo();
      await tester.pumpWidget(
        buildSubject(child: MetadataStatsRow(video: video)),
      );

      // Likes, Comments, Reposts show dash; Loops is static.
      expect(find.text('—'), findsNWidgets(3));
    });

    testWidgetsWithSurfaceSize(
      'shows Vine and Divine breakdown for classic Vines',
      (tester) async {
        // Combined display counts in the mock bloc state are 250/42/15;
        // the archival baselines below leave 50/12/5 as the Divine share.
        final video = _makeVideo(
          rawTags: const {'platform': 'vine', 'views': '3020'},
        ).copyWith(originalLikes: 200, originalComments: 30);

        await tester.pumpWidget(
          buildSubject(
            child: MetadataStatsRow(video: video.copyWith(originalReposts: 10)),
          ),
        );

        final l10n = _l10n(tester);
        expect(find.text(l10n.metadataVineStatsLabel), findsOneWidget);
        expect(
          find.text(l10n.metadataVineStatsLine('1.5K', '200', '30', '10')),
          findsOneWidget,
        );
        expect(find.text(l10n.metadataDivineStatsLabel), findsOneWidget);
        expect(
          find.text(l10n.metadataDivineStatsLine('3.02K', '50', '12', '5')),
          findsOneWidget,
        );
      },
    );

    testWidgetsWithSurfaceSize(
      'counts the higher of live loops and views as the Divine share',
      (tester) async {
        final video = _makeVideo(
          rawTags: const {'platform': 'vine', 'views': '359'},
        ).copyWith(liveLoops: 400, originalLikes: 200);

        await tester.pumpWidget(
          buildSubject(child: MetadataStatsRow(video: video)),
        );

        final l10n = _l10n(tester);
        expect(
          find.text(l10n.metadataDivineStatsLine('400', '50', '42', '15')),
          findsOneWidget,
        );
      },
    );

    testWidgetsWithSurfaceSize(
      'falls back to live nostr counts in the breakdown while loading',
      (tester) async {
        when(() => mockInteractionsBloc.state).thenReturn(
          const VideoInteractionsState(status: VideoInteractionsStatus.loading),
        );

        final video = _makeVideo(
          rawTags: const {'platform': 'vine', 'views': '3020'},
        ).copyWith(originalLikes: 200, nostrLikeCount: 50);

        await tester.pumpWidget(
          buildSubject(child: MetadataStatsRow(video: video)),
        );

        final l10n = _l10n(tester);
        expect(
          find.text(l10n.metadataDivineStatsLine('3.02K', '50', '0', '0')),
          findsOneWidget,
        );
      },
    );

    testWidgetsWithSurfaceSize(
      'hides the per-source breakdown for non-Vine videos',
      (tester) async {
        final video = _makeVideo();

        await tester.pumpWidget(
          buildSubject(child: MetadataStatsRow(video: video)),
        );

        final l10n = _l10n(tester);
        expect(find.text(l10n.metadataVineStatsLabel), findsNothing);
        expect(find.text(l10n.metadataDivineStatsLabel), findsNothing);
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Creator section
  // ---------------------------------------------------------------------------
  group(MetadataCreatorSection, () {
    testWidgetsWithSurfaceSize('renders creator chip with profile name', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(
          providerOverrides: [
            fetchUserProfileProvider(_creatorPubkey).overrideWith(
              (ref) async => _makeProfile(_creatorPubkey, 'Sebastian Heit'),
            ),
          ],
          child: const MetadataCreatorSection(pubkey: _creatorPubkey),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Creator'), findsOneWidget);
      expect(find.text('Sebastian Heit'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------------
  // Badges row
  // ---------------------------------------------------------------------------
  group(MetadataBadgesRow, () {
    testWidgetsWithSurfaceSize(
      'labels a 2016 Vine while server verification is unavailable',
      (tester) async {
        final video = _makeVideo(
          publishedAt: '1451606400',
          rawTags: const {'platform': 'vine'},
        ).copyWith(isArchiveVerificationUnknown: true);
        await tester.pumpWidget(
          buildSubject(child: MetadataBadgesRow(video: video)),
        );

        expect(
          find.text(_l10n(tester).commentsEmptyClassicVineTitle),
          findsOneWidget,
        );
      },
    );

    testWidgetsWithSurfaceSize('does not label a Vine published after 2017', (
      tester,
    ) async {
      final video = _makeVideo(
        publishedAt: '1700000000',
        rawTags: const {'platform': 'vine'},
      ).copyWith(isArchiveVerificationUnknown: true);
      await tester.pumpWidget(
        buildSubject(child: MetadataBadgesRow(video: video)),
      );

      expect(
        find.text(_l10n(tester).commentsEmptyClassicVineTitle),
        findsNothing,
      );
    });

    testWidgetsWithSurfaceSize('shows Human-Made only after verification', (
      tester,
    ) async {
      final tagged = _makeVideo(rawTags: {'verification': 'verified_mobile'});
      for (final summary in [
        null,
        const ProofVerificationSummary(status: 'present', version: 1),
      ]) {
        await tester.pumpWidget(
          buildSubject(
            child: MetadataBadgesRow(
              video: tagged.copyWith(proofSummary: summary),
            ),
          ),
        );
        final label = _l10n(tester).metadataBadgeHumanMade;
        expect(find.textContaining(label), findsNothing);
        expect(find.bySemanticsLabel(RegExp(label)), findsNothing);
      }
      final video = tagged.copyWith(proofSummary: _verifiedMobile);
      await tester.pumpWidget(
        buildSubject(child: MetadataBadgesRow(video: video)),
      );

      final l10n = _l10n(tester);
      expect(find.textContaining(l10n.metadataBadgeHumanMade), findsOneWidget);
    });

    testWidgetsWithSurfaceSize(
      'renders the divine-mark icon next to the Human-Made label',
      (tester) async {
        final video = _makeVideo(proofSummary: _verifiedMobile);
        await tester.pumpWidget(
          buildSubject(child: MetadataBadgesRow(video: video)),
        );

        final l10n = _l10n(tester);
        expect(
          find.textContaining(l10n.metadataBadgeHumanMade),
          findsOneWidget,
        );
        final icon = tester.widget<DivineIcon>(find.byType(DivineIcon));
        expect(icon.icon, equals(DivineIconName.divineMark));
      },
    );

    testWidgetsWithSurfaceSize('renders Not Divine badge for external videos', (
      tester,
    ) async {
      final video = _makeVideo();
      await tester.pumpWidget(
        buildSubject(child: MetadataBadgesRow(video: video)),
      );

      // Default test video URL is example.com (not Divine hosted)
      final l10n = _l10n(tester);
      expect(find.text(l10n.metadataBadgeNotDivine), findsOneWidget);
    });

    testWidgetsWithSurfaceSize('verified web proof suppresses Not Divine', (
      tester,
    ) async {
      final video = _makeVideo(
        proofSummary: const ProofVerificationSummary(
          status: 'verified',
          level: 'verified_web',
          version: 1,
        ),
      );
      await tester.pumpWidget(
        buildSubject(child: MetadataBadgesRow(video: video)),
      );

      final l10n = _l10n(tester);
      expect(find.textContaining(l10n.metadataBadgeHumanMade), findsOneWidget);
      expect(find.text(l10n.metadataBadgeNotDivine), findsNothing);
    });

    testWidgetsWithSurfaceSize(
      'replaces the Human-Made badge once the backend rejected the proof',
      (tester) async {
        final video = _makeVideo(
          rawTags: {'verification': 'verified_mobile'},
          proofSummary: const ProofVerificationSummary(
            status: 'invalid',
            version: 1,
          ),
        );
        await tester.pumpWidget(
          buildSubject(child: MetadataBadgesRow(video: video)),
        );

        final l10n = _l10n(tester);
        expect(find.textContaining(l10n.metadataBadgeHumanMade), findsNothing);
        expect(
          find.bySemanticsLabel(RegExp(l10n.metadataBadgeHumanMade)),
          findsNothing,
        );
        expect(find.text(l10n.metadataBadgeNotDivine), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize('hides when no badges apply', (tester) async {
      // Divine-hosted video with no proof → no badges
      // (isFromDivineServer = true, so Not Divine hidden; no proof = no HM)
      final video = VideoEvent(
        id: 'test_video_id_0000000000000000000000000000000000000000000000000',
        pubkey: _creatorPubkey,
        createdAt: 1700000000,
        content: '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
        videoUrl: 'https://media.divine.video/test/720p.mp4',
      );
      await tester.pumpWidget(
        buildSubject(child: MetadataBadgesRow(video: video)),
      );

      final l10n = _l10n(tester);
      expect(find.text(l10n.metadataBadgeHumanMade), findsNothing);
      expect(find.text(l10n.metadataBadgeNotDivine), findsNothing);
    });
  });

  // ---------------------------------------------------------------------------
  // Tags section
  // ---------------------------------------------------------------------------
  group(MetadataTagsSection, () {
    testWidgetsWithSurfaceSize('renders hashtag chips when tags exist', (
      tester,
    ) async {
      final video = _makeVideo(hashtags: ['sick', 'cool', 'baller']);
      await tester.pumpWidget(
        buildSubject(child: MetadataTagsSection(video: video)),
      );

      // Tags section has no label per Figma spec — only chip text.
      expect(find.text('sick'), findsOneWidget);
      expect(find.text('cool'), findsOneWidget);
      expect(find.text('baller'), findsOneWidget);
      expect(find.text('#'), findsNWidgets(3));
    });

    testWidgetsWithSurfaceSize('prepends classic hashtag for original Vine', (
      tester,
    ) async {
      final video = _makeVideo(rawTags: {'platform': 'vine'});
      await tester.pumpWidget(
        buildSubject(child: MetadataTagsSection(video: video)),
      );

      expect(find.text('classic'), findsOneWidget);
      expect(find.text('#'), findsOneWidget);
    });

    testWidgetsWithSurfaceSize('renders classic and hashtags together', (
      tester,
    ) async {
      final video = _makeVideo(
        hashtags: ['grease'],
        rawTags: {'platform': 'vine'},
      );
      await tester.pumpWidget(
        buildSubject(child: MetadataTagsSection(video: video)),
      );

      expect(find.text('classic'), findsOneWidget);
      expect(find.text('grease'), findsOneWidget);
      // "classic" + "grease" = 2 hashtag chips
      expect(find.text('#'), findsNWidgets(2));
    });

    testWidgetsWithSurfaceSize('omits hashtags over the length limit', (
      tester,
    ) async {
      final pastedList = 'VineHashtagsMasterList' * 10;
      final video = _makeVideo(hashtags: [pastedList, 'funny']);
      await tester.pumpWidget(
        buildSubject(child: MetadataTagsSection(video: video)),
      );

      expect(find.text('funny'), findsOneWidget);
      expect(find.text(pastedList), findsNothing);
      expect(find.text('#'), findsOneWidget);
    });

    testWidgetsWithSurfaceSize('hides when no hashtags and not Classic', (
      tester,
    ) async {
      final video = _makeVideo();
      await tester.pumpWidget(
        buildSubject(child: MetadataTagsSection(video: video)),
      );

      // No hashtag chips should appear.
      expect(find.text('#'), findsNothing);
    });

    testWidgetsWithSurfaceSize('renders category chips with accent colors', (
      tester,
    ) async {
      final video = _makeVideo(
        categories: ['animals', 'music'],
        hashtags: ['cool'],
      );
      await tester.pumpWidget(
        buildSubject(child: MetadataTagsSection(video: video)),
      );

      // Category chips show display name and emoji
      expect(find.text('Animals'), findsOneWidget);
      expect(find.text('Music'), findsOneWidget);
      expect(find.text('🐾'), findsOneWidget);
      expect(find.text('🎸'), findsOneWidget);
      // Hashtag chip still present
      expect(find.text('cool'), findsOneWidget);
      expect(find.text('#'), findsOneWidget);
    });

    testWidgetsWithSurfaceSize('renders only categories when no hashtags', (
      tester,
    ) async {
      final video = _makeVideo(categories: ['sports']);
      await tester.pumpWidget(
        buildSubject(child: MetadataTagsSection(video: video)),
      );

      expect(find.text('Sports'), findsOneWidget);
      expect(find.text('🏆'), findsOneWidget);
      expect(find.text('#'), findsNothing);
    });

    testWidgetsWithSurfaceSize(
      'hashtag chip exposes a tappable button affordance',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          final video = _makeVideo(hashtags: ['comedy']);
          await tester.pumpWidget(
            buildSubject(child: MetadataTagsSection(video: video)),
          );

          // The chip is wrapped in Semantics(button: true) plus a
          // GestureDetector with a non-null onTap — proving the tap target
          // is wired. The actual navigation is exercised by
          // HashtagScreenRouter's own tests.
          final node = tester.getSemantics(find.text('comedy'));
          expect(node.label, contains('comedy'));

          final gesture = tester.widgetList<GestureDetector>(
            find.ancestor(
              of: find.text('comedy'),
              matching: find.byType(GestureDetector),
            ),
          );
          expect(gesture, isNotEmpty);
          expect(gesture.first.onTap, isNotNull);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgetsWithSurfaceSize(
      'hashtag chip tap target meets the 48 dp WCAG minimum (visible '
      'chip stays 40 dp tall)',
      (tester) async {
        final video = _makeVideo(hashtags: ['comedy']);
        await tester.pumpWidget(
          buildSubject(child: MetadataTagsSection(video: video)),
        );

        // The GestureDetector wraps a Padding(vertical: 4) wrapping the
        // visible 40 dp chip — so the tap-target bounds are 48 dp tall
        // while the chip itself remains 40 dp tall.
        final gestureFinder = find.ancestor(
          of: find.text('comedy'),
          matching: find.byType(GestureDetector),
        );
        expect(tester.getSize(gestureFinder).height, equals(48));

        // The visible chip is the Container immediately above the
        // tag's Text — its bounds match the rendered 40 dp height.
        final containerFinder = find
            .ancestor(of: find.text('comedy'), matching: find.byType(Container))
            .first;
        expect(tester.getSize(containerFinder).height, equals(40));
      },
    );

    testWidgetsWithSurfaceSize(
      'hashtag chip Wrap uses runSpacing 0 (so chips own the inter-row '
      'gap via their invisible tap-target padding)',
      (tester) async {
        // The visible 8 dp gap between two rows of hashtag chips is
        // produced by each chip contributing 4 dp of transparent
        // padding above + 4 dp below (see `_HashtagChip`), NOT by
        // `Wrap.runSpacing`. Bumping runSpacing double-counts and
        // breaks the Figma layout. This test pins the contract so a
        // well-meaning "fix the gap" edit fails loudly.
        final video = _makeVideo(hashtags: ['a', 'b', 'c']);
        await tester.pumpWidget(
          buildSubject(child: MetadataTagsSection(video: video)),
        );

        final wrap = tester.widget<Wrap>(find.byType(Wrap));
        expect(
          wrap.runSpacing,
          equals(0.0),
          reason:
              'runSpacing must stay at 0 — the chips own the inter-row '
              'visible gap. See `_HashtagChip` for the full contract.',
        );
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Collaborators section
  // ---------------------------------------------------------------------------
  group(MetadataCollaboratorsSection, () {
    List<Override> collaboratorOverrides({
      required CollaboratorConfirmationRepository? repository,
    }) => [
      ..._thirdPartyViewerOverrides(repository: repository),
      fetchUserProfileProvider(_collaborator1).overrideWith(
        (ref) async => _makeProfile(_collaborator1, 'Josh Musick'),
      ),
      fetchUserProfileProvider(_collaborator2).overrideWith(
        (ref) async => _makeProfile(_collaborator2, 'Dan Spurgin'),
      ),
    ];

    testWidgetsWithSurfaceSize('renders confirmed collaborator chips', (
      tester,
    ) async {
      final video = _makeVideo(
        collaboratorPubkeys: const [_collaborator1, _collaborator2],
        addressableDTag: 'collab-video',
      );
      await tester.pumpWidget(
        buildSubject(
          providerOverrides: collaboratorOverrides(
            repository: _confirmingRepository(video),
          ),
          child: MetadataCollaboratorsSection(video: video),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = _l10n(tester);
      expect(find.text(l10n.metadataCollaboratorsLabel), findsOneWidget);
      expect(find.text('Josh Musick'), findsOneWidget);
      expect(find.text('Dan Spurgin'), findsOneWidget);
    });

    testWidgetsWithSurfaceSize(
      'hides unaccepted collaborators while acceptance status is unavailable',
      (tester) async {
        final video = _makeVideo(
          collaboratorPubkeys: const [_collaborator1, _collaborator2],
          addressableDTag: 'collab-video',
        );
        await tester.pumpWidget(
          buildSubject(
            providerOverrides: collaboratorOverrides(repository: null),
            child: MetadataCollaboratorsSection(video: video),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(_l10n(tester).metadataCollaboratorsLabel),
          findsNothing,
        );
        expect(find.text('Josh Musick'), findsNothing);
        expect(find.text('Dan Spurgin'), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'shows the author their invitees as pending while status is unavailable',
      (tester) async {
        final video = _makeVideo(
          collaboratorPubkeys: const [_collaborator1],
          addressableDTag: 'collab-video',
        );
        await tester.pumpWidget(
          buildSubject(
            providerOverrides: [
              authServiceProvider.overrideWithValue(
                createMockAuthService(currentPublicKeyHex: _creatorPubkey),
              ),
              collaboratorConfirmationRepositoryProvider.overrideWithValue(
                null,
              ),
              fetchUserProfileProvider(_collaborator1).overrideWith(
                (ref) async => _makeProfile(_collaborator1, 'Josh Musick'),
              ),
            ],
            child: MetadataCollaboratorsSection(video: video),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = _l10n(tester);
        expect(find.text('Josh Musick'), findsOneWidget);
        expect(
          find.text(l10n.videoCollaboratorPendingDecoration),
          findsOneWidget,
        );
      },
    );

    testWidgetsWithSurfaceSize('hides when no collaborators', (tester) async {
      final video = _makeVideo();
      await tester.pumpWidget(
        buildSubject(child: MetadataCollaboratorsSection(video: video)),
      );

      final l10n = _l10n(tester);
      expect(find.text(l10n.metadataCollaboratorsLabel), findsNothing);
    });
  });

  // ---------------------------------------------------------------------------
  // Collaborators section body (status-aware rendering)
  // ---------------------------------------------------------------------------
  group(MetadataCollaboratorsSectionBody, () {
    testWidgetsWithSurfaceSize(
      'inviter view: pending chip shows Pending label and is dimmed',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            providerOverrides: [
              fetchUserProfileProvider(_collaborator1).overrideWith(
                (ref) async => _makeProfile(_collaborator1, 'Alice'),
              ),
              fetchUserProfileProvider(_collaborator2).overrideWith(
                (ref) async => _makeProfile(_collaborator2, 'Bob'),
              ),
            ],
            child: const MetadataCollaboratorsSectionBody(
              visibility: CollaboratorVisibility(
                taggedPubkeys: [_collaborator1, _collaborator2],
                statusByPubkey: {
                  _collaborator1: CollaboratorStatus.pending,
                  _collaborator2: CollaboratorStatus.confirmed,
                },
                currentUserPubkey: _creatorPubkey,
                creatorPubkey: _creatorPubkey,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = _l10n(tester);
        // Exactly one chip has the Pending label (Alice).
        expect(
          find.text(l10n.videoCollaboratorPendingDecoration),
          findsOneWidget,
        );
        // The pending chip is the only one wrapped in a dimming Opacity.
        final dimmed = tester.widgetList<Opacity>(_dimmed());
        expect(dimmed, hasLength(1));
        expect(dimmed.first.opacity, closeTo(0.7, 0.001));
      },
    );

    testWidgetsWithSurfaceSize(
      'recipient view (ignored): own chip filtered out',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            providerOverrides: [
              fetchUserProfileProvider(_collaborator1).overrideWith(
                (ref) async => _makeProfile(_collaborator1, 'Alice'),
              ),
              fetchUserProfileProvider(_collaborator2).overrideWith(
                (ref) async => _makeProfile(_collaborator2, 'Bob'),
              ),
            ],
            child: const MetadataCollaboratorsSectionBody(
              visibility: CollaboratorVisibility(
                taggedPubkeys: [_collaborator1, _collaborator2],
                statusByPubkey: {
                  _collaborator1: CollaboratorStatus.ignored,
                  _collaborator2: CollaboratorStatus.confirmed,
                },
                currentUserPubkey: _collaborator1,
                creatorPubkey: _creatorPubkey,
                isResolved: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Alice (current user, ignored) is hidden; Bob is visible.
        expect(find.text('Alice'), findsNothing);
        expect(find.text('Bob'), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'recipient view (ignored, sole collaborator): section shrinks',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            child: const MetadataCollaboratorsSectionBody(
              visibility: CollaboratorVisibility(
                taggedPubkeys: [_collaborator1],
                statusByPubkey: {_collaborator1: CollaboratorStatus.ignored},
                currentUserPubkey: _collaborator1,
                creatorPubkey: _creatorPubkey,
              ),
            ),
          ),
        );

        final l10n = _l10n(tester);
        expect(find.text(l10n.metadataCollaboratorsLabel), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'third-party view: confirmed chip renders with no Pending decoration',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            providerOverrides: [
              fetchUserProfileProvider(_collaborator1).overrideWith(
                (ref) async => _makeProfile(_collaborator1, 'Alice'),
              ),
            ],
            child: const MetadataCollaboratorsSectionBody(
              visibility: CollaboratorVisibility(
                taggedPubkeys: [_collaborator1],
                statusByPubkey: {_collaborator1: CollaboratorStatus.confirmed},
                currentUserPubkey: _reposterPubkey,
                creatorPubkey: _creatorPubkey,
                isResolved: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = _l10n(tester);
        expect(find.text('Alice'), findsOneWidget);
        expect(
          find.text(l10n.videoCollaboratorPendingDecoration),
          findsNothing,
        );
        expect(_dimmed(), findsNothing);
      },
    );

    testWidgets(
      'third-party view: unconfirmed collaborator is not rendered',
      (tester) async {
        // Pre-#6907 a creator-tagged pubkey rendered here regardless of
        // whether they ever accepted, publicly crediting them.
        await tester.pumpWidget(
          buildSubject(
            providerOverrides: [
              fetchUserProfileProvider(_collaborator1).overrideWith(
                (ref) async => _makeProfile(_collaborator1, 'Alice'),
              ),
            ],
            child: const MetadataCollaboratorsSectionBody(
              visibility: CollaboratorVisibility(
                taggedPubkeys: [_collaborator1],
                statusByPubkey: {_collaborator1: CollaboratorStatus.pending},
                currentUserPubkey: _reposterPubkey,
                creatorPubkey: _creatorPubkey,
                isResolved: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Alice'), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'reveals fallback names after the profile grace window',
      (tester) async {
        final profile = Completer<UserProfile?>();

        await tester.pumpWidget(
          buildSubject(
            providerOverrides: [
              fetchUserProfileProvider(
                _collaborator1,
              ).overrideWith((ref) => profile.future),
            ],
            child: MetadataCollaboratorsSectionBody(
              visibility: _allConfirmed(const [_collaborator1]),
            ),
          ),
        );
        await tester.pump();

        final l10n = _l10n(tester);
        expect(_skeletonChips(), findsNWidgets(1));
        expect(find.byType(UserAvatar), findsNothing);

        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(find.text(l10n.metadataCollaboratorsLabel), findsOneWidget);
        expect(_skeletonChips(), findsNothing);

        profile.complete(_makeProfile(_collaborator1, 'Alice'));
        await tester.pumpAndSettle();

        expect(find.text('Alice'), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'holds the row open with one placeholder per tagged collaborator',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            providerOverrides: [
              for (final pubkey in [_collaborator1, _collaborator2])
                fetchUserProfileProvider(
                  pubkey,
                ).overrideWith((ref) => Completer<UserProfile?>().future),
            ],
            child: MetadataCollaboratorsSectionBody(
              visibility: _allConfirmed(const [_collaborator1, _collaborator2]),
            ),
          ),
        );
        await tester.pump();

        // The tagged list is known synchronously, so the row can take its
        // final size while only the names are still in flight.
        expect(
          find.text(_l10n(tester).metadataCollaboratorsLabel),
          findsOneWidget,
        );
        expect(_skeletonChips(), findsNWidgets(2));
        expect(find.byType(UserAvatar), findsNothing);
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Inspired By section
  // ---------------------------------------------------------------------------
  group(MetadataInspiredBySection, () {
    testWidgetsWithSurfaceSize('renders chip when inspired-by exists', (
      tester,
    ) async {
      final video = _makeVideo(
        inspiredByVideo: const InspiredByInfo(
          addressableId: '34236:$_inspiredByPubkey:some-dtag',
        ),
      );

      await tester.pumpWidget(
        buildSubject(
          providerOverrides: [
            fetchUserProfileProvider(_inspiredByPubkey).overrideWith(
              (ref) async =>
                  _makeProfile(_inspiredByPubkey, 'Inspiring Creator'),
            ),
          ],
          child: MetadataInspiredBySection(video: video),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Inspired by'), findsOneWidget);
      expect(find.text('Inspiring Creator'), findsOneWidget);
    });

    testWidgetsWithSurfaceSize('hides when no inspired-by', (tester) async {
      final video = _makeVideo();

      await tester.pumpWidget(
        buildSubject(child: MetadataInspiredBySection(video: video)),
      );

      expect(find.text('Inspired by'), findsNothing);
    });

    testWidgetsWithSurfaceSize(
      'keeps every credited creator from clip sources',
      (tester) async {
        final video = _makeVideo(
          inspiredByVideo: const InspiredByInfo(
            addressableId: '34236:$_inspiredByPubkey:some-dtag',
          ),
          clipSourceCredits: const [
            ClipSourceCredit(
              authorPubkey: _inspiredByPubkey,
              addressableId: '34236:$_inspiredByPubkey:some-dtag',
            ),
            ClipSourceCredit(
              authorPubkey: _collaborator1,
              addressableId: '34236:$_collaborator1:reused-clip',
            ),
          ],
        );

        await tester.pumpWidget(
          buildSubject(
            providerOverrides: [
              fetchUserProfileProvider(_inspiredByPubkey).overrideWith(
                (ref) async =>
                    _makeProfile(_inspiredByPubkey, 'Inspiring Creator'),
              ),
              fetchUserProfileProvider(_collaborator1).overrideWith(
                (ref) async =>
                    _makeProfile(_collaborator1, 'Clip Source Creator'),
              ),
            ],
            child: MetadataInspiredBySection(video: video),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Inspiring Creator'), findsOneWidget);
        expect(find.text('Clip Source Creator'), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'keeps an npub credit beside an inspiring video',
      (tester) async {
        final video = _makeVideo(
          inspiredByVideo: const InspiredByInfo(
            addressableId: '34236:$_inspiredByPubkey:some-dtag',
          ),
          inspiredByNpub: normalizeToNpub(_collaborator1),
        );

        await tester.pumpWidget(
          buildSubject(
            providerOverrides: [
              fetchUserProfileProvider(_inspiredByPubkey).overrideWith(
                (ref) async =>
                    _makeProfile(_inspiredByPubkey, 'Inspiring Creator'),
              ),
              fetchUserProfileProvider(_collaborator1).overrideWith(
                (ref) async =>
                    _makeProfile(_collaborator1, 'Referenced Creator'),
              ),
            ],
            child: MetadataInspiredBySection(video: video),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Inspiring Creator'), findsOneWidget);
        expect(find.text('Referenced Creator'), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'keeps a legacy inspired-by p-tag credit on a reply',
      (tester) async {
        final video = _makeVideo(
          inspiredByPubkeys: const [_inspiredByPubkey],
          nostrEventTags: const [
            ['E', _parentEventId],
            ['K', '34236'],
          ],
        );

        await tester.pumpWidget(
          buildSubject(
            providerOverrides: [
              fetchUserProfileProvider(_inspiredByPubkey).overrideWith(
                (ref) async =>
                    _makeProfile(_inspiredByPubkey, 'Inspiring Creator'),
              ),
            ],
            child: MetadataInspiredBySection(video: video),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Inspiring Creator'), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'keeps the content and clip credits on a reply, not the inspiring video',
      (
        tester,
      ) async {
        VideoEvent video({required bool reply}) => _makeVideo(
          inspiredByNpub: normalizeToNpub(_collaborator1),
          inspiredByVideo: const InspiredByInfo(
            addressableId: '34236:$_inspiredByPubkey:inspiring-d',
          ),
          clipSourceCredits: const [
            ClipSourceCredit(
              authorPubkey: _collaborator2,
              addressableId: '34236:$_collaborator2:reused-clip',
            ),
          ],
          nostrEventTags: reply
              ? const [
                  ['E', _parentEventId],
                  ['K', '34236'],
                ]
              : const [],
        );
        Widget subject(VideoEvent video) => buildSubject(
          providerOverrides: [
            fetchUserProfileProvider(_collaborator1).overrideWith(
              (ref) async => _makeProfile(_collaborator1, 'Referenced Creator'),
            ),
            fetchUserProfileProvider(_collaborator2).overrideWith(
              (ref) async =>
                  _makeProfile(_collaborator2, 'Clip Source Creator'),
            ),
            fetchUserProfileProvider(_inspiredByPubkey).overrideWith(
              (ref) async => _makeProfile(_inspiredByPubkey, 'Inspiring Video'),
            ),
          ],
          child: MetadataInspiredBySection(video: video),
        );

        // Positive control: off a reply the same sources render all credits.
        await tester.pumpWidget(subject(video(reply: false)));
        await tester.pumpAndSettle();
        final l10n = _l10n(tester);
        expect(find.text(l10n.metadataInspiredByLabel), findsOneWidget);
        expect(find.text('Referenced Creator'), findsOneWidget);
        expect(find.text('Clip Source Creator'), findsOneWidget);
        expect(find.text('Inspiring Video'), findsOneWidget);

        await tester.pumpWidget(subject(video(reply: true)));
        await tester.pumpAndSettle();

        // A reply's parent context replaces the inspiring-video credit; the
        // clip it reuses is still credited.
        expect(find.text(l10n.metadataInspiredByLabel), findsOneWidget);
        expect(find.text('Referenced Creator'), findsOneWidget);
        expect(find.text('Clip Source Creator'), findsOneWidget);
        expect(find.text('Inspiring Video'), findsNothing);

        // Unmount explicitly and let Riverpod run its zero-duration disposal
        // task before the test binding checks for leaked timers.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Reposted By section
  // ---------------------------------------------------------------------------
  group(MetadataRepostedBySection, () {
    testWidgetsWithSurfaceSize(
      'holds the row open with one chip per known repost while loading',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(),
            child: MetadataRepostedBySection(
              video: _makeVideo(nostrRepostCount: 3),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.text(_l10n(tester).metadataRepostedByLabel),
          findsOneWidget,
        );
        expect(_skeletonChips(), findsNWidgets(3));
        expect(find.byType(UserAvatar), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'reserves the more button placeholder for popular videos',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(),
            child: MetadataRepostedBySection(
              video: _makeVideo(nostrRepostCount: 4200),
            ),
          ),
        );
        await tester.pump();

        expect(_skeletonChips(), findsNWidgets(6));
      },
    );

    testWidgetsWithSurfaceSize(
      'keeps the more button space while fetched reposter names resolve',
      (tester) async {
        final reposterPubkeys = List.generate(
          7,
          (index) => (index + 1).toRadixString(16).padLeft(64, '0'),
        );

        await tester.pumpWidget(
          buildSubject(
            repostersState: VideoRepostersState(pubkeys: reposterPubkeys),
            providerOverrides: [
              for (final pubkey in reposterPubkeys.take(5))
                fetchUserProfileProvider(
                  pubkey,
                ).overrideWith((ref) => Completer<UserProfile?>().future),
            ],
            child: MetadataRepostedBySection(video: _makeVideo()),
          ),
        );
        await tester.pump();

        expect(
          find.text(_l10n(tester).metadataRepostedByLabel),
          findsOneWidget,
        );
        expect(_skeletonChips(), findsNWidgets(6));
        expect(find.byType(UserAvatar), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'stays hidden while loading when the feed knows of no reposts',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(),
            child: MetadataRepostedBySection(video: _makeVideo()),
          ),
        );
        await tester.pump();

        expect(find.text(_l10n(tester).metadataRepostedByLabel), findsNothing);
        expect(_skeletonChips(), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'stays hidden when the promised repost count is negative',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(),
            child: MetadataRepostedBySection(
              video: _makeVideo(nostrRepostCount: -1),
            ),
          ),
        );
        await tester.pump();

        expect(find.text(_l10n(tester).metadataRepostedByLabel), findsNothing);
        expect(_skeletonChips(), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'drops the placeholders when the relay finds no reposters',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(isLoading: false),
            child: MetadataRepostedBySection(
              video: _makeVideo(nostrRepostCount: 3),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(_l10n(tester).metadataRepostedByLabel), findsNothing);
        expect(_skeletonChips(), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'keeps the row with a retry notice when the read stopped early with '
      'nobody and the feed counts reposts (#10846)',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(
              isLoading: false,
              isComplete: false,
            ),
            child: MetadataRepostedBySection(
              video: _makeVideo(nostrRepostCount: 3),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = _l10n(tester);
        expect(find.text(l10n.metadataRepostedByLabel), findsOneWidget);
        expect(find.text(l10n.videoEngagementListIncomplete), findsOneWidget);
        expect(find.text(l10n.commonRetry), findsOneWidget);
        expect(_skeletonChips(), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'collapses the row when the read stopped early with nobody and the '
      'feed counts no reposts (#10846)',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(
              isLoading: false,
              isComplete: false,
            ),
            child: MetadataRepostedBySection(
              video: _makeVideo(nostrRepostCount: 0),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = _l10n(tester);
        expect(find.text(l10n.metadataRepostedByLabel), findsNothing);
        expect(find.text(l10n.videoEngagementListIncomplete), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'shows the reposters a read found before it stopped, without the '
      'notice (#10846)',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(
              pubkeys: [_reposterPubkey],
              isLoading: false,
              isComplete: false,
            ),
            providerOverrides: [
              fetchUserProfileProvider(_reposterPubkey).overrideWith(
                (ref) async => _makeProfile(_reposterPubkey, 'Improvising'),
              ),
            ],
            child: MetadataRepostedBySection(
              video: _makeVideo(nostrRepostCount: 3),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Improvising'), findsOneWidget);
        expect(
          find.text(_l10n(tester).videoEngagementListIncomplete),
          findsNothing,
        );
      },
    );

    testWidgetsWithSurfaceSize(
      'reads the reposters again when Retry is tapped (#10846)',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(
              isLoading: false,
              isComplete: false,
            ),
            child: MetadataRepostedBySection(
              video: _makeVideo(nostrRepostCount: 3),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(_l10n(tester).commonRetry));

        verify(() => mockRepostersCubit.retry()).called(1);
      },
    );

    testWidgetsWithSurfaceSize('renders reposters fetched from relay', (
      tester,
    ) async {
      final video = _makeVideo();

      await tester.pumpWidget(
        buildSubject(
          repostersState: const VideoRepostersState(
            pubkeys: [_reposterPubkey],
            isLoading: false,
          ),
          providerOverrides: [
            fetchUserProfileProvider(_reposterPubkey).overrideWith(
              (ref) async => _makeProfile(_reposterPubkey, 'Improvising'),
            ),
          ],
          child: MetadataRepostedBySection(video: video),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(_l10n(tester).metadataRepostedByLabel), findsOneWidget);
      expect(find.text('Improvising'), findsOneWidget);
    });

    testWidgetsWithSurfaceSize('renders pre-populated reposterPubkeys', (
      tester,
    ) async {
      final video = _makeVideo(reposterPubkeys: [_reposterPubkey]);

      await tester.pumpWidget(
        buildSubject(
          providerOverrides: [
            fetchUserProfileProvider(_reposterPubkey).overrideWith(
              (ref) async => _makeProfile(_reposterPubkey, 'Improvising'),
            ),
          ],
          child: MetadataRepostedBySection(video: video),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(_l10n(tester).metadataRepostedByLabel), findsOneWidget);
      expect(find.text('Improvising'), findsOneWidget);
    });

    testWidgetsWithSurfaceSize(
      'caps the chips and offers the rest through the full list',
      (tester) async {
        final pubkeys = List<String>.generate(
          12,
          (index) => (index + 1).toRadixString(16).padLeft(64, '0'),
        );

        await tester.pumpWidget(
          buildSubject(
            repostersState: VideoRepostersState(
              pubkeys: pubkeys,
              isLoading: false,
            ),
            providerOverrides: [
              for (final pubkey in pubkeys)
                fetchUserProfileProvider(
                  pubkey,
                ).overrideWith((ref) async => null),
            ],
            child: MetadataRepostedBySection(video: _makeVideo()),
          ),
        );
        await tester.pumpAndSettle();

        // Every reposter would otherwise be a chip that fetches its own
        // profile — a popular video has thousands.
        expect(find.byType(UserAvatar), findsNWidgets(5));
        expect(
          find.text(_l10n(tester).metadataMoreReposters(7)),
          findsOneWidget,
        );
      },
    );

    testWidgetsWithSurfaceSize(
      'the more-reposters button dismisses the sheet before navigating',
      (tester) async {
        // Addressable, so the pushed location has to carry its coordinate.
        final video = _makeVideo(addressableDTag: 'reposted-clip');
        expect(video.addressableId, isNotNull);
        String? pushedLocation;
        final pubkeys = List<String>.generate(
          12,
          (index) => (index + 1).toRadixString(16).padLeft(64, '0'),
        );
        when(
          () => mockRepostersCubit.state,
        ).thenReturn(VideoRepostersState(pubkeys: pubkeys, isLoading: false));

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(
              createMockSharedPreferences(),
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            for (final pubkey in pubkeys)
              fetchUserProfileProvider(
                pubkey,
              ).overrideWith((ref) async => null),
          ],
        );
        addTearDown(container.dispose);

        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      builder: (_) => MultiBlocProvider(
                        providers: [
                          BlocProvider<VideoInteractionsBloc>.value(
                            value: mockInteractionsBloc,
                          ),
                          BlocProvider<VideoRepostersCubit>.value(
                            value: mockRepostersCubit,
                          ),
                        ],
                        child: MetadataRepostedBySection(video: video),
                      ),
                    ),
                    child: const Text('open sheet'),
                  ),
                ),
              ),
            ),
            // The real pattern with no name: the chip must push the typed
            // route's location, recorded whole.
            GoRoute(
              path: VideoEngagementListScreen.repostersPath,
              builder: (context, state) {
                pushedLocation = state.uri.toString();
                return const Scaffold(body: Text('reposters list'));
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        await tester.tap(find.text('open sheet'));
        await tester.pumpAndSettle();

        final moreLabel = _l10n(tester).metadataMoreReposters(7);
        expect(
          find.text(_l10n(tester).metadataRepostedByLabel),
          findsOneWidget,
        );

        await tester.tap(find.text(moreLabel));
        await tester.pumpAndSettle();

        expect(find.text('reposters list'), findsOneWidget);
        expect(
          pushedLocation,
          equals(
            VideoRepostersRouteData(
              eventId: video.id,
              a: video.addressableId,
            ).location,
          ),
        );

        // Every other destination in this sheet hands off the same way:
        // dismiss, then push from the root navigator. Pushing with the sheet
        // still mounted leaves it stacked over the list, so backing out of
        // the list drops the user onto the sheet again instead of the video.
        router.pop();
        await tester.pumpAndSettle();

        expect(find.text('open sheet'), findsOneWidget);
        expect(find.text(_l10n(tester).metadataRepostedByLabel), findsNothing);
      },
    );

    // Pushing your own viewer route from above the tab shell stacks a second
    // shell page (#11097), so a chip naming you goes to your Profile tab.
    testWidgetsWithSurfaceSize(
      'a chip naming you opens your Profile tab, not the viewer route',
      (tester) async {
        when(() => mockRepostersCubit.state).thenReturn(
          const VideoRepostersState(
            pubkeys: [_reposterPubkey],
            isLoading: false,
          ),
        );
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(
              createMockSharedPreferences(),
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            authServiceProvider.overrideWithValue(
              createMockAuthService(currentPublicKeyHex: _reposterPubkey),
            ),
            fetchUserProfileProvider(
              _reposterPubkey,
            ).overrideWith((ref) async => _makeProfile(_reposterPubkey, 'Me')),
          ],
        );
        addTearDown(container.dispose);

        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      builder: (_) => MultiBlocProvider(
                        providers: [
                          BlocProvider<VideoInteractionsBloc>.value(
                            value: mockInteractionsBloc,
                          ),
                          BlocProvider<VideoRepostersCubit>.value(
                            value: mockRepostersCubit,
                          ),
                        ],
                        child: MetadataRepostedBySection(video: _makeVideo()),
                      ),
                    ),
                    child: const Text('open sheet'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: ProfileScreenRouter.pathWithNpub,
              builder: (_, _) => const Scaffold(body: Text('profile tab')),
            ),
            GoRoute(
              path: OtherProfileScreen.pathWithNpub,
              builder: (_, _) => const Scaffold(body: Text('profile viewer')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        await tester.tap(find.text('open sheet'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Me'));
        await tester.pumpAndSettle();

        expect(find.text('profile tab'), findsOneWidget);
        expect(find.text('profile viewer'), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'waits for the chip names before swapping the placeholders out',
      (tester) async {
        final profile = Completer<UserProfile?>();

        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(
              pubkeys: [_reposterPubkey],
              isLoading: false,
            ),
            providerOverrides: [
              fetchUserProfileProvider(
                _reposterPubkey,
              ).overrideWith((ref) => profile.future),
            ],
            child: MetadataRepostedBySection(video: _makeVideo()),
          ),
        );
        await tester.pump();

        // A chip falls back to a generated name while its profile loads.
        // Showing the real chips first would swap every label a moment later
        // and reflow the rows around the new widths, so a placeholder of the
        // known size stands in.
        expect(
          find.text(_l10n(tester).metadataRepostedByLabel),
          findsOneWidget,
        );
        expect(_skeletonChips(), findsNWidgets(1));
        expect(find.byType(UserAvatar), findsNothing);

        profile.complete(_makeProfile(_reposterPubkey, 'Improvising'));
        await tester.pumpAndSettle();

        expect(find.text('Improvising'), findsOneWidget);
        expect(_skeletonChips(), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'reveals fallback chips after the profile grace window',
      (tester) async {
        final profile = Completer<UserProfile?>();

        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(
              pubkeys: [_reposterPubkey],
              isLoading: false,
            ),
            providerOverrides: [
              fetchUserProfileProvider(
                _reposterPubkey,
              ).overrideWith((ref) => profile.future),
            ],
            child: MetadataRepostedBySection(video: _makeVideo()),
          ),
        );
        await tester.pump();

        expect(_skeletonChips(), findsNWidgets(1));

        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(
          find.text(_l10n(tester).metadataRepostedByLabel),
          findsOneWidget,
        );
        expect(_skeletonChips(), findsNothing);
        expect(find.byType(UserAvatar), findsOneWidget);

        profile.complete(_makeProfile(_reposterPubkey, 'Improvising'));
        await tester.pumpAndSettle();

        expect(find.text('Improvising'), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'shows every reposter when they fit under the cap',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(
              pubkeys: [_reposterPubkey],
              isLoading: false,
            ),
            providerOverrides: [
              fetchUserProfileProvider(_reposterPubkey).overrideWith(
                (ref) async => _makeProfile(_reposterPubkey, 'Improvising'),
              ),
            ],
            child: MetadataRepostedBySection(video: _makeVideo()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Improvising'), findsOneWidget);
        expect(find.textContaining('more'), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'hides when relay returns empty and no pre-populated data',
      (tester) async {
        final video = _makeVideo();

        await tester.pumpWidget(
          buildSubject(child: MetadataRepostedBySection(video: video)),
        );
        await tester.pumpAndSettle();

        expect(find.text(_l10n(tester).metadataRepostedByLabel), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize('grows in when the relay answers late', (
      tester,
    ) async {
      final reposters = StreamController<VideoRepostersState>.broadcast();
      addTearDown(reposters.close);
      when(() => mockRepostersCubit.stream).thenAnswer((_) => reposters.stream);

      await tester.pumpWidget(
        buildSubject(
          providerOverrides: [
            fetchUserProfileProvider(_reposterPubkey).overrideWith(
              (ref) async => _makeProfile(_reposterPubkey, 'Improvising'),
            ),
          ],
          child: MetadataRepostedBySection(video: _makeVideo()),
        ),
      );
      await tester.pumpAndSettle();

      final section = find.byType(AnimatedReveal);
      expect(tester.getSize(section).height, 0);

      reposters.add(const VideoRepostersState(pubkeys: [_reposterPubkey]));
      // The reposters are laid out on this frame, but the section is still
      // collapsed — it grows from there rather than snapping the sections
      // below it down.
      await tester.pump();
      final revealingHeight = tester.getSize(section).height;

      await tester.pumpAndSettle();

      expect(find.text(_l10n(tester).metadataRepostedByLabel), findsOneWidget);
      expect(revealingHeight, lessThan(tester.getSize(section).height));
    });

    testWidgetsWithSurfaceSize(
      'stays revealed while a late relay answer widens the row',
      (tester) async {
        final relayPubkeys = List<String>.generate(
          4,
          (index) => (index + 1).toRadixString(16).padLeft(64, '0'),
        );
        final relayProfiles = {
          for (final pubkey in relayPubkeys) pubkey: Completer<UserProfile?>(),
        };

        final reposters = StreamController<VideoRepostersState>.broadcast();
        addTearDown(reposters.close);
        when(
          () => mockRepostersCubit.stream,
        ).thenAnswer((_) => reposters.stream);

        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(),
            providerOverrides: [
              fetchUserProfileProvider(_reposterPubkey).overrideWith(
                (ref) async => _makeProfile(_reposterPubkey, 'Improvising'),
              ),
              for (final entry in relayProfiles.entries)
                fetchUserProfileProvider(
                  entry.key,
                ).overrideWith((ref) => entry.value.future),
            ],
            // Feed consolidation pre-populated a single reposter, so the row
            // is already on screen when the relay answers.
            child: MetadataRepostedBySection(
              video: _makeVideo(reposterPubkeys: const [_reposterPubkey]),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final section = find.byType(AnimatedReveal);
        final revealedHeight = tester.getSize(section).height;
        expect(revealedHeight, greaterThan(0));

        reposters.add(
          VideoRepostersState(pubkeys: [_reposterPubkey, ...relayPubkeys]),
        );
        await tester.pumpAndSettle();

        // Re-gating on the widened set would drop the section to nothing
        // while the four new profiles load — a bigger jump than the one the
        // gate prevents. The already-named chip keeps its place.
        expect(find.text('Improvising'), findsOneWidget);
        expect(find.textContaining('more'), findsNothing);
        expect(tester.getSize(section).height, revealedHeight);

        for (final completer in relayProfiles.values) {
          completer.complete(null);
        }
        await tester.pumpAndSettle();

        expect(find.byType(UserAvatar), findsNWidgets(5));
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Verification section
  // ---------------------------------------------------------------------------
  group(MetadataVerificationSection, () {
    testWidgetsWithSurfaceSize('renders checklist when video has proof data', (
      tester,
    ) async {
      final video = _makeVideo(
        proofSummary: const ProofVerificationSummary(
          status: 'verified',
          version: 1,
          checks: {
            'device_attestation_valid': true,
            'c2pa_manifest_valid': true,
            'pgp_signature_present': true,
            'proofmode_parse_ok': true,
          },
        ),
        rawTags: {
          'verification': 'verified_mobile',
          'device_attestation': 'token_abc',
          'proofmode': '{"pgpSignature":"-----BEGIN PGP SIGNATURE-----"}',
        },
      );
      await tester.pumpWidget(
        buildSubject(child: MetadataVerificationSection(video: video)),
      );

      final l10n = _l10n(tester);
      expect(find.text(l10n.metadataVerificationLabel), findsOneWidget);
      expect(find.text(l10n.metadataDeviceAttestation), findsOneWidget);
      expect(find.text(l10n.metadataPgpSignature), findsOneWidget);
      expect(find.text(l10n.metadataC2paCredentials), findsOneWidget);
      expect(find.text(l10n.metadataProofManifest), findsOneWidget);
      // PGP presence alone must not earn a check. C2PA can pass on
      // the backend even when the compact event has no manifest tag.
      DivineIconName iconFor(String label) {
        final row = find
            .ancestor(of: find.text(label), matching: find.byType(Row))
            .first;
        return tester
            .widget<DivineIcon>(
              find.descendant(of: row, matching: find.byType(DivineIcon)),
            )
            .icon;
      }

      expect(iconFor(l10n.metadataDeviceAttestation), DivineIconName.check);
      expect(iconFor(l10n.metadataPgpSignature), DivineIconName.x);
      expect(iconFor(l10n.metadataC2paCredentials), DivineIconName.check);
      expect(iconFor(l10n.metadataProofManifest), DivineIconName.check);
    });

    testWidgetsWithSurfaceSize('tells a screen reader which checks passed', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final video = _makeVideo(
        proofSummary: const ProofVerificationSummary(
          status: 'verified',
          version: 1,
          checks: {
            'device_attestation_valid': true,
            'pgp_signature_present': true,
          },
        ),
        rawTags: {
          'verification': 'verified_mobile',
          'device_attestation': 'token_abc',
        },
      );
      await tester.pumpWidget(
        buildSubject(child: MetadataVerificationSection(video: video)),
      );

      final l10n = _l10n(tester);
      expect(
        find.bySemanticsLabel(
          l10n.metadataVerificationCheckPassedSemanticsLabel(
            l10n.metadataDeviceAttestation,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          l10n.metadataVerificationCheckUnconfirmedSemanticsLabel(
            l10n.metadataPgpSignature,
          ),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgetsWithSurfaceSize('hides when the backend rejected the proof', (
      tester,
    ) async {
      final video = _makeVideo(
        rawTags: {'device_attestation': 'token_abc'},
        proofSummary: const ProofVerificationSummary(
          status: 'invalid',
          version: 1,
        ),
      );
      await tester.pumpWidget(
        buildSubject(child: MetadataVerificationSection(video: video)),
      );

      final l10n = _l10n(tester);
      expect(find.text(l10n.metadataVerificationLabel), findsNothing);
      expect(find.text(l10n.metadataDeviceAttestation), findsNothing);
    });

    testWidgetsWithSurfaceSize('hides when no proof data', (tester) async {
      final video = _makeVideo();
      await tester.pumpWidget(
        buildSubject(child: MetadataVerificationSection(video: video)),
      );

      final l10n = _l10n(tester);
      expect(find.text(l10n.metadataVerificationLabel), findsNothing);
    });

    testWidgetsWithSurfaceSize(
      'tapping the header explains every check and the missing-check caveat',
      (tester) async {
        final video = _makeVideo(proofSummary: _verifiedMobile);
        await tester.pumpWidget(
          buildSubject(child: MetadataVerificationSection(video: video)),
        );

        final l10n = _l10n(tester);
        await tester.tap(find.text(l10n.metadataVerificationLabel));
        await tester.pumpAndSettle();

        expect(find.byType(MetadataVerificationInfoSheet), findsOneWidget);
        expect(find.text(l10n.metadataVerificationInfoTitle), findsOneWidget);
        expect(
          find.text(l10n.metadataVerificationInfoDeviceAttestation),
          findsOneWidget,
        );
        expect(
          find.text(l10n.metadataVerificationInfoPgpSignature),
          findsOneWidget,
        );
        expect(
          find.text(l10n.metadataVerificationInfoC2paCredentials),
          findsOneWidget,
        );
        expect(
          find.text(l10n.metadataVerificationInfoProofManifest),
          findsOneWidget,
        );
        // The caveat is the load-bearing half of the sheet: without it the
        // four ticks over-claim, since a muted X only means "not proven".
        expect(
          find.text(l10n.metadataVerificationInfoFootnote),
          findsOneWidget,
        );
        // The URL is a placeholder inside the sentence, so a locale that
        // moves it still renders one continuous line.
        final learnMore = find.text(
          l10n.metadataVerificationInfoLearnMore('divine.video/proofmode'),
          findRichText: true,
        );
        expect(learnMore, findsOneWidget);
        expect(
          tester
              .getSize(
                find
                    .ancestor(
                      of: learnMore,
                      matching: find.byType(GestureDetector),
                    )
                    .first,
              )
              .height,
          greaterThanOrEqualTo(48),
        );
      },
    );

    testWidgetsWithSurfaceSize(
      'learn-more tap opens proofmode URL externally',
      (tester) async {
        final video = _makeVideo(proofSummary: _verifiedMobile);
        await tester.pumpWidget(
          buildSubject(child: MetadataVerificationSection(video: video)),
        );

        final l10n = _l10n(tester);
        await tester.tap(find.text(l10n.metadataVerificationLabel));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(
            l10n.metadataVerificationInfoLearnMore('divine.video/proofmode'),
            findRichText: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(urlLauncher.launched, isNotEmpty);
        expect(urlLauncher.launched.last.url, equals(proofmodeLearnMoreUrl));
        expect(urlLauncher.launched.last.useExternalApplication, isTrue);
      },
    );

    testWidgetsWithSurfaceSize(
      'dismissing nested explainer preserves parent metadata sheet hold',
      (tester) async {
        final video = _makeVideo(proofSummary: _verifiedMobile);
        await tester.pumpWidget(
          buildSubject(child: MetadataVerificationSection(video: video)),
        );

        final container = ProviderScope.containerOf(
          tester.element(find.byType(MetadataVerificationSection)),
          listen: false,
        );
        final parentOwner = Object();
        container
            .read(overlayVisibilityProvider.notifier)
            .setBottomSheetOpenForOwner(parentOwner, isOpen: true);

        final l10n = _l10n(tester);
        await tester.tap(find.text(l10n.metadataVerificationLabel));
        await tester.pumpAndSettle();
        expect(find.byType(MetadataVerificationInfoSheet), findsOneWidget);
        expect(
          container.read(overlayVisibilityProvider).isBottomSheetOpen,
          isTrue,
        );

        Navigator.of(
          tester.element(find.byType(MetadataVerificationInfoSheet)),
          rootNavigator: true,
        ).pop();
        await tester.pumpAndSettle();
        expect(find.byType(MetadataVerificationInfoSheet), findsNothing);
        expect(
          container.read(overlayVisibilityProvider).isBottomSheetOpen,
          isTrue,
        );

        container
            .read(overlayVisibilityProvider.notifier)
            .setBottomSheetOpenForOwner(parentOwner, isOpen: false);
        expect(
          container.read(overlayVisibilityProvider).isBottomSheetOpen,
          isFalse,
        );
      },
    );

    testWidgetsWithSurfaceSize('header info affordance is a labeled button', (
      tester,
    ) async {
      final video = _makeVideo(proofSummary: _verifiedMobile);
      await tester.pumpWidget(
        buildSubject(child: MetadataVerificationSection(video: video)),
      );

      final l10n = _l10n(tester);
      // The label names the section as well as the explainer: the visible
      // "Verification" text is excluded from semantics, so dropping it here
      // would leave the checklist with no announced section at all.
      final semantics = tester.getSemantics(
        find.bySemanticsLabel(
          l10n.metadataSectionInfoSemanticsLabel(
            l10n.metadataVerificationLabel,
            l10n.metadataVerificationInfoTooltip,
          ),
        ),
      );
      expect(semantics.flagsCollection.isButton, isTrue);
      // The tooltip carries the same string; announcing it again as a
      // tooltip duplicates it on both platforms.
      expect(semantics.tooltip, isEmpty);
    });

    testWidgetsWithSurfaceSize(
      'header tap target clears 48 dp without moving the label',
      (tester) async {
        final video = _makeVideo(proofSummary: _verifiedMobile);
        await tester.pumpWidget(
          buildSubject(child: MetadataVerificationSection(video: video)),
        );

        final l10n = _l10n(tester);
        final tapTarget = find
            .ancestor(
              of: find.text(l10n.metadataVerificationLabel),
              matching: find.byType(GestureDetector),
            )
            .first;
        expect(tester.getSize(tapTarget).height, greaterThanOrEqualTo(48));

        // The extra height is slack around the row, not layout: the Figma
        // spec's 16 px above the header and 16 px below it both survive.
        final headerRow = find
            .ancestor(
              of: find.text(l10n.metadataVerificationLabel),
              matching: find.byType(Row),
            )
            .first;
        final firstCheckRow = find
            .ancestor(
              of: find.text(l10n.metadataDeviceAttestation),
              matching: find.byType(Row),
            )
            .first;

        final sectionTop = tester.getTopLeft(find.byType(MetadataSection)).dy;
        expect(tester.getTopLeft(headerRow).dy - sectionTop, 16);
        expect(
          tester.getTopLeft(firstCheckRow).dy -
              tester.getBottomLeft(headerRow).dy,
          16,
        );
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Sounds section
  // ---------------------------------------------------------------------------
  group(MetadataSoundsSection, () {
    testWidgetsWithSurfaceSize('renders sound info when audio exists', (
      tester,
    ) async {
      final video = _makeVideo(audioEventId: _audioEventId);

      await tester.pumpWidget(
        buildSubject(
          providerOverrides: [
            soundByIdProvider(
              _audioEventId,
            ).overrideWith((ref) async => _testAudio),
            userProfileReactiveProvider(_audioPubkey).overrideWith(
              (ref) =>
                  Stream.value(_makeProfile(_audioPubkey, 'Audio Creator')),
            ),
          ],
          child: MetadataSoundsSection(video: video),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sounds'), findsOneWidget);
      expect(find.text('Test Sound'), findsOneWidget);
    });

    testWidgetsWithSurfaceSize('shows original sound when no audio reference', (
      tester,
    ) async {
      final video = _makeVideo();

      await tester.pumpWidget(
        buildSubject(child: MetadataSoundsSection(video: video)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sounds'), findsOneWidget);
      expect(find.text('Original sound'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------------
  // Full sheet integration
  // ---------------------------------------------------------------------------
  group('$MetadataExpandedSheet full integration', () {
    testWidgetsWithSurfaceSize(
      'renders all sections for fully populated video',
      (tester) async {
        final video = _makeVideo(
          title: 'Who knew?',
          content:
              'What really happens behind the scenes\n\n'
              '${inspiredByAttributionLine(normalizeToNpub(_inspiredByPubkey)!)}',
          hashtags: ['grease', 'take503'],
          collaboratorPubkeys: [_collaborator1],
          inspiredByVideo: const InspiredByInfo(
            addressableId: '34236:$_inspiredByPubkey:some-dtag',
          ),
          audioEventId: _audioEventId,
          proofSummary: _verifiedMobile,
          addressableDTag: 'who-knew',
        );

        await tester.pumpWidget(
          buildSubject(
            repostersState: const VideoRepostersState(
              pubkeys: [_reposterPubkey],
              isLoading: false,
            ),
            providerOverrides: [
              ..._thirdPartyViewerOverrides(
                repository: _confirmingRepository(video),
              ),
              fetchUserProfileProvider(_creatorPubkey).overrideWith(
                (ref) async => _makeProfile(_creatorPubkey, 'Sebastian Heit'),
              ),
              fetchUserProfileProvider(_collaborator1).overrideWith(
                (ref) async => _makeProfile(_collaborator1, 'Josh Musick'),
              ),
              fetchUserProfileProvider(_inspiredByPubkey).overrideWith(
                (ref) async =>
                    _makeProfile(_inspiredByPubkey, 'Inspiring Creator'),
              ),
              fetchUserProfileProvider(_reposterPubkey).overrideWith(
                (ref) async => _makeProfile(_reposterPubkey, 'Improvising'),
              ),
              soundByIdProvider(
                _audioEventId,
              ).overrideWith((ref) async => _testAudio),
              userProfileReactiveProvider(_audioPubkey).overrideWith(
                (ref) =>
                    Stream.value(_makeProfile(_audioPubkey, 'Audio Creator')),
              ),
            ],
            child: MetadataExpandedSheet(video: video),
          ),
        );
        await tester.pumpAndSettle();

        // Title + description
        expect(find.text('Who knew?'), findsOneWidget);
        // Exact match: an unstripped line would lengthen the caption text.
        expect(
          find.text('What really happens behind the scenes'),
          findsOneWidget,
        );

        // Stats
        final l10n = _l10n(tester);
        expect(
          find.text(l10n.metadataLoopsLabel(video.totalLoops)),
          findsOneWidget,
        );
        expect(find.text(l10n.metadataLikesLabel), findsOneWidget);

        // Badges row (Human-Made from verification, not Classic Vine).
        // Tags now live inside the header section, so they're visible
        // without scrolling.
        expect(
          find.textContaining(l10n.metadataBadgeHumanMade),
          findsOneWidget,
        );
        expect(find.text('grease'), findsOneWidget);

        // Top section labels
        expect(find.text(l10n.metadataCreatorLabel), findsOneWidget);

        // Scroll to reveal sections below the fold
        final listFinder = find.byType(ListView);
        await tester.drag(listFinder, const Offset(0, -300));
        await tester.pumpAndSettle();

        expect(find.text('Sebastian Heit'), findsOneWidget);

        // Scroll further to reveal collaborators
        await tester.drag(listFinder, const Offset(0, -300));
        await tester.pumpAndSettle();

        expect(find.text(l10n.metadataCollaboratorsLabel), findsOneWidget);
        expect(find.text('Josh Musick'), findsOneWidget);

        // Scroll further to reveal remaining sections including
        // Verification, which now sits at the very bottom per Figma.
        await tester.drag(listFinder, const Offset(0, -600));
        await tester.pumpAndSettle();

        expect(find.text(l10n.metadataInspiredByLabel), findsOneWidget);
        expect(find.text('Inspiring Creator'), findsOneWidget);
        expect(find.text(l10n.metadataRepostedByLabel), findsOneWidget);
        expect(find.text('Improvising'), findsOneWidget);
        // Sounds section label is still hardcoded English in lib code
        // (metadata_sounds_section.dart) — flagged as pre-existing l10n debt.
        expect(find.text('Sounds'), findsOneWidget);
        expect(find.text('Test Sound'), findsOneWidget);

        // Verification section moved to the bottom of the sheet.
        await tester.drag(listFinder, const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(find.text(l10n.metadataVerificationLabel), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'renders only populated sections for sparse video',
      (tester) async {
        final video = _makeVideo(title: 'Simple video', hashtags: ['hello']);

        await tester.pumpWidget(
          buildSubject(
            providerOverrides: [
              fetchUserProfileProvider(_creatorPubkey).overrideWith(
                (ref) async => _makeProfile(_creatorPubkey, 'Test User'),
              ),
            ],
            child: MetadataExpandedSheet(video: video),
          ),
        );
        await tester.pumpAndSettle();

        // Present
        expect(find.text('Simple video'), findsOneWidget);
        expect(find.text('Creator'), findsOneWidget);
        // Tags section has no label — verify chip text directly.
        expect(find.text('hello'), findsOneWidget);

        // Absent
        expect(
          find.text(_l10n(tester).metadataCollaboratorsLabel),
          findsNothing,
        );
        expect(find.text('Inspired by'), findsNothing);
        expect(find.text(_l10n(tester).metadataRepostedByLabel), findsNothing);

        // Sounds section is always present (shows "Original sound")
        // Scroll down to find it
        final listFinder = find.byType(ListView);
        await tester.drag(listFinder, const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(find.text('Sounds'), findsOneWidget);
        expect(find.text('Original sound'), findsOneWidget);
      },
    );
  });

  group('$MetadataExpandedSheet.show', () {
    late _MockBookmarksRepository bookmarksRepository;
    late _MockRepostsRepository repostsRepository;
    late _MockVideoResponsesRepository videoResponsesRepository;
    late _MockCuratedListRepository curatedListRepository;
    late _MockVideoEventService videoEventService;

    setUpAll(() {
      registerFallbackValue(_makeVideo());
      registerFallbackValue(const CuratedListVideo(eventId: ''));
    });

    setUp(() {
      curatedListRepository = _MockCuratedListRepository();
      when(
        () => curatedListRepository.fetchPublicListsHolding(any()),
      ).thenAnswer(
        (_) async => const ListsHoldingVideo(lists: [], isComplete: true),
      );
      videoResponsesRepository = _MockVideoResponsesRepository();
      when(
        () => videoResponsesRepository.fetchRemixesOf(
          any(),
          filter: any(named: 'filter'),
        ),
      ).thenAnswer((_) async => const []);
      // The viewer's real remixes filter runs over these two.
      videoEventService = _MockVideoEventService();
      when(
        () => videoEventService.removedVideoIds,
      ).thenAnswer((_) => const Stream.empty());
      when(
        () => mockVideosRepository.applyContentPreferences(
          any(),
          includeFeedShape: any(named: 'includeFeedShape'),
          includeReplyOnly: any(named: 'includeReplyOnly'),
        ),
      ).thenAnswer(
        (invocation) =>
            invocation.positionalArguments.single as List<VideoEvent>,
      );
      bookmarksRepository = _MockBookmarksRepository();
      when(
        bookmarksRepository.syncGlobalBookmarks,
      ).thenAnswer((_) async => false);
      repostsRepository = _MockRepostsRepository();
      when(
        () => repostsRepository.fetchEventReposters(
          eventId: any(named: 'eventId'),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenAnswer((_) async => const RepostersPage(pubkeys: []));
    });

    List<Override> sheetOverrides({
      required String viewerPubkey,
      MockAuthService? authService,
      BookmarksRepository Function(Ref ref)? bookmarks,
      VideoClipImportService? videoClipImportService,
      RemixConsentRepository? Function(Ref ref)? remixConsent,
      bool debugTools = false,
    }) => [
      authServiceProvider.overrideWithValue(
        authService ??
            createMockAuthService(
              authState: AuthState.authenticated,
              currentPublicKeyHex: viewerPubkey,
            ),
      ),
      bookmarksRepositoryProvider.overrideWith(
        bookmarks ?? (ref) => bookmarksRepository,
      ),
      videoClipImportServiceProvider.overrideWithValue(
        videoClipImportService ?? _MockVideoClipImportService(),
      ),
      if (remixConsent != null)
        remixConsentRepositoryProvider.overrideWith(remixConsent),
      repostsRepositoryProvider.overrideWithValue(repostsRepository),
      videoResponsesRepositoryProvider.overrideWithValue(
        videoResponsesRepository,
      ),
      curatedListRepositoryProvider.overrideWithValue(curatedListRepository),
      videoEventServiceProvider.overrideWithValue(videoEventService),
      isFeatureEnabledProvider(
        FeatureFlag.debugTools,
      ).overrideWithValue(debugTools),
      fetchUserProfileProvider(
        _creatorPubkey,
      ).overrideWith((ref) async => _makeProfile(_creatorPubkey, 'Creator')),
    ];

    /// Answers the remixes read for [video] with [remixes], passed through the
    /// viewer's filter the sheet hands the read, as the repository does.
    void answerRemixes(VideoEvent video, List<VideoEvent> remixes) {
      when(
        () => videoResponsesRepository.fetchRemixesOf(
          video.addressableId!,
          filter: any(named: 'filter'),
        ),
      ).thenAnswer((invocation) async {
        final filter =
            invocation.namedArguments[#filter]
                as List<VideoEvent> Function(List<VideoEvent>);
        return filter(remixes);
      });
    }

    Future<void> openSheet(
      WidgetTester tester, {
      required VideoEvent video,
      required String viewerPubkey,
      BookmarksRepository Function(Ref ref)? bookmarks,
      ThemeData? theme,
    }) async {
      await tester.pumpWidget(
        buildSubject(
          theme: theme,
          providerOverrides: sheetOverrides(
            viewerPubkey: viewerPubkey,
            bookmarks: bookmarks,
          ),
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  unawaited(MetadataExpandedSheet.show(context, video)),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgetsWithSurfaceSize(
      'renders the action row, Remix first, between the stats row and the '
      'creator',
      (tester) async {
        await openSheet(
          tester,
          video: _makeVideo(title: 'Classic', rawTags: {'platform': 'vine'}),
          viewerPubkey: _thirdPartyViewer,
        );

        final l10n = _l10n(tester);
        expect(find.text(l10n.shareSheetAddToClips), findsNothing);
        expect(find.text(l10n.shareMenuEditVideo), findsNothing);
        expect(
          find.descendant(
            of: find.byType(MetadataActionsSection),
            matching: find.text(l10n.metadataRemixAction),
          ),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(find.text(l10n.metadataRemixAction)).dx,
          lessThan(tester.getTopLeft(find.text(l10n.shareSheetSave)).dx),
        );

        final statsY = tester
            .getTopLeft(find.byType(MetadataStatsRow, skipOffstage: false))
            .dy;
        final actionsY = tester
            .getTopLeft(
              find.byType(MetadataActionsSection, skipOffstage: false),
            )
            .dy;
        final creatorY = tester
            .getTopLeft(
              find.byType(MetadataCreatorSection, skipOffstage: false),
            )
            .dy;

        expect(statsY, lessThan(actionsY));
        expect(actionsY, lessThan(creatorY));
      },
    );

    testWidgetsWithSurfaceSize(
      'offers only Remix, Save, Edit and Delete, in that order, on the viewer '
      'own video, with debug tools on',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(
            providerOverrides: sheetOverrides(
              viewerPubkey: _creatorPubkey,
              debugTools: true,
            ),
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => unawaited(
                  MetadataExpandedSheet.show(
                    context,
                    _makeVideo(title: 'Mine'),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        final l10n = _l10n(tester);
        final labels = [
          l10n.metadataRemixAction,
          l10n.shareSheetSave,
          l10n.shareMenuEditVideo,
          l10n.shareMenuDeleteVideo,
        ];
        final xs = [
          for (final label in labels) tester.getTopLeft(find.text(label)).dx,
        ];
        expect(xs, orderedEquals([...xs]..sort()));
        expect(find.text(l10n.shareSheetAddToClips), findsNothing);
        expect(find.text(l10n.shareSheetAddToList), findsNothing);
        expect(find.text(l10n.shareSheetEventJson), findsNothing);
        expect(find.text(l10n.shareSheetEventId), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'offers Edit and Delete on the viewer own video',
      (
        tester,
      ) async {
        await openSheet(
          tester,
          video: _makeVideo(title: 'Mine'),
          viewerPubkey: _creatorPubkey,
        );

        final l10n = _l10n(tester);
        expect(find.text(l10n.shareMenuEditVideo), findsOneWidget);
        expect(find.text(l10n.shareMenuDeleteVideo), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'lists the remixes of the video between Inspired by and Reposted by',
      (tester) async {
        final video = _makeVideo(title: 'Source', addressableDTag: 'source-d');
        final remix = VideoEvent(
          id: '4444444444444444444444444444444444444444444444444444444444444444',
          pubkey: _thirdPartyViewer,
          createdAt: 1700000100,
          content: 'A remix',
          timestamp: DateTime.fromMillisecondsSinceEpoch(1700000100 * 1000),
          authorName: 'Remixer',
        );
        answerRemixes(video, [remix]);

        await openSheet(tester, video: video, viewerPubkey: _creatorPubkey);

        final l10n = _l10n(tester);
        expect(find.text(l10n.metadataRemixesLabel), findsOneWidget);
        expect(find.text('Remixer'), findsOneWidget);
        double topOf(Type type) =>
            tester.getTopLeft(find.byType(type, skipOffstage: false)).dy;
        expect(
          topOf(MetadataInspiredBySection),
          lessThanOrEqualTo(topOf(MetadataRemixesSection)),
        );
        expect(
          topOf(MetadataRemixesSection),
          lessThan(topOf(MetadataRepostedBySection)),
        );
      },
    );

    testWidgetsWithSurfaceSize(
      'lists the public lists that hold the video after Reposted by',
      (tester) async {
        final video = _makeVideo(title: 'Source', addressableDTag: 'source-d');
        final list = CuratedList(
          id: 'faves',
          name: 'Faves',
          pubkey: _thirdPartyViewer,
          videoEventIds: [video.addressableId!],
          createdAt: DateTime.utc(2026, 11),
          updatedAt: DateTime.utc(2026, 11),
        );
        when(
          () => curatedListRepository.fetchPublicListsHolding(
            any(
              that: isA<CuratedListVideo>()
                  .having((it) => it.eventId, 'eventId', video.id)
                  .having((it) => it.address, 'address', video.addressableId),
            ),
          ),
        ).thenAnswer(
          (_) async => ListsHoldingVideo(lists: [list], isComplete: true),
        );
        when(
          () => curatedListRepository.resolveListCovers(
            [list],
          ),
        ).thenAnswer(
          (_) async => (lists: [list], covers: const <String, VideoEvent>{}),
        );
        when(
          () => repostsRepository.fetchEventReposters(
            eventId: any(named: 'eventId'),
            addressableId: any(named: 'addressableId'),
          ),
        ).thenAnswer(
          (_) async => const RepostersPage(pubkeys: [_thirdPartyViewer]),
        );

        await openSheet(tester, video: video, viewerPubkey: _creatorPubkey);

        final l10n = _l10n(tester);
        expect(
          find.text(l10n.metadataRepostedByLabel, skipOffstage: false),
          findsOneWidget,
        );
        expect(
          find.text(l10n.metadataInListsLabel, skipOffstage: false),
          findsOneWidget,
        );
        expect(find.text('Faves', skipOffstage: false), findsOneWidget);
        double topOf(Type type) =>
            tester.getTopLeft(find.byType(type, skipOffstage: false)).dy;
        expect(
          topOf(MetadataRepostedBySection),
          lessThan(topOf(MetadataListsSection)),
        );
      },
    );

    testWidgetsWithSurfaceSize(
      'leaves out blocked and deleted remixes and blurs a warned one',
      (tester) async {
        final video = _makeVideo(title: 'Source', addressableDTag: 'source-d');
        VideoEvent remix(String digit, String name) => VideoEvent(
          id: digit * 64,
          pubkey: _thirdPartyViewer,
          createdAt: 1700000100,
          content: '',
          timestamp: DateTime.fromMillisecondsSinceEpoch(1700000100 * 1000),
          authorName: name,
        );
        final blocked = remix('5', 'Blocked remixer');
        final deleted = remix('6', 'Deleted remix');
        final warned = remix('7', 'Warned remix');
        final plain = remix('8', 'Plain remix');
        answerRemixes(video, [blocked, deleted, warned, plain]);
        when(
          () => mockVideosRepository.applyContentPreferences(
            any(),
            includeFeedShape: false,
            includeReplyOnly: true,
          ),
        ).thenAnswer(
          (invocation) =>
              (invocation.positionalArguments.single as List<VideoEvent>)
                  .where((remix) => remix != blocked && remix != deleted)
                  .map(
                    (remix) => remix == warned
                        ? remix.copyWith(warnLabels: const ['nudity'])
                        : remix,
                  )
                  .toList(),
        );

        await openSheet(tester, video: video, viewerPubkey: _creatorPubkey);

        expect(find.text('Blocked remixer'), findsNothing);
        expect(find.text('Deleted remix'), findsNothing);
        expect(find.text('Plain remix'), findsOneWidget);
        expect(find.text('Warned remix'), findsOneWidget);
        Finder blurIn(String name) => find.descendant(
          of: find
              .ancestor(of: find.text(name), matching: find.byType(Row))
              .first,
          matching: find.byType(ImageFiltered),
        );
        expect(blurIn('Warned remix'), findsOneWidget);
        expect(blurIn('Plain remix'), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'offers Report this remix to the creator the remix credits',
      (tester) async {
        await openSheet(
          tester,
          video: _makeVideo(
            title: 'A remix',
            clipSourceCredits: [
              ClipSourceCredit.fromAddressableId(
                addressableId: '34236:$_inspiredByPubkey:source-d',
              ),
            ],
          ),
          viewerPubkey: _inspiredByPubkey,
        );

        expect(find.text(_l10n(tester).metadataReportRemix), findsOneWidget);
      },
    );

    testWidgetsWithSurfaceSize(
      'offers no Report this remix to a viewer the remix does not credit',
      (tester) async {
        await openSheet(
          tester,
          video: _makeVideo(
            title: 'A remix',
            clipSourceCredits: [
              ClipSourceCredit.fromAddressableId(
                addressableId: '34236:$_inspiredByPubkey:source-d',
              ),
            ],
          ),
          viewerPubkey: _thirdPartyViewer,
        );

        expect(find.text(_l10n(tester).metadataReportRemix), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'keeps the sheet open and updates Save after removing a bookmark',
      (tester) async {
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
        ).thenReturn(true);
        when(
          () => bookmarksRepository.toggleVideoInGlobalBookmarks(
            any(),
            addressableId: any(named: 'addressableId'),
          ),
        ).thenAnswer(
          (_) async => const BookmarkToggleResult(
            succeeded: true,
            wasBookmarked: true,
            isBookmarked: false,
          ),
        );

        await openSheet(
          tester,
          video: _makeVideo(title: 'Classic', rawTags: {'platform': 'vine'}),
          viewerPubkey: _thirdPartyViewer,
        );

        final l10n = _l10n(tester);
        expect(find.text(l10n.shareSheetRemoveFromSaved), findsOneWidget);

        await tester.tap(find.text(l10n.shareSheetRemoveFromSaved));
        await tester.pumpAndSettle();

        expect(find.byType(MetadataActionsSection), findsOneWidget);
        expect(find.text(l10n.shareSheetSave), findsOneWidget);
        expect(find.text(l10n.shareRemovedFromBookmarks), findsOneWidget);
      },
    );

    for (final (appearance, theme, colors) in [
      ('dark', VineTheme.theme, VineTheme.darkColors),
      ('light', VineTheme.lightTheme, VineTheme.lightColors),
    ]) {
      testWidgetsWithSurfaceSize(
        'saves, removes, and retries a failed save inside the $appearance sheet',
        (tester) async {
          when(
            bookmarksRepository.syncGlobalBookmarks,
          ).thenAnswer((_) async => true);
          when(
            () => bookmarksRepository.hasUnreadablePrivateItems,
          ).thenReturn(false);
          var bookmarked = false;
          when(
            () => bookmarksRepository.isVideoBookmarkedGlobally(
              any(),
              addressableId: any(named: 'addressableId'),
            ),
          ).thenAnswer((_) => bookmarked);
          var attempt = 0;
          when(
            () => bookmarksRepository.toggleVideoInGlobalBookmarks(
              any(),
              addressableId: any(named: 'addressableId'),
            ),
          ).thenAnswer((_) async {
            attempt++;
            if (attempt == 3) {
              return const BookmarkToggleResult(
                succeeded: false,
                wasBookmarked: false,
                isBookmarked: false,
                failure: BookmarkToggleFailure.timedOut,
              );
            }
            final wasBookmarked = bookmarked;
            bookmarked = !bookmarked;
            return BookmarkToggleResult(
              succeeded: true,
              wasBookmarked: wasBookmarked,
              isBookmarked: bookmarked,
            );
          });
          await openSheet(
            tester,
            video: _makeVideo(title: 'Classic', rawTags: {'platform': 'vine'}),
            viewerPubkey: _thirdPartyViewer,
            theme: theme,
          );
          final l10n = _l10n(tester);
          final bannerSurface = find
              .descendant(
                of: find.byType(DivineSnackbarContainer),
                matching: find.byType(DecoratedBox),
              )
              .first;
          Color? bannerColor() =>
              (tester.widget<DecoratedBox>(bannerSurface).decoration
                      as BoxDecoration)
                  .color;

          await tester.tap(find.text(l10n.shareSheetSave));
          await tester.pumpAndSettle();
          expect(find.byType(MetadataActionsSection), findsOneWidget);
          expect(find.text(l10n.shareSheetRemoveFromSaved), findsOneWidget);
          expect(find.text(l10n.shareAddedToBookmarks), findsOneWidget);
          expect(find.byType(SnackBar), findsNothing);
          expect(bannerColor(), equals(colors.surfaceContainerHigh));

          await tester.tap(find.text(l10n.shareSheetRemoveFromSaved));
          await tester.pumpAndSettle();
          expect(find.text(l10n.shareSheetSave), findsOneWidget);
          expect(find.text(l10n.shareRemovedFromBookmarks), findsOneWidget);
          expect(find.text(l10n.shareAddedToBookmarks), findsNothing);

          await tester.tap(find.text(l10n.shareSheetSave));
          await tester.pumpAndSettle();
          expect(find.byType(MetadataActionsSection), findsOneWidget);
          expect(find.text(l10n.profileSetupNoRelaysConnected), findsOneWidget);
          expect(bannerColor(), equals(colors.errorContainer));
          expect(find.text(l10n.shareSheetSave), findsOneWidget);

          await tester.tap(find.text(l10n.shareSheetSave));
          await tester.pumpAndSettle();
          expect(find.text(l10n.shareSheetRemoveFromSaved), findsOneWidget);
          expect(find.text(l10n.shareAddedToBookmarks), findsOneWidget);
          expect(find.text(l10n.profileSetupNoRelaysConnected), findsNothing);
          expect(attempt, equals(4));
        },
      );
    }

    for (final (device, size) in [
      ('phone', const Size(390, 844)),
      ('tablet', const Size(1024, 1366)),
    ]) {
      testWidgets(
        'shows a Save result as its own live region within the sheet margin '
        'on a $device',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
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
          ).thenReturn(false);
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
          await openSheet(
            tester,
            video: _makeVideo(title: 'Classic', rawTags: {'platform': 'vine'}),
            viewerPubkey: _thirdPartyViewer,
          );
          final l10n = _l10n(tester);

          await tester.tap(find.text(l10n.shareSheetSave));
          await tester.pumpAndSettle();

          // A leaf node: merged into its list item, the live region would
          // carry the label and flag too, but also the whole action row.
          final banner = tester.getSemantics(
            find.text(l10n.shareAddedToBookmarks),
          );
          expect(banner.childrenCount, equals(0));
          expect(banner.label, equals(l10n.shareAddedToBookmarks));
          expect(
            banner.getSemanticsData().flagsCollection.isLiveRegion,
            isTrue,
          );

          final bannerRect = tester.getRect(
            find
                .descendant(
                  of: find.byType(DivineSnackbarContainer),
                  matching: find.byType(DecoratedBox),
                )
                .first,
          );
          final sheetRect = tester.getRect(find.byType(MetadataActionsSection));
          final margin =
              tester.getTopLeft(find.byType(LinkifiedText)).dx - sheetRect.left;
          expect(bannerRect.left - sheetRect.left, equals(margin));
          expect(
            bannerRect.width,
            equals(
              math.min(
                sheetRect.width - 2 * margin,
                DivineSnackbarContainer.maxWidth,
              ),
            ),
          );
        },
      );
    }

    testWidgetsWithSurfaceSize(
      'saves through the bookmarks repository that replaced the one the sheet '
      'opened with',
      (tester) async {
        final video = _makeVideo(
          title: 'Classic',
          rawTags: {'platform': 'vine'},
        );
        final replacement = _MockBookmarksRepository();
        when(replacement.syncGlobalBookmarks).thenAnswer((_) async => false);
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

        await openSheet(
          tester,
          video: video,
          viewerPubkey: _thirdPartyViewer,
          bookmarks: (ref) => ref.watch(activeBookmarks),
        );
        ProviderScope.containerOf(
          tester.element(find.byType(MetadataActionsSection)),
        ).read(activeBookmarks.notifier).state = replacement;
        await tester.pumpAndSettle();

        await tester.tap(find.text(_l10n(tester).shareSheetSave));
        await tester.pumpAndSettle();

        verify(
          () => replacement.toggleVideoInGlobalBookmarks(
            video.id,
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

    testWidgetsWithSurfaceSize(
      'refuses a remix when the creator blocks remixing',
      (tester) async {
        final importer = _MockVideoClipImportService();
        final consent = _MockRemixConsentRepository();
        when(
          () => consent.consentForVideo(any()),
        ).thenAnswer((_) async => RemixConsent.blocked);
        final video = _makeVideo(
          title: 'Classic',
          rawTags: {'platform': 'vine'},
        );

        await tester.pumpWidget(
          buildSubject(
            providerOverrides: sheetOverrides(
              viewerPubkey: _thirdPartyViewer,
              videoClipImportService: importer,
              remixConsent: (ref) => consent,
            ),
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    unawaited(MetadataExpandedSheet.show(context, video)),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        final l10n = _l10n(tester);
        await tester.tap(find.text(l10n.metadataRemixAction));
        await tester.pumpAndSettle();

        expect(find.text(l10n.remixBlockedByCreator), findsOneWidget);
        // Only bookmark results stay in the sheet; a refusal still closes it.
        expect(find.byType(MetadataActionsSection), findsNothing);
        verify(() => consent.consentForVideo(any())).called(1);
        verifyZeroInteractions(importer);
      },
    );

    testWidgetsWithSurfaceSize(
      'checks consent through the remix consent repository that replaced the '
      'one the sheet opened with',
      (tester) async {
        final importer = _MockVideoClipImportService();
        final original = _MockRemixConsentRepository();
        when(
          () => original.consentForVideo(any()),
        ).thenAnswer((_) async => RemixConsent.allowed);
        final replacement = _MockRemixConsentRepository();
        when(
          () => replacement.consentForVideo(any()),
        ).thenAnswer((_) async => RemixConsent.blocked);
        final activeConsent = StateProvider<RemixConsentRepository>(
          (ref) => original,
        );
        final video = _makeVideo(
          title: 'Classic',
          rawTags: {'platform': 'vine'},
        );

        await tester.pumpWidget(
          buildSubject(
            providerOverrides: sheetOverrides(
              viewerPubkey: _thirdPartyViewer,
              videoClipImportService: importer,
              remixConsent: (ref) => ref.watch(activeConsent),
            ),
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    unawaited(MetadataExpandedSheet.show(context, video)),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        ProviderScope.containerOf(
          tester.element(find.byType(MetadataActionsSection)),
        ).read(activeConsent.notifier).state = replacement;
        await tester.pumpAndSettle();

        final l10n = _l10n(tester);
        await tester.tap(find.text(l10n.metadataRemixAction));
        await tester.pumpAndSettle();

        expect(find.text(l10n.remixBlockedByCreator), findsOneWidget);
        verify(() => replacement.consentForVideo(any())).called(1);
        verifyNever(() => original.consentForVideo(any()));
        verifyZeroInteractions(importer);
      },
    );

    testWidgetsWithSurfaceSize(
      'opens without owner actions when the auth state cannot be read',
      (tester) async {
        final authService = createMockAuthService(
          authState: AuthState.authenticated,
          currentPublicKeyHex: _creatorPubkey,
        );
        when(() => authService.isAuthenticated).thenThrow(StateError('auth'));
        final video = _makeVideo(title: 'Mine');

        await tester.pumpWidget(
          buildSubject(
            providerOverrides: sheetOverrides(
              viewerPubkey: _creatorPubkey,
              authService: authService,
            ),
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    unawaited(MetadataExpandedSheet.show(context, video)),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        final l10n = _l10n(tester);
        expect(tester.takeException(), isNull);
        expect(find.text(l10n.shareSheetSave), findsOneWidget);
        expect(find.text(l10n.shareMenuEditVideo), findsNothing);
        expect(find.text(l10n.shareMenuDeleteVideo), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'shows the About tab of the desktop stage instead of the sheet',
      (tester) async {
        final stage = DesktopStageCubit()..showTab(DesktopStageTab.comments);
        addTearDown(stage.close);
        final video = _makeVideo(title: 'On stage');

        await tester.pumpWidget(
          buildSubject(
            providerOverrides: sheetOverrides(viewerPubkey: _thirdPartyViewer),
            child: BlocProvider<DesktopStageCubit>.value(
              value: stage,
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      unawaited(MetadataExpandedSheet.show(context, video)),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(stage.state.tab, equals(DesktopStageTab.about));
        expect(find.byType(MetadataStatsRow), findsNothing);
        expect(find.text('On stage'), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'closes and says so when no app can open a link in the title',
      (tester) async {
        UrlLauncherPlatform.instance = UrlLauncherTestDouble(
          launchError: PlatformException(code: 'ACTIVITY_NOT_FOUND'),
        );
        await openSheet(
          tester,
          video: _makeVideo(title: 'see https://example.com now'),
          viewerPubkey: _thirdPartyViewer,
        );

        await tester.tapOnText(
          find.textRange.ofSubstring('https://example.com'),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VineBottomSheet), findsNothing);
        expect(
          find.text(_l10n(tester).relaySettingsFailedToOpenLink).hitTestable(),
          findsOneWidget,
        );
      },
    );
  });

  group(VideoMetadataPanel, () {
    late _MockRepostsRepository repostsRepository;
    late _MockVideoResponsesRepository videoResponsesRepository;
    late _MockCuratedListRepository curatedListRepository;
    late _MockVideoEventService videoEventService;

    setUpAll(() {
      registerFallbackValue(_makeVideo());
      registerFallbackValue(const CuratedListVideo(eventId: ''));
    });

    setUp(() {
      curatedListRepository = _MockCuratedListRepository();
      when(
        () => curatedListRepository.fetchPublicListsHolding(any()),
      ).thenAnswer(
        (_) async => const ListsHoldingVideo(lists: [], isComplete: true),
      );
      videoResponsesRepository = _MockVideoResponsesRepository();
      when(
        () => videoResponsesRepository.fetchRemixesOf(
          any(),
          filter: any(named: 'filter'),
        ),
      ).thenAnswer((_) async => const []);
      videoEventService = _MockVideoEventService();
      when(
        () => videoEventService.removedVideoIds,
      ).thenAnswer((_) => const Stream.empty());
      repostsRepository = _MockRepostsRepository();
      when(
        () => repostsRepository.fetchEventReposters(
          eventId: any(named: 'eventId'),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenAnswer((_) async => const RepostersPage(pubkeys: []));
    });

    /// Shows the panel for [video], or for whichever video [shown] holds
    /// when it is given.
    Future<void> pumpPanel(
      WidgetTester tester,
      VideoEvent video, {
      _ShownVideo? shown,
    }) async {
      Widget panel(VideoEvent video) => VideoMetadataPanel(
        video: video,
        interactionsBloc: mockInteractionsBloc,
      );
      await tester.pumpWidget(
        buildSubject(
          providerOverrides: [
            authServiceProvider.overrideWithValue(
              createMockAuthService(
                authState: AuthState.authenticated,
                currentPublicKeyHex: _thirdPartyViewer,
              ),
            ),
            bookmarksRepositoryProvider.overrideWith(
              (ref) => _MockBookmarksRepository(),
            ),
            repostsRepositoryProvider.overrideWithValue(repostsRepository),
            videoResponsesRepositoryProvider.overrideWithValue(
              videoResponsesRepository,
            ),
            curatedListRepositoryProvider.overrideWithValue(
              curatedListRepository,
            ),
            videoEventServiceProvider.overrideWithValue(videoEventService),
            fetchUserProfileProvider(_creatorPubkey).overrideWith(
              (ref) async => _makeProfile(_creatorPubkey, 'Creator'),
            ),
          ],
          child: shown == null
              ? panel(video)
              : ListenableBuilder(
                  listenable: shown,
                  builder: (_, _) => panel(shown.video),
                ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgetsWithSurfaceSize(
      "lays the sheet's sections out without its action row",
      (tester) async {
        await pumpPanel(
          tester,
          _makeVideo(title: 'Beside the video', hashtags: ['hello']),
        );

        final l10n = _l10n(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Beside the video'), findsOneWidget);
        expect(find.byType(MetadataStatsRow), findsOneWidget);
        expect(find.text('hello'), findsOneWidget);
        expect(find.byType(MetadataActionsSection), findsNothing);
        expect(find.text(l10n.shareSheetSave), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'leaves the creator to their own tab',
      (tester) async {
        await pumpPanel(tester, _makeVideo(title: 'Beside the video'));

        expect(find.text('Beside the video'), findsOneWidget);
        expect(find.text('Creator'), findsNothing);
      },
    );

    testWidgetsWithSurfaceSize(
      'stands the provenance card at the foot of the panel',
      (tester) async {
        await pumpPanel(
          tester,
          _makeVideo(
            title: 'Proven',
            proofSummary: _verifiedMobile,
          ),
        );

        final panel = tester.getRect(find.byType(VideoMetadataPanel));
        final howWeVerify = tester.getRect(
          find.text(_l10n(tester).desktopProvenanceHowWeVerify),
        );
        // The card's padding and the panel's 24 under it.
        expect(panel.bottom - howWeVerify.bottom, lessThan(64));
      },
    );

    testWidgetsWithSurfaceSize(
      'shows what the feed fills in for the same video, without starting '
      'over',
      (tester) async {
        final shown = _ShownVideo(_makeVideo());
        addTearDown(shown.dispose);
        await pumpPanel(tester, shown.video, shown: shown);
        final state = tester.state(find.byType(VideoMetadataPanel));
        expect(find.text('Filled in later'), findsNothing);

        shown.video = _makeVideo(title: 'Filled in later', hashtags: ['late']);
        await tester.pumpAndSettle();

        expect(find.text('Filled in later'), findsOneWidget);
        expect(find.text('late'), findsOneWidget);
        expect(tester.state(find.byType(VideoMetadataPanel)), same(state));
      },
    );

    testWidgetsWithSurfaceSize(
      "reads its counts from the feed item's interactions",
      (tester) async {
        await pumpPanel(tester, _makeVideo(title: 'Counted'));

        expect(
          find.descendant(
            of: find.byType(MetadataStatsRow),
            matching: find.text('250'),
          ),
          findsOneWidget,
        );
      },
    );
  });
}

/// The video a test shows, which it can replace with newer data for the same
/// video. Two videos with one id are equal, so a [ValueNotifier] would tell
/// its listeners nothing.
class _ShownVideo extends ChangeNotifier {
  _ShownVideo(this._video);

  VideoEvent _video;

  VideoEvent get video => _video;

  set video(VideoEvent value) {
    _video = value;
    notifyListeners();
  }
}

void testWidgetsWithSurfaceSize(
  String description,
  WidgetTesterCallback callback,
) {
  testWidgets(description, (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await callback(tester);
  });
}
