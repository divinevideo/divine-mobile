import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/screens/inbox/conversation/widgets/retracting_message.dart';

const _rowKey = Key('row');

void main() {
  group(RetractingMessage, () {
    var taps = 0;

    setUp(() => taps = 0);

    Widget buildSubject({
      required bool visible,
      bool disableAnimations = false,
    }) {
      return MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topCenter,
            child: RetractingMessage(
              visible: visible,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
                child: const SizedBox(key: _rowKey, width: 200, height: 60),
              ),
            ),
          ),
        ),
      );
    }

    double heightOf(WidgetTester tester) =>
        tester.getSize(find.byType(RetractingMessage)).height;

    group('renders', () {
      testWidgets('shows the message while visible', (tester) async {
        await tester.pumpWidget(buildSubject(visible: true));

        expect(find.byKey(_rowKey), findsOneWidget);
        expect(heightOf(tester), equals(60));
      });

      testWidgets('takes no space when first built hidden', (tester) async {
        await tester.pumpWidget(buildSubject(visible: false));

        expect(find.byKey(_rowKey), findsNothing);
        expect(heightOf(tester), equals(0));
      });
    });

    group('folding away', () {
      testWidgets('shrinks the message and then removes it', (tester) async {
        await tester.pumpWidget(buildSubject(visible: true));

        await tester.pumpWidget(buildSubject(visible: false));
        await tester.pump(RetractingMessage.duration ~/ 2);

        expect(find.byKey(_rowKey), findsOneWidget);
        expect(heightOf(tester), allOf(greaterThan(0), lessThan(60)));

        await tester.pumpAndSettle();

        expect(find.byKey(_rowKey), findsNothing);
        expect(heightOf(tester), equals(0));
      });

      testWidgets('ignores taps while it folds away', (tester) async {
        await tester.pumpWidget(buildSubject(visible: true));
        await tester.pumpWidget(buildSubject(visible: false));
        await tester.pump(const Duration(milliseconds: 10));

        await tester.tap(find.byKey(_rowKey), warnIfMissed: false);

        expect(taps, equals(0));
      });

      testWidgets('is gone at once under reduced motion', (tester) async {
        await tester.pumpWidget(
          buildSubject(visible: true, disableAnimations: true),
        );

        await tester.pumpWidget(
          buildSubject(visible: false, disableAnimations: true),
        );

        expect(find.byKey(_rowKey), findsNothing);
        expect(heightOf(tester), equals(0));
      });
    });

    group('opening again', () {
      testWidgets('brings a folded message back', (tester) async {
        await tester.pumpWidget(buildSubject(visible: false));

        await tester.pumpWidget(buildSubject(visible: true));
        await tester.pump(RetractingMessage.duration ~/ 2);

        expect(find.byKey(_rowKey), findsOneWidget);
        expect(heightOf(tester), allOf(greaterThan(0), lessThan(60)));

        await tester.pumpAndSettle();

        expect(heightOf(tester), equals(60));
        await tester.tap(find.byKey(_rowKey));
        expect(taps, equals(1));
      });

      testWidgets('turns back midway when it is shown again', (tester) async {
        await tester.pumpWidget(buildSubject(visible: true));
        await tester.pumpWidget(buildSubject(visible: false));
        await tester.pump(RetractingMessage.duration ~/ 2);

        await tester.pumpWidget(buildSubject(visible: true));
        await tester.pumpAndSettle();

        expect(find.byKey(_rowKey), findsOneWidget);
        expect(heightOf(tester), equals(60));
      });

      testWidgets('is back at once under reduced motion', (tester) async {
        await tester.pumpWidget(
          buildSubject(visible: false, disableAnimations: true),
        );

        await tester.pumpWidget(
          buildSubject(visible: true, disableAnimations: true),
        );

        expect(heightOf(tester), equals(60));
      });
    });
  });
}
