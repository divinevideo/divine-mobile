// ABOUTME: Exact focus in the reverse lazy conversation timeline.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/notifications/routing/dm_message_visibility.dart';
import 'package:openvine/screens/inbox/conversation/widgets/conversation_focus_list.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_send_flight.dart';
import 'package:openvine/screens/inbox/conversation/widgets/message_bubble.dart';
import 'package:openvine/screens/inbox/dm_display_text.dart';

void main() {
  group('conversation focus', () {
    testWidgets('a message stays expanded when its focus highlight ends', (
      tester,
    ) async {
      const id = 'target';
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ConversationFocusList(
              messageId: id,
              itemCount: 1,
              findChildIndexCallback: (_) => 0,
              onUnavailable: () {},
              highlightColor: Colors.amber,
              itemBuilder: (_, _) => MessageBubble(
                key: const ValueKey(id),
                message: '${'a' * dmInitialDisplayCodeUnits}hidden suffix',
                timestamp: '2:30 PM',
                isSent: false,
              ),
            ),
          ),
        ),
      );
      final l10n = AppLocalizations.of(
        tester.element(find.byType(MessageBubble)),
      );
      await tester.ensureVisible(find.text(l10n.profileShowMore));
      await tester.tap(find.text(l10n.profileShowMore));
      await tester.pump();
      expect(find.textContaining('hidden suffix'), findsOneWidget);
      expect(find.byKey(ConversationFocusList.highlightKey), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));

      expect(find.byKey(ConversationFocusList.highlightKey), findsNothing);
      expect(find.textContaining('hidden suffix'), findsOneWidget);
    });

    testWidgets('opens a distant mixed-height row and holds it on insertion', (
      tester,
    ) async {
      final ids = List.generate(245, (i) => 'message-$i');
      late StateSetter update;
      var unavailable = 0;
      const target = 'message-241';
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => StatefulBuilder(
                      builder: (context, rebuild) {
                        update = rebuild;
                        return Scaffold(
                          body: ConversationFocusList(
                            messageId: target,
                            owner: 'owner',
                            conversation: 'room',
                            itemCount: ids.length,
                            findChildIndexCallback: (key) {
                              final index = ids.indexOf(
                                (key as ValueKey<String>).value,
                              );
                              return index == -1 ? null : index;
                            },
                            onUnavailable: () => unavailable++,
                            highlightColor: Colors.amber,
                            itemBuilder: (_, i) => SizedBox(
                              key: ValueKey(ids[i]),
                              height: 32.0 + (i % 7) * 20,
                              child: Text(ids[i]),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                child: const Text('Open room'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open room'));
      await tester.pumpAndSettle();
      expect(find.text(target).hitTestable(), findsOneWidget);
      expect(find.text('message-50'), findsNothing);
      expect(DmMessageVisibility.contains('owner', 'room', target), isTrue);
      expect(DmMessageVisibility.contains('other', 'room', target), isFalse);
      expect(
        DmMessageVisibility.contains('owner', 'room', 'message-50'),
        isFalse,
      );
      expect(find.byKey(ConversationFocusList.highlightKey), findsOneWidget);
      update(() => ids.insert(0, 'newer'));
      await tester.pump();
      expect(find.text(target).hitTestable(), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.byKey(ConversationFocusList.highlightKey), findsNothing);
      update(() => ids.remove(target));
      await tester.pumpAndSettle();
      expect(unavailable, 1);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Open room'), findsOneWidget);
    });

    group('after a send', () {
      final scopeKey = GlobalKey<DmSendFlightScopeState>();
      final ids = List.generate(60, (i) => 'message-$i');

      Future<void> pumpThread(WidgetTester tester, {String? messageId}) =>
          tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MediaQuery(
                data: const MediaQueryData(size: Size(800, 600)),
                child: DmSendFlightScope(
                  key: scopeKey,
                  child: Scaffold(
                    body: ConversationFocusList(
                      messageId: messageId,
                      itemCount: ids.length,
                      findChildIndexCallback: (key) {
                        final index = ids.indexOf(
                          (key as ValueKey<String>).value,
                        );
                        return index == -1 ? null : index;
                      },
                      onUnavailable: () {},
                      highlightColor: Colors.amber,
                      itemBuilder: (_, i) => SizedBox(
                        key: ValueKey(ids[i]),
                        height: 50,
                        child: Text(ids[i]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );

      ScrollPosition positionOf(WidgetTester tester) =>
          tester.state<ScrollableState>(find.byType(Scrollable)).position;

      void send() =>
          scopeKey.currentState!.launch(key: DmSendFlightKeys.message('hi'));

      testWidgets('jumps back to the newest message at once', (tester) async {
        await pumpThread(tester);
        positionOf(tester).jumpTo(300);
        await tester.pump();

        send();
        await tester.pump();

        expect(positionOf(tester).pixels, equals(0));
        expect(find.text('message-0').hitTestable(), findsOneWidget);
      });

      testWidgets('lets go of a focused message for the newest one', (
        tester,
      ) async {
        await pumpThread(tester, messageId: 'message-40');
        expect(find.text('message-0').hitTestable(), findsNothing);

        send();
        await tester.pump();

        expect(find.byKey(ConversationFocusList.highlightKey), findsNothing);
        expect(find.text('message-0').hitTestable(), findsOneWidget);
      });
    });
  });
}
