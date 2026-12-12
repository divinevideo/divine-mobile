import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_leaving_messages.dart';

const double _rowHeight = 50;

DmMessage _message(String id, int createdAt) => DmMessage(
  id: id,
  conversationId: 'conversation',
  senderPubkey: 'sender',
  content: id,
  createdAt: createdAt,
  giftWrapId: 'wrap-$id',
);

final DmMessage _newest = _message('newest', 3);
final DmMessage _middle = _message('middle', 2);
final DmMessage _oldest = _message('oldest', 1);

Widget _thread(List<DmMessage> messages, {bool reduceMotion = false}) =>
    MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: DmLeavingMessages(
          messages: messages,
          builder: (_, messages, leaving) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final message in messages)
                DmLeavingRow(
                  key: ValueKey(message.id),
                  leaving: leaving[message.id],
                  child: GestureDetector(
                    onTap: () {},
                    child: SizedBox(
                      height: _rowHeight,
                      child: Text(message.content),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

double _heightOf(WidgetTester tester, String id) =>
    tester.getSize(find.byKey(ValueKey(id))).height;

void main() {
  group(DmLeavingMessages, () {
    testWidgets('folds a removed message away where it was', (tester) async {
      await tester.pumpWidget(_thread([_newest, _middle, _oldest]));

      await tester.pumpWidget(_thread([_newest, _oldest]));
      await tester.pump(DmLeavingMessages.duration ~/ 2);

      expect(_heightOf(tester, 'middle'), inExclusiveRange(0, _rowHeight));
      expect(
        tester.getTopLeft(find.text('middle')).dy,
        greaterThan(tester.getTopLeft(find.text('newest')).dy),
      );
      expect(
        tester.getTopLeft(find.text('middle')).dy,
        lessThan(tester.getTopLeft(find.text('oldest')).dy),
      );

      await tester.pumpAndSettle();
      expect(find.text('middle'), findsNothing);
      expect(_heightOf(tester, 'oldest'), equals(_rowHeight));
    });

    testWidgets('keeps a message that comes back before it is gone', (
      tester,
    ) async {
      await tester.pumpWidget(_thread([_newest, _middle, _oldest]));
      await tester.pumpWidget(_thread([_newest, _oldest]));
      await tester.pump(DmLeavingMessages.duration ~/ 3);

      await tester.pumpWidget(_thread([_newest, _middle, _oldest]));
      await tester.pumpAndSettle();

      expect(_heightOf(tester, 'middle'), equals(_rowHeight));
    });

    testWidgets('takes no taps on a message on its way out', (tester) async {
      await tester.pumpWidget(_thread([_newest, _middle, _oldest]));
      await tester.pumpWidget(_thread([_newest, _oldest]));
      await tester.pump();

      expect(
        tester
            .widget<IgnorePointer>(
              find
                  .ancestor(
                    of: find.text('middle'),
                    matching: find.byType(IgnorePointer),
                  )
                  .first,
            )
            .ignoring,
        isTrue,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('lets many go at once', (tester) async {
      final many = [
        for (var i = 0; i <= DmLeavingMessages.maxLeaving; i++)
          _message('gone $i', 10 + i),
      ];
      await tester.pumpWidget(_thread([...many, _oldest]));

      await tester.pumpWidget(_thread([_oldest]));

      expect(find.textContaining('gone'), findsNothing);
    });

    testWidgets('lets a message go at once when motion is reduced', (
      tester,
    ) async {
      await tester.pumpWidget(
        _thread([_newest, _middle, _oldest], reduceMotion: true),
      );

      await tester.pumpWidget(_thread([_newest, _oldest], reduceMotion: true));

      expect(find.text('middle'), findsNothing);
    });
  });

  group(DmLeavingRow, () {
    testWidgets('lays a row that stays out as without it', (tester) async {
      await tester.pumpWidget(_thread([_newest]));

      expect(_heightOf(tester, 'newest'), equals(_rowHeight));
      expect(
        tester
            .widget<IgnorePointer>(
              find
                  .ancestor(
                    of: find.text('newest'),
                    matching: find.byType(IgnorePointer),
                  )
                  .first,
            )
            .ignoring,
        isFalse,
      );
    });
  });
}
