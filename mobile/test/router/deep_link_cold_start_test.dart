// ABOUTME: A link that opens the app before startup has settled
// ABOUTME: Runs the link handler against the app's real router

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/minor_account_review_status.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/router/app_router.dart';
import 'package:openvine/router/providers/redirect_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/sign_in_link_keeper.dart';
import 'package:openvine/screens/auth/email_verification_screen.dart';
import 'package:openvine/screens/auth/nostr_connect_screen.dart';
import 'package:openvine/screens/auth/welcome_screen.dart';
import 'package:openvine/screens/explore/explore_screen.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/screens/minor_account_review_screen.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/deep_link_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _NotReadyNostrSession extends NostrSession {
  _NotReadyNostrSession(this._pubkey);

  final String _pubkey;

  @override
  NostrSessionReadiness build() =>
      NostrSessionReadiness.identityKnown(pubkey: _pubkey);
}

/// The app's router with its pages left undrawn: these tests are about where
/// it goes, and drawing a page would need that screen's own dependencies.
class _UndrawnPages extends RouterDelegate<RouteMatchList> {
  _UndrawnPages(this._delegate);

  final GoRouterDelegate _delegate;

  @override
  RouteMatchList get currentConfiguration => _delegate.currentConfiguration;

  @override
  void addListener(VoidCallback listener) => _delegate.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _delegate.removeListener(listener);

  @override
  Future<bool> popRoute() => _delegate.popRoute();

