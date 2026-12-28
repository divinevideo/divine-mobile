// ABOUTME: Widget test for settings hub screen
// ABOUTME: Verifies account header, auth-state tiles, and navigation structure

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iap_repository/iap_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show UserProfile;
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/blocs/locale/locale_cubit.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/feature_flags/screens/feature_flag_screen.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/account_enforcement_status.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/known_account.dart';
import 'package:openvine/providers/account_enforcement_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crossposting_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/supporter_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/apps/apps_directory_screen.dart';
import 'package:openvine/screens/apps/apps_permissions_screen.dart';
import 'package:openvine/screens/badges/badges_screen.dart';
import 'package:openvine/screens/developer_options_screen.dart';
import 'package:openvine/screens/settings/account_status_screen.dart';
import 'package:openvine/screens/settings/monetization_links_settings_screen.dart';
import 'package:openvine/screens/settings/settings_categories_screen.dart';
import 'package:openvine/screens/settings/settings_screen.dart';
import 'package:openvine/screens/settings/supporter_screen.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth/registered_key_conflict_store.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/environment_service.dart';
import 'package:openvine/services/supporter_repository.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../helpers/go_router.dart';
import '../helpers/scroll.dart';
import '../helpers/url_launcher_test_double.dart';

class _MockAuthService extends Mock implements AuthService {
  @override
  Stream<AccountActivationReceipt?> get accountActivationChanges =>
      const Stream.empty();
}

class _MockBackgroundPublishBloc
    extends MockBloc<BackgroundPublishEvent, BackgroundPublishState>
    implements BackgroundPublishBloc {}

class _FakeDraft extends Fake implements DivineVideoDraft {
  @override
  String get id => 'settings-fake-draft';
}

class _MockDraftStorageService extends Mock implements DraftStorageService {}

class _MockLocaleCubit extends MockCubit<LocaleState> implements LocaleCubit {}

_MockBackgroundPublishBloc _stubbedPublishBloc() {
  final bloc = _MockBackgroundPublishBloc();
  when(() => bloc.state).thenReturn(const BackgroundPublishState());
  whenListen(
    bloc,
    const Stream<BackgroundPublishState>.empty(),
    initialState: const BackgroundPublishState(),
  );
  return bloc;
}

