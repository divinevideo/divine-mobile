// ABOUTME: Tests the profile routes registered by profileRoutes.
// ABOUTME: Pins their locations against the path builders and their extra hints.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/profile_card_expansion_page.dart';
import 'package:openvine/router/route_error_screen.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/router/widgets/followers_screen_router.dart';
import 'package:openvine/router/widgets/following_screen_router.dart';
import 'package:openvine/router/widgets/other_profile_screen_router.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/profile_setup/profile_setup.dart';
import 'package:openvine/screens/profile_video_search/profile_video_search_page.dart';
import 'package:openvine/screens/verify/verify_confirmation_screen.dart';
import 'package:openvine/screens/verify/verify_connect_screen.dart';
import 'package:openvine/screens/verify/verify_screen.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/profile/profile_card_expansion.dart';

class _FakeGoRouterState extends Fake implements GoRouterState {
  _FakeGoRouterState({
    required String location,
    this.pathParameters = const {},
    this.extra,
    this.name,
  }) : uri = Uri.parse(location),
       matchedLocation = Uri.parse(location).path,
       fullPath = Uri.parse(location).path,
       pageKey = ValueKey<String>(location);

  @override
  final String? name;

  @override
  final Uri uri;

  @override
  final String matchedLocation;

  @override
  final String? fullPath;

  @override
  final ValueKey<String> pageKey;

  @override
  final Map<String, String> pathParameters;

  @override
  final Object? extra;
}

const _pubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