  @override
  Future<void> setNewRoutePath(RouteMatchList configuration) =>
      _delegate.setNewRoutePath(configuration);

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

void main() {
  group('a link that opens the app', () {
    final viewer = testPubkeyFromSeed(1);
    final listOwner = testPubkeyFromSeed(2);
    final listLink = DeepLink(
      type: DeepLinkType.list,
      listPubkey: listOwner,
      listId: 'synthetic-list',
    );
    final listLocation = RoutePaths.curatedListByAuthorFor(
      pubkey: listOwner,
      listId: 'synthetic-list',
    );

    final home = VideoFeedPage.pathForIndex(0);
    late MinorAccountReviewStatus currentReviewStatus;
    late AuthState authState;
    late StreamController<AuthState> authStates;
    late MockAuthService authService;
    late ProviderContainer container;
    late GoRouter router;

    Future<void> buildRouter(
      WidgetTester tester, {
      required AuthState startState,
      MinorAccountReviewStatus? reviewStatus,
      bool findPeopleEnabled = false,
    }) async {
      resetNavigationState();
      currentReviewStatus = reviewStatus ?? MinorAccountReviewStatus.active();
      authState = startState;
      authStates = StreamController<AuthState>.broadcast();
      authService = createMockAuthService();
      when(() => authService.authState).thenAnswer((_) => authState);
      when(() => authService.isAuthenticated)
          .thenAnswer((_) => authState == AuthState.authenticated);
      when(
        () => authService.currentPublicKeyHex,
      ).thenAnswer((_) => authState == AuthState.authenticated ? viewer : null);
      when(() => authService.hasExpiredOAuthSession).thenReturn(false);
      when(() => authService.isAnonymous).thenReturn(false);
      when(() => authService.authStateStream)
          .thenAnswer((_) => authStates.stream);
      SharedPreferences.setMockInitialValues({});
      container = ProviderContainer(
        overrides: [
          ...getStandardTestOverrides(
            mockAuthService: authService,
            mockSharedPreferences: await SharedPreferences.getInstance(),
          ),
          nostrSessionProvider.overrideWith(
            () => _NotReadyNostrSession(viewer),
          ),
          currentMinorAccountReviewStatusProvider.overrideWith(
            (ref) async => currentReviewStatus,
          ),
          currentAccountDeletionAttemptProvider.overrideWith(
            (ref) async => null,
          ),
          hasFollowingInCacheProvider.overrideWithValue(true),
          isFeatureEnabledProvider(FeatureFlag.findPeople)
              .overrideWithValue(findPeopleEnabled),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        unawaited(authStates.close());
      });
      await container.read(currentMinorAccountReviewStatusProvider.future);
      await container.read(currentAccountDeletionAttemptProvider.future);
      router = container.read(goRouterProvider);
    }

    Future<void> mountApp(WidgetTester tester) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: RouterConfig<RouteMatchList>(
              routeInformationProvider: router.routeInformationProvider,
              routeInformationParser: router.routeInformationParser,
              routerDelegate: _UndrawnPages(router.routerDelegate),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    void openLink([DeepLink? link]) => container
        .read(signInLinkKeeperProvider)
        .handle(AsyncValue.data(link ?? listLink));

    Future<void> moveAuthTo(WidgetTester tester, AuthState next) async {
      authState = next;
      authStates.add(next);
      await tester.pump();
      await tester.pump();
    }

    /// Read from the page stack: the reported address can lag behind it.
    String? location() => router.routeInformationParser
        .restoreRouteInformation(router.routerDelegate.currentConfiguration)
        ?.uri
        .toString();

    /// The addresses of the open pages, bottom to top.
    List<String> openPages() {
      final pages = router.routerDelegate.currentConfiguration;
      return [
        pages.uri.toString(),
        for (final pushed in pages.matches.whereType<ImperativeRouteMatch>())
          pushed.matches.uri.toString(),
      ];
    }

    Object? routerError() => router.routerDelegate.currentConfiguration.error;

    bool onUnknownPage() => router.routerDelegate.currentConfiguration.isError;

    testWidgets('opens above home after signing in', (tester) async {
      await buildRouter(tester, startState: AuthState.unauthenticated);
      openLink();
      await mountApp(tester);
      expect(location(), equals(WelcomeScreen.path));

      await moveAuthTo(tester, AuthState.authenticating);
      expect(onUnknownPage(), isFalse, reason: '${routerError()}');

      await moveAuthTo(tester, AuthState.authenticated);
      expect(onUnknownPage(), isFalse, reason: '${routerError()}');
      expect(openPages(), equals([home, listLocation]));
    });

    testWidgets('opens a shared video after key import', (tester) async {
      await buildRouter(tester, startState: AuthState.unauthenticated);
      await mountApp(tester);
      router.go(WelcomeScreen.loginOptionsPath);
      await tester.pump();
      unawaited(router.push<void>(RoutePaths.keyImport));
      await tester.pump();

      final videoPath = VideoDetailScreen.pathForId(
        'shared-video',
        author: listOwner,
      );
      openLink(DeepLinkService.parseDeepLink('https://divine.video$videoPath'));
      await tester.pump();
      expect(location(), equals(RoutePaths.keyImport));

      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([home, videoPath]));
    });

    testWidgets('stays open for a signed-in account across a refresh', (
      tester,
    ) async {
      await buildRouter(tester, startState: AuthState.authenticated);
      openLink();
      await mountApp(tester);
      expect(location(), equals(listLocation));

      router.refresh();
      await tester.pump();
      await tester.pump();

      expect(onUnknownPage(), isFalse, reason: '${routerError()}');
      expect(location(), equals(listLocation));
    });

    for (final arrivesBeforeMount in [true, false]) {
      final arrival = arrivesBeforeMount ? 'before' : 'after';
      testWidgets(
        'stays open once the account is restored when it arrives $arrival '
        'the app is mounted',
        (tester) async {
          await buildRouter(tester, startState: AuthState.checking);
          if (arrivesBeforeMount) openLink();
          await mountApp(tester);
          if (!arrivesBeforeMount) {
            openLink();
            await tester.pump();
          }
          expect(location(), equals(listLocation));

          await moveAuthTo(tester, AuthState.authenticated);

          expect(onUnknownPage(), isFalse, reason: '${routerError()}');
          expect(location(), equals(listLocation));
        },
      );
    }

    testWidgets(
      'stays open when it arrives while a remote signer is reconnected',
      (tester) async {
        await buildRouter(tester, startState: AuthState.checking);
        await mountApp(tester);
        await moveAuthTo(tester, AuthState.authenticating);

        openLink();
        await tester.pump();
        expect(location(), equals(listLocation));

        await moveAuthTo(tester, AuthState.authenticated);

        expect(onUnknownPage(), isFalse, reason: '${routerError()}');
        expect(location(), equals(listLocation));
      },
    );

    testWidgets('gives way to welcome when no account is restored', (
      tester,
    ) async {
      await buildRouter(tester, startState: AuthState.checking);
      await mountApp(tester);
      openLink();
      await tester.pump();
      expect(location(), equals(listLocation));

      await moveAuthTo(tester, AuthState.unauthenticated);

      expect(onUnknownPage(), isFalse, reason: '${routerError()}');
      expect(location(), equals(WelcomeScreen.path));

      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([home, listLocation]));
    });

    testWidgets('waits for a sign-in through a signer app', (tester) async {
      await buildRouter(tester, startState: AuthState.unauthenticated);
      await mountApp(tester);
      unawaited(router.push<void>(NostrConnectScreen.path));
      await tester.pump();
      await moveAuthTo(tester, AuthState.authenticating);
      expect(location(), equals(NostrConnectScreen.path));

      openLink();
      await tester.pump();
      // Leaving the signer-app page would cancel the sign-in.
      expect(
        openPages(),
        equals([WelcomeScreen.path, NostrConnectScreen.path]),
      );

      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([home, listLocation]));
    });

    testWidgets('leaves the sign-in form it arrives on in place', (
      tester,
    ) async {
      await buildRouter(tester, startState: AuthState.unauthenticated);
      await mountApp(tester);
      router.go(WelcomeScreen.loginOptionsPath);
      await tester.pump();

      openLink();
      await tester.pump();
      expect(openPages(), equals([WelcomeScreen.loginOptionsPath]));

      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([home, listLocation]));
    });

