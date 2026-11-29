import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';

Widget _destination(
  String? setting,
  Widget child, {
  Key? boundaryKey,
  bool reduceMotion = false,
}) => MaterialApp(
  theme: VineTheme.theme,
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Scaffold(
      body: RepaintBoundary(
        key: boundaryKey,
        child: SettingsSearchDestination(
          setting: setting,
          child: SettingsSearchList(
            children: [SettingsSearchTarget(id: 'target', child: child)],
          ),
        ),
      ),
    ),
  ),
);

Future<List<int>> _pixelAt(
  WidgetTester tester,
  GlobalKey key,
  Offset at,
) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = (await tester.runAsync(boundary.toImage))!;
  final bytes = (await tester.runAsync(image.toByteData))!;
  final local = boundary.globalToLocal(at);
  final offset = (local.dy.round() * image.width + local.dx.round()) * 4;
  return [
    bytes.getUint8(offset),
    bytes.getUint8(offset + 1),
    bytes.getUint8(offset + 2),
  ];
}

double _tintAlpha(WidgetTester tester) {
  final tint = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(SettingsSearchTarget),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return (tint.decoration as BoxDecoration).color!.a;
}

void main() {
  group(SettingsSearchTarget, () {
    testWidgets(
      'reveals a below-viewport control without invoking its callback',
      (tester) async {
        var activated = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SettingsSearchDestination(
                setting: 'target',
                child: SettingsSearchList(
                  children: [
                    const SizedBox(height: 1600),
                    SettingsSearchTarget(
                      id: 'target',
                      child: DivineSwitchTile(
                        title: lookupAppLocalizations(const Locale('en'))
                            .generalSettingsHoldToRecord,
                        value: false,
                        onChanged: (_) => activated = true,
                      ),
                    ),
                    const SizedBox(height: 800),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final target = find.byType(DivineSwitchTile);
        expect(tester.getRect(target).top, greaterThanOrEqualTo(0));
        expect(
          tester.getRect(target).bottom,
          lessThanOrEqualTo(tester.view.physicalSize.height),
        );
        expect(activated, isFalse);
      },
    );
    group('highlight', () {
      testWidgets('shows over an opaque card', (tester) async {
        final key = GlobalKey();
        Widget card() => const Card(
          margin: EdgeInsets.zero,
          child: SizedBox(height: 64, width: double.infinity),
        );

        await tester.pumpWidget(
          _destination(null, card(), boundaryKey: key, reduceMotion: true),
        );
        await tester.pumpAndSettle();
        final centre = tester.getCenter(find.byType(Card));
        final plain = await _pixelAt(tester, key, centre);

        await tester.pumpWidget(
          _destination(
            'target',
            card(),
            boundaryKey: key,
            reduceMotion: true,
          ),
        );
        await tester.pumpAndSettle();
        final highlighted = await _pixelAt(tester, key, centre);

        expect(highlighted, isNot(equals(plain)));
      });

      testWidgets('fades out after it is revealed', (tester) async {
        await tester.pumpWidget(
          _destination('target', const SizedBox(height: 64)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(_tintAlpha(tester), greaterThan(0));

        await tester.pumpAndSettle();
        expect(_tintAlpha(tester), 0);
      });

      testWidgets('stays still under reduced motion', (tester) async {
        await tester.pumpWidget(
          _destination(
            'target',
            const SizedBox(height: 64),
            reduceMotion: true,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(tester.hasRunningAnimations, isFalse);
        expect(_tintAlpha(tester), greaterThan(0));
      });

      testWidgets('leaves other targets plain', (tester) async {
        await tester.pumpWidget(
          _destination('other', const SizedBox(height: 64)),
        );
        await tester.pumpAndSettle();

        expect(_tintAlpha(tester), 0);
      });
    });
  });
}
