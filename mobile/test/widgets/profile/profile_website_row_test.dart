// ABOUTME: Widget tests for ProfileWebsiteRow — render, tap, snackbar on failure.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/widgets/profile/profile_website_row.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';
import '../../helpers/url_launcher_test_double.dart';

Widget _wrap(Widget child) => MaterialApp(
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group(ProfileWebsiteRow, () {
    testWidgets('displays URL with scheme stripped', (tester) async {
      await tester.pumpWidget(
        _wrap(
          ProfileWebsiteRow(
            url: 'https://example.com',
            launcher: (_) async => true,
          ),
        ),
      );
      expect(find.text('example.com'), findsOneWidget);
    });

    testWidgets('strips www prefix from display URL', (tester) async {
      await tester.pumpWidget(
        _wrap(
          ProfileWebsiteRow(
            url: 'https://www.example.com',
            launcher: (_) async => true,
          ),
        ),
      );
      expect(find.text('example.com'), findsOneWidget);
    });

    testWidgets('adds https scheme when missing before launching', (
      tester,
    ) async {
      Uri? launched;
      await tester.pumpWidget(
        _wrap(
          ProfileWebsiteRow(
            url: 'example.com/path',
            launcher: (uri) async {
              launched = uri;
              return true;
            },
          ),
        ),
      );
      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();
      expect(launched?.scheme, equals('https'));
      expect(launched?.host, equals('example.com'));
      expect(launched?.path, equals('/path'));
    });

    testWidgets('launches the URL on tap', (tester) async {
      Uri? launched;
      await tester.pumpWidget(
        _wrap(
          ProfileWebsiteRow(
            url: 'https://example.com',
            launcher: (uri) async {
              launched = uri;
              return true;
            },
          ),
        ),
      );
      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();
      expect(launched, equals(Uri.parse('https://example.com')));
    });

    testWidgets('shows snackbar when launcher returns false', (tester) async {
      await tester.pumpWidget(
        _wrap(
          ProfileWebsiteRow(
            url: 'https://example.com',
            launcher: (_) async => false,
          ),
        ),
      );
      await tester.tap(find.byType(InkWell));
      await tester.pump();
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.profileCouldNotOpenWebsite), findsOneWidget);
    });

    testWidgets('shows snackbar when Android finds no app for the link', (
      tester,
    ) async {
      final originalPlatform = UrlLauncherPlatform.instance;
      addTearDown(() => UrlLauncherPlatform.instance = originalPlatform);
      UrlLauncherPlatform.instance = UrlLauncherTestDouble(
        launchError: PlatformException(code: 'ACTIVITY_NOT_FOUND'),
      );

      await tester.pumpWidget(
        _wrap(const ProfileWebsiteRow(url: 'https://example.com')),
      );
      await tester.tap(find.byType(InkWell));
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.profileCouldNotOpenWebsite), findsOneWidget);
    });

    testWidgets('has semantic button label containing the URL', (tester) async {
      await tester.pumpWidget(
        _wrap(
          ProfileWebsiteRow(
            url: 'https://example.com',
            launcher: (_) async => true,
          ),
        ),
      );
      expect(
        find.bySemanticsLabel(RegExp('example.com')),
        findsOneWidget,
      );
    });

    testWidgets('routes Divine links in-app instead of calling launcher', (
      tester,
    ) async {
      Uri? launched;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: Column(
                children: [
                  ProfileWebsiteRow(
                    url: 'https://alice.divine.video',
                    launcher: (uri) async {
                      launched = uri;
                      return true;
                    },
                    lookupNip05Pubkey: (nip05) async =>
                        nip05 == '_@alice.divine.video'
                        ? syntheticTestPubkey
                        : null,
                  ),
                  ProfileWebsiteRow(
                    url: 'https://missing.divine.video',
                    launcher: (uri) async {
                      launched = uri;
                      return true;
                    },
                    lookupNip05Pubkey: (_) async => null,
                  ),
                ],
              ),
            ),
          ),
          GoRoute(
            path: OtherProfileScreen.pathWithNpub,
            builder: (_, state) =>
                Scaffold(body: Text('profile:${state.pathParameters['npub']}')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(
              createMockAuthService(currentPublicKeyHex: testPubkeyFromSeed(9)),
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

      await tester.tap(find.text('alice.divine.video'));
      await tester.pumpAndSettle();
      expect(find.text('profile:$syntheticTestNpub'), findsOneWidget);
      expect(launched, isNull);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.text('missing.divine.video'));
      await tester.pumpAndSettle();
      expect(launched, equals(Uri.parse('https://missing.divine.video')));
    });

    testWidgets(
      'aborts without calling launcher if unmounted during NIP-05 lookup',
      (tester) async {
        final lookup = Completer<String?>();
        Uri? launched;
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: ProfileWebsiteRow(
                  url: 'https://alice.divine.video',
                  launcher: (uri) async {
                    launched = uri;
                    return true;
                  },
                  lookupNip05Pubkey: (_) => lookup.future,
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

        await tester.tap(find.text('alice.divine.video'));
        await tester.pump();

        router.go('/away');
        await tester.pumpAndSettle();

        lookup.complete(syntheticTestPubkey);
        await tester.pumpAndSettle();

        expect(find.text('away'), findsOneWidget);
        expect(find.text('profile'), findsNothing);
        expect(launched, isNull);
      },
    );
  });
}