    testWidgets('opens after a sign-in page that goes to Explore itself', (
      tester,
    ) async {
      await buildRouter(tester, startState: AuthState.unauthenticated);
      await mountApp(tester);
      router.go(EmailVerificationScreen.path);
      await tester.pump();
      openLink();
      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([EmailVerificationScreen.path]));

      final explore = ExploreScreen.pathForTab('popular');
      router.go(explore);
      await tester.pump();
      await tester.pump();
      expect(openPages(), equals([explore, listLocation]));
    });

    testWidgets('waits for new-account setup to finish', (tester) async {
      await buildRouter(
        tester,
        startState: AuthState.unauthenticated,
        findPeopleEnabled: true,
      );
      await mountApp(tester);
      router.go(EmailVerificationScreen.path);
      await tester.pump();
      openLink();
      await moveAuthTo(tester, AuthState.authenticated);
      router.go(RoutePaths.findPeople);
      await tester.pump();
      await tester.pump();
      expect(openPages(), equals([RoutePaths.findPeople]));

      router.go(home);
      await tester.pump();
      await tester.pump();
      expect(openPages(), equals([home, listLocation]));
    });

    testWidgets('opens once', (tester) async {
      await buildRouter(tester, startState: AuthState.unauthenticated);
      await mountApp(tester);
      openLink();
      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([home, listLocation]));

      router.go(home);
      await tester.pump();
      await tester.pump();
      expect(openPages(), equals([home]));
    });

    testWidgets('does not reopen when a restore already showed it', (
      tester,
    ) async {
      await buildRouter(tester, startState: AuthState.checking);
      await mountApp(tester);
      openLink();
      await tester.pump();
      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([listLocation]));

      router.go(home);
      await tester.pump();
      await tester.pump();
      expect(openPages(), equals([home]));
    });

    testWidgets(
      'does not reopen a redirected profile link after a restore already '
      'showed it',
      (tester) async {
        final otherNpub = NostrKeyUtils.encodePubKey(listOwner);
        final profileLink = DeepLink(
          type: DeepLinkType.profile,
          npub: otherNpub,
        );
        final profileViewLocation = OtherProfileScreen.pathForNpub(otherNpub);

        await buildRouter(tester, startState: AuthState.checking);
        await mountApp(tester);
        openLink(profileLink);
        await tester.pump();
        await moveAuthTo(tester, AuthState.authenticated);
        expect(openPages(), equals([profileViewLocation]));

        router.go(home);
        await tester.pump();
        await tester.pump();
        expect(openPages(), equals([home]));
      },
    );

    testWidgets(
      'opens a subsequent link immediately after a restore redirected a '
      'profile link',
      (tester) async {
        final otherNpub = NostrKeyUtils.encodePubKey(listOwner);
        final profileLink = DeepLink(
          type: DeepLinkType.profile,
          npub: otherNpub,
        );
        final profileViewLocation = OtherProfileScreen.pathForNpub(otherNpub);

        await buildRouter(tester, startState: AuthState.checking);
        await mountApp(tester);
        openLink(profileLink);
        await tester.pump();
        await moveAuthTo(tester, AuthState.authenticated);
        expect(openPages(), equals([profileViewLocation]));

        openLink(listLink);
        await tester.pump();
        expect(openPages(), equals([profileViewLocation, listLocation]));
      },
    );

    testWidgets('gives way to a newer one', (tester) async {
      await buildRouter(tester, startState: AuthState.unauthenticated);
      await mountApp(tester);
      openLink(
        const DeepLink(type: DeepLinkType.hashtag, hashtag: 'synthetic'),
      );
      openLink();
      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([home, listLocation]));
    });

    testWidgets('survives a sign-in that fails', (tester) async {
      await buildRouter(tester, startState: AuthState.unauthenticated);
      await mountApp(tester);
      openLink();
      await moveAuthTo(tester, AuthState.authenticating);
      await moveAuthTo(tester, AuthState.unauthenticated);
      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([home, listLocation]));
    });

    testWidgets('waits behind age review and never reaches the next account', (
      tester,
    ) async {
      await buildRouter(
        tester,
        startState: AuthState.unauthenticated,
        reviewStatus: const MinorAccountReviewStatus(
          restrictionStatus: AccountRestrictionStatus.restrictedMinorReview,
        ),
      );
      await mountApp(tester);
      openLink();
      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([MinorAccountReviewScreen.path]));

      await moveAuthTo(tester, AuthState.unauthenticated);
      currentReviewStatus = MinorAccountReviewStatus.active();
      container.invalidate(currentMinorAccountReviewStatusProvider);
      await container.read(currentMinorAccountReviewStatusProvider.future);
      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([home]));
    });

    testWidgets('opens once age review clears the account', (tester) async {
      await buildRouter(
        tester,
        startState: AuthState.unauthenticated,
        reviewStatus: const MinorAccountReviewStatus(
          restrictionStatus: AccountRestrictionStatus.restrictedMinorReview,
        ),
      );
      await mountApp(tester);
      openLink();
      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([MinorAccountReviewScreen.path]));

      // A second delivery of the URL still has to wait behind review.
      openLink();
      await tester.pump();
      expect(openPages(), equals([MinorAccountReviewScreen.path]));

      currentReviewStatus = MinorAccountReviewStatus.active();
      container.invalidate(currentMinorAccountReviewStatusProvider);
      await container.read(currentMinorAccountReviewStatusProvider.future);
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(openPages(), equals([home, listLocation]));
    });

    testWidgets('is not made of the page someone signs out from', (
      tester,
    ) async {
      await buildRouter(tester, startState: AuthState.authenticated);
      await mountApp(tester);
      openLink();
      await tester.pump();
      expect(openPages(), equals([home, listLocation]));

      await moveAuthTo(tester, AuthState.unauthenticated);
      expect(location(), equals(WelcomeScreen.path));
      await moveAuthTo(tester, AuthState.authenticated);
      expect(openPages(), equals([home]));
    });

    testWidgets('keeps the open page underneath while a signed-in account '
        'imports a key', (tester) async {
      await buildRouter(tester, startState: AuthState.authenticated);
      await mountApp(tester);
      final openPage = location();
      expect(openPage, equals(VideoFeedPage.pathForIndex(0)));
      await moveAuthTo(tester, AuthState.authenticating);

      openLink();
      await tester.pump();
      expect(openPages(), equals([openPage, listLocation]));
    });

    testWidgets('keeps the open page underneath once startup is done', (
      tester,
    ) async {
      await buildRouter(tester, startState: AuthState.authenticated);
      await mountApp(tester);
      final openPage = location();
      expect(openPage, isNotNull);

      openLink();
      await tester.pump();

      expect(openPages(), equals([openPage, listLocation]));
    });
  });
}
