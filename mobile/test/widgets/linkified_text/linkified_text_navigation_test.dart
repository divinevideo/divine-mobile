// ABOUTME: Guards where a link tapped inside linkified text in a modal lands,
// ABOUTME: including your own profile (#11097), that a sheet already closing
// ABOUTME: is never popped twice, and that a link tapped twice opens one page.

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/hashtag_screen_router.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/screens/search_results/view/search_results_page.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/widgets/linkified_text/linkified_text.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_navigation.dart';
import 'package:openvine/widgets/linkified_text/selectable_linkified_text.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';
import '../../helpers/url_launcher_test_double.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

/// Pumps a one-page router whose page opens a bottom sheet built by [sheet].
///
/// Popping that page is what empties go_router's match list, as popping the
/// app's tab shell does.
Future<GoRouter> _pumpSheetHost(
  WidgetTester tester, {
  required WidgetBuilder sheet,
  List<Override> overrides = const [],
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showModalBottomSheet<void>(context: context, builder: sheet),
              child: const Text('open sheet'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: SearchResultsPage.path,
        builder: (_, state) => Text('search:${state.pathParameters['query']}'),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.tap(find.text('open sheet'));
  await tester.pumpAndSettle();
  return router;
}

void main() {
  group(LinkifiedTextNavigation, () {
    group('navigateToProfileFromModal', () {
      Future<void> tapProfileInSheet(
        WidgetTester tester,
        String hexPubkey,
      ) async {
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      builder: (sheetContext) => TextButton(
                        onPressed: () =>
                            LinkifiedTextNavigation.navigateToProfileFromModal(
                              sheetContext,
                              hexPubkey,
                            ),
                        child: const Text('mention'),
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
        await tester.tap(find.text('open sheet'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('mention'));
        await tester.pumpAndSettle();
      }

      // Pushing your own viewer route from above the tab shell stacks a
      // second shell page, so your own mention goes to your Profile tab.
      testWidgets('opens your own Profile tab after closing the sheet', (
        tester,
      ) async {
        await tapProfileInSheet(tester, syntheticTestPubkey);

        expect(find.text('mention'), findsNothing);
        expect(find.text('profile tab'), findsOneWidget);
        expect(find.text('profile viewer'), findsNothing);
      });

      testWidgets("pushes another user's viewer after closing the sheet", (
        tester,
      ) async {
        await tapProfileInSheet(tester, syntheticOtherTestPubkey);

        expect(find.text('mention'), findsNothing);
        expect(find.text('profile viewer'), findsOneWidget);
        expect(find.text('profile tab'), findsNothing);
      });
    });

    // A mention navigates only after an async profile lookup, so the sheet
    // can already be closing: dismissed by the viewer, or popped by an
    // earlier tap. Popping again then removed the page beneath it, and
    // popping the last page left go_router with no matches, which crashed
    // the next system back.
    group('once the sheet is closing', () {
      final entryPoints =
          <String, void Function(BuildContext, VoidCallback beforeNavigate)>{
            'navigateToHashtagFeedFromModal': (context, beforeNavigate) =>
                LinkifiedTextNavigation.navigateToHashtagFeedFromModal(
                  context,
                  'divine',
                  beforeNavigate: beforeNavigate,
                ),
            'navigateToProfileFromModal': (context, beforeNavigate) =>
                LinkifiedTextNavigation.navigateToProfileFromModal(
                  context,
                  syntheticOtherTestPubkey,
                  beforeNavigate: beforeNavigate,
                ),
            'navigateToVideoFromModal': (context, beforeNavigate) =>
                LinkifiedTextNavigation.navigateToVideoFromModal(
                  context,
                  'video-reference',
                  beforeNavigate: beforeNavigate,
                ),
            'navigateToSearchFromModal': (context, beforeNavigate) =>
                LinkifiedTextNavigation.navigateToSearchFromModal(
                  context,
                  'ann',
                  beforeNavigate: beforeNavigate,
                ),
          };

      for (final MapEntry(key: name, value: navigate) in entryPoints.entries) {
        testWidgets('$name keeps the page the sheet was opened from', (
          tester,
        ) async {
          var beforeNavigateCalls = 0;
          late BuildContext sheetContext;
          final router = await _pumpSheetHost(
            tester,
            sheet: (context) {
              sheetContext = context;
              return const Text('sheet');
            },
          );

          Navigator.of(sheetContext).pop();
          await tester.pump();
          expect(sheetContext.mounted, isTrue);

          navigate(sheetContext, () => beforeNavigateCalls++);
          await tester.pumpAndSettle();

          expect(find.text('open sheet'), findsOneWidget);
          expect(find.text('sheet'), findsNothing);
          expect(beforeNavigateCalls, 0);
          final configuration = router.routerDelegate.currentConfiguration;
          expect(configuration.matches, hasLength(1));
          expect(configuration.uri.path, '/');
        });
      }
    });
  });

  group('$LinkifiedText link tapped twice', () {
    const links = {
      'profile': syntheticOtherTestNpub,
      'video':
          'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210',
      'search': '@ann',
      'Divine video URL': 'https://divine.video/video/clip123',
      'Divine profile URL':
          'https://divine.video/profile/$syntheticOtherTestNpub',
    };

    /// Pumps a page holding only [link] and returns where to tap it.
    Future<Offset> pumpLink(WidgetTester tester, String link) async {
      // One instance: a page rebuilt by the router would cancel a finger
      // already down on the link and hide the second page it opens.
      final home = Scaffold(
        body: Center(child: LinkifiedText(text: link)),
      );
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => home),
          for (final path in [
            OtherProfileScreen.pathWithNpub,
            VideoDetailScreen.path,
            SearchResultsPage.path,
          ])
            GoRoute(
              path: path,
              builder: (_, _) => const Scaffold(body: Text('opened')),
            ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        testProviderScope(
          child: MaterialApp.router(
            routerConfig: router,
            builder: guardPagePushes(router),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      // A long URL wraps, so its centre can fall between the glyphs.
      return tester.getTopLeft(find.byType(LinkifiedText)) +
          const Offset(20, 8);
    }

    for (final MapEntry(key: kind, value: link) in links.entries) {
      testWidgets(
        'opens one page for a $kind link tapped again before the next frame',
        (tester) async {
          final target = await pumpLink(tester, link);

          await tester.tapAt(target);
          await tester.tapAt(target);
          await tester.pumpAndSettle();

          expect(find.text('opened', skipOffstage: false), findsOneWidget);
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
        }),
      );

      testWidgets(
        'opens one page for a $kind link when a second finger lifts after '
        'the page is drawn',
        (tester) async {
          final target = await pumpLink(tester, link);

          await tester.tapAt(target);
          final second = await tester.startGesture(target);
          await tester.pump();
          await second.up();
          await tester.pumpAndSettle();

          expect(find.text('opened', skipOffstage: false), findsOneWidget);
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
        }),
      );
    }
  });

  group('$LinkifiedText mention inside a sheet', () {
    const mention = 'ann';

    // A slow lookup gives no feedback, so a second tap is the natural
    // response; both lookups then finish together.
    testWidgets('opens the search once when tapped twice during the lookup', (
      tester,
    ) async {
      // Created in the test body so it completes inside the test's fake
      // async zone.
      final cachedLookup = Completer<List<UserProfile>>();
      final profileRepository = _MockProfileRepository();
      when(
        () => profileRepository.searchCachedProfilesByIdentity(
          query: mention,
          limit: 10,
        ),
      ).thenAnswer((_) => cachedLookup.future);
      when(
        () => profileRepository.searchUsers(query: mention, limit: 10),
      ).thenAnswer((_) async => const []);
      final router = await _pumpSheetHost(
        tester,
        overrides: [
          profileRepositoryProvider.overrideWithValue(profileRepository),
        ],
        sheet: (_) => const LinkifiedText(
          text: '@$mention hi',
          dismissModalBeforeNavigation: true,
        ),
      );
      final text = tester.widget<Text>(
        find.descendant(
          of: find.byType(LinkifiedText),
          matching: find.byType(Text),
        ),
      );
      final mentionSpan = (text.textSpan! as TextSpan).children!
          .cast<TextSpan>()
          .firstWhere((span) => span.text == '@$mention');
      final onTap = (mentionSpan.recognizer! as TapGestureRecognizer).onTap!;

      onTap();
      onTap();
      cachedLookup.complete(const []);
      await tester.pumpAndSettle();

      expect(find.text('search:$mention'), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.matches, hasLength(2));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('open sheet'), findsOneWidget);
    });

    group('navigateToHashtagFeed', () {
      testWidgets(
        'opens one feed when a hashtag is tapped twice before the next frame',
        (tester) async {
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      onPressed: () =>
                          LinkifiedTextNavigation.navigateToHashtagFeed(
                            context,
                            'funny',
                          ),
                      child: const Text('#funny'),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: HashtagScreenRouter.path,
                builder: (_, state) => Scaffold(
                  body: Text('opened:${state.pathParameters['tag']}'),
                ),
              ),
            ],
          );
          addTearDown(router.dispose);
          await tester.pumpWidget(
            MaterialApp.router(
              routerConfig: router,
              builder: guardPagePushes(router),
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('#funny'));
          await tester.tap(find.text('#funny'));
          await tester.pumpAndSettle();

          expect(
            find.text('opened:funny', skipOffstage: false),
            findsOneWidget,
          );
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
        }),
      );
    });

    group('handleUrlTap in-app Divine routing', () {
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

      testWidgets(
        'routes Divine video, short-link, list, and profile URLs in-app',
        (tester) async {
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const Scaffold(
                  body: Column(
                    children: [
                      LinkifiedText(
                        text:
                            'watch https://divine.video/video/clip123 and '
                            'https://divine.video/l/Abc12345',
                      ),
                      SelectableLinkifiedText(
                        text:
                            'list https://divine.video/list/$syntheticTestPubkey/loops '
                            'and https://divine.video/profile/$syntheticTestNpub',
                      ),
                    ],
                  ),
                ),
              ),
              GoRoute(
                path: '/video/:id',
                builder: (_, state) =>
                    Scaffold(body: Text('video:${state.pathParameters['id']}')),
              ),
              GoRoute(
                path: '/l/:code',
                builder: (_, state) => Scaffold(
                  body: Text('short:${state.pathParameters['code']}'),
                ),
              ),
              GoRoute(
                path: '/list/:pubkey/:listId',
                builder: (_, state) => Scaffold(
                  body: Text(
                    'list:${state.pathParameters['pubkey']}/'
                    '${state.pathParameters['listId']}',
                  ),
                ),
              ),
              GoRoute(
                path: OtherProfileScreen.pathWithNpub,
                builder: (_, state) => Scaffold(
                  body: Text('other-profile:${state.pathParameters['npub']}'),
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

          final linkText = tester.widget<Text>(
            find.descendant(
              of: find.byType(LinkifiedText),
              matching: find.byType(Text),
            ),
          );
          final linkSpans = (linkText.textSpan! as TextSpan).children!
              .whereType<TextSpan>();

          // Video URL opens in-app without launching browser.
          (linkSpans
                      .firstWhere(
                        (s) => s.text == 'https://divine.video/video/clip123',
                      )
                      .recognizer!
                  as TapGestureRecognizer)
              .onTap!();
          await tester.pumpAndSettle();
          expect(find.text('video:clip123'), findsOneWidget);
          expect(launcher.launched, isEmpty);

          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();

          // Short link opens in-app without launching browser.
          (linkSpans
                      .firstWhere(
                        (s) => s.text == 'https://divine.video/l/Abc12345',
                      )
                      .recognizer!
                  as TapGestureRecognizer)
              .onTap!();
          await tester.pumpAndSettle();
          expect(find.text('short:Abc12345'), findsOneWidget);
          expect(launcher.launched, isEmpty);

          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();

          final selectable = tester.widget<SelectableText>(
            find.descendant(
              of: find.byType(SelectableLinkifiedText),
              matching: find.byType(SelectableText),
            ),
          );
          final selectableSpans = selectable.textSpan!.children!
              .whereType<TextSpan>();

          // List URL opens in-app.
          (selectableSpans
                      .firstWhere(
                        (s) =>
                            s.text ==
                            'https://divine.video/list/$syntheticTestPubkey/loops',
                      )
                      .recognizer!
                  as TapGestureRecognizer)
              .onTap!();
          await tester.pumpAndSettle();
          expect(find.text('list:$syntheticTestPubkey/loops'), findsOneWidget);
          expect(launcher.launched, isEmpty);

          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();

          // Profile URL opens in-app on OtherProfileScreen.
          (selectableSpans
                      .firstWhere(
                        (s) =>
                            s.text ==
                            'https://divine.video/profile/$syntheticTestNpub',
                      )
                      .recognizer!
                  as TapGestureRecognizer)
              .onTap!();
          await tester.pumpAndSettle();
          expect(find.text('other-profile:$syntheticTestNpub'), findsOneWidget);
          expect(launcher.launched, isEmpty);
        },
      );

      testWidgets(
        'resolves creator subdomain and /u/ profile URLs via NIP-05 in-app',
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
                          onPressed: () => LinkifiedTextNavigation.handleUrlTap(
                            'https://alice.divine.video',
                            context: context,
                            lookupNip05Pubkey: (nip05) async =>
                                nip05 == '_@alice.divine.video'
                                ? syntheticTestPubkey
                                : null,
                          ),
                          child: const Text('subdomain'),
                        ),
                        TextButton(
                          onPressed: () => LinkifiedTextNavigation.handleUrlTap(
                            'https://divine.video/u/alice',
                            context: context,
                            lookupNip05Pubkey: (nip05) async =>
                                nip05 == '_@alice.divine.video'
                                ? syntheticTestPubkey
                                : null,
                          ),
                          child: const Text('u-path'),
                        ),
                        TextButton(
                          onPressed: () => LinkifiedTextNavigation.handleUrlTap(
                            'https://divine.video/exit',
                            context: context,
                          ),
                          child: const Text('exit-url'),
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

          await tester.tap(find.text('subdomain'));
          await tester.pumpAndSettle();
          expect(find.text('profile:$syntheticTestNpub'), findsOneWidget);
          expect(launcher.launched, isEmpty);

          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();

          await tester.tap(find.text('u-path'));
          await tester.pumpAndSettle();
          expect(find.text('profile:$syntheticTestNpub'), findsOneWidget);
          expect(launcher.launched, isEmpty);

          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();

          // Non-routable Divine page still opens in the browser.
          await tester.tap(find.text('exit-url'));
          await tester.pumpAndSettle();
          expect(launcher.launched.single.url, 'https://divine.video/exit');
        },
      );

      testWidgets('says so when no app can open an external link', (
        tester,
      ) async {
        UrlLauncherPlatform.instance = UrlLauncherTestDouble(
          launchError: PlatformException(code: 'ACTIVITY_NOT_FOUND'),
        );
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => LinkifiedTextNavigation.handleUrlTap(
                    'https://example.com',
                    context: context,
                  ),
                  child: const Text('link'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('link'));
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.relaySettingsFailedToOpenLink), findsOneWidget);
      });

      testWidgets('keeps the page when its sheet closes before a link fails', (
        tester,
      ) async {
        UrlLauncherPlatform.instance = UrlLauncherTestDouble(
          launchResult: false,
        );
        late BuildContext sheetContext;
        final router = await _pumpSheetHost(
          tester,
          sheet: (context) {
            sheetContext = context;
            return const Text('sheet');
          },
        );

        Navigator.of(sheetContext).pop();
        await tester.pump();
        expect(sheetContext.mounted, isTrue);

        await LinkifiedTextNavigation.handleUrlTap(
          'https://example.com',
          context: sheetContext,
          dismissModalBeforeNavigation: true,
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text('open sheet'), findsOneWidget);
        expect(find.text(l10n.relaySettingsFailedToOpenLink), findsOneWidget);
        expect(
          router.routerDelegate.currentConfiguration.matches,
          hasLength(1),
        );
      });

      testWidgets(
        'dismisses modal before pushing a Divine link when requested',
        (tester) async {
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        builder: (_) => const LinkifiedText(
                          text: 'see https://divine.video/video/modal1',
                          dismissModalBeforeNavigation: true,
                        ),
                      ),
                      child: const Text('open sheet'),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: '/video/:id',
                builder: (_, state) =>
                    Scaffold(body: Text('video:${state.pathParameters['id']}')),
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp.router(
                routerConfig: router,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
              ),
            ),
          );
          await tester.tap(find.text('open sheet'));
          await tester.pumpAndSettle();

          final text = tester.widget<Text>(
            find.descendant(
              of: find.byType(LinkifiedText),
              matching: find.byType(Text),
            ),
          );
          final urlSpan = (text.textSpan! as TextSpan).children!
              .whereType<TextSpan>()
              .firstWhere((s) => s.text == 'https://divine.video/video/modal1');
          (urlSpan.recognizer! as TapGestureRecognizer).onTap!();
          await tester.pumpAndSettle();

          expect(find.text('video:modal1'), findsOneWidget);
          expect(launcher.launched, isEmpty);

          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.text('open sheet'), findsOneWidget);
        },
      );

      testWidgets(
        'aborts cleanly when modal is dismissed during async NIP-05 lookup',
        (tester) async {
          final lookup = Completer<String?>();
          var beforeNavigateCalls = 0;

          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        builder: (sheetContext) => TextButton(
                          onPressed: () => LinkifiedTextNavigation.handleUrlTap(
                            'https://alice.divine.video',
                            context: sheetContext,
                            dismissModalBeforeNavigation: true,
                            beforeNavigate: () => beforeNavigateCalls++,
                            lookupNip05Pubkey: (_) => lookup.future,
                          ),
                          child: const Text('tap-subdomain'),
                        ),
                      ),
                      child: const Text('open sheet'),
                    ),
                  ),
                ),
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
          await tester.tap(find.text('open sheet'));
          await tester.pumpAndSettle();

          await tester.tap(find.text('tap-subdomain'));
          await tester.pump();

          // Dismiss the modal before lookup finishes.
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();

          lookup.complete(syntheticTestPubkey);
          await tester.pumpAndSettle();

          expect(find.text('open sheet'), findsOneWidget);
          expect(find.text('profile'), findsNothing);
          expect(beforeNavigateCalls, equals(0));
          expect(launcher.launched, isEmpty);
        },
      );
    });
  });
}
