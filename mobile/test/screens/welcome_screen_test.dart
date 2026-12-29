// ABOUTME: Tests for WelcomeScreen
// ABOUTME: Verifies default variant, returning-user variant, button interactions,
// ABOUTME: terms notice, error display, and loading states

import 'dart:async';
import 'dart:math' as math;

import 'package:db_client/db_client.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/constants/terms_acceptance_keys.dart';
import 'package:openvine/features/guest_classics/guest_classics_entry.dart';
import 'package:openvine/features/guest_classics/guest_classics_manifest.dart';
import 'package:openvine/features/guest_classics/guest_classics_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/account_deletion_attempt.dart';
import 'package:openvine/models/known_account.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/social_sign_in_providers.dart';
import 'package:openvine/repositories/social_sign_in_repository.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/auth_routes.dart';
import 'package:openvine/screens/auth/welcome_screen.dart';
import 'package:openvine/screens/minor_account_review_screen.dart';
import 'package:openvine/services/auth/account_session_store.dart';
import 'package:openvine/services/auth/account_storage_exception.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/auth/auth_hero_section.dart';
import 'package:openvine/widgets/error_message.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/scroll.dart';
import '../helpers/test_pubkeys.dart';
import '../helpers/text_lines.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockAppDatabase extends Mock implements AppDatabase {}

class _MockUserProfilesDao extends Mock implements UserProfilesDao {}

class _MockSocialSignInRepository extends Mock
    implements SocialSignInRepository {}

class _MockPendingAuthAttempt extends Mock implements PendingAuthAttempt {}

const String _testPubkeyHex = syntheticTestPubkey;

final _testProfile = UserProfile(
  pubkey: _testPubkeyHex,
  displayName: 'Test User',
  picture: 'https://example.com/avatar.png',
  nip05: 'testuser@example.com',
  rawData: const {},
  createdAt: DateTime(2024),
  eventId: 'e1e2e3e4e5e6e7e8e1e2e3e4e5e6e7e8e1e2e3e4e5e6e7e8e1e2e3e4e5e6e7e8',
);

final _testKnownAccount = KnownAccount(
  pubkeyHex: _testPubkeyHex,
  authSource: AuthenticationSource.automatic,
  addedAt: DateTime(2024),
  lastUsedAt: DateTime(2024, 6),
);

const _testPubkeyHex2 =
    'b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3';

final _testKnownAccount2 = KnownAccount(
  pubkeyHex: _testPubkeyHex2,
  authSource: AuthenticationSource.amber,
  addedAt: DateTime(2024),
  lastUsedAt: DateTime(2024, 5),
);

