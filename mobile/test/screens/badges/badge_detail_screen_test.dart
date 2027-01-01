// ABOUTME: Widget tests for BadgeDetailScreen — which actions each viewer role
// ABOUTME: gets, and how a badge with no definition event is surfaced.

import 'dart:async';

import 'package:account_state_repository/account_state_repository.dart';
import 'package:badge_repository/badge_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart' show RelaysUnanswered;
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/badges/badge_detail_cubit.dart';
import 'package:openvine/blocs/badges/badge_videos_cubit.dart';
import 'package:openvine/config/badge_issuers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/repositories/badge_claimant_rules.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/screens/badges/badge_detail_screen.dart';
import 'package:openvine/screens/badges/widgets/badge_recipient_row.dart';
import 'package:openvine/screens/curated_list_by_author_screen.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/broken_video_tracker.dart';
import 'package:openvine/services/content_moderation_types.dart';
import 'package:openvine/services/content_reporting_service.dart';
import 'package:openvine/widgets/report_content_dialog.dart';
import 'package:openvine/widgets/user_profile_tile.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/contrast.dart';
import '../../helpers/scroll.dart';
import '../../helpers/test_provider_overrides.dart';

class _MockBadgeRepository extends Mock implements BadgeRepository {}

class _MockContentReportingService extends Mock
    implements ContentReportingService {}

class _MockFunnelcakeClient extends Mock implements FunnelcakeApiClient {}

class _MockBrokenTracker extends Mock implements BrokenVideoTracker {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {
  final hiddenPubkeys = <String>{};

