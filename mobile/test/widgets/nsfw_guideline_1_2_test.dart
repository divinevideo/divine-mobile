import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/content_filters/content_filters_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_state.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/content_filters_screen.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:openvine/widgets/auth/auth_terms_notice.dart';
import 'package:openvine/widgets/video_feed_item/content_warning_helpers.dart';
import 'package:openvine/widgets/video_feed_item/moderated_content_overlay.dart';
import 'package:openvine/widgets/video_feed_item/pooled_video_error_overlay.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart';
import 'package:reposts_repository/reposts_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_provider_overrides.dart';

class _MockVideoInteractionsBloc extends Mock
    implements VideoInteractionsBloc {}

class _MockRepostsRepository extends Mock implements RepostsRepository {}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

const _testPubkey =
    '1111111111111111111111111111111111111111111111111111111111111111';

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

Widget _wrap(Widget child) => ProviderScope(
  child: MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  ),
);

VideoEvent _sampleVideo({
  String id = 'video-1',
  List<String> contentWarningLabels = const [],
  List<String> warnLabels = const [],
  List<String> moderationLabels = const [],
  List<String> hashtags = const [],
}) => VideoEvent(
  id: id,
  pubkey: _testPubkey,
  createdAt: 1700000000,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
  videoUrl: 'https://media.divine.video/sample.mp4',
  contentWarningLabels: contentWarningLabels,
  warnLabels: warnLabels,
  moderationLabels: moderationLabels,
  hashtags: hashtags,
);

