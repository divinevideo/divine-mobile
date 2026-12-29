// ABOUTME: Tests for NewCommentsPill widget
// ABOUTME: Verifies rendering, tap behavior, and styling

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/comments/widgets/new_comments_pill.dart';

import '../../../helpers/test_provider_overrides.dart';

void main() {
  group(NewCommentsPill, () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    Widget buildSubject({
      required int count,
      VoidCallback? onTap,
      Locale? locale,
    }) {
      return MaterialApp(
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NewCommentsPill(count: count, onTap: onTap ?? () {}),
        ),
      );
    }

    testWidgets('renders count and "new" text', (tester) async {
      await tester.pumpWidget(buildSubject(count: 3));

      expect(find.text(l10n.commentsNewCount(3)), findsOneWidget);
    });

    testWidgets("renders in the app's language", (tester) async {
      const german = Locale('de');
      await tester.pumpWidget(buildSubject(count: 3, locale: german));

      expect(
        find.text(lookupAppLocalizations(german).commentsNewCount(3)),
        findsOneWidget,
      );
      expect(find.text(l10n.commentsNewCount(3)), findsNothing);
    });

    testWidgets('is announced as a button apart from the title beside it', (
      tester,
    ) async {
      await tester.pumpWidget(
        testMaterialApp(
          home: Semantics(
            container: true,
            child: Row(
              children: [
                Text(l10n.commentsHeaderCount(7)),
                NewCommentsPill(count: 3, onTap: () {}),
              ],
            ),
          ),
        ),
      );

      final label = l10n.commentsNewCount(3);
      expect(
        tester.getSemantics(find.text(label)),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    });

    testWidgets('renders different count values', (tester) async {
      await tester.pumpWidget(buildSubject(count: 12));

      expect(find.text(l10n.commentsNewCount(12)), findsOneWidget);
    });

    testWidgets('calls onTap when tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        buildSubject(count: 1, onTap: () => tapped = true),
      );

      await tester.tap(find.byType(NewCommentsPill));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
    });

    testWidgets('uses vineGreen background color', (tester) async {
      await tester.pumpWidget(buildSubject(count: 5));

      final container = tester.widget<Container>(find.byType(Container));
      final decoration = container.decoration! as BoxDecoration;

      expect(decoration.color, equals(VineTheme.vineGreen));
    });

    testWidgets('has capsule-shaped border radius', (tester) async {
      await tester.pumpWidget(buildSubject(count: 1));

      final container = tester.widget<Container>(find.byType(Container));
      final decoration = container.decoration! as BoxDecoration;

      expect(decoration.borderRadius, equals(BorderRadius.circular(12)));
    });
  });
}