  @override
  bool shouldFilterFromFeeds(String pubkey) => hiddenPubkeys.contains(pubkey);
}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockBadgeVideoPager extends Mock implements BadgeVideoPager {}

void main() {
  group('BadgeDetailScreen', () {
    late _MockBadgeRepository repository;
    late _MockContentBlocklistRepository contentBlocklistRepository;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUpAll(() {
      registerFallbackValue(const BadgeCoordinate(pubkey: '', identifier: ''));
      registerFallbackValue(BadgeAwardViewData(award: _award()));
    });

    setUp(() {
      repository = _MockBadgeRepository();
      contentBlocklistRepository = _MockContentBlocklistRepository();
      when(
        () => repository.loadAcceptedHolders(any()),
      ).thenAnswer((_) async => <String>{});
    });

    /// Pumps the screen behind a real [GoRouter].
    ///
    /// The screen pops itself once a deletion lands, and `context.pop` is a
    /// GoRouter extension — a bare `MaterialApp` would throw there instead of
    /// exercising the flow.
    Widget buildSubject({
      BadgeCoordinate coordinate = _coordinate,
      BadgeRepository? detailRepository,
      VideosRepository? videosRepository,
      List<Override> overrides = const [],
      ValueChanged<PooledFullscreenVideoFeedArgs>? onFullscreenOpened,
      Locale? locale,
      ThemeData? theme,
    }) {
      final router = GoRouter(
        initialLocation: BadgeDetailScreen.pathFor(coordinate),
        routes: [
          GoRoute(
            path: '/welcome/login-options',
            builder: (_, _) =>
                const Scaffold(body: Text('Sign-in destination')),
          ),
          GoRoute(
            path: PooledFullscreenVideoFeedScreen.path,
            builder: (_, state) {
              onFullscreenOpened?.call(
                state.extra! as PooledFullscreenVideoFeedArgs,
              );
              return const SizedBox.shrink();
            },
          ),
          GoRoute(
            path: OtherProfileScreen.pathWithNpub,
            builder: (_, state) => Scaffold(
              body: Text('profile ${state.pathParameters.values.single}'),
            ),
          ),
          GoRoute(
            path: CuratedListByAuthorScreen.path,
            builder: (_, state) => Scaffold(
              body: Text(
                'series ${state.pathParameters['pubkey']}/${state.pathParameters['listId']}',
              ),
            ),
          ),
          GoRoute(
            path: '/badges',
            builder: (_, _) => const Scaffold(body: Text('badge dashboard')),
            routes: [
              GoRoute(
                path: 'b/:naddr',
                builder: (context, state) => BadgeDetailRouteData(
                  naddr: state.pathParameters['naddr']!,
                ).build(context, state),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      return testProviderScope(
        additionalOverrides: [
          badgeRepositoryProvider.overrideWithValue(
            detailRepository ?? repository,
          ),
          contentBlocklistRepositoryProvider.overrideWithValue(
            contentBlocklistRepository,
          ),
          if (videosRepository != null)
            videosRepositoryProvider.overrideWithValue(videosRepository),
          ...overrides,
        ],
        child: MaterialApp.router(
          locale: locale,
          theme: theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    /// Scrolls the awardee list into view and opens the revoke sheet.
    ///
    /// Management rows follow the holder video feed and are built lazily.
    Future<void> tapRevoke(WidgetTester tester) async {
      await tester.scrollUntilVisible(
        find.byType(BadgeRecipientRow),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(l10n.badgeDetailRevokeAction));
      await tester.pumpAndSettle();
    }

    testWidgets('shows holder videos while the badge detail is pending', (
      tester,
    ) async {
      final detail = Completer<BadgeDetailData>();
      final videos = _MockVideosRepository();
      final pager = _MockBadgeVideoPager();
      when(() => repository.loadViewerDetail(any()))
          .thenAnswer((_) => detail.future);
      when(() => repository.loadAcceptedHolders(any()))
          .thenAnswer((_) async => {_pubkey(3)});
      when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
      when(pager.loadMore).thenAnswer((_) async => [_video()]);
      when(() => pager.hasMore).thenReturn(false);
      await tester.pumpWidget(buildSubject(videosRepository: videos));
      await tester.pump();
      await tester.pump();
      expect(find.byType(VideoThumbnailWidget), findsOneWidget);
      expect(find.text(_coordinate.identifier), findsNothing);
      final gridTop = tester.getTopLeft(find.byType(VideoThumbnailWidget)).dy;
      detail.complete(_detail(definition: _definition(), isOwner: false));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(VideoThumbnailWidget)).dy, gridTop);
      verify(() => videos.createBadgeVideoPager(any())).called(1);
      verify(() => repository.loadAcceptedHolders(any())).called(1);
    });

    testWidgets('a successful refresh reloads holders and their videos once', (
      tester,
    ) async {
      final videos = _MockVideosRepository();
      final pager = _MockBadgeVideoPager();
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(() => repository.loadAcceptedHolders(any()))
          .thenAnswer((_) async => {_pubkey(3)});
      when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
      when(pager.loadMore).thenAnswer((_) async => [_video()]);
      when(() => pager.hasMore).thenReturn(false);
      await tester.pumpWidget(buildSubject(videosRepository: videos));
      await tester.pumpAndSettle();
      final cubit = tester
          .element(find.byType(VideoThumbnailWidget))
          .read<BadgeDetailCubit>();
      await cubit.refresh();
      await tester.pumpAndSettle();
      expect(find.byType(VideoThumbnailWidget), findsOneWidget);
      verify(() => repository.loadAcceptedHolders(any())).called(2);
      verify(() => videos.createBadgeVideoPager(any())).called(2);
    });

    testWidgets(
      'retry after a failed refresh starts a single fresh holder read',
      (tester) async {
        final retry = Completer<BadgeDetailData>();
        final videos = _MockVideosRepository();
        final pager = _MockBadgeVideoPager();
        var reads = 0;
        when(() => repository.loadViewerDetail(any())).thenAnswer((_) async {
          switch (reads++) {
            case 0:
              return _detail(definition: _definition(), isOwner: false);
            case 1:
              throw Exception('refresh unavailable');
            default:
              return retry.future;
          }
        });
        when(() => repository.loadAcceptedHolders(any()))
            .thenAnswer((_) async => {_pubkey(3)});
        when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
        when(pager.loadMore).thenAnswer((_) async => [_video()]);
        when(() => pager.hasMore).thenReturn(false);
        await tester.pumpWidget(buildSubject(videosRepository: videos));
        await tester.pumpAndSettle();
        final cubit = tester
            .element(find.byType(VideoThumbnailWidget))
            .read<BadgeDetailCubit>();
        await cubit.refresh();
        await tester.pumpAndSettle();
        expect(find.text(l10n.badgeDetailLoadError), findsOneWidget);
        await tester.tap(find.text(l10n.commonRetry));
        await tester.pump();
        await tester.pump();
        final staleTitleVisible = find
            .text('Scene Stealer')
            .evaluate()
            .isNotEmpty;
        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
        retry.complete(_detail(definition: _definition(), isOwner: false));
        await tester.pumpAndSettle();
        expect(find.text('Scene Stealer'), findsWidgets);
        verify(() => repository.loadAcceptedHolders(any())).called(2);
        verify(() => videos.createBadgeVideoPager(any())).called(2);
        expect(staleTitleVisible, isFalse);
      },
    );

    testWidgets('a failed first video page shows one retry', (tester) async {
      final videos = _MockVideosRepository();
      final pager = _MockBadgeVideoPager();
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(() => repository.loadAcceptedHolders(any()))
          .thenAnswer((_) async => {_pubkey(3)});
      when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
      when(pager.loadMore).thenThrow(Exception('first page unavailable'));
      when(() => pager.hasMore).thenReturn(false);

      await tester.pumpWidget(buildSubject(videosRepository: videos));
      await tester.pumpAndSettle();

      expect(find.text(l10n.feedFailedToLoadVideos), findsOneWidget);
    });

    testWidgets(
      'a failed replacement keeps confirmed holder tiles with retry',
      (tester) async {
        final videos = _MockVideosRepository();
        final pager = _MockBadgeVideoPager();
        when(() => repository.loadViewerDetail(any())).thenAnswer(
          (_) async => _detail(definition: _definition(), isOwner: false),
        );
        when(() => repository.loadAcceptedHolders(any()))
            .thenAnswer((_) async => {_pubkey(3)});
        when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
        when(pager.loadMore).thenAnswer((_) async => [_video()]);
        when(() => pager.hasMore).thenReturn(false);
        await tester.pumpWidget(buildSubject(videosRepository: videos));
        await tester.pumpAndSettle();
        final cubit = tester
            .element(find.byType(VideoThumbnailWidget))
            .read<BadgeVideosCubit>();
        when(pager.loadMore).thenThrow(Exception('replacement unavailable'));
        await cubit.loadForHolders({_pubkey(3)});
        await tester.pumpAndSettle();
        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
        expect(find.text(l10n.feedFailedToLoadVideos), findsOneWidget);
        when(pager.loadMore).thenAnswer((_) async => [_video('b')]);
        await tester.scrollUntilVisible(
          find.text(l10n.commonRetry),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.commonRetry));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<VideoThumbnailWidget>(find.byType(VideoThumbnailWidget))
              .video
              .id,
          _video('b').id,
        );
        expect(find.text(l10n.feedFailedToLoadVideos), findsNothing);
      },
    );

    testWidgets('offers awarding and editing to the badge owner', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: true),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text('Scene Stealer'), findsWidgets);
      expect(find.text(l10n.badgeDetailAwardAction), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(l10n.badgeDetailNoRecipients),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(l10n.badgeDetailNoRecipients), findsOneWidget);
    });

    testWidgets('hides and restores badge attribution after a block change', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: true),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      final madeBy = find.text(l10n.badgeDetailMadeBy);
      await tester.scrollUntilVisible(
        madeBy,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final issuer = find.byWidgetPredicate(
        (widget) =>
            widget is UserProfileTile && widget.pubkey == _coordinate.pubkey,
      );
      expect(madeBy, findsOneWidget);
      expect(issuer, findsOneWidget);
      final element = tester.element(find.byType(BadgeDetailScreen));
      final versions = ProviderScope.containerOf(
        element,
      ).read(blocklistVersionProvider.notifier);

      contentBlocklistRepository.hiddenPubkeys.add(_coordinate.pubkey);
      versions.increment();
      await tester.pumpAndSettle();
      expect(madeBy, findsNothing);
      expect(issuer, findsNothing);

      contentBlocklistRepository.hiddenPubkeys.clear();
      versions.increment();
      await tester.pumpAndSettle();
      expect(madeBy, findsOneWidget);
      expect(issuer, findsOneWidget);
    });

    testWidgets(
      'a direct badge link requires a signed definition for Official and Report',
      (tester) async {
        const coordinate = BadgeCoordinate(
          pubkey: kDivineBadgeIssuerPubkey,
          identifier: 'shared',
        );
        final unsigned = Event(coordinate.pubkey, EventKind.badgeDefinition, [
          ['d', coordinate.identifier],
          ['name', 'Unverified name'],
        ], '');
        final client = MockNostrClient();
        registerFallbackValue(<Filter>[]);
        registerFallbackValue(Filter());
        when(
          () => client.queryEvents(any(), tempRelays: any(named: 'tempRelays')),
        ).thenAnswer((_) async => []);
        when(
          () => client.readEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            maxCollectedEvents: any(named: 'maxCollectedEvents'),
          ),
        ).thenAnswer(
          (_) async =>
              QueryResult(events: [unsigned], endedBy: QueryEnd.complete),
        );
        when(
          () => client.readAllEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async =>
              const PagedQueryResult(events: [], isComplete: true, pages: 1),
        );
        final publicRepository = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: client,
          sharedPreferences: createMockSharedPreferences(),
          currentPubkey: () => null,
          signer: () => throw StateError('guest has no signer'),
          signEvent: ({
            required kind,
            required content,
            required tags,
            createdAt,
          }) async => null,
        );
        addTearDown(publicRepository.dispose);
        await tester.pumpWidget(
          buildSubject(
            coordinate: coordinate,
            detailRepository: publicRepository,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.badgeDetailMissing), findsOneWidget);
        expect(find.text('Unverified name'), findsNothing);
        expect(find.text(l10n.badgeOfficialLabel), findsNothing);
        expect(
          find.bySemanticsLabel(l10n.videoActionReportLabel),
          findsNothing,
        );
      },
    );

    testWidgets('submits a report for the complete badge definition target', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final definition = _definition();
      final reporting = _MockContentReportingService();
      Future<ReportResult> reportBadge() => reporting.reportContent(
        eventId: definition.event.id,
        authorPubkey: definition.event.pubkey,
        reason: ContentFilterReason.spam,
        details: any(named: 'details'),
        moderationContent: any(named: 'moderationContent'),
        moderationTags: any(named: 'moderationTags'),
        additionalContext:
            'Reported badge: "${definition.name}" (${_coordinate.value})',
        addressableCoordinate: _coordinate.value,
      );
      when(reportBadge).thenAnswer(
        (_) async => ReportResult.createSuccess(
          'report-id',
          delivery: ReportDelivery.queued,
        ),
      );
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: definition, isOwner: false),
      );
      await tester.pumpWidget(
        buildSubject(
          overrides: [
            contentReportingServiceProvider.overrideWith(
              (_) async => reporting,
            ),
            authServiceProvider.overrideWithValue(
              createMockAuthService(
                authState: AuthState.authenticated,
                currentPublicKeyHex: _pubkey(2),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel(l10n.videoActionReportLabel));
      await tester.pumpAndSettle();

      expect(find.text(l10n.reportWhyReporting), findsOneWidget);
      final form = tester.widget<ReportContentDialog>(
        find.byType(ReportContentDialog),
      );
      expect(form.eventId, definition.event.id);
      expect(form.authorPubkey, definition.event.pubkey);
      expect(form.addressableCoordinate, _coordinate.value);
      expect(form.additionalContext, contains(definition.name));
      expect(form.publishesPublicReport, isTrue);
      expect(
        form.reasons,
        ContentFilterReason.values.where(
          (reason) =>
              reason != ContentFilterReason.impersonation &&
              reason != ContentFilterReason.underageUser,
        ),
      );
      expect(find.text(l10n.reportReasonImpersonation), findsNothing);
      expect(find.text(l10n.reportReasonUnderageUser), findsNothing);

      await tester.tap(find.text(l10n.reportReasonSpam));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();
      verify(reportBadge).called(1);
    });

    testWidgets('asks signed-out viewers to sign in before reporting', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      await tester.pumpWidget(
        buildSubject(
          overrides: [
            authServiceProvider.overrideWithValue(createMockAuthService()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel(l10n.videoActionReportLabel));
      await tester.pumpAndSettle();

      expect(find.text('Sign-in destination'), findsOneWidget);
      expect(find.byType(ReportContentDialog), findsNothing);
    });

    for (final official in [false, true]) {
      testWidgets(
        'labels only the pinned issuer Official (official: $official)',
        (
          tester,
        ) async {
          when(() => repository.loadViewerDetail(any())).thenAnswer(
            (_) async => _detail(
              definition: _definition(
                pubkey: official ? kDivineBadgeIssuerPubkey : null,
              ),
              isOwner: false,
            ),
          );
          await tester.pumpWidget(buildSubject());
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.badgeOfficialLabel),
            official ? findsOneWidget : findsNothing,
          );
        },
      );
    }

    testWidgets('offers accepting to a recipient who has not accepted', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(
          definition: _definition(),
          isOwner: false,
          viewerAward: BadgeAwardViewData(award: _award()),
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.badgesActionAccept), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(l10n.badgeDetailBlockClaimantsAction),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(l10n.badgeDetailBlockClaimantsAction), findsOneWidget);
      expect(find.text(l10n.badgeDetailAwardAction), findsNothing);
    });

