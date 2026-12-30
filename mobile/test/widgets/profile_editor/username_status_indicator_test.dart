// ABOUTME: Tests for the username availability line in the profile editor.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/profile_editor/profile_editor_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile_editor/username_status_indicator.dart';

class _MockProfileEditorBloc
    extends MockBloc<ProfileEditorEvent, ProfileEditorState>
    implements ProfileEditorBloc {}

void main() {
  group(UsernameStatusIndicator, () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    for (final label in [
      l10n.profileSetupContactSupport,
      l10n.profileSetupCheckAgain,
    ]) {
      testWidgets('announces "$label" on a reserved username as a button', (
        tester,
      ) async {
        final bloc = _MockProfileEditorBloc();
        when(() => bloc.state).thenReturn(const ProfileEditorState());
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: VineTheme.theme,
            home: Scaffold(
              body: BlocProvider<ProfileEditorBloc>.value(
                value: bloc,
                child: const UsernameStatusIndicator(
                  status: UsernameStatus.reserved,
                ),
              ),
            ),
          ),
        );

        expect(
          tester.getSemantics(find.text(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
      });
    }
  });
}
