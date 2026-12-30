// ABOUTME: Tests for shared outbound external-link launch policy.
// ABOUTME: Covers trusted hosts, mailto normalization, scheme prepending, and confirmation.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/utils/external_link_launcher.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';
import '../helpers/url_launcher_test_double.dart';

void main() {
  group('isTrustedExternalLinkHost', () {
    test('accepts Divine hosts and subdomains case-insensitively', () {
      expect(isTrustedExternalLinkHost('divine.video'), isTrue);
      expect(isTrustedExternalLinkHost('MEDIA.DIVINE.VIDEO'), isTrue);
      expect(isTrustedExternalLinkHost('cdn.divine.video'), isTrue);
    });

    test('rejects lookalike external hosts', () {
      expect(isTrustedExternalLinkHost('evildivine.video'), isFalse);
      expect(isTrustedExternalLinkHost('divine.video.example.com'), isFalse);
    });
  });

  group(openExternalLink, () {
    late UrlLauncherPlatform originalPlatform;
    late UrlLauncherTestDouble launcher;

    setUp(() {
      originalPlatform = UrlLauncherPlatform.instance;
      launcher = UrlLauncherTestDouble();
      UrlLauncherPlatform.instance = launcher;
    });

    tearDown(() {
      UrlLauncherPlatform.instance = originalPlatform;
    });

    testWidgets('prepends https for trusted hosts without confirmation', (
      tester,
    ) async {
      await tester.pumpWidget(
        const _Harness(link: 'media.divine.video/watch/1'),
      );

      await tester.tap(find.byKey(_Harness.openButtonKey));
      await tester.pump();

      expect(
        launcher.launched.single.url,
        'https://media.divine.video/watch/1',
      );
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('opens Divine Exit without confirmation', (tester) async {
      await tester.pumpWidget(
        const _Harness(link: 'https://divine.video/exit'),
      );

      await tester.tap(find.byKey(_Harness.openButtonKey));
      await tester.pump();

      expect(launcher.launched.single.url, 'https://divine.video/exit');
      expect(launcher.launched.single.useExternalApplication, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('normalizes bare email addresses to mailto', (tester) async {
      await tester.pumpWidget(const _Harness(link: 'creator@example.com'));

      await tester.tap(find.byKey(_Harness.openButtonKey));
      await tester.pump();

      expect(launcher.launched.single.url, 'mailto:creator@example.com');
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('prepends https for untrusted links when confirmation is off', (
      tester,
    ) async {
      await tester.pumpWidget(
        const _Harness(
          link: 'example.com/support',
          requireConfirmationForUntrusted: false,
        ),
      );

      await tester.tap(find.byKey(_Harness.openButtonKey));
      await tester.pump();

      expect(launcher.launched.single.url, 'https://example.com/support');
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('asks before launching untrusted links', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(const _Harness(link: 'https://example.com/pay'));

      await tester.tap(find.byKey(_Harness.openButtonKey));
      await tester.pumpAndSettle();

      expect(launcher.launched, isEmpty);
      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(l10n.messageExternalLinkDialogOpen),
        ),
      );
      await tester.pumpAndSettle();

      expect(launcher.launched.single.url, 'https://example.com/pay');
    });

    testWidgets('keeps profile playback links in the browser', (tester) async {
      const links = [
        'https://divine.video/u/$syntheticTestNpub/play#3',
        'https://www.divine.video/u/alice/play?start=4',
        'https://alice.divine.video/play/',
        'https://divine.video/profile/$syntheticTestNpub/play#2',
        'https://divine.video/u/alice?play=compilation&start=4',
      ];
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: Column(
                children: [
                  for (final (index, link) in links.indexed)
                    TextButton(
                      onPressed: () => openExternalLink(
                        context,
                        link,
                        lookupNip05Pubkey: (_) async => syntheticTestPubkey,
                      ),
                      child: Text('Open $index'),
                    ),
                ],
              ),
            ),
          ),
          GoRoute(
            path: OtherProfileScreen.pathWithNpub,
            builder: (_, _) => const Scaffold(body: Text('profile grid')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      );
      await tester.pumpAndSettle();
      for (final (index, link) in links.indexed) {
        await tester.tap(find.text('Open $index'));
        await tester.pumpAndSettle();
        expect(launcher.launched, hasLength(index + 1));
        expect(launcher.launched.last.url, link);
        expect(find.text('profile grid'), findsNothing);
      }
    });

    testWidgets(
      'routes creator subdomain and /u/ profile links in-app via NIP-05 lookup',
      (tester) async {
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Builder(
                  builder: (context) => Column(
                    children: [
                      TextButton(
                        key: _Harness.openButtonKey,
                        onPressed: () => openExternalLink(
                          context,
                          'https://alice.divine.video',
                          lookupNip05Pubkey: (nip05) async =>
                              nip05 == '_@alice.divine.video'
                              ? syntheticTestPubkey
                              : null,
                        ),
                        child: const Text('OpenSubdomain'),
                      ),
                      TextButton(
                        onPressed: () => openExternalLink(
                          context,
                          'https://divine.video/u/alice',
                          lookupNip05Pubkey: (nip05) async =>
                              nip05 == '_@alice.divine.video'
                              ? syntheticTestPubkey
                              : null,
                        ),
                        child: const Text('OpenUPath'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            GoRoute(
              path: OtherProfileScreen.pathWithNpub,
              builder: (_, state) => Scaffold(
                body: Text('profile:${state.pathParameters['npub']}'),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authServiceProvider.overrideWithValue(
                createMockAuthService(
                  currentPublicKeyHex: testPubkeyFromSeed(9),
                ),
              ),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(_Harness.openButtonKey));
        await tester.pumpAndSettle();
        expect(find.text('profile:$syntheticTestNpub'), findsOneWidget);
        expect(launcher.launched, isEmpty);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        await tester.tap(find.text('OpenUPath'));
        await tester.pumpAndSettle();
        expect(find.text('profile:$syntheticTestNpub'), findsOneWidget);
        expect(launcher.launched, isEmpty);
      },
    );

    testWidgets(
      'routes indexed own-profile URLs via go to the Profile tab (#11097)',
      (tester) async {
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Builder(
                  builder: (context) => Column(
                    children: [
                      TextButton(
                        onPressed: () => openExternalLink(
                          context,
                          'https://divine.video/profile/$syntheticTestNpub/3',
                        ),
                        child: const Text('OwnIndexed'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            GoRoute(
              path: ProfileScreenRouter.pathWithIndex,
              builder: (_, state) => Scaffold(
                body: Text(
                  'own-tab:${state.pathParameters['npub']}:'
                  '${state.pathParameters['index']}',
                ),
              ),
            ),
            GoRoute(
              path: OtherProfileScreen.pathWithNpub,
              builder: (_, state) => Scaffold(
                body: Text('other:${state.pathParameters['npub']}'),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authServiceProvider.overrideWithValue(
                createMockAuthService(currentPublicKeyHex: syntheticTestPubkey),
              ),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('OwnIndexed'));
        await tester.pumpAndSettle();

        expect(find.text('own-tab:$syntheticTestNpub:3'), findsOneWidget);
        expect(find.text('other:$syntheticTestNpub'), findsNothing);
        expect(
          router.routerDelegate.currentConfiguration.matches,
          hasLength(1),
        );
        expect(launcher.launched, isEmpty);
      },
    );

    testWidgets(
      'aborts without launching browser when unmounted during NIP-05 lookup and deduplicates double-taps',
      (tester) async {
        final lookupCompleter = Completer<String?>();
        var lookupCalls = 0;

        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => openExternalLink(
                      context,
                      'https://alice.divine.video',
                      lookupNip05Pubkey: (_) {
                        lookupCalls++;
                        return lookupCompleter.future;
                      },
                    ),
                    child: const Text('TapUser'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/away',
              builder: (_, _) => const Scaffold(body: Text('away')),
            ),
            GoRoute(
              path: OtherProfileScreen.pathWithNpub,
              builder: (_, _) => const Scaffold(body: Text('profile')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authServiceProvider.overrideWithValue(
                createMockAuthService(
                  currentPublicKeyHex: testPubkeyFromSeed(9),
                ),
              ),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('TapUser'));
        await tester.tap(find.text('TapUser'));
        await tester.pump();
        expect(lookupCalls, equals(1));

        router.go('/away');
        await tester.pumpAndSettle();

        lookupCompleter.complete(syntheticTestPubkey);
        await tester.pumpAndSettle();

        expect(find.text('away'), findsOneWidget);
        expect(find.text('profile'), findsNothing);
        expect(launcher.launched, isEmpty);
      },
    );

    testWidgets(
      'routes Explore featured campaign links via go instead of stacking a second shell',
      (tester) async {
        final homeKey = GlobalKey<NavigatorState>();
        final exploreKey = GlobalKey<NavigatorState>();
        final router = GoRouter(
          initialLocation: '/home/0',
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (_, _, navigationShell) =>
                  Scaffold(body: navigationShell),
              branches: [
                StatefulShellBranch(
                  navigatorKey: homeKey,
                  routes: [
                    GoRoute(
                      path: '/home/0',
                      builder: (_, _) => const Text('home'),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  navigatorKey: exploreKey,
                  routes: [
                    GoRoute(
                      path: '/explore',
                      builder: (_, _) => const Text('explore-root'),
                    ),
                    GoRoute(
                      path: '/explore/tab/:name',
                      builder: (_, state) => Text(
                        'explore:${state.pathParameters['name']}:'
                        '${state.uri.queryParameters['campaignFeedId']}',
                      ),
                    ),
                  ],
                ),
              ],
            ),
            GoRoute(
              path: '/inbox/conversation/1',
              builder: (context, _) => Scaffold(
                body: TextButton(
                  onPressed: () => pushDivineInAppRoute(
                    context,
                    RoutePaths.exploreFeaturedCampaign('ft_a1b2c3d4'),
                  ),
                  child: const Text('OpenSix'),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        );
        await tester.pumpAndSettle();

        unawaited(router.push<void>('/inbox/conversation/1'));
        await tester.pumpAndSettle();
        expect(find.text('OpenSix'), findsOneWidget);

        await tester.tap(find.text('OpenSix'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          router.routerDelegate.currentConfiguration.matches
              .whereType<ShellRouteMatch>(),
          hasLength(1),
        );
        expect(find.text('OpenSix'), findsNothing);
        expect(find.text('explore:featured:ft_a1b2c3d4'), findsOneWidget);
      },
    );

    testWidgets(
      'starts one push when asked twice before the next frame',
      (tester) async {
        late BuildContext homeContext;
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) {
                homeContext = context;
                return const Text('home');
              },
            ),
            GoRoute(
              path: VideoDetailScreen.path,
              builder: (_, _) => const Text('video'),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        );
        await tester.pumpAndSettle();

        final videoRoute = VideoDetailScreen.pathForId('clip123');
        final first = pushDivineInAppRoute(homeContext, videoRoute);
        final second = pushDivineInAppRoute(homeContext, videoRoute);
        await tester.pumpAndSettle();
        expect(find.text('video', skipOffstage: false), findsOneWidget);
        expect(await second, isFalse);

        router.pop();
        await tester.pumpAndSettle();
        expect(await first, isTrue);
        expect(find.text('home'), findsOneWidget);
      },
    );

    testWidgets(
      'dismisses a root modal sheet over the tab shell before switching to Explore',
      (tester) async {
        final homeKey = GlobalKey<NavigatorState>();
        final exploreKey = GlobalKey<NavigatorState>();
        final router = GoRouter(
          initialLocation: '/home/0',
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (_, _, navigationShell) =>
                  Scaffold(body: navigationShell),
              branches: [
                StatefulShellBranch(
                  navigatorKey: homeKey,
                  routes: [
                    GoRoute(
                      path: '/home/0',
                      builder: (context, _) => TextButton(
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          useRootNavigator: true,
                          builder: (sheetContext) => TextButton(
                            onPressed: () => pushDivineInAppRoute(
                              sheetContext,
                              RoutePaths.exploreFeaturedCampaign('ft_a1b2c3d4'),
                            ),
                            child: const Text('SheetSix'),
                          ),
                        ),
                        child: const Text('OpenSheet'),
                      ),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  navigatorKey: exploreKey,
                  routes: [
                    GoRoute(
                      path: '/explore',
                      builder: (_, _) => const Text('explore-root'),
                    ),
                    GoRoute(
                      path: '/explore/tab/:name',
                      builder: (_, state) => Text(
                        'explore:${state.pathParameters['name']}:'
                        '${state.uri.queryParameters['campaignFeedId']}',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('OpenSheet'));
        await tester.pumpAndSettle();
        expect(find.text('SheetSix'), findsOneWidget);

        final sheet = tester.element(find.text('SheetSix'));
        await tester.tap(find.text('SheetSix'));
        await tester.pump(const Duration(milliseconds: 20));
        // A second callback during the exit must not pop the route below.
        if (!sheet.mounted) fail('Expected the sheet to still be exiting');
        expect(
          await pushDivineInAppRoute(
            sheet,
            RoutePaths.exploreFeaturedCampaign('ft_a1b2c3d4'),
          ),
          isFalse,
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('SheetSix'), findsNothing);
        expect(
          router.routerDelegate.currentConfiguration.matches
              .whereType<ShellRouteMatch>(),
          hasLength(1),
        );
        expect(find.text('explore:featured:ft_a1b2c3d4'), findsOneWidget);
      },
    );
  });
}

class _Harness extends StatelessWidget {
  const _Harness({
    required this.link,
    this.requireConfirmationForUntrusted = true,
  });

  static const openButtonKey = Key('external-link-launcher-open-button');

  final String link;
  final bool requireConfirmationForUntrusted;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: VineTheme.theme,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              key: openButtonKey,
              onPressed: () => openExternalLink(
                context,
                link,
                requireConfirmationForUntrusted:
                    requireConfirmationForUntrusted,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
  }
}