void main() {
  tearDown(() {
    debugUsesWebOnlyNsfwControlsOverride = null;
  });

  group('Apple Guideline 1.2 UI controls and notices', () {
    testWidgets(
      'ContentFiltersView hides NSFW toggles and shows web-managed notice on '
      'Apple storefronts',
      (tester) async {
        debugUsesWebOnlyNsfwControlsOverride = true;
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final ageService = AgeVerificationService(
          hasProtectedMinorClearance: () => true,
          preferences: prefs,
          currentPubkeyHex: () => _testPubkey,
        );
        final filterService = ContentFilterService(
          ageVerificationService: ageService,
        );
        final cubit = ContentFiltersCubit(
          contentFilterService: filterService,
          ageVerificationService: ageService,
        );
        addTearDown(() async {
          await cubit.close();
          filterService.dispose();
          ageService.dispose();
        });
        await cubit.load();

        await tester.pumpWidget(
          _wrap(
            BlocProvider<ContentFiltersCubit>.value(
              value: cubit,
              child: const ContentFiltersView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(_l10n.contentFiltersWebManagedNsfwMessage),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('content-filter-nudity')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('content-filter-sexual')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'ModeratedContentOverlay hides Verify age button on Apple storefronts',
      (tester) async {
        debugUsesWebOnlyNsfwControlsOverride = true;

        await tester.pumpWidget(
          _wrap(
            ModeratedContentOverlay(
              status: PlaybackStatus.ageRestricted,
              allowWebOnlyAgeGate: true,
              onSkip: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(_l10n.videoErrorAgeRestrictedWebOnlyBody),
          findsOneWidget,
        );
        expect(find.text(_l10n.videoErrorVerifyAgeButton), findsNothing);
        expect(find.text(_l10n.videoErrorSkip), findsOneWidget);
      },
    );

    testWidgets(
      'PooledVideoErrorOverlay hides Verify age but still auto-retries for '
      'web-verified adults on Apple storefronts',
      (tester) async {
        debugUsesWebOnlyNsfwControlsOverride = true;
        var verifyCalls = 0;
        final statusCubit = VideoPlaybackStatusCubit(
          canAutoAuthorizeAgeRestrictedMedia: () async => true,
        );
        addTearDown(statusCubit.close);

        await tester.pumpWidget(
          _wrap(
            BlocProvider<VideoPlaybackStatusCubit>.value(
              value: statusCubit,
              child: PooledVideoErrorOverlay(
                video: _sampleVideo(),
                onRetry: () {},
                onSkip: () {},
                onVerifyAge: () => verifyCalls++,
                errorType: VideoErrorType.ageRestricted,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(_l10n.videoErrorAgeRestrictedWebOnlyBody),
          findsOneWidget,
        );
        expect(find.text(_l10n.videoErrorVerifyAgeButton), findsNothing);
        expect(find.text(_l10n.videoErrorSkip), findsOneWidget);
        expect(verifyCalls, equals(1));
      },
    );

    testWidgets(
      'PooledVideoErrorOverlay does not auto-retry for unverified viewers on '
      'Apple storefronts',
      (tester) async {
        debugUsesWebOnlyNsfwControlsOverride = true;
        var verifyCalls = 0;
        final statusCubit = VideoPlaybackStatusCubit(
          canAutoAuthorizeAgeRestrictedMedia: () async => false,
        );
        addTearDown(statusCubit.close);

        await tester.pumpWidget(
          _wrap(
            BlocProvider<VideoPlaybackStatusCubit>.value(
              value: statusCubit,
              child: PooledVideoErrorOverlay(
                video: _sampleVideo(id: 'video-2'),
                onRetry: () {},
                onSkip: () {},
                onVerifyAge: () => verifyCalls++,
                errorType: VideoErrorType.ageRestricted,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(_l10n.videoErrorVerifyAgeButton), findsNothing);
        expect(find.text(_l10n.videoErrorSkip), findsOneWidget);
        expect(verifyCalls, equals(0));
      },
    );

    testWidgets('ContentWarningBlurOverlay visibly tags NSFW content as NSFW', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          ContentWarningBlurOverlay(
            labels: const ['nudity'],
            onReveal: () {},
            useBackdropBlur: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(_l10n.contentWarningNsfwBadge), findsOneWidget);
      expect(find.text(_l10n.contentLabelNudity), findsOneWidget);
    });

    testWidgets(
      'AuthTermsNotice states zero tolerance for objectionable content',
      (tester) async {
        await tester.pumpWidget(_wrap(const AuthTermsNotice()));
        await tester.pumpAndSettle();

        final richText = tester.widget<RichText>(find.byType(RichText));
        expect(
          richText.text.toPlainText(),
          contains(_l10n.authTermsZeroToleranceNotice.trim()),
        );
      },
    );
  });

  group('VideoOverlayActions persistent NSFW playback badge', () {
    Future<void> pumpPlaybackOverlay(
      WidgetTester tester, {
      required VideoEvent video,
      List<String>? effectiveBadgeLabels,
      bool isServerAgeRestricted = false,
    }) async {
      final interactionsBloc = _MockVideoInteractionsBloc();
      final repostsRepository = _MockRepostsRepository();
      final curatedListRepository = _MockCuratedListRepository();
      when(
        () => interactionsBloc.stream,
      ).thenAnswer((_) => const Stream.empty());
      when(
        () => interactionsBloc.state,
      ).thenReturn(const VideoInteractionsState());
      when(
        () => repostsRepository.fetchEventReposters(
          eventId: any(named: 'eventId'),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenAnswer((_) async => const RepostersPage(pubkeys: []));

      await tester.pumpWidget(
        testProviderScope(
          additionalOverrides: [
            repostsRepositoryProvider.overrideWithValue(repostsRepository),
            curatedListRepositoryProvider.overrideWithValue(
              curatedListRepository,
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: BlocProvider<VideoInteractionsBloc>.value(
                value: interactionsBloc,
                child: VideoOverlayActions(
                  video: video,
                  isVisible: true,
                  isActive: true,
                  effectiveBadgeLabels: effectiveBadgeLabels,
                  isServerAgeRestricted: isServerAgeRestricted,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets(
      'shows NSFW badge for moderation-label-only NSFW videos at Show',
      (tester) async {
        await pumpPlaybackOverlay(
          tester,
          video: _sampleVideo(moderationLabels: const ['nudity']),
        );

        expect(find.text(_l10n.contentWarningNsfwBadge), findsOneWidget);
      },
    );

    testWidgets('announces the badge as a button', (tester) async {
      await pumpPlaybackOverlay(
        tester,
        video: _sampleVideo(moderationLabels: const ['nudity']),
      );

      expect(
        tester.getSemantics(find.text(_l10n.contentWarningNsfwBadge)),
        isSemantics(isButton: true, hasTapAction: true),
      );
    });

    testWidgets('shows NSFW badge for trusted-labeler effectiveBadgeLabels', (
      tester,
    ) async {
      await pumpPlaybackOverlay(
        tester,
        video: _sampleVideo(),
        effectiveBadgeLabels: const ['sexual'],
      );

      expect(find.text(_l10n.contentWarningNsfwBadge), findsOneWidget);
    });

    testWidgets('shows NSFW badge for #nsfw hashtag videos', (tester) async {
      await pumpPlaybackOverlay(
        tester,
        video: _sampleVideo(hashtags: const ['nsfw']),
      );

      expect(find.text(_l10n.contentWarningNsfwBadge), findsOneWidget);
    });

    testWidgets(
      'shows NSFW badge for unrecognized-category warning fallback',
      (tester) async {
        await pumpPlaybackOverlay(
          tester,
          video: _sampleVideo(
            contentWarningLabels: const ['custom-unrecognized'],
          ),
        );

        expect(find.text(_l10n.contentWarningNsfwBadge), findsOneWidget);
      },
    );

    testWidgets(
      'shows NSFW badge for server-age-restricted videos unlocked via viewer '
      'auth',
      (tester) async {
        await pumpPlaybackOverlay(
          tester,
          video: _sampleVideo(),
          isServerAgeRestricted: true,
        );

        expect(find.text(_l10n.contentWarningNsfwBadge), findsOneWidget);
      },
    );

    testWidgets('omits NSFW badge for non-NSFW videos', (tester) async {
      await pumpPlaybackOverlay(
        tester,
        video: _sampleVideo(contentWarningLabels: const ['spoiler']),
      );

      expect(find.text(_l10n.contentWarningNsfwBadge), findsNothing);
    });
  });
}
