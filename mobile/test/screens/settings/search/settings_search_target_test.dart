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
    group('reveal', () {
      Future<Rect> pumpBelowViewport(
        WidgetTester tester, {
        required String setting,
        ValueChanged<bool>? onChanged,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SettingsSearchDestination(
                setting: setting,
                child: SettingsSearchList(
                  children: [
                    const SizedBox(height: 1600),
                    SettingsSearchTarget(
                      id: 'target',
                      child: DivineSwitchTile(
                        title: lookupAppLocalizations(
                          const Locale('en'),
                        ).generalSettingsHoldToRecord,
                        value: false,
                        onChanged: onChanged ?? (_) {},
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
        return tester.getRect(find.byType(DivineSwitchTile));
      }

      testWidgets('scrolls the requested control into view', (tester) async {
        var activated = false;
        final target = await pumpBelowViewport(
          tester,
          setting: 'target',
          onChanged: (_) => activated = true,
        );
        final viewport = tester.getRect(find.byType(Scaffold));

        expect(target.top, greaterThanOrEqualTo(viewport.top));
        expect(target.bottom, lessThanOrEqualTo(viewport.bottom));
        expect(activated, isFalse);
      });

      testWidgets('leaves the page at the top for another setting', (
        tester,
      ) async {
        final target = await pumpBelowViewport(tester, setting: 'other');
        final viewport = tester.getRect(find.byType(Scaffold));

        expect(target.top, greaterThan(viewport.bottom));
      });
    });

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

      group('when a sibling target comes and goes', () {
        Widget page({required bool showSibling, bool reduceMotion = true}) =>
            MaterialApp(
              theme: VineTheme.theme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: reduceMotion),
                child: Scaffold(
                  body: SettingsSearchDestination(
                    setting: 'revealed',
                    child: SettingsSearchList(
                      children: [
                        if (showSibling)
                          SettingsSearchTarget(
                            id: 'sibling',
                            child: const SizedBox(height: 64),
                          ),
                        SettingsSearchTarget(
                          id: 'revealed',
                          child: const SizedBox(height: 64),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );

        double alphaOf(WidgetTester tester, String id) {
          final target = find.byWidgetPredicate(
            (widget) => widget is SettingsSearchTarget && widget.id == id,
          );
          final tint = tester.widget<DecoratedBox>(
            find
                .descendant(of: target, matching: find.byType(DecoratedBox))
                .first,
          );
          return (tint.decoration as BoxDecoration).color!.a;
        }

        testWidgets('keeps the tint on the revealed control when one is '
            'inserted above it', (tester) async {
          await tester.pumpWidget(page(showSibling: false));
          await tester.pump();
          expect(alphaOf(tester, 'revealed'), greaterThan(0));

          await tester.pumpWidget(page(showSibling: true));
          await tester.pump();

          expect(alphaOf(tester, 'sibling'), 0);
          expect(alphaOf(tester, 'revealed'), greaterThan(0));
        });

        testWidgets('keeps the tint on the revealed control when the one '
            'above it is removed', (tester) async {
          await tester.pumpWidget(page(showSibling: true));
          await tester.pump();
          expect(alphaOf(tester, 'revealed'), greaterThan(0));
          expect(alphaOf(tester, 'sibling'), 0);

          await tester.pumpWidget(page(showSibling: false));
          await tester.pump();

          expect(alphaOf(tester, 'revealed'), greaterThan(0));
        });

        testWidgets('does not replay a finished highlight on insertion', (
          tester,
        ) async {
          await tester.pumpWidget(
            page(showSibling: false, reduceMotion: false),
          );
          await tester.pumpAndSettle();
          expect(alphaOf(tester, 'revealed'), 0);

          await tester.pumpWidget(page(showSibling: true, reduceMotion: false));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          expect(tester.hasRunningAnimations, isFalse);
          expect(alphaOf(tester, 'revealed'), 0);
        });
      });

      testWidgets('drops the tint while the slot shows another control', (
        tester,
      ) async {
        Widget page({required bool highlighted}) => MaterialApp(
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: SettingsSearchDestination(
                setting: 'target',
                child: SettingsSearchList(
                  children: [
                    SettingsSearchTarget(
                      id: 'target',
                      highlighted: highlighted,
                      child: const SizedBox(height: 64),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pumpWidget(page(highlighted: true));
        await tester.pump();
        expect(_tintAlpha(tester), greaterThan(0));

        await tester.pumpWidget(page(highlighted: false));
        expect(_tintAlpha(tester), 0);

        await tester.pumpWidget(page(highlighted: true));
        await tester.pump();
        expect(_tintAlpha(tester), 0);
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
  group(SettingsSearchList, () {
    testWidgets('keeps the safe-area padding of a plain list', (tester) async {
      Future<double> scrollExtent(String? setting) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(800, 600),
                padding: EdgeInsets.only(bottom: 34),
              ),
              child: SettingsSearchDestination(
                setting: setting,
                child: const SettingsSearchList(
                  children: [SizedBox(height: 1000)],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position
            .maxScrollExtent;
      }

      final plain = await scrollExtent(null);
      expect(plain, greaterThan(400));
      expect(await scrollExtent('target'), plain);
    });
  });
}
