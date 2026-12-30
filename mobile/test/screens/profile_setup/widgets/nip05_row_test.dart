// ABOUTME: Tests the Edit Profile row that opens the external NIP-05 flow.
// ABOUTME: Pins the push over the profile form, who sees the caption, and that
// ABOUTME: an address saved in that flow takes the caption away.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/my_profile/my_profile_bloc.dart';
import 'package:openvine/blocs/profile_editor/profile_editor_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/profile_setup/widgets/nip05_row.dart';
import 'package:openvine/screens/settings/nip05_settings_screen.dart';
import 'package:openvine/screens/settings/nostr_settings_screen.dart';
import 'package:profile_repository/profile_repository.dart';

import '../../../helpers/test_pubkeys.dart';

class _MockProfileEditorBloc
    extends MockBloc<ProfileEditorEvent, ProfileEditorState>
    implements ProfileEditorBloc {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

void main() {
  group(Nip05Row, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _MockProfileEditorBloc bloc;

    setUp(() {
      bloc = _MockProfileEditorBloc();
    });

    Future<void> pumpRowInRouter(
      WidgetTester tester, {
      required ProfileEditorBloc Function() createFormBloc,
      required Widget settings,
    }) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: BlocProvider<ProfileEditorBloc>(
                create: (_) => createFormBloc(),
                child: const Nip05Row(),
              ),
            ),
          ),
          GoRoute(
            path: NostrSettingsScreen.path,
            builder: (_, _) => const Text('nostr-settings'),
            routes: [
              GoRoute(
                path: Nip05SettingsScreen.subpath,
                name: Nip05SettingsScreen.routeName,
                builder: (_, _) => settings,
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a tap pushes NIP-05 settings over the profile form', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ProfileEditorState());
      await pumpRowInRouter(
        tester,
        createFormBloc: () => bloc,
        settings: const Text('nip05-settings'),
      );

      await tester.tap(find.text(l10n.profileSetupUseOwnNip05));
      await tester.pumpAndSettle();

      expect(find.text('nip05-settings'), findsOneWidget);
      // Pushed, not gone to: the form is still underneath, offstage.
      expect(find.byType(Nip05Row, skipOffstage: false), findsOneWidget);
    });

    testWidgets('the caption goes once the profile uses its own address', (
      tester,
    ) async {
      final states = StreamController<ProfileEditorState>.broadcast();
      addTearDown(states.close);
      whenListen(
        bloc,
        states.stream,
        initialState: const ProfileEditorState(),
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          home: Scaffold(
            body: BlocProvider<ProfileEditorBloc>.value(
              value: bloc,
              child: const Nip05Row(),
            ),
          ),
        ),
      );
      expect(find.text(l10n.profileSetupUseOwnNip05Helper), findsOneWidget);

      states.add(const ProfileEditorState(nip05Mode: Nip05Mode.external_));
      await tester.pumpAndSettle();

      expect(find.text(l10n.profileSetupUseOwnNip05Helper), findsNothing);
      expect(find.text(l10n.profileSetupUseOwnNip05), findsOneWidget);
    });

    group('back from NIP-05 settings', () {
      const ownAddress = 'you@yourdomain.com';
      late _MockProfileRepository repository;

      ProfileEditorBloc createEditorBloc() => ProfileEditorBloc(
        profileRepository: repository,
        blossomUploadService: _MockBlossomUploadService(),
        hasExistingProfile: true,
        currentUserPubkey: syntheticTestPubkey,
      );

      setUpAll(() {
        registerFallbackValue(
          const PendingProfileSave(
            pubkey: syntheticTestPubkey,
            displayName: 'fallback',
          ),
        );
      });

      setUp(() {
        repository = _MockProfileRepository();
        final profile = UserProfile(
          pubkey: syntheticTestPubkey,
          displayName: 'Jo',
          rawData: const {'display_name': 'Jo'},
          createdAt: DateTime(2026),
          eventId: 'e' * 64,
        );
        when(
          () => repository.getCachedProfile(pubkey: syntheticTestPubkey),
        ).thenAnswer((_) async => profile);
        when(
          () => repository.readProfileForEditing(pubkey: syntheticTestPubkey),
        ).thenAnswer((_) => Stream.value((profile: profile, conclusive: true)));
        when(
          () => repository.enqueuePendingSave(
            any(),
            claimConfirmed: any(named: 'claimConfirmed'),
          ),
        ).thenAnswer((_) async => 'generation');
        when(
          () => repository.drivePendingSave(
            any(),
            expectedGeneration: any(named: 'expectedGeneration'),
          ),
        ).thenAnswer((_) async => PendingSaveDriveOutcome.confirmed);
      });

      Future<void> openSettings(WidgetTester tester) async {
        await pumpRowInRouter(
          tester,
          createFormBloc: createEditorBloc,
          settings: MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => createEditorBloc()),
              BlocProvider(
                create: (_) => MyProfileBloc(
                  profileRepository: repository,
                  pubkey: syntheticTestPubkey,
                )..add(const MyProfileLoadRequested()),
              ),
            ],
            child: const Nip05SettingsView(),
          ),
        );
        expect(find.text(l10n.profileSetupUseOwnNip05Helper), findsOneWidget);

        await tester.tap(find.text(l10n.profileSetupUseOwnNip05));
        await tester.pumpAndSettle();
      }

      Future<void> enterOwnAddress(WidgetTester tester) async {
        await tester.tap(find.text(l10n.profileSetupUseOwnNip05));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.profileSetupNip05ConfirmContinue));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).last, ownAddress);
        await tester.pump();
      }

      testWidgets('the caption is gone after saving an own address', (
        tester,
      ) async {
        await openSettings(tester);
        await enterOwnAddress(tester);

        await tester.tap(find.text(l10n.nostrSettingsNip05SaveAction));
        await tester.pumpAndSettle();

        expect(find.byType(Nip05SettingsView), findsNothing);
        expect(find.text(l10n.profileSetupUseOwnNip05Helper), findsNothing);
        final form = tester.element(find.byType(Nip05Row));
        expect(
          form.read<ProfileEditorBloc>().state.initialExternalNip05,
          equals(ownAddress),
        );
      });

      testWidgets('the caption stays after saving a Divine username', (
        tester,
      ) async {
        when(
          () => repository.checkUsernameAvailability(
            username: any(named: 'username'),
            currentUserPubkey: any(named: 'currentUserPubkey'),
          ),
        ).thenAnswer((_) async => const UsernameAvailable());
        when(
          () => repository.claimUsername(username: any(named: 'username')),
        ).thenAnswer((_) async => const UsernameClaimSuccess());
        await openSettings(tester);

        await tester.enterText(find.byType(TextFormField), 'jo-loops');
        // The availability check waits for a pause in typing.
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.nostrSettingsNip05SaveAction));
        await tester.pumpAndSettle();

        verify(() => repository.claimUsername(username: 'jo-loops')).called(1);
        expect(find.byType(Nip05SettingsView), findsNothing);
        expect(find.text(l10n.profileSetupUseOwnNip05Helper), findsOneWidget);
      });

      testWidgets('the caption stays after leaving without saving', (
        tester,
      ) async {
        await openSettings(tester);
        await enterOwnAddress(tester);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.byType(Nip05SettingsView), findsNothing);
        expect(find.text(l10n.profileSetupUseOwnNip05Helper), findsOneWidget);
      });
    });
  });
}
