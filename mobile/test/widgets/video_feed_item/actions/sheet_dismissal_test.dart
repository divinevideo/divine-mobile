// ABOUTME: Tests for dismissing a bottom sheet and presenting a follow-up.
// ABOUTME: Runs against a real VineBottomSheet opened on a real navigator.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/widgets/video_feed_item/actions/sheet_dismissal.dart';

import '../../../helpers/test_provider_overrides.dart';

class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.onPresent});

  final Future<void> Function(BuildContext sheetContext) onPresent;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => onPresent(context),
      child: const Text('present'),
    );
  }
}

void main() {
  group('presentAfterSheetDismiss', () {
    testWidgets('closes the sheet, then runs the presenter on a live host', (
      tester,
    ) async {
      var presenterCalls = 0;
      BuildContext? host;
      late BuildContext opener;

      await tester.pumpWidget(
        testMaterialApp(
          home: Builder(
            builder: (context) {
              opener = context;
              return const SizedBox();
            },
          ),
        ),
      );

      unawaited(
        VineBottomSheet.show<void>(
          context: opener,
          body: _SheetBody(
            onPresent: (sheetContext) => presentAfterSheetDismiss<void>(
              sheetContext,
              (hostContext) async {
                presenterCalls++;
                host = hostContext;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('present'), findsOneWidget);

      await tester.tap(find.text('present'));
      await tester.pumpAndSettle();

      expect(find.text('present'), findsNothing);
      expect(presenterCalls, equals(1));
      // The root navigator's context, which outlives the sheet; the sheet's
      // own context is still mounted here, so a mounted check alone would not
      // tell the two apart.
      expect(host, same(Navigator.of(opener, rootNavigator: true).context));
    });

    testWidgets('presents nothing once the sheet is already gone', (
      tester,
    ) async {
      var presenterCalls = 0;
      late BuildContext opener;
      late BuildContext sheetContext;

      await tester.pumpWidget(
        testMaterialApp(
          home: Builder(
            builder: (context) {
              opener = context;
              return const SizedBox();
            },
          ),
        ),
      );
      unawaited(
        VineBottomSheet.show<void>(
          context: opener,
          body: Builder(
            builder: (context) {
              sheetContext = context;
              return const Text('sheet');
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      Navigator.of(sheetContext).pop();
      await tester.pumpAndSettle();
      expect(sheetContext.mounted, isFalse);

      await presentAfterSheetDismiss<void>(sheetContext, (_) async {
        presenterCalls++;
      });

      expect(presenterCalls, equals(0));
      expect(tester.takeException(), isNull);
    });
  });

  group('isInPopupRoute', () {
    testWidgets('is false on a page and true in a sheet over it', (
      tester,
    ) async {
      late BuildContext page;
      late BuildContext sheet;
      await tester.pumpWidget(
        testMaterialApp(
          home: Builder(
            builder: (context) {
              page = context;
              return const SizedBox();
            },
          ),
        ),
      );
      unawaited(
        VineBottomSheet.show<void>(
          context: page,
          body: Builder(
            builder: (context) {
              sheet = context;
              return const Text('sheet');
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(isInPopupRoute(page), isFalse);
      expect(isInPopupRoute(sheet), isTrue);
    });
  });

  group('navigateFromSheetOrPage', () {
    testWidgets('navigates at once from a page, without waiting for a frame '
        'and without closing the page', (tester) async {
      BuildContext? host;
      late BuildContext page;
      await tester.pumpWidget(
        testMaterialApp(
          home: Builder(
            builder: (context) {
              page = context;
              return const Text('page');
            },
          ),
        ),
      );

      navigateFromSheetOrPage(page, (hostContext) => host = hostContext);

      // No pump: a page schedules no frame for the navigation to wait on.
      expect(host, same(Navigator.of(page, rootNavigator: true).context));
      await tester.pumpAndSettle();
      expect(find.text('page'), findsOneWidget);
    });

    testWidgets('closes the sheet first, then navigates on the next frame', (
      tester,
    ) async {
      BuildContext? host;
      late BuildContext opener;
      late BuildContext sheet;
      await tester.pumpWidget(
        testMaterialApp(
          home: Builder(
            builder: (context) {
              opener = context;
              return const SizedBox();
            },
          ),
        ),
      );
      unawaited(
        VineBottomSheet.show<void>(
          context: opener,
          body: Builder(
            builder: (context) {
              sheet = context;
              return const Text('sheet');
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('sheet'), findsOneWidget);

      navigateFromSheetOrPage(sheet, (hostContext) => host = hostContext);

      // Not before the pop has settled for a frame.
      expect(host, isNull);
      await tester.pumpAndSettle();
      expect(host, same(Navigator.of(opener, rootNavigator: true).context));
      expect(find.text('sheet'), findsNothing);
    });
  });

  group('presentFromSheetOrPage', () {
    testWidgets('presents straight away from a page, closing nothing', (
      tester,
    ) async {
      BuildContext? host;
      late BuildContext page;
      await tester.pumpWidget(
        testMaterialApp(
          home: Builder(
            builder: (context) {
              page = context;
              return const Text('page');
            },
          ),
        ),
      );

      await presentFromSheetOrPage<void>(page, (hostContext) async {
        host = hostContext;
      });
      await tester.pumpAndSettle();

      expect(host, same(Navigator.of(page, rootNavigator: true).context));
      expect(find.text('page'), findsOneWidget);
    });

    testWidgets('closes the sheet first when it is in one', (tester) async {
      var presenterCalls = 0;
      late BuildContext opener;
      await tester.pumpWidget(
        testMaterialApp(
          home: Builder(
            builder: (context) {
              opener = context;
              return const SizedBox();
            },
          ),
        ),
      );
      unawaited(
        VineBottomSheet.show<void>(
          context: opener,
          body: _SheetBody(
            onPresent: (sheetContext) => presentFromSheetOrPage<void>(
              sheetContext,
              (_) async => presenterCalls++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('present'));
      await tester.pumpAndSettle();

      expect(find.text('present'), findsNothing);
      expect(presenterCalls, equals(1));
    });
  });
}