void main() {
  group(SettingsScreen, () {
    late _MockAuthService mockAuthService;
    late _MockDraftStorageService mockDraftStorageService;
    late _MockLocaleCubit mockLocaleCubit;
    late SharedPreferences sharedPreferences;
    late SupporterRepository supporterRepository;
    final l10n = lookupAppLocalizations(const Locale('en'));
    const currentPubkey =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    final twoAccounts = [
      KnownAccount(
        pubkeyHex:
            'abc123pubkeyabc123pubkeyabc123pubkeyabc123pubkeyabc123pubkeyabc1',
        authSource: AuthenticationSource.automatic,
        addedAt: DateTime(2024),
        lastUsedAt: DateTime(2024),
      ),
      KnownAccount(
        pubkeyHex:
            'def456pubkeydef456pubkeydef456pubkeydef456pubkeydef456pubkeydef4',
        authSource: AuthenticationSource.automatic,
        addedAt: DateTime(2024),
        lastUsedAt: DateTime(2024),
      ),
    ];

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      sharedPreferences = await SharedPreferences.getInstance();
      supporterRepository = SupporterRepository(
        pubkey: currentPubkey,
        validator: StubEntitlementValidator(),
        prefs: sharedPreferences,
      );
      addTearDown(supporterRepository.dispose);
      mockAuthService = _MockAuthService();
      mockDraftStorageService = _MockDraftStorageService();
      mockLocaleCubit = _MockLocaleCubit();
      when(() => mockLocaleCubit.state).thenReturn(const LocaleState());

      when(() => mockAuthService.isAuthenticated).thenReturn(true);
      when(() => mockAuthService.isAnonymous).thenReturn(false);
      when(() => mockAuthService.currentPublicKeyHex).thenReturn(currentPubkey);
      when(() => mockAuthService.authState).thenReturn(AuthState.authenticated);
      when(
        () => mockAuthService.authStateStream,
      ).thenAnswer((_) => Stream.value(AuthState.authenticated));
      when(() => mockAuthService.hasExpiredOAuthSession).thenReturn(false);
      when(
        () => mockAuthService.getKnownAccounts(),
      ).thenAnswer((_) async => []);
      when(
        () => mockDraftStorageService.getDraftCount(),
      ).thenAnswer((_) async => 0);
    });

    void stubReadOnlySupporterEntry() {
      // This subject renders a read-only supporter entry; dedicated supporter
      // widget tests supply real canonical responses and signing capabilities.
      when(() => mockAuthService.canPublishNostrWritesNow).thenReturn(false);
      when(() => mockAuthService.authRpcCapability)
          .thenReturn(AuthRpcCapability.unavailable);
      when(() => mockAuthService.authRpcCapabilityStream)
          .thenAnswer((_) => const Stream.empty());
    }

    void stubAccountDestinationAuth({
      AuthenticationSource source = AuthenticationSource.automatic,
    }) {
      when(() => mockAuthService.isRegistered).thenReturn(false);
      when(() => mockAuthService.authenticationSource).thenReturn(source);
      when(() => mockAuthService.userRelays).thenReturn([]);
    }

    Widget buildSubject({
      AuthState authState = AuthState.authenticated,
      MockGoRouter? goRouter,
      List<KnownAccount> knownAccounts = const [],
      _MockBackgroundPublishBloc? publishBloc,
      bool developerMode = false,
      bool? blueskyPublishing,
      CrosspostingAvailability sharing = CrosspostingAvailability.unavailable,
      AccountEnforcementKind? enforcement,
      Widget? child,
      RegisteredKeyConflict? registeredKeyConflict,
    }) {
      stubReadOnlySupporterEntry();
      when(
        () => mockAuthService.getKnownAccounts(),
      ).thenAnswer((_) async => knownAccounts);

      // Default publish bloc has no uploads in progress.
      final effectivePublishBloc = publishBloc ?? _MockBackgroundPublishBloc();
      if (publishBloc == null) {
        when(
          () => effectivePublishBloc.state,
        ).thenReturn(const BackgroundPublishState());
        whenListen(
          effectivePublishBloc,
          const Stream<BackgroundPublishState>.empty(),
          initialState: const BackgroundPublishState(),
        );
      }

      final app = ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          supporterRepositoryProvider.overrideWithValue(supporterRepository),
          authServiceProvider.overrideWithValue(mockAuthService),
          hasExpiredOAuthSessionProvider.overrideWithValue(
            mockAuthService.hasExpiredOAuthSession,
          ),
          draftStorageServiceProvider.overrideWithValue(
            mockDraftStorageService,
          ),
          currentAuthStateProvider.overrideWithValue(authState),
          crosspostingAvailabilityProvider.overrideWithValue(sharing),
          registeredKeyConflictProvider.overrideWithValue(
            registeredKeyConflict,
          ),
          knownAccountsProvider.overrideWith((ref) async => knownAccounts),
          isAccountEnforcedProvider.overrideWithValue(
            enforcement?.isEnforced ?? false,
          ),
          userProfileReactiveProvider.overrideWith(
            (ref, pubkey) => Stream.value(null),
          ),
          if (developerMode)
            isDeveloperModeEnabledProvider.overrideWithValue(true),
          if (blueskyPublishing != null)
            isFeatureEnabledProvider(
              FeatureFlag.blueskyPublishing,
            ).overrideWithValue(blueskyPublishing),
          if (enforcement != null)
            accountEnforcementStatusProvider.overrideWith(
              (ref) async => AccountEnforcementStatus(kind: enforcement),
            ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LocaleCubit>.value(value: mockLocaleCubit),
              BlocProvider<BackgroundPublishBloc>.value(
                value: effectivePublishBloc,
              ),
            ],
            child: child ?? const SettingsScreen(),
          ),
        ),
      );

      if (goRouter == null) {
        return app;
      }

      return MockGoRouterProvider(goRouter: goRouter, child: app);
    }

    testWidgets('renders app bar with title', (tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('scaffold takes its background from the palette', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(VineTheme.darkColors.surface));

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('renders centered account header when authenticated', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.byType(UserAvatar), findsOneWidget);
      expect(
        find.text(NostrKeyUtils.encodePubKey(currentPubkey)),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('account header keeps the npub over the own follower count', (
      tester,
    ) async {
      stubReadOnlySupporterEntry();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            supporterRepositoryProvider.overrideWithValue(supporterRepository),
            authServiceProvider.overrideWithValue(mockAuthService),
            hasExpiredOAuthSessionProvider.overrideWithValue(
              mockAuthService.hasExpiredOAuthSession,
            ),
            draftStorageServiceProvider.overrideWithValue(
              mockDraftStorageService,
            ),
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            knownAccountsProvider.overrideWith((ref) async => const []),
            // No NIP-05, but a follower count from the REST profile. Social
            // proof must not stand in for the signed-in account's identifier.
            userProfileReactiveProvider.overrideWith(
              (ref, pubkey) => Stream.value(
                UserProfile(
                  pubkey: pubkey,
                  name: 'Jack',
                  rawData: const {'follower_count': 12},
                  createdAt: DateTime(2024),
                  eventId: 'event-$pubkey',
                ),
              ),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<LocaleCubit>.value(value: mockLocaleCubit),
                BlocProvider<BackgroundPublishBloc>.value(
                  value: _stubbedPublishBloc(),
                ),
              ],
              child: const SettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(NostrKeyUtils.encodePubKey(currentPubkey)),
        findsOneWidget,
      );
      expect(find.text(l10n.socialProofFollowerCount(12, '12')), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets(
      'hides account action when multiple accounts exist and switching is disabled',
      (tester) async {
        await tester.pumpWidget(buildSubject(knownAccounts: twoAccounts));
        await tester.pumpAndSettle();

        expect(find.text('Switch account'), findsNothing);
        expect(find.text('Add another account'), findsNothing);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets('renders Switch account button when multiple accounts exist', (
      tester,
    ) async {
      await sharedPreferences.setBool('ff_accountSwitching', true);

      await tester.pumpWidget(buildSubject(knownAccounts: twoAccounts));
      await tester.pumpAndSettle();

      expect(find.text('Switch account'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets(
      'account switcher uses full npub fallback for same-name accounts',
      (tester) async {
        const firstPubkey =
            '1111111111111111111111111111111111111111111111111111111111111111';
        const secondPubkey =
            '2222222222222222222222222222222222222222222222222222222222222222';
        final accounts = [
          KnownAccount(
            pubkeyHex: firstPubkey,
            authSource: AuthenticationSource.automatic,
            addedAt: DateTime(2024),
            lastUsedAt: DateTime(2024),
          ),
          KnownAccount(
            pubkeyHex: secondPubkey,
            authSource: AuthenticationSource.automatic,
            addedAt: DateTime(2024),
            lastUsedAt: DateTime(2024),
          ),
        ];

        await sharedPreferences.setBool('ff_accountSwitching', true);
        when(() => mockAuthService.currentPublicKeyHex).thenReturn(firstPubkey);
        when(
          () => mockAuthService.getKnownAccounts(),
        ).thenAnswer((_) async => accounts);
        final publishBloc = _MockBackgroundPublishBloc();
        when(
          () => publishBloc.state,
        ).thenReturn(const BackgroundPublishState());
        whenListen(
          publishBloc,
          const Stream<BackgroundPublishState>.empty(),
          initialState: const BackgroundPublishState(),
        );

        stubReadOnlySupporterEntry();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              supporterRepositoryProvider.overrideWithValue(
                supporterRepository,
              ),
              authServiceProvider.overrideWithValue(mockAuthService),
              hasExpiredOAuthSessionProvider.overrideWithValue(
                mockAuthService.hasExpiredOAuthSession,
              ),
              draftStorageServiceProvider.overrideWithValue(
                mockDraftStorageService,
              ),
              currentAuthStateProvider.overrideWithValue(
                AuthState.authenticated,
              ),
              knownAccountsProvider.overrideWith((ref) async => accounts),
              userProfileReactiveProvider.overrideWith(
                (ref, pubkey) => Stream.value(
                  UserProfile(
                    pubkey: pubkey,
                    name: 'Jack',
                    rawData: const {},
                    createdAt: DateTime(2024),
                    eventId: 'event-$pubkey',
                  ),
                ),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<LocaleCubit>.value(value: mockLocaleCubit),
                  BlocProvider<BackgroundPublishBloc>.value(value: publishBloc),
                ],
                child: const SettingsScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Switch account'));
        await tester.pumpAndSettle();

        expect(find.text('Jack'), findsWidgets);
        expect(
          find.text(NostrKeyUtils.encodePubKey(firstPubkey)),
          findsWidgets,
        );
        expect(
          find.text(NostrKeyUtils.encodePubKey(secondPubkey)),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets('renders task-based navigation tiles', (tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      final scrollable = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      for (final title in [
        l10n.settingsAccountTitle,
        l10n.settingsWhatYouSeeTitle,
        l10n.watchHistoryTitle,
        l10n.settingsCreateShareTitle,
        l10n.settingsNotifications,
        l10n.settingsPrivacySafetyTitle,
        l10n.settingsAppPreferencesTitle,
        l10n.settingsConnectionsTitle,
        l10n.settingsHelpAboutTitle,
      ]) {
        await tester.scrollUntilVisible(
          find.text(title),
          100,
          scrollable: scrollable,
        );
        expect(find.text(title), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('category rows expose automation ids for their routes', (
      tester,
    ) async {
      // E2E journeys enter Account, App preferences and Connections by id,
      // so each id must open its own destination rather than another's.
      final mockGoRouter = MockGoRouter();
      when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);
      await tester.pumpWidget(buildSubject(goRouter: mockGoRouter));
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      for (final (id, path) in [
        (SemanticIds.settingsAccountRow, RoutePaths.settingsAccount),
        (
          SemanticIds.settingsAppPreferencesRow,
          RoutePaths.settingsAppPreferences,
        ),
        (SemanticIds.settingsConnectionsRow, RoutePaths.settingsConnections),
      ]) {
        final row = find.bySemanticsIdentifier(id);
        await scrollUntilTappable(tester, row, 100, scrollable: scrollable);
        await tester.tap(row);
        await tester.pumpAndSettle();
        verify(() => mockGoRouter.push(path)).called(1);
      }
      expect(
        find.bySemanticsIdentifier(SemanticIds.settingsNostrRow),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('renders the supporter tile when the Worker is configured', (
      tester,
    ) async {
      stubAccountDestinationAuth();
      // The compiled default is a usable https URL, so no override is needed:
      // the tile is the user-visible half of the condition the supporter route
      // guard checks.
      final mockGoRouter = MockGoRouter();
      when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);

      await tester.pumpWidget(
        buildSubject(
          goRouter: mockGoRouter,
          child: const SettingsScreen(accountOnly: true),
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await scrollUntilTappable(
        tester,
        find.text(l10n.supporterTitle),
        300,
        scrollable: scrollable,
      );
      expect(find.text(l10n.supporterTitle), findsOneWidget);

      await tester.tap(find.text(l10n.supporterTitle));
      await tester.pumpAndSettle();

      verify(() => mockGoRouter.push(SupporterScreen.path)).called(1);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('Account gathers ownership and deletion actions', (
      tester,
    ) async {
      stubAccountDestinationAuth();
      await tester.pumpWidget(
        buildSubject(child: const SettingsScreen(accountOnly: true)),
      );
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      for (final title in [
        l10n.nostrSettingsKeyManagement,
        l10n.nostrSettingsMoveAccount,
        l10n.nostrSettingsDeleteAccount,
      ]) {
        await scrollUntilTappable(
          tester,
          find.text(title),
          250,
          scrollable: scrollable,
        );
        expect(find.text(title), findsOneWidget);
      }
    });

    testWidgets('Account exposes the key journeys to automation', (
      tester,
    ) async {
      // The key backup and key removal E2E journeys continue from the
      // Account row to these rows by id.
      stubAccountDestinationAuth();
      await tester.pumpWidget(
        buildSubject(child: const SettingsScreen(accountOnly: true)),
      );
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      for (final id in [
        SemanticIds.settingsKeyManagementRow,
        SemanticIds.settingsRemoveKeysRow,
      ]) {
        final row = find.bySemanticsIdentifier(id);
        await scrollUntilTappable(tester, row, 250, scrollable: scrollable);
        expect(row, findsOneWidget);
      }

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets(
      'Account exposes separate sharing, verification and login actions',
      (tester) async {
        stubAccountDestinationAuth(source: AuthenticationSource.divineOAuth);
        final router = MockGoRouter();
        when(() => router.push<void>(any())).thenAnswer((_) async {});
        when(() => router.push(any())).thenAnswer((_) async => null);
        final original = UrlLauncherPlatform.instance;
        final launcher = UrlLauncherTestDouble();
        UrlLauncherPlatform.instance = launcher;
        addTearDown(() => UrlLauncherPlatform.instance = original);

        await tester.pumpWidget(
          buildSubject(
            goRouter: router,
            child: const SettingsScreen(accountOnly: true),
            sharing: CrosspostingAvailability.native,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.connectedShareDetail), findsOneWidget);
        expect(find.text(l10n.connectedVerifyDetail), findsOneWidget);
        expect(find.text(l10n.verifyTitle), findsOneWidget);
        for (final title in [
          l10n.settingsCrosspostingTitle,
          l10n.verifyTitle,
          l10n.connectedLoginTitle,
        ]) {
          await tester.ensureVisible(find.text(title));
          await tester.pumpAndSettle();
          await tester.tap(find.text(title));
          await tester.pumpAndSettle();
        }
        verify(() => router.push(RoutePaths.crosspostingSettings)).called(1);
        verify(() => router.push<void>('/verify')).called(1);
        expect(
          launcher.launched.single.url,
          'https://login.divine.video/settings/security',
        );
      },
    );

    testWidgets('Account shows credentials only for Divine sign-in', (
      tester,
    ) async {
      stubAccountDestinationAuth(source: AuthenticationSource.divineOAuth);
      await tester.pumpWidget(
        buildSubject(child: const SettingsScreen(accountOnly: true)),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.accountSettingsChangeEmail), findsOneWidget);
      expect(find.text(l10n.accountSettingsChangePassword), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      stubAccountDestinationAuth();
      await tester.pumpWidget(
        buildSubject(child: const SettingsScreen(accountOnly: true)),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.connectedLoginTitle), findsNothing);
      expect(find.text(l10n.settingsCrosspostingTitle), findsNothing);
      expect(find.text(l10n.connectedVerifyDetail), findsOneWidget);
      expect(find.text(l10n.accountSettingsChangeEmail), findsNothing);
      expect(find.text(l10n.accountSettingsChangePassword), findsNothing);
    });

    testWidgets('signed-out Account offers sign-in without account actions', (
      tester,
    ) async {
      stubAccountDestinationAuth();
      await tester.pumpWidget(
        buildSubject(
          authState: AuthState.unauthenticated,
          child: const SettingsScreen(accountOnly: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.authSignInTitle), findsOneWidget);
      expect(find.text(l10n.connectedVerifyDetail), findsNothing);
      expect(find.text(l10n.nostrSettingsDeleteAccount), findsNothing);
    });

    testWidgets('tapping Integration Permissions opens the permissions route', (
      tester,
    ) async {
      final mockGoRouter = MockGoRouter();
      when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);

      await tester.pumpWidget(
        buildSubject(
          goRouter: mockGoRouter,
          child: const ConnectionsSettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await scrollUntilTappable(
        tester,
        find.text('Integration Permissions'),
        300,
        scrollable: scrollable,
      );
      await tester.tap(find.text('Integration Permissions'));
      await tester.pumpAndSettle();

      verify(() => mockGoRouter.push(AppsPermissionsScreen.path)).called(1);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('tapping Integrated Apps opens the directory route', (
      tester,
    ) async {
      final mockGoRouter = MockGoRouter();
      when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          supporterRepositoryProvider.overrideWithValue(supporterRepository),
          authServiceProvider.overrideWithValue(mockAuthService),
          hasExpiredOAuthSessionProvider.overrideWithValue(
            mockAuthService.hasExpiredOAuthSession,
          ),
          draftStorageServiceProvider.overrideWithValue(
            mockDraftStorageService,
          ),
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          userProfileReactiveProvider.overrideWith(
            (ref, pubkey) => Stream.value(null),
          ),
        ],
      );
      addTearDown(container.dispose);

      stubReadOnlySupporterEntry();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MockGoRouterProvider(
            goRouter: mockGoRouter,
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<LocaleCubit>.value(value: mockLocaleCubit),
                ],
                child: const ConnectionsSettingsScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await scrollUntilTappable(
        tester,
        find.text(l10n.settingsIntegratedApps),
        200,
        scrollable: scrollable,
      );
      await tester.tap(find.text(l10n.settingsIntegratedApps));
      await tester.pumpAndSettle();

      verify(() => mockGoRouter.push(AppsDirectoryScreen.path)).called(1);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('tapping Badges opens the badges dashboard', (tester) async {
      when(() => mockAuthService.isRegistered).thenReturn(false);
      when(() => mockAuthService.userRelays).thenReturn([]);
      final mockGoRouter = MockGoRouter();
      when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);

      await tester.pumpWidget(
        buildSubject(
          goRouter: mockGoRouter,
          child: const CreatingSettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await scrollUntilTappable(
        tester,
        find.text(l10n.settingsBadgesTitle),
        200,
        scrollable: scrollable,
      );
      final tile = find.widgetWithText(
        DivineListTile,
        l10n.settingsBadgesTitle,
      );
      final medal = find.descendant(
        of: tile,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DivineIcon && widget.icon == DivineIconName.medal,
        ),
      );
      expect(medal, findsOneWidget);
      expect(
        tester.widget<DivineIcon>(medal).color,
        tester.element(tile).vineColors.onSurfaceVariant,
      );
      await tester.tap(find.text(l10n.settingsBadgesTitle));
      await tester.pumpAndSettle();

      verify(() => mockGoRouter.push(BadgesScreen.path)).called(1);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('tapping Creator Support opens the support links settings', (
      tester,
    ) async {
      when(() => mockAuthService.isRegistered).thenReturn(false);
      when(() => mockAuthService.userRelays).thenReturn([]);
      final mockGoRouter = MockGoRouter();
      when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);

      await tester.pumpWidget(
        buildSubject(
          goRouter: mockGoRouter,
          child: const CreatingSettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await scrollUntilTappable(
        tester,
        find.text(l10n.monetizationSettingsTitle),
        200,
        scrollable: scrollable,
      );
      await tester.tap(find.text(l10n.monetizationSettingsTitle));
      await tester.pumpAndSettle();

      verify(
        () => mockGoRouter.push(MonetizationLinksSettingsScreen.path),
      ).called(1);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('hides Creator Support when signed out', (tester) async {
      when(() => mockAuthService.isRegistered).thenReturn(false);
      when(() => mockAuthService.userRelays).thenReturn([]);

      await tester.pumpWidget(
        buildSubject(
          authState: AuthState.unauthenticated,
          child: const CreatingSettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await scrollUntilTappable(
        tester,
        find.text(l10n.settingsBadgesTitle),
        200,
        scrollable: scrollable,
      );
      expect(find.text(l10n.settingsBadgesTitle), findsOneWidget);
      expect(find.text(l10n.monetizationSettingsTitle), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('renders Secure Your Account tile for anonymous users', (
      tester,
    ) async {
      when(() => mockAuthService.isAnonymous).thenReturn(true);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsSecureAccount), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('replaces Secure account with registered-key recovery', (
      tester,
    ) async {
      when(() => mockAuthService.isAnonymous).thenReturn(true);
      final mockGoRouter = MockGoRouter();
      when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);

      await tester.pumpWidget(
        buildSubject(
          goRouter: mockGoRouter,
          registeredKeyConflict: const RegisteredKeyConflict(
            pubkeyHex: currentPubkey,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsSecureAccount), findsNothing);
      expect(find.text(l10n.authSignInButton), findsOneWidget);
      expect(
        find.text(l10n.authRegisteredKeyRecoveryDescription),
        findsOneWidget,
      );

      await tester.tap(find.text(l10n.authSignInButton));
      await tester.pumpAndSettle();

      verify(
        () => mockGoRouter.push(
          '/welcome/login-options?recovery=true',
        ),
      ).called(1);
    });

    testWidgets('renders Session Expired tile when session expired', (
      tester,
    ) async {
      when(() => mockAuthService.hasExpiredOAuthSession).thenReturn(true);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsSessionExpired), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets(
      'shows secure account tile instead of session expired for anonymous '
      'users',
      (tester) async {
        when(() => mockAuthService.isAnonymous).thenReturn(true);
        when(() => mockAuthService.hasExpiredOAuthSession).thenReturn(true);

        stubReadOnlySupporterEntry();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              supporterRepositoryProvider.overrideWithValue(
                supporterRepository,
              ),
              authServiceProvider.overrideWithValue(mockAuthService),
              hasExpiredOAuthSessionProvider.overrideWithValue(
                mockAuthService.hasExpiredOAuthSession,
              ),
              draftStorageServiceProvider.overrideWithValue(
                mockDraftStorageService,
              ),
              currentAuthStateProvider.overrideWithValue(
                AuthState.authenticated,
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<LocaleCubit>.value(value: mockLocaleCubit),
                ],
                child: const SettingsScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.settingsSecureAccount), findsOneWidget);
        expect(find.text(l10n.settingsSessionExpired), findsNothing);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets('hides Secure Your Account for non-anonymous users', (
      tester,
    ) async {
      when(() => mockAuthService.isAnonymous).thenReturn(false);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsSecureAccount), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('does not render account section when unauthenticated', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(authState: AuthState.unauthenticated),
      );
      await tester.pumpAndSettle();

      expect(find.byType(UserAvatar), findsNothing);
      expect(find.text('Switch account'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('shows Bluesky Publishing in Create & share by default', (
      tester,
    ) async {
      when(() => mockAuthService.isRegistered).thenReturn(false);
      when(() => mockAuthService.userRelays).thenReturn([]);

      await tester.pumpWidget(
        buildSubject(child: const CreatingSettingsScreen()),
      );
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await scrollUntilTappable(
        tester,
        find.text(l10n.settingsBlueskyPublishing),
        200,
        scrollable: scrollable,
      );
      expect(find.text(l10n.settingsBlueskyPublishing), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('hides Bluesky Publishing tile when feature flag is off', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(blueskyPublishing: false));
      await tester.pumpAndSettle();

      expect(find.text('Bluesky Publishing'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets(
      'keeps Bluesky Publishing off the hub when feature flag is on',
      (tester) async {
        stubReadOnlySupporterEntry();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              supporterRepositoryProvider.overrideWithValue(
                supporterRepository,
              ),
              authServiceProvider.overrideWithValue(mockAuthService),
              hasExpiredOAuthSessionProvider.overrideWithValue(
                mockAuthService.hasExpiredOAuthSession,
              ),
              draftStorageServiceProvider.overrideWithValue(
                mockDraftStorageService,
              ),
              currentAuthStateProvider.overrideWithValue(
                AuthState.authenticated,
              ),
              userProfileReactiveProvider.overrideWith(
                (ref, pubkey) => Stream.value(null),
              ),
              isFeatureEnabledProvider(
                FeatureFlag.blueskyPublishing,
              ).overrideWith((ref) => true),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<LocaleCubit>.value(value: mockLocaleCubit),
                ],
                child: const SettingsScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text(l10n.settingsCreateShareTitle),
          200,
          scrollable: find
              .descendant(
                of: find.byType(CustomScrollView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.text(l10n.settingsCreateShareTitle), findsOneWidget);
        expect(find.text('Bluesky Publishing'), findsNothing);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets('defers nav to login-options until background upload finishes '
        'when Session Expired tile is tapped and refresh fails', (
      tester,
    ) async {
      // Regression for #4626: tapping the Session Expired tile while a
      // background upload is active must not navigate immediately.
      // Navigation is deferred until BackgroundPublishBloc.hasUploadInProgress
      // becomes false.
      final publishStreamController =
          StreamController<BackgroundPublishState>();
      addTearDown(publishStreamController.close);

      final mockPublishBloc = _MockBackgroundPublishBloc();
      final inProgressState = BackgroundPublishState(
        uploads: [
          BackgroundUpload(draft: _FakeDraft(), result: null, progress: 0.5),
        ],
      );
      when(() => mockPublishBloc.state).thenReturn(inProgressState);
      whenListen(
        mockPublishBloc,
        publishStreamController.stream,
        initialState: inProgressState,
      );

      // Session is expired, refresh will fail.
      when(() => mockAuthService.hasExpiredOAuthSession).thenReturn(true);
      when(
        () => mockAuthService.tryRefreshExpiredSession(),
      ).thenAnswer((_) async => false);

      final mockGoRouter = MockGoRouter();
      when(() => mockGoRouter.go(any())).thenReturn(null);

      await tester.pumpWidget(
        buildSubject(goRouter: mockGoRouter, publishBloc: mockPublishBloc),
      );
      await tester.pumpAndSettle();

      // Session Expired tile is present.
      expect(find.text(l10n.settingsSessionExpired), findsOneWidget);

      // Tap the tile — triggers _handleSessionExpired.
      await tester.tap(find.text(l10n.settingsSessionExpired));
      await tester.pumpAndSettle();

      // Navigation must NOT have fired yet — upload is still in progress.
      verifyNever(() => mockGoRouter.go(any()));

      // Simulate upload completing.
      publishStreamController.add(const BackgroundPublishState());
      await tester.pump();

      // Now navigation must have fired exactly once to login-options.
      verify(
        () => mockGoRouter.go(any(that: contains('login-options'))),
      ).called(1);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets(
      'navigates immediately when upload finishes before stream listener '
      'attaches — regression for check/listen race',
      (tester) async {
        // Regression for the subscribe/re-check race: the upload completes
        // between the state read and the stream.listen() call. With the old
        // code (check-then-listen), no further emission would ever arrive and
        // navigation would be silently lost. With the fix (listen-then-recheck),
        // the recheck immediately fires navigation.
        //
        // We model this by giving the bloc a state that already has no upload
        // in progress before _handleSessionExpired even runs. The stream emits
        // nothing further. Navigation must still fire exactly once.
        const emptyState = BackgroundPublishState();
        final mockPublishBloc = _MockBackgroundPublishBloc();
        when(() => mockPublishBloc.state).thenReturn(emptyState);
        // Stream produces no further emissions after subscribe — simulating
        // the race where the last upload completed just before listen().
        whenListen(
          mockPublishBloc,
          const Stream<BackgroundPublishState>.empty(),
          initialState: emptyState,
        );

        when(() => mockAuthService.hasExpiredOAuthSession).thenReturn(true);
        when(
          () => mockAuthService.tryRefreshExpiredSession(),
        ).thenAnswer((_) async => false);

        final mockGoRouter = MockGoRouter();
        when(() => mockGoRouter.go(any())).thenReturn(null);

        await tester.pumpWidget(
          buildSubject(goRouter: mockGoRouter, publishBloc: mockPublishBloc),
        );
        await tester.pumpAndSettle();

        // Tap Session Expired tile — triggers _handleSessionExpired.
        await tester.tap(find.text(l10n.settingsSessionExpired));
        await tester.pumpAndSettle();

        // Navigation must have fired immediately because re-check after
        // subscribe detected no upload in progress.
        verify(
          () => mockGoRouter.go(any(that: contains('login-options'))),
        ).called(1);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets('shows Experimental Features tile when developer mode is off', (
      tester,
    ) async {
      // Tall surface so the whole settings list is laid out; otherwise the
      // lazy ListView never builds the lower tiles and the absence proves
      // nothing.
      await tester.binding.setSurfaceSize(const Size(900, 2000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final mockGoRouter = MockGoRouter();
      when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);

      await tester.pumpWidget(
        buildSubject(
          goRouter: mockGoRouter,
          child: const AppPreferencesSettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsAppPreferencesTitle), findsOneWidget);
      expect(find.text(l10n.settingsExperimentalFeatures), findsOneWidget);

      await tester.tap(find.text(l10n.settingsExperimentalFeatures));
      await tester.pumpAndSettle();

      verify(() => mockGoRouter.push(FeatureFlagScreen.path)).called(1);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets(
      'shows Experimental Features tile and opens it when developer mode is on',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(900, 2000));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final mockGoRouter = MockGoRouter();
        when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);

        await tester.pumpWidget(
          buildSubject(
            goRouter: mockGoRouter,
            developerMode: true,
            child: const AppPreferencesSettingsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.settingsExperimentalFeatures), findsOneWidget);

        await tester.tap(find.text(l10n.settingsExperimentalFeatures));
        await tester.pumpAndSettle();

        verify(() => mockGoRouter.push(FeatureFlagScreen.path)).called(1);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets('hides Developer Options tile when developer mode is off', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsDeveloperOptions), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets(
      'shows Developer Options tile and navigates to it when developer mode '
      'is on',
      (tester) async {
        final mockGoRouter = MockGoRouter();
        when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);

        await tester.pumpWidget(
          buildSubject(
            goRouter: mockGoRouter,
            developerMode: true,
            child: const AppPreferencesSettingsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final scrollable = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        await scrollUntilTappable(
          tester,
          find.text(l10n.settingsDeveloperOptions),
          200,
          scrollable: scrollable,
        );

        expect(find.text(l10n.settingsDeveloperOptions), findsOneWidget);

        await tester.tap(find.text(l10n.settingsDeveloperOptions));
        await tester.pumpAndSettle();

        verify(() => mockGoRouter.push(DeveloperOptionsScreen.path)).called(1);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets(
      'reveals Developer Options tile immediately when developer mode is '
      'unlocked at runtime',
      (tester) async {
        // Enabling developer mode must update App preferences without re-entry.
        final environmentService = EnvironmentService();
        await environmentService.initialize(
          sharedPreferences: sharedPreferences,
        );

        stubReadOnlySupporterEntry();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              supporterRepositoryProvider.overrideWithValue(
                supporterRepository,
              ),
              authServiceProvider.overrideWithValue(mockAuthService),
              hasExpiredOAuthSessionProvider.overrideWithValue(
                mockAuthService.hasExpiredOAuthSession,
              ),
              draftStorageServiceProvider.overrideWithValue(
                mockDraftStorageService,
              ),
              currentAuthStateProvider.overrideWithValue(
                AuthState.authenticated,
              ),
              userProfileReactiveProvider.overrideWith(
                (ref, pubkey) => Stream.value(null),
              ),
              environmentServiceProvider.overrideWithValue(environmentService),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<LocaleCubit>.value(value: mockLocaleCubit),
                ],
                child: const AppPreferencesSettingsScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.settingsDeveloperOptions), findsNothing);

        await environmentService.enableDeveloperMode();
        await tester.pumpAndSettle();

        final scrollable = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.text(l10n.settingsDeveloperOptions),
          200,
          scrollable: scrollable,
        );

        expect(find.text(l10n.settingsDeveloperOptions), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    group('account status tile', () {
      testWidgets('is hidden when no restriction is confirmed', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            enforcement: AccountEnforcementKind.noRestrictionReported,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.accountStatusTitle), findsNothing);
        expect(
          find.text(l10n.accountStatusTileSubtitleRestricted),
          findsNothing,
        );

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('flags a restricted account on the row itself', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(enforcement: AccountEnforcementKind.suspended),
        );
        await tester.pumpAndSettle();

        final scrollable = find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first;
        await scrollUntilTappable(
          tester,
          find.text(l10n.accountStatusTitle),
          200,
          scrollable: scrollable,
        );

        expect(
          find.text(l10n.accountStatusTileSubtitleRestricted),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('tapping it opens the account status route', (tester) async {
        final mockGoRouter = MockGoRouter();
        when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);

        await tester.pumpWidget(
          buildSubject(
            goRouter: mockGoRouter,
            enforcement: AccountEnforcementKind.suspended,
          ),
        );
        await tester.pumpAndSettle();

        final scrollable = find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first;
        await scrollUntilTappable(
          tester,
          find.text(l10n.accountStatusTitle),
          200,
          scrollable: scrollable,
        );
        await tester.tap(find.text(l10n.accountStatusTitle));
        await tester.pumpAndSettle();

        verify(() => mockGoRouter.push(AccountStatusScreen.path)).called(1);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });
    });

    group('Discord invite tile', () {
      testWidgets('renders title and subtitle and launches invite URL', (
        tester,
      ) async {
        final originalPlatform = UrlLauncherPlatform.instance;
        final launcher = UrlLauncherTestDouble();
        UrlLauncherPlatform.instance = launcher;
        addTearDown(() => UrlLauncherPlatform.instance = originalPlatform);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        final scrollable = find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first;
        await scrollUntilTappable(
          tester,
          find.text(l10n.settingsDiscordTitle),
          200,
          scrollable: scrollable,
        );

        expect(find.text(l10n.settingsDiscordTitle), findsOneWidget);
        expect(find.text(l10n.settingsDiscordSubtitle), findsOneWidget);

        await tester.tap(find.text(l10n.settingsDiscordTitle));
        await tester.pumpAndSettle();

        expect(launcher.launched, hasLength(1));
        expect(launcher.launched.single.url, AppConstants.discordInviteUrl);
        expect(launcher.launched.single.useExternalApplication, isTrue);
        expect(find.byType(SnackBar), findsNothing);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('shows error snackbar when invite link cannot open', (
        tester,
      ) async {
        final originalPlatform = UrlLauncherPlatform.instance;
        final launcher = UrlLauncherTestDouble(launchResult: false);
        UrlLauncherPlatform.instance = launcher;
        addTearDown(() => UrlLauncherPlatform.instance = originalPlatform);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        final scrollable = find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first;
        await scrollUntilTappable(
          tester,
          find.text(l10n.settingsDiscordTitle),
          200,
          scrollable: scrollable,
        );

        await tester.tap(find.text(l10n.settingsDiscordTitle));
        await tester.pumpAndSettle();

        expect(find.text(l10n.settingsDiscordOpenError), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('shows error snackbar when launching invite link throws', (
        tester,
      ) async {
        final originalPlatform = UrlLauncherPlatform.instance;
        final launcher = UrlLauncherTestDouble(
          launchError: Exception('launch failed'),
        );
        UrlLauncherPlatform.instance = launcher;
        addTearDown(() => UrlLauncherPlatform.instance = originalPlatform);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        final scrollable = find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first;
        await scrollUntilTappable(
          tester,
          find.text(l10n.settingsDiscordTitle),
          200,
          scrollable: scrollable,
        );

        await tester.tap(find.text(l10n.settingsDiscordTitle));
        await tester.pumpAndSettle();

        expect(find.text(l10n.settingsDiscordOpenError), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('is hidden on account-only settings view', (tester) async {
        // Tall surface so the entire lazy ListView is laid out through the
        // bottom version row; otherwise absence of a lower row proves nothing.
        await tester.binding.setSurfaceSize(const Size(900, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        stubAccountDestinationAuth();
        await tester.pumpWidget(
          buildSubject(child: const SettingsScreen(accountOnly: true)),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.nostrSettingsDeleteAccount), findsOneWidget);
        expect(find.text(l10n.settingsDiscordTitle), findsNothing);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });
    });
  });
}