    testWidgets('a pending accept does not reload the holders', (
      tester,
    ) async {
      final accepting = Completer<void>();
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(
          definition: _definition(),
          isOwner: false,
          viewerAward: BadgeAwardViewData(award: _award()),
        ),
      );
      when(
        () => repository.acceptAward(any()),
      ).thenAnswer((_) => accepting.future);
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.badgesActionAccept));
      await tester.pump();
      await tester.pump();
      verify(() => repository.acceptAward(any())).called(1);
      verify(() => repository.loadAcceptedHolders(any())).called(1);

      accepting.complete();
      await tester.pumpAndSettle();
      verify(() => repository.loadAcceptedHolders(any())).called(1);
    });

    testWidgets('names the relay that kept the award from being accepted', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(
          definition: _definition(),
          isOwner: false,
          viewerAward: BadgeAwardViewData(award: _award()),
        ),
      );
      when(() => repository.acceptAward(any())).thenThrow(
        const BadgeWriteRefusedException(
          'unanswered',
          gap: RelaysUnanswered(['wss://relay.example.com']),
        ),
      );
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.badgesActionAccept));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.relaysUnansweredNothingChanged(1, 'relay.example.com')),
        findsOneWidget,
      );
      expect(find.text(l10n.badgeDetailActionError), findsNothing);
      expect(find.text(l10n.relaysManageAction), findsOneWidget);
    });

    testWidgets('announces the general message to screen readers', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(
          definition: _definition(),
          isOwner: false,
          viewerAward: BadgeAwardViewData(award: _award()),
        ),
      );
      when(
        () => repository.acceptAward(any()),
      ).thenThrow(const BadgeWriteRefusedException('clock'));
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.badgesActionAccept));
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.text(l10n.badgeDetailActionError)),
        isSemantics(label: l10n.badgeDetailActionError, isLiveRegion: true),
      );
    });

    testWidgets('keeps the general message readable in dark and light', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(
          definition: _definition(),
          isOwner: false,
          viewerAward: BadgeAwardViewData(award: _award()),
        ),
      );
      when(
        () => repository.acceptAward(any()),
      ).thenThrow(const BadgeWriteRefusedException('clock'));

      for (final theme in [VineTheme.theme, VineTheme.lightTheme]) {
        // A live tree would fade over from the last theme's colors.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(buildSubject(theme: theme));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.badgesActionAccept));
        await tester.pumpAndSettle();

        final page = tester.widget<Scaffold>(find.byType(Scaffold));
        final message = tester.widget<Text>(
          find.text(l10n.badgeDetailActionError),
        );
        expect(
          contrastRatio(message.style!.color!, page.backgroundColor!),
          greaterThanOrEqualTo(4.5),
          reason: '${theme.brightness}',
        );
      }
    });

    testWidgets('offers removing to a recipient who already accepted', (
      tester,
    ) async {
      when(
        () => repository.loadViewerDetail(any()),
      ).thenAnswer(
        (_) async => _detail(
          definition: _definition(),
          isOwner: false,
          viewerAward: BadgeAwardViewData(award: _award(), isAccepted: true),
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.badgesActionRemove), findsOneWidget);
      expect(find.text(l10n.badgesActionAccept), findsNothing);
    });

    testWidgets(
      'future blocking requires opt-in and confirmation even with no current claimants',
      (tester) async {
        when(() => repository.loadViewerDetail(any())).thenAnswer(
          (_) async => _detail(definition: _definition(), isOwner: false),
        );
        when(() => repository.loadClaimantPubkeys(any()))
            .thenAnswer((_) async => <String>{});
        final rules = BadgeClaimantRules(
          owner: _pubkey(5),
          preferences: createMockSharedPreferences(),
          blocks: contentBlocklistRepository,
          isCurrent: () => true,
          loadClaimants: repository.loadClaimantPubkeys,
        );
        await tester.pumpWidget(
          buildSubject(
            overrides: [
              badgeClaimantRulesProvider.overrideWithValue(rules),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.badgeDetailBlockClaimantsAction));
        await tester.pumpAndSettle();
        expect(find.text(l10n.badgeAutoBlockHelp), findsOneWidget);
        expect(rules.enabled, isEmpty);
        await tester.tap(find.text(l10n.badgeAutoBlockTitle));
        await tester.pumpAndSettle();
        expect(rules.enabled, isEmpty);
        await tester.tap(
          find.widgetWithText(DivineButton, l10n.badgeAutoBlockTitle),
        );
        await tester.pumpAndSettle();
        expect(rules.enabled, {_coordinate});
        expect(find.text(l10n.badgeAutoBlockEnabled), findsOneWidget);
        verifyNever(() => contentBlocklistRepository.blockUsers(any()));
        await rules.close();
      },
    );

    testWidgets('one confirmation blocks claimants now and in future', (
      tester,
    ) async {
      final claimants = {_pubkey(2), _pubkey(3)};
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(
        () => repository.loadClaimantPubkeys(any()),
      ).thenAnswer((_) async => claimants);
      when(
        () => contentBlocklistRepository.blockUsers(any()),
      ).thenAnswer((_) async => true);
      final rules = BadgeClaimantRules(
        owner: _pubkey(5),
        preferences: createMockSharedPreferences(),
        blocks: contentBlocklistRepository,
        isCurrent: () => true,
        loadClaimants: repository.loadClaimantPubkeys,
      );
      await tester.pumpWidget(
        buildSubject(
          overrides: [badgeClaimantRulesProvider.overrideWithValue(rules)],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.badgeDetailBlockClaimantsAction));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.badgeAutoBlockTitle));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(l10n.badgeDetailBlockClaimantsConfirm(claimants.length)),
      );
      await tester.pumpAndSettle();

      verify(() => contentBlocklistRepository.blockUsers(claimants)).called(1);
      expect(rules.enabled, {_coordinate});
    });

    testWidgets('a rule that is already on cannot be turned off here', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(
        () => repository.loadClaimantPubkeys(any()),
      ).thenAnswer((_) async => <String>{});
      final rules = BadgeClaimantRules(
        owner: _pubkey(5),
        preferences: createMockSharedPreferences(),
        blocks: contentBlocklistRepository,
        isCurrent: () => true,
        loadClaimants: repository.loadClaimantPubkeys,
      );
      await rules.enable(_coordinate, alreadyHandled: const {});
      await tester.pumpWidget(
        buildSubject(
          overrides: [badgeClaimantRulesProvider.overrideWithValue(rules)],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.badgeDetailBlockClaimantsAction));
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.byType(Switch)),
        isSemantics(isToggled: true, isEnabled: false, hasTapAction: false),
      );
    });

    testWidgets('fits a long opt-in label with larger text', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 780);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const spanish = Locale('es');
      final es = lookupAppLocalizations(spanish);
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(
        () => repository.loadClaimantPubkeys(any()),
      ).thenAnswer((_) async => <String>{});
      final rules = BadgeClaimantRules(
        owner: _pubkey(5),
        preferences: createMockSharedPreferences(),
        blocks: contentBlocklistRepository,
        isCurrent: () => true,
        loadClaimants: repository.loadClaimantPubkeys,
      );
      await tester.pumpWidget(
        buildSubject(
          locale: spanish,
          overrides: [badgeClaimantRulesProvider.overrideWithValue(rules)],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(es.badgeDetailBlockClaimantsAction));
      await tester.pumpAndSettle();
      await tester.tap(find.text(es.badgeAutoBlockTitle));
      await tester.pumpAndSettle();

      final label = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.widgetWithText(DivineButton, es.badgeAutoBlockTitle),
          matching: find.text(es.badgeAutoBlockTitle),
        ),
      );
      expect(label.didExceedMaxLines, isFalse);
    });

    testWidgets('blocks badge claimants only after confirmation', (
      tester,
    ) async {
      final claimants = {_pubkey(2), _pubkey(3)};
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(
        () => repository.loadClaimantPubkeys(any()),
      ).thenAnswer((_) async => claimants);
      when(
        () => contentBlocklistRepository.blockUsers(any()),
      ).thenAnswer((_) async => true);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.badgeDetailBlockClaimantsAction));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.badgeDetailBlockClaimantsHeading(claimants.length)),
        findsOneWidget,
      );
      expect(
        find.text(l10n.badgeDetailBlockClaimantsBody(claimants.length)),
        findsOneWidget,
      );

      await tester.tap(
        find.text(l10n.badgeDetailBlockClaimantsConfirm(claimants.length)),
      );
      await tester.pumpAndSettle();

      verify(() => repository.loadClaimantPubkeys(_coordinate)).called(1);
      verify(() => contentBlocklistRepository.blockUsers(claimants)).called(1);
      expect(find.text(l10n.badgeDetailBlockClaimantsSuccess), findsOneWidget);
    });

    testWidgets('shows an empty state when no claimants are found', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(
        () => repository.loadClaimantPubkeys(any()),
      ).thenAnswer((_) async => const <String>{});

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.badgeDetailBlockClaimantsAction));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.badgeDetailBlockClaimantsEmptyTitle),
        findsOneWidget,
      );
      expect(
        find.text(l10n.badgeDetailBlockClaimantsEmptyBody),
        findsOneWidget,
      );

      await tester.tap(find.text(l10n.commonCancel));
      await tester.pumpAndSettle();

      verifyNever(() => contentBlocklistRepository.blockUsers(any()));
    });

    testWidgets('offers retry when loading claimants fails', (tester) async {
      var attempts = 0;
      final claimants = {_pubkey(2)};
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(() => repository.loadClaimantPubkeys(any())).thenAnswer((_) async {
        attempts += 1;
        if (attempts == 1) throw Exception('relay unavailable');
        return claimants;
      });

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.badgeDetailBlockClaimantsAction));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.badgeDetailBlockClaimantsLoadError),
        findsOneWidget,
      );

      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.badgeDetailBlockClaimantsHeading(claimants.length)),
        findsOneWidget,
      );
      verify(() => repository.loadClaimantPubkeys(_coordinate)).called(2);
    });

    testWidgets('shows a failure snackbar when blocking claimants fails', (
      tester,
    ) async {
      final claimants = {_pubkey(2)};
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(
        () => repository.loadClaimantPubkeys(any()),
      ).thenAnswer((_) async => claimants);
      when(
        () => contentBlocklistRepository.blockUsers(any()),
      ).thenThrow(Exception('prefs failed'));

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.badgeDetailBlockClaimantsAction));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(l10n.badgeDetailBlockClaimantsConfirm(claimants.length)),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.badgeDetailBlockClaimantsFailure), findsOneWidget);
      expect(find.text(l10n.badgeDetailBlockClaimantsTitle), findsOneWidget);
    });

    testWidgets('deletes only after the owner confirms', (tester) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: true),
      );
      when(() => repository.deleteBadge(any())).thenAnswer((_) async {});

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel(l10n.badgeDetailDeleteAction));
      await tester.pumpAndSettle();

      expect(find.text(l10n.badgeDetailDeleteTitle), findsOneWidget);
      expect(find.text(l10n.badgeDetailDeleteBody), findsOneWidget);

      await tester.tap(find.text(l10n.commonCancel));
      await tester.pumpAndSettle();
      verifyNever(() => repository.deleteBadge(any()));

      await tester.tap(find.bySemanticsLabel(l10n.badgeDetailDeleteAction));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.badgeDetailDeleteConfirm));
      await tester.pumpAndSettle();

      verify(() => repository.deleteBadge(_coordinate)).called(1);
    });

    testWidgets('tells the owner when a relay refuses the deletion', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: true),
      );
      when(() => repository.deleteBadge(any())).thenThrow(
        const BadgePublishException(
          'rejected',
          eventKind: EventKind.eventDeletion,
          outcome: PublishOutcome(
            eventId: 'deadbeef',
            acceptedBy: [],
            rejectedBy: {'wss://relay.divine.video': 'delete not authorized'},
            noResponseFrom: [],
          ),
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel(l10n.badgeDetailDeleteAction));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.badgeDetailDeleteConfirm));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.shareMenuDeleteFailedRelayRejected),
        findsOneWidget,
      );
      // The badge is still there, so the page must not have popped.
      expect(find.text('Scene Stealer'), findsWidgets);
    });

    testWidgets('revokes a recipient only after the owner confirms', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(
          definition: _definition(),
          isOwner: true,
          recipients: [_recipient()],
        ),
      );
      when(
        () => repository.revokeAward(
          coordinate: any(named: 'coordinate'),
          recipientPubkey: any(named: 'recipientPubkey'),
        ),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tapRevoke(tester);

      expect(find.text(l10n.badgeDetailRevokeTitle), findsOneWidget);
      expect(find.text(l10n.badgeDetailRevokeBody), findsOneWidget);
      // Someone else's pin is their event, so the copy only promises to ask.
      expect(find.text(l10n.badgeDetailRevokeSelfBody), findsNothing);
      await tester.tap(find.text(l10n.commonCancel));
      await tester.pumpAndSettle();
      verifyNever(
        () => repository.revokeAward(
          coordinate: any(named: 'coordinate'),
          recipientPubkey: any(named: 'recipientPubkey'),
        ),
      );

      await tapRevoke(tester);
      await tester.tap(find.text(l10n.badgeDetailRevokeConfirm));
      await tester.pumpAndSettle();

      verify(
        () => repository.revokeAward(
          coordinate: _coordinate,
          recipientPubkey: _pubkey(2),
        ),
      ).called(1);
      expect(find.text(l10n.badgeDetailRevokeSuccess), findsOneWidget);
    });

    testWidgets('promises to unpin only when you revoke yourself', (
      tester,
    ) async {
      // The general copy says the badge stays until the recipient takes it
      // down. For your own pin that undersells it — the revoke removes it.
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(
          definition: _definition(),
          isOwner: true,
          recipients: [_recipient(isViewer: true)],
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tapRevoke(tester);

      expect(find.text(l10n.badgeDetailRevokeSelfBody), findsOneWidget);
      expect(find.text(l10n.badgeDetailRevokeBody), findsNothing);
    });

    testWidgets('tells the owner when a relay refuses the revoke', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(
          definition: _definition(),
          isOwner: true,
          recipients: [_recipient()],
        ),
      );
      when(
        () => repository.revokeAward(
          coordinate: any(named: 'coordinate'),
          recipientPubkey: any(named: 'recipientPubkey'),
        ),
      ).thenThrow(
        const BadgePublishException(
          'rejected',
          eventKind: EventKind.eventDeletion,
          outcome: PublishOutcome(
            eventId: 'deadbeef',
            acceptedBy: [],
            rejectedBy: {'wss://relay.divine.video': 'delete not authorized'},
            noResponseFrom: [],
          ),
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tapRevoke(tester);
      await tester.tap(find.text(l10n.badgeDetailRevokeConfirm));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.shareMenuDeleteFailedRelayRejected),
        findsOneWidget,
      );
    });

    testWidgets('hides the revoke action from non-owners', (tester) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(
          definition: _definition(),
          isOwner: false,
          recipients: [_recipient()],
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      expect(find.byType(BadgeRecipientRow), findsNothing);
      expect(find.bySemanticsLabel(l10n.badgeDetailRevokeAction), findsNothing);
    });

    testWidgets('hides the delete action from non-owners', (tester) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel(l10n.badgeDetailDeleteAction), findsNothing);
    });

    testWidgets('says so when no definition event could be found', (
      tester,
    ) async {
      when(
        () => repository.loadViewerDetail(any()),
      ).thenAnswer((_) async => _detail(isOwner: false));

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.badgeDetailMissing), findsOneWidget);
    });

    testWidgets('lists accepted holders with a holder tile', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(
        () => repository.loadAcceptedHolders(any()),
      ).thenAnswer((_) async => {_pubkey(3)});

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is UserProfileTile && widget.pubkey == _pubkey(3),
        ),
        findsOneWidget,
      );
    });

    testWidgets('holder taps open the complete profile route', (tester) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(() => repository.loadAcceptedHolders(any()))
          .thenAnswer((_) async => {_pubkey(3)});
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      final tile = find.byWidgetPredicate(
        (widget) => widget is UserProfileTile && widget.pubkey == _pubkey(3),
      );
      tester.widget<UserProfileTile>(tile).onTap!();
      await tester.pumpAndSettle();
      expect(
        find.text('profile ${Nip19.encodePubKey(_pubkey(3))}'),
        findsOneWidget,
      );
    });

    testWidgets('collapses holders to six until Show more', (tester) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(() => repository.loadAcceptedHolders(any()))
          .thenAnswer((_) async => {for (var i = 3; i < 11; i++) _pubkey(i)});
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      final tile = find.byWidgetPredicate(
        (widget) => widget is UserProfileTile && widget.pubkey == _pubkey(3),
      );
      final list = tester.widget<SliverList>(
        find.ancestor(of: tile, matching: find.byType(SliverList)).first,
      );
      expect(list.delegate.estimatedChildCount, 6);
      await tester.scrollUntilVisible(
        find.text(l10n.profileShowMore),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.profileShowMore));
      await tester.pumpAndSettle();
      expect(find.text(l10n.profileShowMore), findsNothing);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SliverList && widget.delegate.estimatedChildCount == 8,
        ),
        findsOneWidget,
      );
    });

    testWidgets('indexed preview starts videos before relay holders finish', (
      tester,
    ) async {
      final holders = Completer<Set<String>>();
      final client = _MockFunnelcakeClient();
      final videos = _MockVideosRepository();
      final pager = _MockBadgeVideoPager();
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(() => repository.loadAcceptedHolders(any()))
          .thenAnswer((_) => holders.future);
      when(() => repository.withoutHiddenPubkeys(any()))
          .thenReturn([_pubkey(3)]);
      when(
        () => client.getBadgeHolderPreview(
          creatorPubkey: any(named: 'creatorPubkey'),
          dTag: any(named: 'dTag'),
        ),
      ).thenAnswer((_) async => [_pubkey(3)]);
      when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
      when(pager.loadMore).thenAnswer((_) async => [_video()]);
      when(() => pager.hasMore).thenReturn(false);
      await tester.pumpWidget(
        buildSubject(
          videosRepository: videos,
          overrides: [funnelcakeApiClientProvider.overrideWithValue(client)],
        ),
      );
      await tester.pump();
      await tester.pump();
      verify(() => videos.createBadgeVideoPager({_pubkey(3)})).called(1);
      holders.complete({_pubkey(3)});
      await tester.pumpAndSettle();
    });

    testWidgets('late holder failure keeps the playable video preview', (
      tester,
    ) async {
      final holders = Completer<Set<String>>();
      final client = _MockFunnelcakeClient();
      final videos = _MockVideosRepository();
      final pager = _MockBadgeVideoPager();
      final replacement = _MockVideosRepository();
      final replacementPager = _MockBadgeVideoPager();
      final activeRepository = StateProvider<VideosRepository>((_) => videos);
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(() => repository.loadAcceptedHolders(any()))
          .thenAnswer((_) => holders.future);
      when(() => repository.withoutHiddenPubkeys(any()))
          .thenReturn([_pubkey(3)]);
      when(
        () => client.getBadgeHolderPreview(
          creatorPubkey: any(named: 'creatorPubkey'),
          dTag: any(named: 'dTag'),
        ),
      ).thenAnswer((_) async => [_pubkey(3)]);
      when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
      when(pager.loadMore).thenAnswer((_) async => [_video()]);
      when(() => pager.hasMore).thenReturn(false);
      when(() => replacement.createBadgeVideoPager(any()))
          .thenReturn(replacementPager);
      when(replacementPager.loadMore).thenAnswer((_) async => [_video()]);
      when(() => replacementPager.hasMore).thenReturn(false);
      await tester.pumpWidget(
        buildSubject(
          overrides: [
            funnelcakeApiClientProvider.overrideWithValue(client),
            videosRepositoryProvider.overrideWith(
              (ref) => ref.watch(activeRepository),
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.byType(VideoThumbnailWidget), findsOneWidget);

      holders.completeError(
        const BadgeReadIncompleteException('holder reconciliation'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(VideoThumbnailWidget), findsOneWidget);
      expect(find.text(l10n.badgesLoadError), findsOneWidget);
      expect(find.text(l10n.commonRetry), findsOneWidget);

      ProviderScope.containerOf(
        tester.element(find.byType(BadgeDetailScreen)),
      ).read(activeRepository.notifier).state = replacement;
      await tester.pumpAndSettle();
      verify(() => replacement.createBadgeVideoPager({_pubkey(3)})).called(1);
      expect(find.byType(VideoThumbnailWidget), findsOneWidget);
      expect(find.text(l10n.badgesLoadError), findsOneWidget);
      expect(find.text(l10n.commonRetry), findsOneWidget);
    });

    testWidgets('inline holder grid excludes broken videos', (tester) async {
      final videos = _MockVideosRepository();
      final pager = _MockBadgeVideoPager();
      final tracker = _MockBrokenTracker();
      when(() => tracker.isVideoBroken(any())).thenReturn(true);
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(() => repository.loadAcceptedHolders(any()))
          .thenAnswer((_) async => {_pubkey(3)});
      when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
      when(pager.loadMore).thenAnswer((_) async => [_video()]);
      when(() => pager.hasMore).thenReturn(false);
      await tester.pumpWidget(
        buildSubject(
          videosRepository: videos,
          overrides: [
            brokenVideoTrackerProvider.overrideWith((_) async => tracker),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(l10n.exploreNoVideosAvailable),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(VideoThumbnailWidget), findsNothing);
      expect(find.text(l10n.exploreNoVideosAvailable), findsOneWidget);
    });

    testWidgets('labels each holder video for screen readers', (
      tester,
    ) async {
      final videosRepository = _MockVideosRepository();
      final pager = _MockBadgeVideoPager();
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(
        () => repository.loadAcceptedHolders(any()),
      ).thenAnswer((_) async => {_pubkey(3)});
      when(
        () => videosRepository.createBadgeVideoPager(any()),
      ).thenReturn(pager);
      when(pager.loadMore).thenAnswer((_) async => [_video()]);
      when(() => pager.hasMore).thenReturn(false);

      await tester.pumpWidget(buildSubject(videosRepository: videosRepository));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1)),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(
        find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1)),
        findsOneWidget,
      );
    });

    testWidgets('grows an opened holder video out of the tapped tile', (
      tester,
    ) async {
      final videosRepository = _MockVideosRepository();
      final pager = _MockBadgeVideoPager();
      final videos = [_video(), _video('b')];
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(
        () => repository.loadAcceptedHolders(any()),
      ).thenAnswer((_) async => {_pubkey(3)});
      when(
        () => videosRepository.createBadgeVideoPager(any()),
      ).thenReturn(pager);
      when(pager.loadMore).thenAnswer((_) async => videos);
      when(() => pager.hasMore).thenReturn(false);
      PooledFullscreenVideoFeedArgs? args;
      Rect? originRect;

      await tester.pumpWidget(
        buildSubject(
          videosRepository: videosRepository,
          onFullscreenOpened: (opened) {
            args = opened;
            originRect = opened.tileOrigin?.rect;
          },
        ),
      );
      await tester.pumpAndSettle();
      final secondTile = find.bySemanticsLabel(
        l10n.profileVideoThumbnailLabel(2),
      );
      await scrollUntilTappable(
        tester,
        secondTile,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final secondThumbnail = tester.getRect(
        find.byType(VideoTileThumbnailBoundary).at(1),
      );

      await tester.tap(secondTile);
      await tester.pumpAndSettle();
      addTearDown(() => args?.tileOrigin?.takeImage()?.dispose());

      expect(args?.initialVideoId, videos[1].id);
      expect(args?.tileOrigin?.videoId, videos[1].id);
      expect(originRect, secondThumbnail);
    });

    testWidgets('shows inline retry feedback only for new page failures', (
      tester,
    ) async {
      final videos = _MockVideosRepository();
      final pager = _MockBadgeVideoPager();
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(() => repository.loadAcceptedHolders(any()))
          .thenAnswer((_) async => {_pubkey(3)});
      when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
      var pages = 0;
      when(pager.loadMore).thenAnswer((_) async {
        if ((pages++).isEven) return [_video()];
        throw Exception('controlled page failure');
      });
      when(() => pager.hasMore).thenReturn(true);
      await tester.pumpWidget(buildSubject(videosRepository: videos));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(l10n.profileShowMore),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.profileShowMore));
      await tester.pumpAndSettle();
      expect(find.text(l10n.feedFailedToLoadVideos), findsOneWidget);
      final gridContext = tester.element(find.byType(VideoThumbnailWidget));
      final cubit = gridContext.read<BadgeVideosCubit>();
      expect(cubit.state.loadMoreFailures, 1);
      ScaffoldMessenger.of(gridContext).clearSnackBars();
      await tester.pumpAndSettle();
      expect(find.text(l10n.feedFailedToLoadVideos), findsNothing);

      await cubit.loadForHolders({_pubkey(3), _pubkey(4)});
      await tester.pumpAndSettle();
      expect(cubit.state.loadMoreFailures, 0);
      expect(find.text(l10n.feedFailedToLoadVideos), findsNothing);

      await tester.tap(find.text(l10n.profileShowMore));
      await tester.pumpAndSettle();
      expect(cubit.state.loadMoreFailures, 1);
      expect(find.text(l10n.feedFailedToLoadVideos), findsOneWidget);
      expect(
        find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1)),
        findsOneWidget,
      );
    });

    testWidgets('reloads holder videos when the videos repository is rebuilt', (
      tester,
    ) async {
      final first = _MockVideosRepository();
      final second = _MockVideosRepository();
      final firstPager = _MockBadgeVideoPager();
      final secondPager = _MockBadgeVideoPager();
      final activeRepository = StateProvider<VideosRepository>((_) => first);
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(
        () => repository.loadAcceptedHolders(any()),
      ).thenAnswer((_) async => {_pubkey(3)});
      when(() => first.createBadgeVideoPager(any())).thenReturn(firstPager);
      when(firstPager.loadMore).thenAnswer((_) async => []);
      when(() => firstPager.hasMore).thenReturn(false);
      when(() => second.createBadgeVideoPager(any())).thenReturn(secondPager);
      when(secondPager.loadMore).thenAnswer((_) async => [_video()]);
      when(() => secondPager.hasMore).thenReturn(false);

      await tester.pumpWidget(
        buildSubject(
          overrides: [
            videosRepositoryProvider.overrideWith(
              (ref) => ref.watch(activeRepository),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      ProviderScope.containerOf(
        tester.element(find.byType(BadgeDetailScreen)),
      ).read(activeRepository.notifier).state = second;
      await tester.pumpAndSettle();

      verify(() => first.createBadgeVideoPager({_pubkey(3)})).called(1);
      verify(() => second.createBadgeVideoPager({_pubkey(3)})).called(1);
      await tester.scrollUntilVisible(
        find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1)),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1)),
        findsOneWidget,
      );
    });

    testWidgets('reloads visible holders and videos after a block', (
      tester,
    ) async {
      final videos = _MockVideosRepository();
      final pager = _MockBadgeVideoPager();
      var blocked = false;
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(() => repository.loadAcceptedHolders(any()))
          .thenAnswer((_) async => blocked ? <String>{} : {_pubkey(3)});
      when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
      when(pager.loadMore).thenAnswer((_) async => [_video()]);
      when(() => pager.hasMore).thenReturn(false);
      await tester.pumpWidget(buildSubject(videosRepository: videos));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(VideoThumbnailWidget),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(VideoThumbnailWidget), findsOneWidget);
      blocked = true;
      ProviderScope.containerOf(tester.element(find.byType(BadgeDetailScreen)))
          .read(blocklistVersionProvider.notifier)
          .increment();
      await tester.pumpAndSettle();
      verify(() => repository.loadAcceptedHolders(any())).called(2);
      expect(find.byType(VideoThumbnailWidget), findsNothing);
    });

    testWidgets(
      'pending subscription read shows Loading without guessing membership',
      (tester) async {
        final subscriptions = Completer<Set<BadgeCoordinate>>();
        when(() => repository.loadViewerDetail(any())).thenAnswer(
          (_) async => _detail(definition: _definition(), isOwner: false),
        );
        when(() => repository.loadSubscriptions(requireComplete: true))
            .thenAnswer((_) => subscriptions.future);
        await tester.pumpWidget(
          buildSubject(
            overrides: [
              authServiceProvider.overrideWithValue(
                createMockAuthService(currentPublicKeyHex: _pubkey(1)),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(l10n.commonLoading),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.commonLoading), findsOneWidget);
        expect(find.text(l10n.badgeSubscribeAction), findsNothing);
        expect(find.text(l10n.badgeSubscribedAction), findsNothing);
        subscriptions.complete({_coordinate});
        await tester.pumpAndSettle();
        expect(find.text(l10n.badgeSubscribedAction), findsOneWidget);
      },
    );

    testWidgets(
      'subscription retry preserves loaded holder videos and shows precise copy',
      (tester) async {
        final videos = _MockVideosRepository();
        final pager = _MockBadgeVideoPager();
        var reads = 0;
        when(() => repository.loadViewerDetail(any())).thenAnswer(
          (_) async => _detail(definition: _definition(), isOwner: false),
        );
        when(() => repository.loadAcceptedHolders(any()))
            .thenAnswer((_) async => {_pubkey(3)});
        when(() => repository.loadSubscriptions(requireComplete: true))
            .thenAnswer((_) async {
              if (reads++ == 0) {
                throw const BadgeReadIncompleteException('subscription read');
              }
              return {_coordinate};
            });
        when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
        when(pager.loadMore).thenAnswer((_) async => [_video()]);
        when(() => pager.hasMore).thenReturn(false);
        await tester.pumpWidget(
          buildSubject(
            videosRepository: videos,
            overrides: [
              authServiceProvider.overrideWithValue(
                createMockAuthService(currentPublicKeyHex: _pubkey(1)),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(l10n.badgeSubscriptionLoadError),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.commonRetry));
        await tester.pumpAndSettle();
        expect(find.text(l10n.badgeSubscribedAction), findsOneWidget);
        verify(() => repository.loadAcceptedHolders(any())).called(1);
        verify(() => videos.createBadgeVideoPager(any())).called(1);
      },
    );

    for (final saveFails in [false, true]) {
      testWidgets(
        'subscription reads and saves preserve the loaded video pager, save failure $saveFails',
        (
          tester,
        ) async {
          final subscriptions = Completer<Set<BadgeCoordinate>>();
          final videos = _MockVideosRepository();
          final pager = _MockBadgeVideoPager();
          when(() => repository.loadViewerDetail(any())).thenAnswer(
            (_) async => _detail(definition: _definition(), isOwner: false),
          );
          when(() => repository.loadAcceptedHolders(any()))
              .thenAnswer((_) async => {_pubkey(3)});
          when(() => repository.loadSubscriptions(requireComplete: true))
              .thenAnswer((_) => subscriptions.future);
          when(() => repository.setSubscription(_coordinate, subscribed: true))
              .thenAnswer((_) async {
                if (saveFails) {
                  throw const BadgeReadIncompleteException('save refused');
                }
                return {_coordinate};
              });
          when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
          when(pager.loadMore).thenAnswer((_) async => [_video()]);
          when(() => pager.hasMore).thenReturn(false);
          await tester.pumpWidget(
            buildSubject(
              videosRepository: videos,
              overrides: [
                authServiceProvider.overrideWithValue(
                  createMockAuthService(currentPublicKeyHex: _pubkey(1)),
                ),
              ],
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(find.text(l10n.badgeSubscribeAction), findsNothing);
          subscriptions.complete({});
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text(l10n.badgeSubscribeAction),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.badgeSubscribeAction));
          await tester.pumpAndSettle();
          expect(
            find.text(
              saveFails ? l10n.badgesUpdateError : l10n.badgeSubscribedAction,
            ),
            findsOneWidget,
          );
          verify(() => videos.createBadgeVideoPager(any())).called(1);
        },
      );
    }

    testWidgets('puts playable thumbnails before compact follow and holders', (
      tester,
    ) async {
      final videos = _MockVideosRepository();
      final pager = _MockBadgeVideoPager();
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(() => repository.loadAcceptedHolders(any()))
          .thenAnswer((_) async => {_pubkey(3)});
      when(() => repository.loadSubscriptions(requireComplete: true))
          .thenAnswer((_) async => <BadgeCoordinate>{});
      when(() => videos.createBadgeVideoPager(any())).thenReturn(pager);
      when(pager.loadMore).thenAnswer((_) async => [_video()]);
      when(() => pager.hasMore).thenReturn(false);

      await tester.pumpWidget(
        buildSubject(
          videosRepository: videos,
          overrides: [
            authServiceProvider.overrideWithValue(
              createMockAuthService(currentPublicKeyHex: _pubkey(1)),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final subscribe = find.text(l10n.badgeSubscribeAction);
      final thumbnail = find.byType(VideoThumbnailWidget);
      final holders = find.text(l10n.badgeAcceptedHoldersTitle);
      final issuer = find.text(l10n.badgeDetailMadeBy);
      expect(subscribe.hitTestable(), findsOneWidget);
      expect(find.text(l10n.profileVideosLabel), findsNothing);
      expect(
        tester.getBottomLeft(thumbnail).dy,
        lessThan(tester.getTopLeft(subscribe).dy),
      );
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      final thumbnailBottom =
          tester.getBottomLeft(thumbnail).dy + scroll.position.pixels;
      await tester.scrollUntilVisible(
        holders,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        thumbnailBottom,
        lessThan(tester.getTopLeft(holders).dy + scroll.position.pixels),
      );
      await tester.scrollUntilVisible(
        issuer,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(holders).dy,
        lessThan(tester.getTopLeft(issuer).dy),
      );
    });

    testWidgets('discloses public subscriptions beside the subscribe action', (
      tester,
    ) async {
      when(() => repository.loadViewerDetail(any())).thenAnswer(
        (_) async => _detail(definition: _definition(), isOwner: false),
      );
      when(() => repository.loadSubscriptions(requireComplete: true))
          .thenAnswer(
            (_) async => <BadgeCoordinate>{},
          );
      await tester.pumpWidget(
        buildSubject(
          overrides: [
            authServiceProvider.overrideWithValue(
              createMockAuthService(currentPublicKeyHex: _pubkey(1)),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(l10n.badgeSubscribeAction),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(l10n.badgeSubscriptionsPublicNotice), findsOneWidget);
      expect(find.text(l10n.badgeCommunityFollowHint), findsOneWidget);
    });

    testWidgets('offers a retry when the lookup fails', (tester) async {
      when(
        () => repository.loadViewerDetail(any()),
      ).thenThrow(Exception('relay unavailable'));

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.badgeDetailLoadError), findsOneWidget);
      expect(find.text(l10n.commonRetry), findsOneWidget);
    });

    testWidgets(
      'opens linked kind-30005 highlight series when badge carries a series tag',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 800);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final curator = _pubkey(9);
        const listId = 'highlights:week 1 ';
        when(() => repository.loadViewerDetail(any())).thenAnswer(
          (_) async => _detail(
            isOwner: false,
            definition: _definition(
              tags: [
                [
                  'a',
                  '30005:$curator:$listId',
                  'wss://relay.divine.video',
                  'series',
                ],
              ],
            ),
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        final action = find.text(l10n.badgeDetailWatchSeriesAction);
        expect(
          tester.renderObject<RenderParagraph>(action).didExceedMaxLines,
          isFalse,
        );
        await tester.tap(action);
        await tester.pumpAndSettle();

        expect(
          find.text('series $curator/$listId'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'hides highlight series button when badge has no kind-30005 link',
      (tester) async {
        when(() => repository.loadViewerDetail(any())).thenAnswer(
          (_) async => _detail(isOwner: false, definition: _definition()),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.text('Scene Stealer'), findsWidgets);
        expect(find.text(l10n.badgeDetailWatchSeriesAction), findsNothing);
      },
    );
  });
}

const _coordinate = BadgeCoordinate(
  pubkey: '0000000000000000000000000000000000000000000000000000000000000065',
  identifier: 'scene-stealer',
);

BadgeDetailData _detail({
  required bool isOwner,
  Nip58BadgeDefinition? definition,
  BadgeAwardViewData? viewerAward,
  List<BadgeRecipientViewData> recipients = const [],
}) {
  return BadgeDetailData(
    coordinate: _coordinate,
    definition: definition,
    recipients: recipients,
    isOwner: isOwner,
    viewerAward: viewerAward,
  );
}

BadgeRecipientViewData _recipient({bool isViewer = false}) {
  return BadgeRecipientViewData(
    pubkey: _pubkey(2),
    awardEventId: '2'.padLeft(64, '0'),
    isAccepted: true,
    isViewer: isViewer,
  );
}

Nip58BadgeDefinition _definition({
  String? pubkey,
  List<List<String>> tags = const [],
}) {
  return Nip58BadgeDefinition(
    event: _event(kind: EventKind.badgeDefinition, pubkey: pubkey, tags: tags),
    coordinate: _coordinate.value,
    dTag: _coordinate.identifier,
    name: 'Scene Stealer',
  );
}

Nip58BadgeAward _award() {
  return Nip58BadgeAward(
    event: _event(kind: EventKind.badgeAward),
    definitionCoordinate: _coordinate.value,
    recipientPubkeys: [_pubkey(2)],
  );
}

Event _event({
  required int kind,
  String? pubkey,
  List<List<String>> tags = const [],
}) {
  return Event.fromJson({
    'id': '1'.padLeft(64, '0'),
    'pubkey': pubkey ?? _pubkey(1),
    'created_at': 1000,
    'kind': kind,
    'tags': tags,
    'content': '',
    'sig': '',
  });
}

String _pubkey(int seed) => (seed + 100).toRadixString(16).padLeft(64, '0');

VideoEvent _video([String id = 'a']) => VideoEvent(
  id: id.padLeft(64, '0'),
  pubkey: _pubkey(3),
  createdAt: 1000,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1000 * 1000),
  videoUrl: 'https://example.com/a.mp4',
);
