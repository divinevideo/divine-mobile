// ABOUTME: Tests UsernameProfileCubit async NIP-05 resolution, generation
// ABOUTME: cancellation, error handling, and UsernameProfileScreen routing.

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/nip05/nip05_validor.dart';
import 'package:openvine/blocs/username_profile/username_profile_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/route_error_screen.dart';
import 'package:openvine/router/routes/username_profile_routes.dart';
import 'package:openvine/router/universal_link_resolver.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/screens/username_profile_screen.dart';
import 'package:openvine/services/deep_link_service.dart';

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockRouterState extends Mock implements GoRouterState {}

void main() {
  group(UsernameProfileCubit, () {
    test('resolves a valid Divine username to its canonical npub', () async {
      final cubit = UsernameProfileCubit(
        lookupNip05Pubkey: (nip05) async =>
            nip05 == '_@alice.divine.video' ? syntheticTestPubkey : null,
      );
      addTearDown(cubit.close);

      await cubit.resolve('alice');

      expect(
        cubit.state,
        equals(const UsernameProfileReady(syntheticTestNpub)),
      );
    });

    test(
      'fails without calling NIP-05 for reserved or NIP-19 usernames',
      () async {
        var called = false;
        final cubit = UsernameProfileCubit(
          lookupNip05Pubkey: (_) async {
            called = true;
            return syntheticTestPubkey;
          },
        );
        addTearDown(cubit.close);

        for (final invalid in const [
          'about',
          'badges',
          ' alice',
          'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5',
        ]) {
          await cubit.resolve(invalid);
          expect(cubit.state, isA<UsernameProfileFailed>(), reason: invalid);
        }
        expect(called, isFalse);
      },
    );

    test(
      'emits failed when lookup returns null, invalid key, or throws',
      () async {
        final nullCubit = UsernameProfileCubit(
          lookupNip05Pubkey: (_) async => null,
        );
        addTearDown(nullCubit.close);
        await nullCubit.resolve('alice');
        expect(nullCubit.state, isA<UsernameProfileFailed>());

        final invalidCubit = UsernameProfileCubit(
          lookupNip05Pubkey: (_) async => 'not-a-pubkey',
        );
        addTearDown(invalidCubit.close);
        await invalidCubit.resolve('alice');
        expect(invalidCubit.state, isA<UsernameProfileFailed>());

        final errorCubit = UsernameProfileCubit(
          lookupNip05Pubkey: (_) async => throw Exception('network'),
        );
        addTearDown(errorCubit.close);
        await errorCubit.resolve('alice');
        expect(errorCubit.state, isA<UsernameProfileFailed>());
      },
    );

    test(
      'discards stale lookup completions when a newer resolve runs',
      () async {
        final first = Completer<String?>();
        final second = Completer<String?>();
        var calls = 0;
        final cubit = UsernameProfileCubit(
          lookupNip05Pubkey: (_) => ++calls == 1 ? first.future : second.future,
        );
        addTearDown(cubit.close);

        final f1 = cubit.resolve('alice');
        final f2 = cubit.resolve('bob');

        second.complete(syntheticTestPubkey);
        await f2;
        expect(
          cubit.state,
          equals(const UsernameProfileReady(syntheticTestNpub)),
        );

        first.complete(null);
        await f1;
        expect(
          cubit.state,
          equals(const UsernameProfileReady(syntheticTestNpub)),
        );
      },
    );
  });

  group('UsernameProfileRouteData and UsernameProfileScreen', () {
    testWidgets(
      'typed route rejects foreign, reserved, encoded, and NIP-19 URIs',
      (
        tester,
      ) async {
        for (final raw in const [
          'https://evil.example/u/alice',
          '/u/al%2fice',
          '/u/about',
          '/u/%20alice',
          '/u/nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5',
        ]) {
          final state = _MockRouterState();
          when(() => state.uri).thenReturn(Uri.parse(raw));
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Builder(
                builder: (context) =>
                    const UsernameProfileRouteData(username: 'alice').build(
                      context,
                      state,
                    ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(RouteErrorScreen), findsOneWidget, reason: raw);
        }
      },
    );

    testWidgets(
      'replaces loading screen with OtherProfileScreen for another creator',
      (tester) async {
        final lookup = Completer<String?>();
        final cubit = UsernameProfileCubit(
          lookupNip05Pubkey: (_) => lookup.future,
        );
        addTearDown(cubit.close);

        final router = GoRouter(
          initialLocation: '/u/alice',
          routes: [
            GoRoute(
              path: '/u/:username',
              builder: (_, state) => BlocProvider<UsernameProfileCubit>.value(
                value: cubit,
                child: UsernameProfileScreen(
                  username: state.pathParameters['username']!,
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
        unawaited(cubit.resolve('alice'));
        await tester.pump();

        lookup.complete(syntheticTestPubkey);
        await tester.pumpAndSettle();

        expect(find.text('other:$syntheticTestNpub'), findsOneWidget);
        expect(find.byType(UsernameProfileScreen), findsNothing);
      },
    );

    testWidgets(
      'switches to own Profile tab via go when resolved username is signed-in user',
      (tester) async {
        final cubit = UsernameProfileCubit(
          lookupNip05Pubkey: (_) async => syntheticTestPubkey,
        );
        addTearDown(cubit.close);

        final router = GoRouter(
          initialLocation: '/u/alice',
          routes: [
            GoRoute(
              path: '/u/:username',
              builder: (_, state) => BlocProvider<UsernameProfileCubit>.value(
                value: cubit,
                child: UsernameProfileScreen(
                  username: state.pathParameters['username']!,
                ),
              ),
            ),
            GoRoute(
              path: ProfileScreenRouter.pathWithNpub,
              builder: (_, state) => Scaffold(
                body: Text('own:${state.pathParameters['npub']}'),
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
        unawaited(cubit.resolve('alice'));
        await tester.pumpAndSettle();

        expect(find.text('own:$syntheticTestNpub'), findsOneWidget);
        expect(find.text('other:$syntheticTestNpub'), findsNothing);
      },
    );

    testWidgets(
      'shows retryable error on lookup failure and recovers on retry',
      (
        tester,
      ) async {
        var attempt = 0;
        final cubit = UsernameProfileCubit(
          lookupNip05Pubkey: (_) async =>
              ++attempt == 1 ? null : syntheticTestPubkey,
        );
        addTearDown(cubit.close);

        final router = GoRouter(
          initialLocation: '/u/alice',
          routes: [
            GoRoute(
              path: '/u/:username',
              builder: (_, state) => BlocProvider<UsernameProfileCubit>.value(
                value: cubit,
                child: UsernameProfileScreen(
                  username: state.pathParameters['username']!,
                ),
              ),
            ),
            GoRoute(
              path: OtherProfileScreen.pathWithNpub,
              builder: (_, state) =>
                  Scaffold(body: Text('other:${state.pathParameters['npub']}')),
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
        unawaited(cubit.resolve('alice'));
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.commonSomethingWentWrong), findsOneWidget);

        await tester.tap(find.text(l10n.commonRetry));
        await tester.pumpAndSettle();

        expect(find.text('other:$syntheticTestNpub'), findsOneWidget);
      },
    );

    test(
      'parses and resolves /u/:username, subdomain, and divine:///u/:username',
      () {
        for (final raw in const [
          'https://divine.video/u/alice',
          'https://www.divine.video/u/alice/play',
          'https://alice.divine.video',
          'https://Alice.divine.video/play',
        ]) {
          final uri = Uri.parse(raw);
          final parsed = DeepLinkService.parseDeepLink(raw);
          expect(
            parsed.type,
            equals(DeepLinkType.profileUsername),
            reason: raw,
          );
          expect(parsed.username, equals('alice'), reason: raw);
          expect(deepLinkRouterPath(parsed), equals('/u/alice'), reason: raw);
          expect(
            universalLinkToRouterPath(uri),
            equals('/u/alice'),
            reason: raw,
          );
          // In-app push helper leaves username links for async NIP-05 fallback.
          expect(divineUrlToPushRoute(uri), isNull, reason: raw);
        }

        expect(
          customSchemeToRouterPath(Uri.parse('divine:///u/alice')),
          equals('/u/alice'),
        );
        expect(
          customSchemeToRouterPath(Uri.parse('divine:///u/$syntheticTestNpub')),
          equals('/profile/$syntheticTestNpub'),
        );
        expect(
          customSchemeToRouterPath(Uri.parse('divine:///u/about')),
          isNull,
        );
        expect(
          customSchemeToRouterPath(Uri.parse('divine:///u/%20alice')),
          isNull,
        );
        expect(
          DeepLinkService.parseDeepLink(
            'https://divine.video/u/$syntheticTestNpub/',
          ),
          isA<DeepLink>()
              .having((d) => d.type, 'type', DeepLinkType.profile)
              .having((d) => d.npub, 'npub', syntheticTestNpub),
        );
        expect(
          deepLinkRouterPath(
            const DeepLink(
              type: DeepLinkType.profileUsername,
              username: '../settings',
            ),
          ),
          isNull,
        );
      },
    );

    testWidgets(
      'typed route accepts mixed-case /u/Alice and normalizes to alice',
      (tester) async {
        final originalDio = Nip05Validor.dio;
        Nip05Validor.dio = Dio()..httpClientAdapter = _FakeNip05Adapter();
        addTearDown(() => Nip05Validor.dio = originalDio);

        final state = _MockRouterState();
        when(() => state.uri).thenReturn(Uri.parse('/u/Alice'));
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) =>
                  const UsernameProfileRouteData(username: 'Alice').build(
                    context,
                    state,
                  ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(RouteErrorScreen), findsNothing);
        expect(find.byType(UsernameProfileScreen), findsOneWidget);
        expect(
          tester
              .widget<UsernameProfileScreen>(
                find.byType(UsernameProfileScreen),
              )
              .username,
          equals('alice'),
        );
      },
    );

    testWidgets(
      'navigates after an obscuring overlay is popped if lookup finished underneath',
      (tester) async {
        final lookup = Completer<String?>();
        final cubit = UsernameProfileCubit(
          lookupNip05Pubkey: (_) => lookup.future,
        );
        addTearDown(cubit.close);

        final router = GoRouter(
          initialLocation: '/u/alice',
          routes: [
            GoRoute(
              path: '/u/:username',
              builder: (_, state) => BlocProvider<UsernameProfileCubit>.value(
                value: cubit,
                child: UsernameProfileScreen(
                  username: state.pathParameters['username']!,
                ),
              ),
            ),
            GoRoute(
              path: OtherProfileScreen.pathWithNpub,
              builder: (_, state) =>
                  Scaffold(body: Text('other:${state.pathParameters['npub']}')),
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
        unawaited(cubit.resolve('alice'));
        await tester.pump();

        // Push a modal dialog on top of /u/alice while lookup is pending.
        final navigator = Navigator.of(
          tester.element(find.byType(UsernameProfileScreen)),
        );
        unawaited(
          showDialog<void>(
            context: navigator.context,
            builder: (_) => const AlertDialog(content: Text('overlay')),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('overlay'), findsOneWidget);

        // Complete lookup while dialog obscures the route.
        lookup.complete(syntheticTestPubkey);
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('overlay'), findsOneWidget);
        expect(find.text('other:$syntheticTestNpub'), findsNothing);

        // Dismiss the overlay — UsernameProfileScreen resumes and completes nav.
        navigator.pop();
        await tester.pumpAndSettle();
        expect(find.text('other:$syntheticTestNpub'), findsOneWidget);
      },
    );
  });
}

class _FakeNip05Adapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    '{"names":{}}',
    200,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );

  @override
  void close({bool force = false}) {}
}
