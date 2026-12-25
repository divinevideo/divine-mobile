// ABOUTME: Tests the Edit Profile row that opens the external NIP-05 flow.
// ABOUTME: Pins the push over the profile form and who sees the caption.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/profile_editor/profile_editor_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/profile_setup/widgets/nip05_row.dart';
import 'package:openvine/screens/settings/nip05_settings_screen.dart';
import 'package:openvine/screens/settings/nostr_settings_screen.dart';

class _MockProfileEditorBloc
    extends MockBloc<ProfileEditorEvent, ProfileEditorState>
    implements ProfileEditorBloc {}

void main() {
  group(Nip05Row, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _MockProfileEditorBloc bloc;

    setUp(() {
      bloc = _MockProfileEditorBloc();
    });

    testWidgets('a tap pushes NIP-05 settings over the profile form', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const ProfileEditorState());
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: BlocProvider<ProfileEditorBloc>.value(
                value: bloc,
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
                builder: (_, _) => const Text('nip05-settings'),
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
  });
}