void main() {
  late _MockAuthService mockAuthService;
  late _MockAppDatabase mockDb;
  late _MockUserProfilesDao mockUserProfilesDao;
  late SharedPreferences sharedPreferences;

  setUpAll(() async {
    registerFallbackValue(AuthenticationSource.none);
    registerFallbackValue(SocialProvider.google);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    sharedPreferences = await SharedPreferences.getInstance();
    mockAuthService = _MockAuthService();
    mockDb = _MockAppDatabase();
    mockUserProfilesDao = _MockUserProfilesDao();

    when(() => mockDb.userProfilesDao).thenReturn(mockUserProfilesDao);
    when(
      () => mockUserProfilesDao.getProfile(any()),
    ).thenAnswer((_) async => null);

    // Default stubs
    when(() => mockAuthService.lastError).thenReturn(null);
    when(() => mockAuthService.authState).thenReturn(AuthState.unauthenticated);
    when(
      () => mockAuthService.authStateStream,
    ).thenAnswer((_) => const Stream.empty());
    when(() => mockAuthService.getKnownAccounts()).thenAnswer((_) async => []);
    when(
      () => mockAuthService.getSessionRecoveryAnchorNpub(),
    ).thenAnswer((_) async => null);
    when(() => mockAuthService.acceptTerms()).thenAnswer((_) async {});
    when(
      () => mockAuthService.signInForAccount(any(), any()),
    ).thenAnswer((_) async {});
  });

  Widget createTestWidget({
    AuthState authState = AuthState.unauthenticated,
    String? initialSelectedPubkeyHex,
    Locale? locale,
    bool offerSocialSignIn = false,
    bool guestEntry = false,
    Future<GuestClassicsManifest?> Function(http.Client, {required bool muted})?
    guestLoader,
  }) {
    final socialSignInRepository = _MockSocialSignInRepository();
    when(
      () => socialSignInRepository.isAvailable(any()),
    ).thenReturn(offerSocialSignIn);
    when(
      socialSignInRepository.confirmAvailability,
    ).thenAnswer((_) async {});
    // A provider sign-in stays running, so a test can look at the screen
    // while it does.
    when(
      () => socialSignInRepository.signIn(
        any(),
        ensureCurrent: any(named: 'ensureCurrent'),
      ),
    ).thenAnswer((_) => Completer<SocialSignInResult>().future);
    when(
      () => mockAuthService.capturePendingAuthAttempt(),
    ).thenReturn(_MockPendingAuthAttempt());
    final app = MaterialApp.router(
      locale: locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: VineTheme.theme,
      routerConfig: GoRouter(
        initialLocation: WelcomeScreen.path,
        routes: [
          GoRoute(
            path: WelcomeScreen.path,
            builder: (context, state) => WelcomeScreen(
              initialSelectedPubkeyHex: initialSelectedPubkeyHex,
              guestEntry: guestEntry,
            ),
            routes: [
              GoRoute(
                path: 'create-account',
                builder: (context, state) =>
                    const Scaffold(body: Text('Create Account')),
              ),
              GoRoute(
                path: 'login-options',
                builder: (context, state) => Scaffold(
                  body: Text(
                    state.uri.toString() ==
                            const LoginOptionsRouteData.nostr().location
                        ? 'Nostr sign-in'
                        : 'Sign in',
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: MinorAccountReviewScreen.welcomePath,
            builder: (context, state) =>
                const Scaffold(body: Text('Family Guide Page')),
          ),
          GoRoute(
            path: RoutePaths.supportCenter,
            builder: (context, state) =>
                const Scaffold(body: Text('Recovery support')),
          ),
          GoRoute(
            path: RoutePaths.accountDeletionRecovery,
            builder: (context, state) =>
                const Scaffold(body: Text('Deletion Recovery')),
          ),
        ],
      ),
    );
    return ProviderScope(
      overrides: [
        if (guestEntry) ...[
          guestClassicsBaseProvider.overrideWithValue(
            Uri.parse('https://example.test/'),
          ),
          guestClassicsManifestProvider.overrideWithValue(
            guestLoader ?? (_, {required muted}) async => null,
          ),
        ],
        authServiceProvider.overrideWithValue(mockAuthService),
        currentAuthStateProvider.overrideWithValue(authState),
        databaseProvider.overrideWithValue(mockDb),
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        socialSignInRepositoryProvider.overrideWithValue(
          socialSignInRepository,
        ),
      ],
      child: app,
    );
  }

  group(WelcomeScreen, () {
    group('default variant', () {
      // The fresh-install hero column overflows the default 800x600 test
      // surface by 13px, but only when it lays out with the wide fallback
      // font: VineTheme's GoogleFonts.inter registers its asset into the
      // process-global font collection asynchronously, so the first test in
      // an isolate to render this screen misses real Inter metrics. Under
      // randomized ordering that is whichever test the seed sorts first, so
      // every test here takes the headroom rather than the four that
      // happened to hit it. Width stays 800 so nothing re-wraps. This cannot
      // move into setUp — setSurfaceSize asserts it runs inside a test.
      Future<void> useTallSurface(WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
      }

      for (final auth in [
        AuthState.unauthenticated,
        AuthState.awaitingTosAcceptance,
        AuthState.checking,
      ]) {
        testWidgets('guest entry under $auth preserves the auth boundary', (
          tester,
        ) async {
          await useTallSurface(tester);
          await tester.pumpWidget(
            createTestWidget(guestEntry: true, authState: auth),
          );
          await tester.pump();
          expect(
            find.byType(GuestClassicsEntry),
            auth == AuthState.unauthenticated ? findsOneWidget : findsNothing,
          );
        });
      }

      testWidgets(
        'known accounts stay on recovery when the guest entry is selected',
        (tester) async {
          await useTallSurface(tester);
          when(() => mockAuthService.getKnownAccounts())
              .thenAnswer((_) async => [_testKnownAccount]);
          await tester.pumpWidget(createTestWidget(guestEntry: true));
          await tester.pump();
          expect(find.byType(GuestClassicsEntry), findsNothing);
        },
      );

      testWidgets(
        'guest catalog waits for the viewer to accept terms',
        (tester) async {
          await useTallSurface(tester);
          final canWrite = Completer<void>();
          var loads = 0;
          when(() => mockAuthService.acceptTerms()).thenAnswer((_) async {
            await canWrite.future;
            await AccountSessionStore(sharedPreferences).acceptTerms();
          });
          await tester.pumpWidget(
            createTestWidget(
              guestEntry: true,
              guestLoader: (_, {required muted}) async {
                loads++;
                return null;
              },
            ),
          );
          await tester.pump();
          expect(loads, 0);
          expect(
            sharedPreferences.containsKey(TermsAcceptanceKeys.termsAcceptedAt),
            isFalse,
          );

          await tester.tap(find.text('Watch Classics as a guest'));
          await tester.pump();
          expect(loads, 0);
          expect(
            sharedPreferences.containsKey(TermsAcceptanceKeys.termsAcceptedAt),
            isFalse,
          );

          canWrite.complete();
          await tester.pumpAndSettle();
          expect(loads, 1);
          expect(
            sharedPreferences.getString(TermsAcceptanceKeys.termsAcceptedAt),
            isNotEmpty,
          );
          expect(
            sharedPreferences.getBool(TermsAcceptanceKeys.ageVerified16Plus),
            isTrue,
          );
        },
      );

      testWidgets(
        'ignores the guest Classics button while a provider sign-in runs',
        (tester) async {
          await useTallSurface(tester);
          var loads = 0;
          await tester.pumpWidget(
            createTestWidget(
              guestEntry: true,
              offerSocialSignIn: true,
              guestLoader: (_, {required muted}) async {
                loads++;
                return null;
              },
            ),
          );
          await tester.pump();

          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.authContinueWithApple));
          await tester.pump();
          await tester.tap(find.text(l10n.authWatchClassicsAsGuest));
          // The sign-in spinner never settles; a few frames let a live
          // button reach the catalog load.
          await tester.pump();
          await tester.pump();
          await tester.pump();

          expect(loads, 0);
          expect(find.text(l10n.authWatchClassicsAsGuest), findsOneWidget);
          expect(
            tester
                .widget<DivineButton>(
                  find.widgetWithText(
                    DivineButton,
                    l10n.authSignInDifferentAccount,
                  ),
                )
                .onPressed,
            isNull,
          );
        },
      );

      for (final label in [
        'Create a new Divine account',
        'Sign in with an existing account',
      ]) {
        testWidgets(
          '$label failure does not finish pending account discovery',
          (tester) async {
            await useTallSurface(tester);
            final accounts = Completer<List<KnownAccount>>();
            when(() => mockUserProfilesDao.getProfile(_testPubkeyHex))
                .thenAnswer((_) async => _testProfile);
            when(() => mockAuthService.getKnownAccounts())
                .thenAnswer((_) => accounts.future);
            when(() => mockAuthService.acceptTerms()).thenThrow(
              const AccountStorageException(
                'Terms acceptance readback did not match',
              ),
            );
            await tester.pumpWidget(createTestWidget(guestEntry: true));
            await tester.pump();
            await tester.tap(find.text(label));
            await tester.pumpAndSettle();
            expect(find.text('Watch Classics as a guest'), findsNothing);
            accounts.complete([_testKnownAccount]);
            await tester.pumpAndSettle();
            expect(find.text('Watch Classics as a guest'), findsNothing);
            expect(find.text('Continue as Test User'), findsOneWidget);
          },
        );
      }

      for (final label in [
        'Create a new Divine account',
        'Sign in with an existing account',
      ]) {
        testWidgets('$label failure restores consent-gated guest entry', (
          tester,
        ) async {
          await useTallSurface(tester);
          when(() => mockAuthService.acceptTerms()).thenThrow(
            const AccountStorageException(
              'Terms acceptance readback did not match',
            ),
          );
          var loads = 0;
          await tester.pumpWidget(
            createTestWidget(
              guestEntry: true,
              guestLoader: (_, {required muted}) async {
                loads++;
                return null;
              },
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          expect(loads, 0);
          expect(find.text('Watch Classics as a guest'), findsOneWidget);

          final persisted = Completer<void>();
          when(() => mockAuthService.acceptTerms())
              .thenAnswer((_) => persisted.future);
          await tester.tap(find.text('Watch Classics as a guest'));
          await tester.pump();
          expect(loads, 0);
          persisted.complete();
          await tester.pumpAndSettle();
          expect(loads, 1);
          verify(() => mockAuthService.acceptTerms()).called(2);
        });
      }

      testWidgets(
        'a failed consent write leaves the guest catalog untouched',
        (tester) async {
          await useTallSurface(tester);
          when(() => mockAuthService.acceptTerms()).thenAnswer((_) async {
            throw const AccountStorageException('Preferences write failed');
          });
          var loads = 0;
          await tester.pumpWidget(
            createTestWidget(
              guestEntry: true,
              guestLoader: (_, {required muted}) async {
                loads++;
                return null;
              },
            ),
          );
          await tester.pump();
          await tester.tap(find.text('Watch Classics as a guest'));
          await tester.pumpAndSettle();
          expect(loads, 0);
          expect(find.text('Watch Classics as a guest'), findsOneWidget);
          expect(find.text('Create a new Divine account'), findsOneWidget);
        },
      );

      testWidgets(
        'a phone can open guest Classics and return without refetching',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(390, 844));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          addTearDown(tester.binding.resetInternalState);
          final channels = <MethodChannel>[];
          const global = MethodChannel('divine_video_player');
          channels.add(global);
          final messenger = tester.binding.defaultBinaryMessenger;
          messenger.setMockMethodCallHandler(global, (call) async {
            if (call.method == 'create') {
              final id = call.arguments['id'];
              for (final name in [
                'divine_video_player/player_$id',
                'divine_video_player/player_$id/events',
              ]) {
                final channel = MethodChannel(name);
                channels.add(channel);
                messenger.setMockMethodCallHandler(channel, (_) async => null);
              }
              return {'textureId': 1};
            }
            return null;
          });
          addTearDown(() {
            for (final channel in channels) {
              messenger.setMockMethodCallHandler(channel, null);
            }
          });
          final manifest = GuestClassicsManifest.parse({
            'schema_version': 1,
            'revision': 'qa1',
            'expires_at': DateTime.now()
                .toUtc()
                .add(const Duration(minutes: 10))
                .toIso8601String(),
            'items': [
              {
                'event_id': 'ab' * 32,
                'sha256': 'cd' * 32,
                'video_url': 'https://media.divine.video/classic.mp4',
                'attribution': 'Creator 1',
                'original_loops': 100,
              },
            ],
          }, now: DateTime.now().toUtc())!;

          var loads = 0;
          await tester.pumpWidget(
            createTestWidget(
              guestEntry: true,
              guestLoader: (_, {required muted}) async {
                loads++;
                return manifest;
              },
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(find.text('Watch Classics as a guest'), findsOneWidget);

          await tester.tap(find.text('Watch Classics as a guest'));
          await tester.pump();
          await tester.pump();
          expect(find.text('Creator 1'), findsOneWidget);
          expect(loads, 1);

          await tester.tap(find.bySemanticsLabel('Close'));
          await tester.pump();
          expect(find.text('Creator 1'), findsNothing);
          expect(find.text('Watch Classics as a guest'), findsOneWidget);
          expect(loads, 1);
        },
      );

      testWidgets('displays $AuthHeroSection', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(AuthHeroSection), findsOneWidget);
      });

      testWidgets('displays create account button', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Create a new Divine account'), findsOneWidget);
      });

      testWidgets('offers existing-account sign-in without a Nostr shortcut', (
        tester,
      ) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Sign in with an existing account'), findsOneWidget);
        expect(find.text('Continue with Nostr'), findsNothing);
      });

      testWidgets('primary actions carry stable test anchors', (tester) async {
        // This one wants a phone viewport rather than the headroom above.
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        // The E2E suite targets these ids instead of the button copy, which
        // has changed twice since the flows were written.
        expect(
          find.bySemanticsIdentifier(SemanticIds.authCreateAccountButton),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.authSignInButton),
          findsOneWidget,
        );
      });

      testWidgets('shrinks the hero to fit when Google and Apple buttons '
          'crowd a small phone', (tester) async {
        // iPhone SE (375 x 667 pt, 20 pt status bar) with the German copy,
        // whose headline wraps onto four lines.
        tester.view
          ..physicalSize = const Size(750, 1334)
          ..devicePixelRatio = 2
          ..padding = const FakeViewPadding(top: 40);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPadding);

        await tester.pumpWidget(
          createTestWidget(locale: const Locale('de'), offerSocialSignIn: true),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('de'));
        expect(find.text(l10n.authContinueWithApple), findsOneWidget);
        expect(find.text(l10n.authContinueWithNostr), findsNothing);
        expect(tester.takeException(), isNull);
        final logo = tester.getRect(
          find.descendant(
            of: find.byType(AuthHeroSection),
            matching: find.byType(SvgPicture),
          ),
        );
        expect(
          logo.bottom,
          lessThanOrEqualTo(
            tester.getTopLeft(find.text(l10n.authAgeRequirementNotice)).dy,
          ),
        );
      });

      testWidgets(
        'keeps the first sign-in action visible on a German iPhone SE '
        'at accessibility medium',
        (tester) async {
          tester.view
            ..physicalSize = const Size(375, 667)
            ..devicePixelRatio = 1
            ..padding = const FakeViewPadding(top: 20);
          addTearDown(tester.view.reset);
          tester.platformDispatcher.textScaleFactorTestValue = 1.64;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          await tester.pumpWidget(
            createTestWidget(
              locale: const Locale('de'),
              offerSocialSignIn: true,
            ),
          );
          await tester.pumpAndSettle();

          final first = find.widgetWithText(
            DivineButton,
            lookupAppLocalizations(const Locale('de')).authContinueWithApple,
          );
          expect(tester.getBottomLeft(first).dy, lessThanOrEqualTo(667));
          expect(first.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets('keeps stickers inside the hero and clear of the headline', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(402, 874)
          ..devicePixelRatio = 1
          ..padding = const FakeViewPadding(top: 59, bottom: 34);
        addTearDown(tester.view.reset);
        final l10n = lookupAppLocalizations(const Locale('de'));
        await tester.pumpWidget(
          createTestWidget(locale: const Locale('de')),
        );
        await tester.pumpAndSettle();

        final hero = tester.getRect(find.byType(AuthHeroSection));
        final headline = tester
            .getRect(find.text(l10n.authHeroTaglineAuthentic))
            .expandToInclude(
              tester.getRect(find.text(l10n.authHeroTaglineHuman)),
            );
        final stickers = find.byType(DivineSticker);
        expect(stickers, findsWidgets);
        for (final sticker in stickers.evaluate()) {
          final bounds = tester.getRect(find.byWidget(sticker.widget));
          expect(hero.intersect(bounds), bounds);
          expect(headline.overlaps(bounds), isFalse);
        }
      });

      testWidgets(
        'guest entry scrolls without overflow on a large-text tablet',
        (
          tester,
        ) async {
          tester.view
            ..physicalSize = const Size(768, 1024)
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          await tester.pumpWidget(
            createTestWidget(guestEntry: true, offerSocialSignIn: true),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Watch Classics as a guest'), findsOneWidget);
          final signIn = find.bySemanticsIdentifier(
            SemanticIds.authSignInButton,
          );
          await tester.ensureVisible(signIn);
          await tester.pumpAndSettle();
          expect(signIn.hitTestable(), findsOneWidget);
        },
      );

      testWidgets('scrolls to every action at large text on a small phone', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(750, 1334)
          ..devicePixelRatio = 2
          ..padding = const FakeViewPadding(top: 40);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPadding);
        tester.platformDispatcher.textScaleFactorTestValue = 1.75;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(
          createTestWidget(locale: const Locale('de'), offerSocialSignIn: true),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final lastAction = find.bySemanticsIdentifier(
          SemanticIds.authSignInButton,
        );
        await scrollUntilTappable(
          tester,
          lastAction,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(lastAction);
        await tester.pumpAndSettle();

        expect(find.text('Sign in'), findsOneWidget);
      });

      // German has the long words that broke first, and French
      // "authentiques." is too wide for a 375 pt phone even at the normal
      // text size.
      for (final languageCode in ['de', 'fr']) {
        for (final guestEntry in [false, true]) {
          final layout = guestEntry ? 'guest entry' : 'plain';
          testWidgets('keeps the $languageCode headline whole and readable at '
              'every text size on the $layout layout', (tester) async {
            final l10n = lookupAppLocalizations(Locale(languageCode));
            addTearDown(tester.view.reset);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            tester.view.devicePixelRatio = 1;
            await tester.pumpWidget(
              createTestWidget(
                locale: Locale(languageCode),
                offerSocialSignIn: true,
                guestEntry: guestEntry,
              ),
            );

            for (final phone in const [
              Size(320, 568),
              Size(375, 667),
              Size(402, 874),
            ]) {
              for (final textScale in [1.0, 1.35, 1.64, 2.0, 3.12]) {
                tester.view.physicalSize = phone;
                tester.platformDispatcher.textScaleFactorTestValue = textScale;
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull);

                for (final tagline in [
                  l10n.authHeroTaglineAuthentic,
                  l10n.authHeroTaglineHuman,
                ]) {
                  final reason = '"$tagline" on $phone at $textScale';
                  final text = find.text(tagline);
                  expect(
                    wordsSplitAcrossLines(tester, text),
                    isEmpty,
                    reason: reason,
                  );
                  // The size it is drawn at, after the hero is scaled to fit.
                  final paragraph = tester.renderObject<RenderParagraph>(text);
                  final drawnFontSize =
                      paragraph.textScaler.scale(48) *
                      tester.getRect(text).height /
                      paragraph.size.height;
                  // Larger than the 14px body text around it, up to the size a
                  // small phone has the width for.
                  expect(
                    drawnFontSize,
                    greaterThan(math.min(14 * textScale, 30)),
                    reason: reason,
                  );
                }
              }
            }
          });
        }
      }

      testWidgets('shows every button label in full at large text', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(320, 568)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(
          createTestWidget(locale: const Locale('de'), offerSocialSignIn: true),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('de'));
        for (final label in [
          l10n.authContinueWithApple,
          l10n.authContinueWithGoogle,
          l10n.authCreateNewAccount,
          l10n.authSignInDifferentAccount,
        ]) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(label),
          );
          expect(paragraph.didExceedMaxLines, isFalse, reason: label);
        }
      });

      testWidgets('keeps the hero unscaled where everything fits', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final fitted = tester.widget<FittedBox>(
          find.ancestor(
            of: find.byType(AuthHeroSection),
            matching: find.byType(FittedBox),
          ),
        );
        expect(fitted.fit, BoxFit.scaleDown);
        final hero = tester.getSize(find.byType(AuthHeroSection));
        final shown = tester.getRect(find.byType(AuthHeroSection));
        expect(shown.height, closeTo(hero.height, 0.5));
      });

      testWidgets('displays terms notice with legal links', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final richTextFinder = find.byWidgetPredicate((widget) {
          if (widget is RichText) {
            final text = widget.text.toPlainText();
            return text.contains('Terms of Service') &&
                text.contains('Privacy Policy') &&
                text.contains('Safety Standards');
          }
          return false;
        });
        expect(richTextFinder, findsOneWidget);
      });

      testWidgets(
        'renders the 16+ notice, family link, and terms above the auth buttons',
        (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.pumpWidget(createTestWidget());
          await tester.pumpAndSettle();

          final ageNotice = find.text(l10n.authAgeRequirementNotice);
          final under16Link = find.byWidgetPredicate((widget) {
            if (widget is RichText) {
              final text = widget.text.toPlainText();
              return text.contains("Not 16 yet? That's OK. ") &&
                  text.contains(
                    lookupAppLocalizations(
                      const Locale('en'),
                    ).authUnder16FamilyCta,
                  );
            }
            return false;
          });
          final termsNotice = find.byWidgetPredicate((widget) {
            if (widget is RichText) {
              final text = widget.text.toPlainText();
              // Pinned literally: this is the legal affirmation, so a copy
              // change must fail here and get reviewed.
              return text.contains(
                    'By selecting an option below, you confirm you are at '
                    'least 16 years old and agree to the ',
                  ) &&
                  !text.contains('age authorization') &&
                  text.contains('Terms of Service');
            }
            return false;
          });
          final createButton = find.widgetWithText(
            DivineButton,
            'Create a new Divine account',
          );
          final loginButton = find.widgetWithText(
            DivineButton,
            'Sign in with an existing account',
          );

          expect(ageNotice, findsOneWidget);
          expect(under16Link, findsOneWidget);
          expect(termsNotice, findsOneWidget);
          expect(createButton, findsOneWidget);
          expect(loginButton, findsOneWidget);

          final ageNoticeTop = tester.getTopLeft(ageNotice).dy;
          final under16Top = tester.getTopLeft(under16Link).dy;
          final termsTop = tester.getTopLeft(termsNotice).dy;
          final createTop = tester.getTopLeft(createButton).dy;
          final loginTop = tester.getTopLeft(loginButton).dy;

          expect(under16Top, greaterThan(ageNoticeTop));
          expect(termsTop, greaterThan(under16Top));
          expect(createTop, greaterThan(termsTop));
          expect(loginTop, greaterThan(createTop));
        },
      );

      for (final label in [
        'Create a new Divine account',
        'Sign in with an existing account',
      ]) {
        testWidgets(
          '$label shows an error and allows retry after storage failure',
          (tester) async {
            when(() => mockAuthService.acceptTerms()).thenThrow(
              const AccountStorageException(
                'Terms acceptance readback did not match',
              ),
            );
            await tester.pumpWidget(createTestWidget());
            await tester.pumpAndSettle();
            await tester.tap(find.text(label));
            await tester.pumpAndSettle();

            final l10n = lookupAppLocalizations(const Locale('en'));
            expect(find.text(l10n.authSignInFailed), findsOneWidget);
            expect(find.text('Create a new Divine account'), findsOneWidget);
            expect(
              find.text('Sign in with an existing account'),
              findsOneWidget,
            );
            expect(find.text('Create Account'), findsNothing);
            expect(find.text('Sign in'), findsNothing);

            when(() => mockAuthService.acceptTerms()).thenAnswer((_) async {});
            await tester.tap(find.text(label));
            await tester.pumpAndSettle();
            expect(
              find.text(
                label.startsWith('Create') ? 'Create Account' : 'Sign in',
              ),
              findsOneWidget,
            );
            verify(() => mockAuthService.acceptTerms()).called(2);
          },
        );
      }

      testWidgets(
        'tapping create account opens account creation',
        (tester) async {
          await tester.pumpWidget(createTestWidget());
          await tester.pumpAndSettle();

          await tester.tap(find.text('Create a new Divine account'));
          await tester.pumpAndSettle();

          verify(() => mockAuthService.acceptTerms()).called(1);
          expect(find.text('Create Account'), findsOneWidget);
        },
      );

      testWidgets('opens all sign-in options only after consent is saved', (
        tester,
      ) async {
        final saved = Completer<void>();
        when(() => mockAuthService.acceptTerms())
            .thenAnswer((_) => saved.future);
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Sign in with an existing account'));
        await tester.pumpAndSettle();

        verify(() => mockAuthService.acceptTerms()).called(1);
        expect(find.text('Sign in'), findsNothing);
        expect(find.text('Nostr sign-in'), findsNothing);

        saved.complete();
        await tester.pumpAndSettle();
        expect(find.text('Sign in'), findsOneWidget);
      });

      testWidgets(
        'tapping the family link navigates to the public family guide',
        (tester) async {
          await tester.pumpWidget(createTestWidget());
          await tester.pumpAndSettle();

          final ctaRichText = find.byWidgetPredicate((widget) {
            if (widget is RichText) {
              final text = widget.text.toPlainText();
              return text.contains("Not 16 yet? That's OK. ") &&
                  text.contains(
                    lookupAppLocalizations(
                      const Locale('en'),
                    ).authUnder16FamilyCta,
                  );
            }
            return false;
          });
          expect(ctaRichText, findsOneWidget);

          // Tap the right edge of the RichText, where the green CTA span sits.
          final ctaRect = tester.getRect(ctaRichText);
          await tester.tapAt(Offset(ctaRect.right - 24, ctaRect.center.dy));
          await tester.pumpAndSettle();

          expect(find.text('Family Guide Page'), findsOneWidget);
        },
      );

      testWidgets(
        'localizes startup cleanup failure and retains login actions',
        (tester) async {
          when(() => mockAuthService.lastError)
              .thenReturn('Could not clear account data safely');
          when(() => mockAuthService.lastFailureReason)
              .thenReturn(AuthFailureReason.accountCleanupFailed);
          await sharedPreferences.setString(
            'pending_account_data_cleanup',
            'unreadable',
          );
          await tester.pumpWidget(createTestWidget());
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.authAccountCleanupFailed), findsOneWidget);
          expect(
            find.text('Could not clear account data safely'),
            findsNothing,
          );
          expect(
            find.bySemanticsIdentifier(SemanticIds.authSignInButton),
            findsOneWidget,
          );
          await tester.tap(find.text(l10n.supportContactSupport));
          await tester.pumpAndSettle();
          expect(find.text('Recovery support'), findsOneWidget);
          expect(
            sharedPreferences.getString('pending_account_data_cleanup'),
            'unreadable',
          );
        },
      );

      testWidgets('shows error when lastError is set', (tester) async {
        when(() => mockAuthService.lastError).thenReturn('Auth failed');

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(ErrorMessage), findsOneWidget);
        expect(find.text('Auth failed'), findsOneWidget);
      });

      testWidgets('does not show error when lastError is null', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(ErrorMessage), findsNothing);
      });

      testWidgets('hides action buttons when auth state is checking', (
        tester,
      ) async {
        await tester.pumpWidget(
          createTestWidget(authState: AuthState.checking),
        );
        await tester.pump();

        expect(find.text('Create a new Divine account'), findsNothing);
        expect(find.text('Sign in with an existing account'), findsNothing);
      });

      testWidgets('hides action buttons when auth state is authenticating', (
        tester,
      ) async {
        await tester.pumpWidget(
          createTestWidget(authState: AuthState.authenticating),
        );
        await tester.pump();

        expect(find.text('Create a new Divine account'), findsNothing);
        expect(find.text('Sign in with an existing account'), findsNothing);
      });

      testWidgets('does not call acceptTerms when auth state is checking', (
        tester,
      ) async {
        await tester.pumpWidget(
          createTestWidget(authState: AuthState.checking),
        );
        await tester.pump();

        verifyNever(() => mockAuthService.acceptTerms());
      });
    });

    group('returning user variant', () {
      setUp(() {
        when(
          () => mockAuthService.getKnownAccounts(),
        ).thenAnswer((_) async => [_testKnownAccount]);
        when(
          () => mockUserProfilesDao.getProfile(_testPubkeyHex),
        ).thenAnswer((_) async => _testProfile);
      });

      testWidgets('shows user avatar', (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(UserAvatar), findsOneWidget);
      });

      testWidgets('shows display name', (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Test User'), findsOneWidget);
      });

      testWidgets('shows NIP-05 identifier', (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('testuser@example.com'), findsOneWidget);
      });

      testWidgets('does not show $AuthHeroSection', (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(AuthHeroSection), findsNothing);
      });

      testWidgets('app bar close control announces a localized label', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.bySemanticsLabel(l10n.commonClose), findsOneWidget);
        // The divine_ui default. Reaching a user means the call site forgot
        // to pass a label, and it ships untranslated to every locale.
        expect(find.bySemanticsLabel('Leading action'), findsNothing);
      });

      testWidgets('shows explicit returning-user action labels', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Continue as Test User'), findsOneWidget);
        expect(find.text('Use another account'), findsOneWidget);
        expect(find.text('Create new account'), findsOneWidget);
        expect(find.text('Sign back in'), findsNothing);
        expect(find.text('Continue with Nostr'), findsNothing);
      });

      testWidgets('returning-user action labels fit on a phone viewport', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(393, 852));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Continue as Test User'), findsOneWidget);
        expect(find.text('Use another account'), findsOneWidget);
        expect(find.text('Create new account'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier(SemanticIds.authCreateAccountButton),
          findsOneWidget,
        );
      });

      testWidgets('offers Apple and Google right under "Continue as"', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(393, 852));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget(offerSocialSignIn: true));
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        double top(String label) =>
            tester.getTopLeft(find.widgetWithText(DivineButton, label)).dy;

        expect(tester.takeException(), isNull);
        // Their order depends on the platform; SocialSignInScope's tests
        // cover it.
        for (final provider in [
          l10n.authContinueWithApple,
          l10n.authContinueWithGoogle,
        ]) {
          expect(top('Continue as Test User'), lessThan(top(provider)));
          expect(top(provider), lessThan(top(l10n.authUseAnotherAccount)));
        }
      });

      testWidgets('locks the other options while a provider sign-in runs', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget(offerSocialSignIn: true));
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.authContinueWithApple));
        await tester.pump();

        DivineButton button(String label) => tester.widget<DivineButton>(
          find.widgetWithText(DivineButton, label),
        );
        expect(button(l10n.authContinueWithApple).isLoading, isTrue);
        expect(button('Continue as Test User').onPressed, isNull);
        expect(button(l10n.authUseAnotherAccount).onPressed, isNull);
        expect(button(l10n.authCreateNewAccountShort).onPressed, isNull);
      });

      testWidgets('ignores the close button while a provider sign-in runs', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget(offerSocialSignIn: true));
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.authContinueWithApple));
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.commonClose));
        await tester.pump();

        verifyNever(() => mockAuthService.signInForAccount(any(), any()));
      });

      testWidgets('shows terms notice above returning-user action buttons', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(900, 1748));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final termsNotice = find.byWidgetPredicate((widget) {
          if (widget is RichText) {
            final text = widget.text.toPlainText();
            return text.contains(
                  lookupAppLocalizations(
                    const Locale('en'),
                  ).authTermsAgeConfirmation,
                ) &&
                text.contains('Terms of Service');
          }
          return false;
        });
        final continueButton = find.widgetWithText(
          DivineButton,
          'Continue as Test User',
        );
        final useAnotherButton = find.widgetWithText(
          DivineButton,
          'Use another account',
        );
        final createButton = find.widgetWithText(
          DivineButton,
          'Create new account',
        );

        expect(termsNotice, findsOneWidget);
        expect(continueButton, findsOneWidget);
        expect(useAnotherButton, findsOneWidget);
        expect(createButton, findsOneWidget);

        final termsTop = tester.getTopLeft(termsNotice).dy;
        final continueTop = tester.getTopLeft(continueButton).dy;
        final useAnotherTop = tester.getTopLeft(useAnotherButton).dy;
        final createTop = tester.getTopLeft(createButton).dy;

        expect(continueTop, greaterThan(termsTop));
        expect(useAnotherTop, greaterThan(continueTop));
        expect(createTop, greaterThan(useAnotherTop));
      });

      testWidgets(
        'shows the recovery owner banner when the selected account matches the anchor',
        (tester) async {
          final anchorNpub = NostrKeyUtils.encodePubKey(_testPubkeyHex);
          when(
            () => mockAuthService.getSessionRecoveryAnchorNpub(),
          ).thenAnswer((_) async => anchorNpub);

          final announcements = <Map<Object?, Object?>>[];
          tester.binding.defaultBinaryMessenger
              .setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility,
                (Object? message) async {
                  if (message is Map) announcements.add(message);
                  return null;
                },
              );
          addTearDown(
            () => tester.binding.defaultBinaryMessenger
                .setMockDecodedMessageHandler<Object?>(
                  SystemChannels.accessibility,
                  null,
                ),
          );

          await tester.binding.setSurfaceSize(const Size(800, 1200));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(createTestWidget());
          await tester.pumpAndSettle();

          expect(
            find.text('Your drafts and clips are saved for this account'),
            findsOneWidget,
          );
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is DivineIcon &&
                  widget.icon == DivineIconName.warningCircle,
            ),
            findsOneWidget,
          );

          final announceCalls = announcements.where(
            (message) => message['type'] == 'announce',
          );
          expect(announceCalls, isNotEmpty);
          expect(
            announceCalls
                .map((message) => (message['data'] as Map?)?['message'])
                .toList(),
            contains('Your drafts and clips are saved for this account'),
          );
        },
      );

      testWidgets(
        'shows the cross-account warning when selection differs from the anchor',
        (tester) async {
          final anchorNpub = NostrKeyUtils.encodePubKey(_testPubkeyHex);
          when(
            () => mockAuthService.getKnownAccounts(),
          ).thenAnswer((_) async => [_testKnownAccount, _testKnownAccount2]);
          when(
            () => mockAuthService.getSessionRecoveryAnchorNpub(),
          ).thenAnswer((_) async => anchorNpub);

          await tester.binding.setSurfaceSize(const Size(800, 1200));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            createTestWidget(initialSelectedPubkeyHex: _testPubkeyHex2),
          );
          await tester.pumpAndSettle();

          expect(
            find.text('Signing in here will hide those drafts and clips'),
            findsOneWidget,
          );
        },
      );

      testWidgets('tapping "Continue as Test User" calls signInForAccount', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue as Test User'));
        await tester.pump();

        verify(
          () => mockAuthService.signInForAccount(
            _testPubkeyHex,
            AuthenticationSource.automatic,
          ),
        ).called(1);
      });

      testWidgets('continuing a pending deletion account opens recovery', (
        tester,
      ) async {
        final seedContainer = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          ],
        );
        await seedContainer
            .read(submittedAccountDeletionAttemptProvider.notifier)
            .record(
              pubkeyHex: _testPubkeyHex,
              attempt: const AccountDeletionAttempt(
                id: 'attempt-id',
                status: AccountDeletionAttemptStatus.processing,
              ),
              vanishEventId: 'vanish-event-id',
            );
        seedContainer.dispose();

        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue as Test User'));
        await tester.pumpAndSettle();

        expect(find.text('Deletion Recovery'), findsOneWidget);
        verifyNever(() => mockAuthService.signInForAccount(any(), any()));
      });

      testWidgets('navigates to login options when session is expired', (
        tester,
      ) async {
        when(
          () => mockAuthService.signInForAccount(any(), any()),
        ).thenThrow(SessionExpiredException());

        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue as Test User'));
        await tester.pumpAndSettle();

        verify(() => mockAuthService.acceptTerms()).called(1);
        expect(find.text('Sign in'), findsOneWidget);
      });

      testWidgets(
        'tapping "Create new account" opens account creation',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(800, 1200));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(createTestWidget());
          await tester.pumpAndSettle();

          await tester.tap(find.text('Create new account'));
          await tester.pumpAndSettle();

          verify(() => mockAuthService.acceptTerms()).called(1);
          expect(find.text('Create Account'), findsOneWidget);
        },
      );

      testWidgets('tapping login button calls acceptTerms and navigates', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Use another account'));
        await tester.pumpAndSettle();

        verify(() => mockAuthService.acceptTerms()).called(1);
        expect(find.text('Sign in'), findsOneWidget);
      });
    });
  });
}