void main() {
  group('profileRoutes', () {
    late BuildContext context;
    final npub = NostrKeyUtils.encodePubKey(_pubkey);

    Future<void> captureContext(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    }

    Iterable<GoRoute> flatten(List<RouteBase> routes) sync* {
      for (final route in routes.whereType<GoRoute>()) {
        yield route;
        yield* flatten(route.routes);
      }
    }

    GoRoute routeNamed(String name) =>
        flatten(profileRoutes()).singleWhere((route) => route.name == name);

    Widget build(
      String name,
      String location, {
      Map<String, String> pathParameters = const {},
      Object? extra,
    }) => routeNamed(name).builder!(
      context,
      _FakeGoRouterState(
        location: location,
        pathParameters: pathParameters,
        extra: extra,
      ),
    );

    group('locations', () {
      // Redirects, the route parser and page-context restoration still build
      // these locations from RoutePaths and the screens' path builders, so the
      // typed routes must produce the same URLs for the ids callers pass.
      test('an other-profile location matches pathForNpub', () {
        expect(
          OtherProfileRouteData(npub: npub).location,
          equals(OtherProfileScreen.pathForNpub(npub)),
        );
      });

      test('a followers location matches RoutePaths', () {
        expect(
          const FollowersRouteData(pubkey: _pubkey).location,
          equals(RoutePaths.followersForPubkey(_pubkey)),
        );
      });

      test('a following location matches RoutePaths', () {
        expect(
          const FollowingRouteData(pubkey: _pubkey).location,
          equals(RoutePaths.followingForPubkey(_pubkey)),
        );
      });

      test('a video search location matches RoutePaths', () {
        expect(
          const ProfileVideoSearchRouteData(pubkey: _pubkey).location,
          equals(RoutePaths.profileVideoSearchFor(_pubkey)),
        );
      });

      test('the profile editors and verify keep their paths', () {
        expect(
          const EditProfileRouteData().location,
          equals(RoutePaths.profileSetupEdit),
        );
        expect(
          const SetupProfileRouteData().location,
          equals(ProfileSetupScreen.setupPath),
        );
        expect(const VerifyRouteData().location, equals(VerifyPage.path));
      });

      test('the confirmation screen sits under /verify', () {
        expect(
          const VerifyConfirmationRouteData().location,
          equals('/verify/confirmation'),
        );
        expect(
          '${VerifyPage.path}/${VerifyConfirmationPage.path}',
          equals('/verify/confirmation'),
        );
      });

      // The platform key comes from the verifier service, and the hand-written
      // call site resolved it by route name, which encodes it.
      for (final platform in ['github', 'two words', 'a/b', '100%']) {
        test('a connect location matches its named location for '
            '"$platform"', () {
          final router = GoRouter(routes: profileRoutes());
          addTearDown(router.dispose);

          expect(
            VerifyConnectRouteData(platform: platform).location,
            equals(
              router.namedLocation(
                VerifyConnectPage.routeName,
                pathParameters: {'platform': platform},
              ),
            ),
          );
        });
      }
    });

    group('confirmation route', () {
      Future<BuildContext> scoped(WidgetTester tester, bool flagOn) async {
        late BuildContext scopedContext;
        final overrides = <Override>[
          featureFlagStateProvider.overrideWithValue({
            FeatureFlag.confirmationSignIn: flagOn,
          }),
        ];
        await tester.pumpWidget(
          ProviderScope(
            overrides: overrides,
            child: Builder(
              builder: (c) {
                scopedContext = c;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        return scopedContext;
      }

      final state = _FakeGoRouterState(location: '/verify/confirmation');

      testWidgets('redirects to /verify with the flag off', (tester) async {
        final c = await scoped(tester, false);

        expect(
          const VerifyConfirmationRouteData().redirect(c, state),
          VerifyPage.path,
        );
      });

      testWidgets('opens with the flag on', (tester) async {
        final c = await scoped(tester, true);

        expect(const VerifyConfirmationRouteData().redirect(c, state), isNull);
        expect(
          routeNamed(VerifyConfirmationPage.routeName).builder!(c, state),
          isA<VerifyConfirmationPage>(),
        );
      });
    });

    group('builders', () {
      testWidgets('connect passes the platform key through', (tester) async {
        await captureContext(tester);

        final screen = build(
          VerifyConnectPage.routeName,
          const VerifyConnectRouteData(platform: 'github').location,
          pathParameters: const {'platform': 'github'},
        );

        expect(
          screen,
          isA<VerifyConnectPage>().having(
            (s) => s.platformKey,
            'platformKey',
            'github',
          ),
        );
      });

      testWidgets('connect passes the link it renews through', (tester) async {
        await captureContext(tester);
        const route = VerifyConnectRouteData(
          platform: 'twitter',
          replacing: 'jack',
        );

        final screen = build(
          VerifyConnectPage.routeName,
          route.location,
          pathParameters: const {'platform': 'twitter'},
        );

        expect(
          route.location,
          equals('/verify/connect/twitter?replacing=jack'),
        );
        expect(
          screen,
          isA<VerifyConnectPage>().having(
            (s) => s.replacingIdentity,
            'replacingIdentity',
            'jack',
          ),
        );
      });

      testWidgets('edit profile opens the editor for an existing user', (
        tester,
      ) async {
        await captureContext(tester);

        final screen = build(
          ProfileSetupScreen.editRouteName,
          ProfileSetupScreen.editPath,
        );

        expect(
          screen,
          isA<ProfileSetupScreen>().having(
            (s) => s.isNewUser,
            'isNewUser',
            isFalse,
          ),
        );
      });

      testWidgets('setup profile opens the editor for a new user', (
        tester,
      ) async {
        await captureContext(tester);

        final screen = build(
          ProfileSetupScreen.setupRouteName,
          ProfileSetupScreen.setupPath,
        );

        expect(
          screen,
          isA<ProfileSetupScreen>().having(
            (s) => s.isNewUser,
            'isNewUser',
            isTrue,
          ),
        );
      });

      testWidgets('video search takes the profile as hex or npub', (
        tester,
      ) async {
        await captureContext(tester);

        for (final id in [_pubkey, npub]) {
          expect(
            build(
              'profileVideoSearch',
              RoutePaths.profileVideoSearchFor(id),
              pathParameters: {'pubkey': id},
            ),
            isA<ProfileVideoSearchPage>().having(
              (s) => s.pubkey,
              'pubkey',
              _pubkey,
            ),
          );
        }
      });

      testWidgets('video search shows its own message for a bad profile id', (
        tester,
      ) async {
        await captureContext(tester);

        expect(
          build(
            'profileVideoSearch',
            RoutePaths.profileVideoSearchFor('nobody'),
            pathParameters: const {'pubkey': 'nobody'},
          ),
          isA<RouteErrorScreen>().having(
            (s) => s.message,
            'message',
            context.l10n.routeInvalidProfileId,
          ),
        );
      });

      testWidgets('followers reads a display-name hint', (tester) async {
        await captureContext(tester);

        final screen = build(
          FollowersScreenRouter.routeName,
          RoutePaths.followersForPubkey(_pubkey),
          pathParameters: const {'pubkey': _pubkey},
          extra: 'Alice',
        );

        expect(
          screen,
          isA<FollowersScreenRouter>()
              .having((s) => s.pubkey, 'pubkey', _pubkey)
              .having((s) => s.displayName, 'displayName', 'Alice'),
        );
      });

      testWidgets('following reads a display-name hint', (tester) async {
        await captureContext(tester);

        final screen = build(
          FollowingScreenRouter.routeName,
          RoutePaths.followingForPubkey(_pubkey),
          pathParameters: const {'pubkey': _pubkey},
          extra: 'Alice',
        );

        expect(
          screen,
          isA<FollowingScreenRouter>()
              .having((s) => s.pubkey, 'pubkey', _pubkey)
              .having((s) => s.displayName, 'displayName', 'Alice'),
        );
      });

      // Restored route state can hand `extra` back as a decoded map; a typed
      // String $extra would throw inside the generated redirect.
      testWidgets('followers opens without a hint from a restored map', (
        tester,
      ) async {
        await captureContext(tester);

        final screen = build(
          FollowersScreenRouter.routeName,
          RoutePaths.followersForPubkey(_pubkey),
          pathParameters: const {'pubkey': _pubkey},
          extra: const <String, dynamic>{'displayName': 'Alice'},
        );

        expect(
          screen,
          isA<FollowersScreenRouter>()
              .having((s) => s.pubkey, 'pubkey', _pubkey)
              .having((s) => s.displayName, 'displayName', isNull),
        );
      });

      testWidgets('an other profile reads its name and avatar hints', (
        tester,
      ) async {
        await captureContext(tester);

        // The shape the classic viners slider passes.
        final screen = build(
          OtherProfileScreen.routeName,
          OtherProfileScreen.pathForNpub(npub),
          pathParameters: {'npub': npub},
          extra: const <String, String?>{
            'displayName': 'Alice',
            'avatarUrl': 'https://example.com/a.png',
          },
        );

        expect(
          screen,
          isA<OtherProfileScreenRouter>()
              .having((s) => s.npub, 'npub', npub)
              .having((s) => s.displayNameHint, 'displayNameHint', 'Alice')
              .having(
                (s) => s.avatarUrlHint,
                'avatarUrlHint',
                'https://example.com/a.png',
              ),
        );
      });

      testWidgets('an other profile opened from its card grows out of it', (
        tester,
      ) async {
        await captureContext(tester);
        final expansion = ProfileCardExpansion(
          displayNameHint: 'Alice',
          avatarUrlHint: 'https://example.com/a.png',
        );
        final route = routeNamed(OtherProfileScreen.routeName);
        final state = _FakeGoRouterState(
          location: OtherProfileScreen.pathForNpub(npub),
          pathParameters: {'npub': npub},
          extra: expansion,
          name: OtherProfileScreen.routeName,
        );

        expect(
          route.pageBuilder!(context, state),
          isA<ProfileCardExpansionPage>()
              .having((p) => p.key, 'key', state.pageKey)
              .having((p) => p.name, 'name', OtherProfileScreen.routeName)
              .having((p) => p.expansion, 'expansion', same(expansion)),
        );
        expect(
          route.builder!(context, state),
          isA<OtherProfileScreenRouter>()
              .having((s) => s.displayNameHint, 'displayNameHint', 'Alice')
              .having(
                (s) => s.avatarUrlHint,
                'avatarUrlHint',
                'https://example.com/a.png',
              ),
        );
      });

      testWidgets('an other profile opened any other way is a usual page', (
        tester,
      ) async {
        await captureContext(tester);

        expect(
          routeNamed(OtherProfileScreen.routeName).pageBuilder!(
            context,
            _FakeGoRouterState(
              location: OtherProfileScreen.pathForNpub(npub),
              pathParameters: {'npub': npub},
              extra: const <String, dynamic>{'displayName': 'Alice'},
            ),
          ),
          isNot(isA<ProfileCardExpansionPage>()),
        );
      });

      testWidgets('an other profile opens from a deep link with no hints', (
        tester,
      ) async {
        await captureContext(tester);

        final screen = build(
          OtherProfileScreen.routeName,
          OtherProfileScreen.pathForNpub(npub),
          pathParameters: {'npub': npub},
        );

        expect(
          screen,
          isA<OtherProfileScreenRouter>()
              .having((s) => s.npub, 'npub', npub)
              .having((s) => s.displayNameHint, 'displayNameHint', isNull)
              .having((s) => s.avatarUrlHint, 'avatarUrlHint', isNull),
        );
      });
    });

    group('invalid ids', () {
      for (final (name, base) in [
        (FollowersScreenRouter.routeName, RoutePaths.followersBase),
        (FollowingScreenRouter.routeName, RoutePaths.followingBase),
      ]) {
        testWidgets('$name shows its own error for an empty pubkey', (
          tester,
        ) async {
          await captureContext(tester);

          final screen = build(
            name,
            '$base/',
            pathParameters: const {'pubkey': ''},
          );

          expect(
            screen,
            isA<RouteErrorScreen>().having(
              (s) => s.message,
              'message',
              context.l10n.routeInvalidUserId,
            ),
          );
        });
      }

      testWidgets('an other profile shows its own error for an empty npub', (
        tester,
      ) async {
        await captureContext(tester);

        final screen = build(
          OtherProfileScreen.routeName,
          '${RoutePaths.otherProfile}/',
          pathParameters: const {'npub': ''},
        );

        expect(
          screen,
          isA<RouteErrorScreen>().having(
            (s) => s.message,
            'message',
            context.l10n.routeInvalidProfileId,
          ),
        );
      });
    });
  });
}
