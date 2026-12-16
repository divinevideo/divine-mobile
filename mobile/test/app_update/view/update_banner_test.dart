import 'package:app_update_repository/app_update_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/app_update/app_update.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../helpers/finders.dart';

class _MockAppUpdateBloc extends MockBloc<AppUpdateEvent, AppUpdateState>
    implements AppUpdateBloc {}

class _FakeUrlLauncher extends Fake
    with MockPlatformInterfaceMixin
    implements UrlLauncherPlatform {
  final launched = <String>[];

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launched.add(url);
    return true;
  }
}

Finder _divineIcon(DivineIconName name) =>
    find.byWidgetPredicate((w) => w is DivineIcon && w.icon == name);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  const gentleUpdate = AppUpdateState(
    status: AppUpdateStatus.resolved,
    urgency: UpdateUrgency.gentle,
    latestVersion: '1.0.41',
    downloadUrl: DownloadUrls.github,
  );

  group(UpdateBanner, () {
    late _MockAppUpdateBloc bloc;

    setUp(() {
      bloc = _MockAppUpdateBloc();
    });

    Widget buildSubject({
      bool disableAnimations = false,
      Locale locale = const Locale('en'),
    }) {
      return MaterialApp(
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: disableAnimations),
          child: child!,
        ),
        home: BlocProvider<AppUpdateBloc>.value(
          value: bloc,
          child: const Scaffold(body: UpdateBanner()),
        ),
      );
    }

    testWidgets('renders nothing when urgency is none', (tester) async {
      when(
        () => bloc.state,
      ).thenReturn(const AppUpdateState(status: AppUpdateStatus.resolved));

      await tester.pumpWidget(buildSubject());

      expect(
        find.text(l10n.updateGentleTitle),
        findsNothing,
      );
    });

    testWidgets('renders banner when urgency is gentle', (tester) async {
      when(() => bloc.state).thenReturn(
        const AppUpdateState(
          status: AppUpdateStatus.resolved,
          urgency: UpdateUrgency.gentle,
          latestVersion: '1.0.41',
          downloadUrl: DownloadUrls.github,
        ),
      );

      await tester.pumpWidget(buildSubject());

      expect(
        find.text(l10n.updateGentleTitle),
        findsOneWidget,
      );
    });

    testWidgets('names the available version', (tester) async {
      when(() => bloc.state).thenReturn(gentleUpdate);

      await tester.pumpWidget(buildSubject());

      expect(find.text(l10n.updateGentleBody('1.0.41')), findsOneWidget);
    });

    testWidgets('centers its content vertically in the card', (tester) async {
      when(() => bloc.state).thenReturn(gentleUpdate);

      await tester.pumpWidget(buildSubject());

      final card = find.ancestor(
        of: find.byTooltip(l10n.commonClose),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color ==
                  VineTheme.accentLime,
        ),
      );
      final centerY = tester.getCenter(card).dy;
      expect(
        tester.getCenter(find.byTooltip(l10n.commonClose)).dy,
        moreOrLessEquals(centerY, epsilon: 0.5),
      );
      expect(
        tester.getCenter(find.byType(DivineButton)).dy,
        moreOrLessEquals(centerY, epsilon: 0.5),
      );
    });

    testWidgets('exposes the update text as a live region when it appears', (
      tester,
    ) async {
      whenListen(
        bloc,
        Stream.value(gentleUpdate),
        initialState: const AppUpdateState(),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pump();

      final updateMessage = find.bySemanticsLabel(
        '${l10n.updateGentleTitle}\n${l10n.updateGentleBody('1.0.41')}',
      );
      expect(updateMessage, findsOneWidget);
      expect(
        tester
            .getSemantics(updateMessage)
            .getSemanticsData()
            .flagsCollection
            .isLiveRegion,
        isTrue,
      );
    });

    testWidgets('opens the store from the button and from the card', (
      tester,
    ) async {
      final launcher = _FakeUrlLauncher();
      final original = UrlLauncherPlatform.instance;
      UrlLauncherPlatform.instance = launcher;
      addTearDown(() => UrlLauncherPlatform.instance = original);
      when(() => bloc.state).thenReturn(gentleUpdate);

      await tester.pumpWidget(buildSubject());
      tester.semantics.tap(find.semantics.byLabel(l10n.updateAction));
      await tester.tap(find.text(l10n.updateGentleTitle));
      await tester.pump();

      expect(launcher.launched, [DownloadUrls.github, DownloadUrls.github]);
    });

    testWidgets('shows the still sticker under reduced motion', (tester) async {
      when(() => bloc.state).thenReturn(gentleUpdate);

      await tester.pumpWidget(buildSubject());
      expect(find.byType(DivineSticker), findsNothing);

      await tester.pumpWidget(buildSubject(disableAnimations: true));
      expect(find.byType(DivineSticker), findsOneWidget);
    });

    testWidgets('fits a narrow phone with large text', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      when(() => bloc.state).thenReturn(gentleUpdate);

      await tester.pumpWidget(buildSubject(locale: const Locale('bg')));

      expect(tester.takeException(), isNull);
      final bg = lookupAppLocalizations(const Locale('bg'));
      expect(find.text(bg.updateAction).hitTestable(), findsOneWidget);
      expect(find.byTooltip(bg.commonClose).hitTestable(), findsOneWidget);
    });

    testWidgets('dismiss button carries a localized label', (tester) async {
      when(() => bloc.state).thenReturn(
        const AppUpdateState(
          status: AppUpdateStatus.resolved,
          urgency: UpdateUrgency.gentle,
          latestVersion: '1.0.41',
          downloadUrl: DownloadUrls.github,
        ),
      );

      await tester.pumpWidget(buildSubject());

      expect(
        find.descendant(
          of: findByTooltip(l10n.commonClose),
          matching: _divineIcon(DivineIconName.x),
        ),
        findsOneWidget,
      );
    });

    testWidgets('dismiss button dispatches AppUpdateDismissed', (tester) async {
      when(() => bloc.state).thenReturn(
        const AppUpdateState(
          status: AppUpdateStatus.resolved,
          urgency: UpdateUrgency.gentle,
          latestVersion: '1.0.41',
          downloadUrl: DownloadUrls.github,
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.tap(_divineIcon(DivineIconName.x));

      verify(() => bloc.add(const AppUpdateDismissed())).called(1);
    });

    testWidgets('renders nothing for moderate urgency', (tester) async {
      when(() => bloc.state).thenReturn(
        const AppUpdateState(
          status: AppUpdateStatus.resolved,
          urgency: UpdateUrgency.moderate,
          latestVersion: '1.0.41',
          downloadUrl: DownloadUrls.github,
        ),
      );

      await tester.pumpWidget(buildSubject());

      expect(
        find.text(l10n.updateGentleTitle),
        findsNothing,
      );
    });
  });
}
