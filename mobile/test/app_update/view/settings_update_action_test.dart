import 'package:app_update_repository/app_update_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/app_update/app_update.dart';
import 'package:openvine/l10n/l10n.dart';

class _MockAppUpdateBloc extends MockBloc<AppUpdateEvent, AppUpdateState>
    implements AppUpdateBloc {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(SettingsUpdateAction, () {
    late _MockAppUpdateBloc bloc;

    setUp(() => bloc = _MockAppUpdateBloc());

    Widget buildSubject() {
      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<AppUpdateBloc>.value(
          value: bloc,
          child: const Scaffold(body: SettingsUpdateAction()),
        ),
      );
    }

    testWidgets('is hidden when no update was resolved', (tester) async {
      when(
        () => bloc.state,
      ).thenReturn(const AppUpdateState(status: AppUpdateStatus.resolved));

      await tester.pumpWidget(buildSubject());

      expect(find.text(l10n.settingsUpdateAvailable), findsNothing);
    });

    testWidgets('is hidden outside the app-level update scope', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SettingsUpdateAction()),
        ),
      );

      expect(find.text(l10n.settingsUpdateAvailable), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('is hidden when an update has no usable store URL', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        const AppUpdateState(
          status: AppUpdateStatus.resolved,
          latestVersion: '1.0.21',
        ),
      );

      await tester.pumpWidget(buildSubject());

      expect(find.text(l10n.settingsUpdateAvailable), findsNothing);
    });

    testWidgets('remains visible after the transient nudge is dismissed', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        const AppUpdateState(
          status: AppUpdateStatus.resolved,
          latestVersion: '1.0.21',
          downloadUrl: DownloadUrls.appStore,
        ),
      );

      await tester.pumpWidget(buildSubject());

      expect(find.text(l10n.settingsUpdateAvailable), findsOneWidget);
    });

    testWidgets('starts the update when tapped', (tester) async {
      when(() => bloc.state).thenReturn(
        const AppUpdateState(
          status: AppUpdateStatus.resolved,
          urgency: UpdateUrgency.gentle,
          latestVersion: '1.0.21',
          downloadUrl: DownloadUrls.appStore,
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.tap(find.text(l10n.settingsUpdateAvailable));

      verify(() => bloc.add(const AppUpdateStartRequested())).called(1);
    });
  });
}
