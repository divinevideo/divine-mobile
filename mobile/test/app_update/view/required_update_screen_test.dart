import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/app_update/app_update.dart';
import 'package:openvine/l10n/l10n.dart';

import '../../helpers/accessibility_guidelines.dart';
import '../../helpers/scroll.dart';

class _MockAppUpdateBloc extends MockBloc<AppUpdateEvent, AppUpdateState>
    implements AppUpdateBloc {}

/// The WCAG contrast ratio of two opaque colors.
double _contrast(Color a, Color b) {
  final (lighter, darker) = a.computeLuminance() > b.computeLuminance()
      ? (a, b)
      : (b, a);
  return (lighter.computeLuminance() + 0.05) /
      (darker.computeLuminance() + 0.05);
}

void main() {
  group(RequiredUpdateScreen, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _MockAppUpdateBloc appUpdateBloc;

    setUp(() {
      appUpdateBloc = _MockAppUpdateBloc();
      when(() => appUpdateBloc.state).thenReturn(const AppUpdateState());
    });

    /// Mirrors `RequiredUpdateGate`: the screen takes the navigator's place,
    /// so nothing above it offers an Overlay or a Scaffold.
    Widget buildSubject({
      ThemeData? theme,
      Locale locale = const Locale('en'),
      TextScaler textScaler = TextScaler.noScaling,
      bool hasUpdate = true,
    }) => BlocProvider<AppUpdateBloc>.value(
      value: appUpdateBloc,
      child: MaterialApp(
        theme: theme ?? VineTheme.theme,
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SizedBox(),
        builder: (context, _) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: RequiredUpdateScreen(hasUpdate: hasUpdate),
        ),
      ),
    );

    group('renders', () {
      testWidgets('what happened, the update and support, and nothing else', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());

        expect(find.text(l10n.requiredUpdateTitle), findsOneWidget);
        expect(find.text(l10n.requiredUpdateBody), findsOneWidget);
        expect(
          tester
              .widgetList<DivineButton>(find.byType(DivineButton))
              .map((button) => button.label),
          equals([l10n.updateAction, l10n.authContactSupport]),
        );
      });

      testWidgets('that there is no update for this device', (tester) async {
        await tester.pumpWidget(buildSubject(hasUpdate: false));

        expect(find.text(l10n.requiredUpdateUnavailableTitle), findsOneWidget);
        expect(find.text(l10n.requiredUpdateUnavailableBody), findsOneWidget);
        expect(find.text(l10n.requiredUpdateTitle), findsNothing);
        expect(find.text(l10n.requiredUpdateBody), findsNothing);
      });

      testWidgets('in the language of the app', (tester) async {
        await tester.pumpWidget(buildSubject(locale: const Locale('de')));

        final german = lookupAppLocalizations(const Locale('de'));
        expect(find.text(german.requiredUpdateTitle), findsOneWidget);
        expect(find.text(l10n.requiredUpdateTitle), findsNothing);
      });

      testWidgets('a heading and buttons to a screen reader', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(buildSubject());

        expect(
          tester.getSemantics(find.text(l10n.requiredUpdateTitle)),
          isSemantics(label: l10n.requiredUpdateTitle, isHeader: true),
        );
        for (final label in [l10n.updateAction, l10n.authContactSupport]) {
          expect(
            tester.getSemantics(find.bySemanticsLabel(label)),
            isSemantics(label: label, isButton: true, hasTapAction: true),
          );
        }
        semantics.dispose();
      });

      for (final (name, theme) in [
        ('dark', VineTheme.theme),
        ('light', VineTheme.lightTheme),
      ]) {
        testWidgets('readable and reachable controls in $name', (tester) async {
          await tester.pumpWidget(buildSubject(theme: theme));

          final link = find.text(l10n.authContactSupport);
          await expectMeetsAccessibilityGuidelines(
            tester,
            guidelines: [
              ...divineSemanticsGuidelines,
              CustomMinimumContrastGuideline(
                finder: find.byWidgetPredicate(
                  (widget) =>
                      widget is Text && widget.data != l10n.authContactSupport,
                ),
              ),
            ],
          );
          // The guideline takes the most frequent color for the text color,
          // and in the link that can be its thick underline.
          expect(
            _contrast(
              tester.widget<Text>(link).style!.color!,
              tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor!,
            ),
            greaterThanOrEqualTo(4.5),
          );
        });
      }

      testWidgets('every control on a small phone with huge text', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          buildSubject(textScaler: const TextScaler.linear(3)),
        );
        expect(tester.takeException(), isNull);

        final update = find.text(l10n.updateAction);
        await scrollUntilTappable(tester, update, 100);
        await tester.tap(update);

        verify(
          () => appUpdateBloc.add(const AppUpdateStartRequested()),
        ).called(1);
      });
    });

    group('interactions', () {
      testWidgets('starts the update', (tester) async {
        await tester.pumpWidget(buildSubject());

        await tester.tap(find.text(l10n.updateAction));

        verify(
          () => appUpdateBloc.add(const AppUpdateStartRequested()),
        ).called(1);
      });
    });
  });
}
