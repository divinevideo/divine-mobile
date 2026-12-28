// ABOUTME: Widget tests for MessageInputBar.
// ABOUTME: Tests the field, the row of actions and the send button at its
// ABOUTME: end, send/clear interactions, the markdown formatting items
// ABOUTME: in the text-selection context menu, and the emoji panel that
// ABOUTME: takes the keyboard's place.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/composer_emoji_panel.dart';
import 'package:openvine/screens/inbox/conversation/widgets/message_input_bar.dart';
import 'package:pro_image_editor/emoji_picker.dart' show EmojiPickerUtils;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Finder findSendButton(AppLocalizations l10n) =>
      find.bySemanticsLabel(l10n.dmMessageSendLabel);

  group(MessageInputBar, () {
    Future<void> pumpBar(
      WidgetTester tester,
      MessageInputBar bar, {
      bool disableAnimations = false,
    }) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: disableAnimations),
            child: Scaffold(
              body: Column(
                children: [
                  const Expanded(child: SizedBox.expand()),
                  bar,
                ],
              ),
            ),
          ),
        ),
      ),
    );

    Finder sendButton() => find.bySemanticsIdentifier('dm_message_send_button');

    bool sendEnabled(WidgetTester tester) =>
        tester
            .widget<DivineIconButton>(find.byType(DivineIconButton))
            .onPressed !=
        null;

    group('renders', () {
      testWidgets('renders $TextField with hint text', (tester) async {
        await pumpBar(tester, MessageInputBar(onSend: (_) {}));

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.byType(TextField), findsOneWidget);
        expect(find.text(l10n.dmMessageInputHint), findsOneWidget);
      });

      testWidgets('shows only the field while it is idle', (tester) async {
        await pumpBar(tester, MessageInputBar(onSend: (_) {}));

        expect(sendButton(), findsNothing);
      });

      testWidgets('shows the row of actions and send once the field has '
          'focus', (tester) async {
        await pumpBar(
          tester,
          MessageInputBar(
            onSend: (_) {},
            actions: [
              MessageInputButtonAction(
                icon: DivineIconName.image,
                semanticLabel: 'Gallery',
                semanticIdentifier: 'gallery',
                onPressed: () {},
              ),
            ],
          ),
        );

        await tester.showKeyboard(find.byType(TextField));
        await tester.pumpAndSettle();

        expect(sendButton(), findsOneWidget);
        expect(find.bySemanticsIdentifier('gallery'), findsOneWidget);
      });

      testWidgets('opens the row with the keyboard, its buttons one after '
          'another', (tester) async {
        await pumpBar(
          tester,
          MessageInputBar(
            onSend: (_) {},
            actions: [
              for (var i = 0; i < 3; i++)
                MessageInputButtonAction(
                  icon: DivineIconName.image,
                  semanticLabel: 'Action $i',
                  semanticIdentifier: 'action_$i',
                  onPressed: () {},
                ),
            ],
          ),
        );
        final idleHeight = tester.getSize(find.byType(MessageInputBar)).height;

        await tester.showKeyboard(find.byType(TextField));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        final openingHeight = tester
            .getSize(find.byType(MessageInputBar))
            .height;
        double opacityOf(String id) => tester
            .widget<FadeTransition>(
              find
                  .ancestor(
                    of: find.bySemanticsIdentifier(id),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value;
        expect(opacityOf('action_0'), greaterThan(opacityOf('action_2')));

        await tester.pumpAndSettle();
        final openHeight = tester.getSize(find.byType(MessageInputBar)).height;
        expect(openingHeight, greaterThan(idleHeight));
        expect(openingHeight, lessThan(openHeight));
        expect(opacityOf('action_2'), equals(1));
      });

      testWidgets('folds the row away when the empty field is left', (
        tester,
      ) async {
        await pumpBar(
          tester,
          MessageInputBar(
            onSend: (_) {},
            actions: [
              MessageInputButtonAction(
                icon: DivineIconName.image,
                semanticLabel: 'Gallery',
                semanticIdentifier: 'gallery',
                onPressed: () {},
              ),
            ],
          ),
        );
        await tester.showKeyboard(find.byType(TextField));
        await tester.pumpAndSettle();
        expect(find.bySemanticsIdentifier('gallery'), findsOneWidget);

        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();

        expect(find.bySemanticsIdentifier('gallery'), findsNothing);
        expect(sendButton(), findsNothing);
      });

      testWidgets('shows the row at once when motion is reduced', (
        tester,
      ) async {
        await pumpBar(
          tester,
          MessageInputBar(onSend: (_) {}),
          disableAnimations: true,
        );

        await tester.showKeyboard(find.byType(TextField));
        await tester.pump();

        expect(sendButton(), findsOneWidget);
      });

      testWidgets('shows the attachments above the text', (tester) async {
        const attachment = SizedBox(height: 40, child: Text('attached'));
        await pumpBar(
          tester,
          MessageInputBar(
            onSend: (_) {},
            attachments: attachment,
            canSendWithoutText: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getBottomLeft(find.text('attached')).dy,
          lessThanOrEqualTo(tester.getTopLeft(find.byType(TextField)).dy),
        );
        // Something waits to be sent, so the row stays out without focus.
        expect(sendButton(), findsOneWidget);
      });
    });

    group('send button', () {
      testWidgets('stays in place, disabled, until there is something to '
          'send', (tester) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        var sends = 0;
        await pumpBar(
          tester,
          MessageInputBar(onSend: (_) => sends++, controller: controller),
        );
        await tester.showKeyboard(find.byType(TextField));
        await tester.pumpAndSettle();
        final empty = tester.getCenter(sendButton());
        expect(sendEnabled(tester), isFalse);

        await tester.tap(sendButton());
        await tester.pump();
        expect(sends, isZero);

        controller.text = 'Hi';
        await tester.pumpAndSettle();

        expect(sendEnabled(tester), isTrue);
        expect(tester.getCenter(sendButton()), equals(empty));
      });

      testWidgets('sends with an empty field when attachments wait', (
        tester,
      ) async {
        String? sent;
        await pumpBar(
          tester,
          MessageInputBar(
            onSend: (text) => sent = text,
            canSendWithoutText: true,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(sendButton());
        await tester.pump();

        expect(sent, isEmpty);
      });

      testWidgets('is held by a spinner while a send goes out', (
        tester,
      ) async {
        var actionTaps = 0;
        await pumpBar(
          tester,
          MessageInputBar(
            onSend: (_) {},
            canSendWithoutText: true,
            sending: true,
            actions: [
              MessageInputButtonAction(
                icon: DivineIconName.image,
                semanticLabel: 'Gallery',
                semanticIdentifier: 'gallery',
                onPressed: () => actionTaps++,
              ),
            ],
          ),
        );
        await tester.pump();

        expect(sendButton(), findsNothing);
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        await tester.tap(find.bySemanticsIdentifier('gallery'));
        expect(actionTaps, isZero);
      });
    });

    group('interactions', () {
      testWidgets('calls onSend with trimmed text when send button is tapped', (
        tester,
      ) async {
        String? sentText;
        await pumpBar(
          tester,
          MessageInputBar(onSend: (text) => sentText = text),
        );

        await tester.enterText(find.byType(TextField), '  Hello  ');
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(findSendButton(l10n));
        await tester.pump();

        expect(sentText, equals('Hello'));
      });

      testWidgets('clears text field after sending', (tester) async {
        await pumpBar(tester, MessageInputBar(onSend: (_) {}));

        await tester.enterText(find.byType(TextField), 'Hello');
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(findSendButton(l10n));
        await tester.pump();

        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.controller!.text, equals(''));
      });

      testWidgets('keeps the text when the caller clears it itself', (
        tester,
      ) async {
        await pumpBar(
          tester,
          MessageInputBar(onSend: (_) {}, clearOnSend: false),
        );

        await tester.enterText(find.byType(TextField), 'Hello');
        await tester.pumpAndSettle();
        await tester.tap(sendButton());
        await tester.pump();

        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.controller!.text, equals('Hello'));
      });

      testWidgets('does not call onSend when text is whitespace only', (
        tester,
      ) async {
        var sendCalled = false;
        await pumpBar(
          tester,
          MessageInputBar(onSend: (_) => sendCalled = true),
        );

        await tester.enterText(find.byType(TextField), '   ');
        await tester.pumpAndSettle();
        await tester.tap(sendButton());
        await tester.pump();

        expect(sendEnabled(tester), isFalse);
        expect(sendCalled, isFalse);
      });

      testWidgets('runs an action when its button is tapped', (tester) async {
        var taps = 0;
        await pumpBar(
          tester,
          MessageInputBar(
            onSend: (_) {},
            actions: [
              MessageInputButtonAction(
                icon: DivineIconName.image,
                semanticLabel: 'Gallery',
                semanticIdentifier: 'gallery',
                onPressed: () => taps++,
              ),
            ],
          ),
        );
        await tester.showKeyboard(find.byType(TextField));
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Gallery'));
        await tester.pump();

        expect(taps, equals(1));
        // A tap in the row leaves the field focused, so the row stays.
        expect(sendButton(), findsOneWidget);
      });

      testWidgets('scrolls the actions on a narrow phone and keeps send in '
          'place', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var lastTapped = 0;
        await pumpBar(
          tester,
          MessageInputBar(
            onSend: (_) {},
            actions: [
              const MessageInputEmojiAction(),
              for (var i = 0; i < 5; i++)
                MessageInputButtonAction(
                  icon: DivineIconName.image,
                  semanticLabel: 'Action $i',
                  semanticIdentifier: 'action_$i',
                  onPressed: i == 4 ? () => lastTapped++ : () {},
                ),
            ],
          ),
        );
        await tester.showKeyboard(find.byType(TextField));
        await tester.pumpAndSettle();

        final last = find.bySemanticsIdentifier('action_4');
        final sendLeft = tester.getTopLeft(sendButton()).dx;
        expect(tester.getSize(last).width, equals(48));
        // The last action sits partly under send until the row scrolls.
        expect(tester.getTopRight(last).dx, greaterThan(sendLeft));

        await tester.drag(
          find.bySemanticsIdentifier('action_0'),
          const Offset(-200, 0),
        );
        await tester.pumpAndSettle();

        expect(tester.getTopLeft(sendButton()).dx, equals(sendLeft));
        expect(
          tester.getTopRight(last).dx,
          lessThanOrEqualTo(sendLeft),
        );
        await tester.tap(last);
        expect(lastTapped, equals(1));
        expect(tester.takeException(), isNull);
      });
    });

    group('emoji panel', () {
      const keyboardHeight = 300.0;
      final l10n = lookupAppLocalizations(const Locale('en'));

      setUp(() {
        // The panel reads its recently used emoji from preferences.
        SharedPreferences.setMockInitialValues({});
      });

      /// Pumps the bar with the field focused, so its row of actions shows.
      Future<TextEditingController> pumpEmojiBar(
        WidgetTester tester, {
        bool showEmojiPicker = true,
        ValueChanged<String>? onChanged,
      }) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        await pumpBar(
          tester,
          MessageInputBar(
            controller: controller,
            actions: [if (showEmojiPicker) const MessageInputEmojiAction()],
            onSend: (_) {},
            onChanged: onChanged,
          ),
        );
        await tester.showKeyboard(find.byType(TextField));
        await tester.pumpAndSettle();
        return controller;
      }

      /// Raises or lowers the software keyboard to [height].
      Future<void> setKeyboard(WidgetTester tester, double height) async {
        tester.view.viewInsets = FakeViewPadding(
          bottom: height * tester.view.devicePixelRatio,
        );
        await tester.pump();
      }

      Finder toggle() => find.bySemanticsIdentifier('dm_emoji_toggle_button');

      bool fieldReadOnly(WidgetTester tester) =>
          tester.widget<TextField>(find.byType(TextField)).readOnly;

      double barTop(WidgetTester tester) =>
          tester.getTopLeft(find.byType(TextField)).dy;

      testWidgets('shows no emoji button unless the caller asks for one', (
        tester,
      ) async {
        await pumpEmojiBar(tester, showEmojiPicker: false);

        expect(toggle(), findsNothing);
      });

      testWidgets(
        'opens the panel in place of the keyboard and keeps the cursor',
        (tester) async {
          await pumpEmojiBar(tester);
          await tester.showKeyboard(find.byType(TextField));
          expect(tester.testTextInput.isVisible, isTrue);

          await tester.tap(find.bySemanticsLabel(l10n.dmComposerShowEmoji));
          await tester.pumpAndSettle();

          expect(find.byType(ComposerEmojiPanel), findsOneWidget);
          expect(fieldReadOnly(tester), isTrue);
          expect(tester.testTextInput.isVisible, isFalse);
          final field = tester.widget<TextField>(find.byType(TextField));
          expect(field.focusNode!.hasFocus, isTrue);
          expect(
            find.bySemanticsLabel(l10n.dmComposerShowKeyboard),
            findsOneWidget,
          );
        },
      );

      testWidgets('picking an emoji types it at the cursor', (tester) async {
        final controller = await pumpEmojiBar(tester);
        controller.value = const TextEditingValue(
          text: 'Hi there',
          selection: TextSelection.collapsed(offset: 2),
        );

        await tester.tap(toggle());
        await tester.pumpAndSettle();
        // Nothing was used recently, so the list starts with the smileys.
        await tester.tap(find.text('😀'));
        await tester.pump();

        expect(controller.text, equals('Hi😀 there'));
        expect(controller.selection.baseOffset, equals('Hi😀'.length));
      });

      group('recent emoji', () {
        Finder inPanel(String emoji) => find.descendant(
          of: find.byType(ComposerEmojiPanel),
          matching: find.text(emoji),
        );

        Future<List<String>> storedRecent() async => [
          for (final entry in await EmojiPickerUtils().getRecentEmojis())
            entry.emoji.emoji,
        ];

        testWidgets('stay as they were while writing', (tester) async {
          await pumpEmojiBar(tester);
          await tester.tap(toggle());
          await tester.pumpAndSettle();

          await tester.tap(find.text('😀'));
          await tester.pumpAndSettle();

          expect(await storedRecent(), isEmpty);
          // Only the smileys show it; there is no recent row yet.
          expect(inPanel('😀'), findsOneWidget);
        });

        testWidgets('take the emoji sent, not one deleted again before', (
          tester,
        ) async {
          final controller = await pumpEmojiBar(tester);
          await tester.tap(toggle());
          await tester.pumpAndSettle();

          await tester.tap(find.text('😀'));
          await tester.pump();
          await tester.tap(find.text('😃'));
          await tester.pump();
          await tester.tap(find.bySemanticsLabel(l10n.commonDelete));
          await tester.pump();
          expect(controller.text, equals('😀'));

          await tester.tap(sendButton());
          await tester.pumpAndSettle();

          expect(await storedRecent(), equals(['😀']));
          // The open panel shows it at once, in the recent row too.
          expect(inPanel('😀'), findsNWidgets(2));
          expect(inPanel('😃'), findsOneWidget);
        });

        testWidgets('open the panel on their tab once there are some, and on '
            'the smileys before', (tester) async {
          // The tabs follow the picker's categories: recent, then smileys.
          const recentTab = 0;
          const smileysTab = 1;
          int selectedTab() => tester
              .widget<TabBar>(
                find.descendant(
                  of: find.byType(ComposerEmojiPanel),
                  matching: find.byType(TabBar),
                ),
              )
              .controller!
              .index;

          await pumpEmojiBar(tester);
          await tester.tap(toggle());
          await tester.pumpAndSettle();
          expect(selectedTab(), equals(smileysTab));

          await tester.tap(find.text('😀'));
          await tester.pump();
          await tester.tap(sendButton());
          await tester.pumpAndSettle();
          expect(await storedRecent(), equals(['😀']));

          await tester.tap(find.bySemanticsLabel(l10n.dmComposerShowKeyboard));
          await tester.pumpAndSettle(const Duration(milliseconds: 500));
          expect(find.byType(ComposerEmojiPanel), findsNothing);
          await tester.tap(toggle());
          await tester.pumpAndSettle();

          expect(selectedTab(), equals(recentTab));
        });
      });

      testWidgets('a category tab scrolls the list to its category', (
        tester,
      ) async {
        await pumpEmojiBar(tester);
        await tester.tap(toggle());
        await tester.pumpAndSettle();
        expect(find.text('🏁'), findsNothing);

        await tester.tap(find.byType(Tab).last);
        // The list ignores its own scroll for 200 ms after a tab jump.
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.text('🏁'), findsOneWidget);
        expect(find.text('😀'), findsNothing);
      });

      group('reports its edits like typing', () {
        testWidgets('a picked emoji', (tester) async {
          final changes = <String>[];
          final controller = await pumpEmojiBar(
            tester,
            onChanged: changes.add,
          );
          controller.value = const TextEditingValue(
            text: 'Hi',
            selection: TextSelection.collapsed(offset: 2),
          );
          await tester.tap(toggle());
          await tester.pumpAndSettle();

          await tester.tap(find.text('😀'));
          await tester.pump();

          expect(changes, ['Hi😀']);
        });

        testWidgets('the delete key', (tester) async {
          final changes = <String>[];
          final controller = await pumpEmojiBar(
            tester,
            onChanged: changes.add,
          );
          controller.value = const TextEditingValue(
            text: 'Hey!',
            selection: TextSelection.collapsed(offset: 4),
          );
          await tester.tap(toggle());
          await tester.pumpAndSettle();

          await tester.tap(find.bySemanticsLabel(l10n.commonDelete));
          await tester.pump();

          expect(changes, ['Hey']);
        });

        testWidgets('holding the delete key', (tester) async {
          final changes = <String>[];
          final controller = await pumpEmojiBar(
            tester,
            onChanged: changes.add,
          );
          controller.value = const TextEditingValue(
            text: 'see you soon',
            selection: TextSelection.collapsed(offset: 12),
          );
          await tester.tap(toggle());
          await tester.pumpAndSettle();

          await tester.longPress(find.bySemanticsLabel(l10n.commonDelete));
          await tester.pump();

          expect(changes, ['see you']);
        });

        testWidgets('nothing when the delete key finds nothing to delete', (
          tester,
        ) async {
          final changes = <String>[];
          await pumpEmojiBar(tester, onChanged: changes.add);
          await tester.tap(toggle());
          await tester.pumpAndSettle();

          await tester.tap(find.bySemanticsLabel(l10n.commonDelete));
          await tester.pump();

          expect(changes, isEmpty);
        });
      });

      testWidgets('closes when a new focus node takes over without focus', (
        tester,
      ) async {
        final first = FocusNode();
        final second = FocusNode();
        addTearDown(first.dispose);
        addTearDown(second.dispose);
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        MessageInputBar bar(FocusNode node) => MessageInputBar(
          controller: controller,
          focusNode: node,
          actions: const [MessageInputEmojiAction()],
          onSend: (_) {},
        );
        await pumpBar(tester, bar(first));
        await tester.showKeyboard(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.tap(toggle());
        await tester.pumpAndSettle();
        expect(find.byType(ComposerEmojiPanel), findsOneWidget);

        await pumpBar(tester, bar(second));
        await tester.pumpAndSettle();

        expect(second.hasFocus, isFalse);
        expect(find.byType(ComposerEmojiPanel), findsNothing);
      });

      testWidgets('the delete key removes the character before the cursor', (
        tester,
      ) async {
        final controller = await pumpEmojiBar(tester);
        controller.value = const TextEditingValue(
          text: 'Hey!',
          selection: TextSelection.collapsed(offset: 4),
        );

        await tester.tap(toggle());
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel(l10n.commonDelete));
        await tester.pump();

        expect(controller.text, equals('Hey'));
      });

      group("editing by the field's rules", () {
        Finder deleteKey() => find.bySemanticsLabel(l10n.commonDelete);

        /// Opens the panel, then gives the field [value]: focusing the field
        /// first would move a selection set before it.
        Future<TextEditingController> openWith(
          WidgetTester tester,
          TextEditingValue value,
        ) async {
          final controller = await pumpEmojiBar(tester);
          await tester.tap(toggle());
          await tester.pumpAndSettle();
          controller.value = value;
          await tester.pump();
          return controller;
        }

        testWidgets('the delete key removes only the selected text', (
          tester,
        ) async {
          final controller = await openWith(
            tester,
            const TextEditingValue(
              text: 'abc',
              selection: TextSelection(baseOffset: 1, extentOffset: 2),
            ),
          );

          await tester.tap(deleteKey());
          await tester.pump();

          expect(controller.text, equals('ac'));
          expect(
            controller.selection,
            const TextSelection.collapsed(offset: 1),
          );
        });

        testWidgets('the delete key removes a whole emoji before the cursor', (
          tester,
        ) async {
          const family = '👨‍👩‍👧';
          final controller = await openWith(
            tester,
            const TextEditingValue(
              text: 'Hi$family!',
              selection: TextSelection.collapsed(offset: 'Hi$family'.length),
            ),
          );

          await tester.tap(deleteKey());
          await tester.pump();

          expect(controller.text, equals('Hi!'));
          expect(
            controller.selection,
            const TextSelection.collapsed(offset: 2),
          );
        });

        // A line break or a tab ends a word as a space does.
        for (final (separator, text, kept) in const [
          ('a space', 'see you soon', 'see you'),
          ('a line break', 'first\nsecond', 'first'),
          ('a line break after spaces', 'first line\nsecond', 'first line'),
          ('a tab', 'one\ttwo', 'one'),
        ]) {
          testWidgets('holding the delete key removes the word before the '
              'cursor up to $separator', (tester) async {
            final controller = await openWith(
              tester,
              TextEditingValue(
                text: text,
                selection: TextSelection.collapsed(offset: text.length),
              ),
            );

            await tester.longPress(deleteKey());
            await tester.pump();

            expect(controller.text, equals(kept));
          });
        }

        /// The text [marked] shows, with the cursor in place of its `|`.
        TextEditingValue withCursor(String marked) => TextEditingValue(
          text: marked.replaceFirst('|', ''),
          selection: TextSelection.collapsed(offset: marked.indexOf('|')),
        );

        for (final (effect, before, after) in const [
          (
            'keeps the space in front when a word follows',
            'one two |three',
            'one |three',
          ),
          (
            'keeps the space in front of a word cut in half',
            'one two th|ree',
            'one two |ree',
          ),
          (
            'keeps the space in front when punctuation follows',
            'Hi ok|!',
            'Hi |!',
          ),
          (
            'leaves one space when a space follows',
            'one two| three',
            'one| three',
          ),
          (
            'keeps the rest of a line on its own line',
            'one\ntwo| three',
            'one\n| three',
          ),
          (
            'removes a line along with its only word',
            'one\ntwo|\nthree',
            'one|\nthree',
          ),
          (
            'removes only the line break at the start of a line',
            'one two\n|three',
            'one two|three',
          ),
          (
            'removes only one line break on an empty last line',
            'one two\n\n|',
            'one two\n|',
          ),
          (
            'removes only a pasted line separator at the start of a line',
            'one two\u2028|three',
            'one two|three',
          ),
          (
            'removes a whole Windows line break at the start of a line',
            'one two\r\n|three',
            'one two|three',
          ),
          (
            'removes a line along with its only word in pasted Windows text',
            'one\r\ntwo|\r\nthree',
            'one|\r\nthree',
          ),
          (
            'removes the word before a cursor inside a Windows line break',
            'one two\r|\nthree',
            'one|\r\nthree',
          ),
          (
            "removes only the indent before a line's first word",
            'one two\n  |three',
            'one two\n|three',
          ),
        ]) {
          testWidgets('holding the delete key $effect', (tester) async {
            final controller = await openWith(tester, withCursor(before));

            await tester.longPress(deleteKey());
            await tester.pump();

            expect(controller.value, equals(withCursor(after)));
          });
        }

        testWidgets('holding the delete key removes only the selected text', (
          tester,
        ) async {
          final controller = await openWith(
            tester,
            const TextEditingValue(
              text: 'one two three',
              selection: TextSelection(baseOffset: 4, extentOffset: 7),
            ),
          );

          await tester.longPress(deleteKey());
          await tester.pump();

          expect(controller.value, equals(withCursor('one | three')));
        });

        testWidgets(
          'backspace inside a surrogate pair removes the whole emoji',
          (tester) async {
            final controller = await openWith(
              tester,
              const TextEditingValue(
                text: 'A😀B',
                selection: TextSelection.collapsed(offset: 2),
              ),
            );
            await tester.tap(deleteKey());
            await tester.pump();
            expect(controller.text, 'AB');
            expect(
              controller.selection,
              const TextSelection.collapsed(offset: 1),
            );
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets('backspace inside a flag keeps the letter after it', (
          tester,
        ) async {
          final controller = await openWith(
            tester,
            const TextEditingValue(
              text: 'A🇮🇳भारत',
              selection: TextSelection.collapsed(offset: 3),
            ),
          );

          await tester.tap(deleteKey());
          await tester.pump();

          expect(controller.text, equals('Aभारत'));
          expect(
            controller.selection,
            const TextSelection.collapsed(offset: 1),
          );
        });

        testWidgets('holding delete inside an emoji removes the whole word', (
          tester,
        ) async {
          final controller = await openWith(
            tester,
            const TextEditingValue(
              text: 'Hi ok🦋!',
              selection: TextSelection.collapsed(offset: 6),
            ),
          );
          await tester.longPress(deleteKey());
          await tester.pump();
          expect(controller.text, 'Hi !');
          expect(
            controller.selection,
            const TextSelection.collapsed(offset: 3),
          );
        });

        testWidgets('a pick inside an emoji follows the whole emoji', (
          tester,
        ) async {
          final controller = await openWith(
            tester,
            const TextEditingValue(
              text: 'A🏳️‍🌈B',
              selection: TextSelection.collapsed(offset: 2),
            ),
          );
          await tester.tap(find.text('😀'));
          await tester.pump();
          expect(controller.text, 'A🏳️‍🌈😀B');
          expect(
            controller.selection,
            const TextSelection.collapsed(offset: 'A🏳️‍🌈😀'.length),
          );
        });

        testWidgets('a reversed partial selection replaces the whole emoji', (
          tester,
        ) async {
          final controller = await openWith(
            tester,
            const TextEditingValue(
              text: 'A🦋B',
              selection: TextSelection(baseOffset: 3, extentOffset: 2),
            ),
          );
          await tester.tap(find.text('😀'));
          await tester.pump();
          expect(controller.text, 'A😀B');
          expect(
            controller.selection,
            const TextSelection.collapsed(offset: 3),
          );
        });

        // On Android, a tap at the end of a line puts the cursor here.
        testWidgets('backspace inside a Windows line break removes the letter '
            'before it', (tester) async {
          final controller = await openWith(
            tester,
            withCursor('one two\r|\nthree'),
          );

          await tester.tap(deleteKey());
          await tester.pump();

          expect(controller.value, equals(withCursor('one tw|\r\nthree')));
        });

        testWidgets('a pick inside a Windows line break stays on its line', (
          tester,
        ) async {
          final controller = await openWith(
            tester,
            withCursor('one two\r|\nthree'),
          );

          await tester.tap(find.text('😀'));
          await tester.pump();

          expect(controller.value, equals(withCursor('one two😀|\r\nthree')));
        });

        testWidgets('a selection ending inside a Windows line break keeps the '
            'line break', (tester) async {
          final controller = await openWith(
            tester,
            const TextEditingValue(
              text: 'one two\r\nthree',
              selection: TextSelection(baseOffset: 4, extentOffset: 8),
            ),
          );

          await tester.tap(deleteKey());
          await tester.pump();

          expect(controller.value, equals(withCursor('one |\r\nthree')));
        });

        testWidgets('a selection of half a Windows line break covers all of '
            'it', (tester) async {
          final controller = await openWith(
            tester,
            const TextEditingValue(
              text: 'one two\r\nthree',
              selection: TextSelection(baseOffset: 7, extentOffset: 8),
            ),
          );

          await tester.tap(deleteKey());
          await tester.pump();

          expect(controller.value, equals(withCursor('one two|three')));
        });

        testWidgets('a pick replaces the selected text', (tester) async {
          final controller = await openWith(
            tester,
            const TextEditingValue(
              text: 'Hi there',
              selection: TextSelection(baseOffset: 3, extentOffset: 8),
            ),
          );

          await tester.tap(find.text('😀'));
          await tester.pump();

          expect(controller.text, equals('Hi 😀'));
          expect(
            controller.selection,
            const TextSelection.collapsed(offset: 'Hi 😀'.length),
          );
        });

        testWidgets('a pick is refused once the message is at the limit', (
          tester,
        ) async {
          final full = 'a' * dmComposerMaxCharacters;
          final controller = await openWith(
            tester,
            TextEditingValue(
              text: full,
              selection: TextSelection.collapsed(offset: full.length),
            ),
          );

          await tester.tap(find.text('😀'));
          await tester.pump();

          expect(controller.text, equals(full));
        });

        testWidgets('a pick at the limit still replaces a selection', (
          tester,
        ) async {
          final full = 'a' * dmComposerMaxCharacters;
          final controller = await openWith(
            tester,
            TextEditingValue(
              text: full,
              selection: TextSelection(
                baseOffset: full.length - 1,
                extentOffset: full.length,
              ),
            ),
          );

          await tester.tap(find.text('😀'));
          await tester.pump();

          expect(controller.text, equals('${'a' * (full.length - 1)}😀'));
          expect(
            controller.text.characters.length,
            equals(dmComposerMaxCharacters),
          );
        });
      });

      testWidgets('the keyboard button brings the keyboard back', (
        tester,
      ) async {
        await pumpEmojiBar(tester);
        await tester.tap(toggle());
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isFalse);

        await tester.tap(find.bySemanticsLabel(l10n.dmComposerShowKeyboard));
        await tester.pump();

        expect(fieldReadOnly(tester), isFalse);
        expect(tester.testTextInput.isVisible, isTrue);
        // No keyboard rises in a test, so the panel gives its room back.
        await tester.pumpAndSettle(const Duration(milliseconds: 500));
        expect(find.byType(ComposerEmojiPanel), findsNothing);
      });

      testWidgets('tapping the field while the panel is open brings the '
          'keyboard back', (tester) async {
        await pumpEmojiBar(tester);
        await tester.tap(toggle());
        await tester.pumpAndSettle();

        await tester.tap(find.byType(TextField));
        await tester.pump();

        expect(fieldReadOnly(tester), isFalse);
        expect(tester.testTextInput.isVisible, isTrue);
      });

      testWidgets('closes the panel when the field loses focus', (
        tester,
      ) async {
        await pumpEmojiBar(tester);
        await tester.tap(toggle());
        await tester.pumpAndSettle();

        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();

        expect(find.byType(ComposerEmojiPanel), findsNothing);
        expect(fieldReadOnly(tester), isFalse);
      });

      testWidgets('back closes the panel and stays on the page', (
        tester,
      ) async {
        await pumpEmojiBar(tester);
        await tester.tap(toggle());
        await tester.pumpAndSettle();

        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        final handled = await navigator.maybePop();
        await tester.pumpAndSettle();

        expect(handled, isTrue);
        expect(find.byType(ComposerEmojiPanel), findsNothing);
        expect(find.byType(MessageInputBar), findsOneWidget);
      });

      testWidgets('the bar stays put while the keyboard slides away under '
          'the panel and back over it', (tester) async {
        addTearDown(tester.view.resetViewInsets);
        await pumpEmojiBar(tester);
        await tester.showKeyboard(find.byType(TextField));
        await setKeyboard(tester, keyboardHeight);
        final withKeyboard = barTop(tester);

        await tester.tap(toggle());
        await tester.pump();
        for (final inset in [220.0, 120.0, 40.0, 0.0]) {
          await setKeyboard(tester, inset);
          expect(barTop(tester), equals(withKeyboard), reason: 'at $inset');
        }
        await tester.pumpAndSettle();
        expect(barTop(tester), equals(withKeyboard));

        await tester.tap(toggle());
        await tester.pump();
        for (final inset in [60.0, 180.0, keyboardHeight]) {
          await setKeyboard(tester, inset);
          expect(barTop(tester), equals(withKeyboard), reason: 'at $inset');
        }
        await tester.pumpAndSettle();
        expect(barTop(tester), equals(withKeyboard));
        expect(find.byType(ComposerEmojiPanel), findsNothing);
      });

      testWidgets('without a keyboard the panel slides in under the bar', (
        tester,
      ) async {
        await pumpEmojiBar(tester);
        final resting = barTop(tester);

        await tester.tap(toggle());
        await tester.pumpAndSettle();

        expect(barTop(tester), lessThan(resting));
        expect(
          tester.getTopLeft(find.byType(ComposerEmojiPanel)).dy,
          greaterThan(barTop(tester)),
        );
      });
    });

    group('multiline composition', () {
      testWidgets('grows from 1 to 5 lines and uses the multiline keyboard', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: MessageInputBar(onSend: (_) {})),
          ),
        );

        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.minLines, 1);
        expect(field.maxLines, 5);
        expect(field.keyboardType, TextInputType.multiline);
      });

      testWidgets('Return inserts a newline instead of sending', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: MessageInputBar(onSend: (_) {})),
          ),
        );

        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.textInputAction, TextInputAction.newline);
        expect(field.onSubmitted, isNull);
      });

      testWidgets('preserves internal newlines in the sent message', (
        tester,
      ) async {
        String? sentText;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageInputBar(onSend: (text) => sentText = text),
            ),
          ),
        );

        await tester.enterText(find.byType(TextField), 'line one\nline two');
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(findSendButton(l10n));
        await tester.pump();

        expect(sentText, equals('line one\nline two'));
      });

      testWidgets('send button exposes an accessible label', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: MessageInputBar(onSend: (_) {})),
          ),
        );

        await tester.enterText(find.byType(TextField), 'Hello');
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.bySemanticsLabel(l10n.dmMessageSendLabel), findsOneWidget);
      });
    });

    group('selection toolbar', () {
      /// Pumps the input bar, enters [seedText], selects the range
      /// `[selStart, selEnd]`, and invokes the TextField's
      /// `contextMenuBuilder`. Returns the resolved widget tree plus the
      /// `EditableTextState` and `TextEditingController` so individual
      /// tests can drive button taps and inspect controller state.
      Future<
        ({
          Widget toolbar,
          EditableTextState state,
          TextEditingController controller,
          AppLocalizations l10n,
        })
      >
      pumpAndBuildToolbar(
        WidgetTester tester, {
        required String seedText,
        required int selStart,
        required int selEnd,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: MessageInputBar(onSend: (_) {})),
          ),
        );

        final textFieldFinder = find.byType(TextField);
        await tester.enterText(textFieldFinder, seedText);
        await tester.pump();

        final state = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        state.userUpdateTextEditingValue(
          state.textEditingValue.copyWith(
            selection: TextSelection(
              baseOffset: selStart,
              extentOffset: selEnd,
            ),
          ),
          SelectionChangedCause.toolbar,
        );
        await tester.pump();

        final textField = tester.widget<TextField>(textFieldFinder);
        final builder = textField.contextMenuBuilder!;
        final element = tester.element(textFieldFinder);
        final toolbar = builder(element, state);
        return (
          toolbar: toolbar,
          state: state,
          controller: textField.controller!,
          l10n: AppLocalizations.of(element),
        );
      }

      testWidgets('omits formatting items when selection is collapsed', (
        tester,
      ) async {
        final harness = await pumpAndBuildToolbar(
          tester,
          seedText: 'hello',
          selStart: 3,
          selEnd: 3,
        );
        final toolbar = harness.toolbar as AdaptiveTextSelectionToolbar;
        final labels = toolbar.buttonItems!.map((item) => item.label).toList();
        expect(labels, isNot(contains(harness.l10n.dmFormatBold)));
        expect(labels, isNot(contains(harness.l10n.dmFormatItalic)));
        expect(labels, isNot(contains(harness.l10n.dmFormatStrikethrough)));
        expect(labels, isNot(contains(harness.l10n.dmFormatCode)));
      });

      testWidgets(
        'prepends Bold/Italic/Strikethrough/Code when selection is non-empty',
        (tester) async {
          final harness = await pumpAndBuildToolbar(
            tester,
            seedText: 'hello world',
            selStart: 0,
            selEnd: 5,
          );
          final toolbar = harness.toolbar as AdaptiveTextSelectionToolbar;
          final labels = toolbar.buttonItems!
              .map((item) => item.label)
              .toList();
          expect(labels.take(4), [
            harness.l10n.dmFormatBold,
            harness.l10n.dmFormatItalic,
            harness.l10n.dmFormatStrikethrough,
            harness.l10n.dmFormatCode,
          ]);
        },
      );

      testWidgets('Bold expands a partial selection to the whole emoji', (
        tester,
      ) async {
        final harness = await pumpAndBuildToolbar(
          tester,
          seedText: 'A🦋B',
          selStart: 1,
          selEnd: 2,
        );
        final toolbar = harness.toolbar as AdaptiveTextSelectionToolbar;
        toolbar.buttonItems!.first.onPressed!();
        await tester.pump();
        expect(harness.controller.text, 'A**🦋**B');
        expect(
          harness.controller.selection,
          const TextSelection(baseOffset: 3, extentOffset: 5),
        );
      });

      testWidgets('Bold wraps the selection with **', (tester) async {
        final harness = await pumpAndBuildToolbar(
          tester,
          seedText: 'say hi please',
          selStart: 4,
          selEnd: 6,
        );
        final toolbar = harness.toolbar as AdaptiveTextSelectionToolbar;
        toolbar.buttonItems!.first.onPressed!();
        await tester.pump();
        expect(harness.controller.text, equals('say **hi** please'));
      });

      testWidgets('Italic wraps the selection with _', (tester) async {
        final harness = await pumpAndBuildToolbar(
          tester,
          seedText: 'be _ kind',
          selStart: 0,
          selEnd: 2,
        );
        final toolbar = harness.toolbar as AdaptiveTextSelectionToolbar;
        toolbar.buttonItems![1].onPressed!();
        await tester.pump();
        expect(harness.controller.text, equals('_be_ _ kind'));
      });

      testWidgets('Strikethrough wraps the selection with ~~', (tester) async {
        final harness = await pumpAndBuildToolbar(
          tester,
          seedText: 'gone now',
          selStart: 0,
          selEnd: 4,
        );
        final toolbar = harness.toolbar as AdaptiveTextSelectionToolbar;
        toolbar.buttonItems![2].onPressed!();
        await tester.pump();
        expect(harness.controller.text, equals('~~gone~~ now'));
      });

      testWidgets('Code wraps the selection with `', (tester) async {
        final harness = await pumpAndBuildToolbar(
          tester,
          seedText: 'use foo() here',
          selStart: 4,
          selEnd: 9,
        );
        final toolbar = harness.toolbar as AdaptiveTextSelectionToolbar;
        toolbar.buttonItems![3].onPressed!();
        await tester.pump();
        expect(harness.controller.text, equals('use `foo()` here'));
      });

      testWidgets('Bold on already-bold selection unwraps the surrounding **', (
        tester,
      ) async {
        // `**hi**` — select just the inner `hi` so the surrounding
        // `**` markers can be detected and stripped.
        final harness = await pumpAndBuildToolbar(
          tester,
          seedText: 'say **hi** please',
          selStart: 6,
          selEnd: 8,
        );
        final toolbar = harness.toolbar as AdaptiveTextSelectionToolbar;
        toolbar.buttonItems!.first.onPressed!();
        await tester.pump();
        expect(harness.controller.text, equals('say hi please'));
      });

      testWidgets('selection labels resolve from l10n, not hardcoded English', (
        tester,
      ) async {
        // Sanity guard against accidentally hardcoding the label —
        // if the widget ever stops reading from context.l10n, this
        // test breaks loudly.
        final harness = await pumpAndBuildToolbar(
          tester,
          seedText: 'hello',
          selStart: 0,
          selEnd: 5,
        );
        final toolbar = harness.toolbar as AdaptiveTextSelectionToolbar;
        final labels = toolbar.buttonItems!.take(4).map((b) => b.label);
        expect(labels, [
          lookupAppLocalizations(const Locale('en')).dmFormatBold,
          lookupAppLocalizations(const Locale('en')).dmFormatItalic,
          lookupAppLocalizations(const Locale('en')).dmFormatStrikethrough,
          lookupAppLocalizations(const Locale('en')).dmFormatCode,
        ]);
      });
    });

    group('external controller', () {
      testWidgets('uses a caller-provided controller and does not dispose it', (
        tester,
      ) async {
        // The bar clears itself the moment onSend fires, before the outcome is
        // known. A caller that learns the send was refused restores the draft
        // through this controller, so the bar must neither own nor dispose it
        // (#7331).
        final controller = TextEditingController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageInputBar(onSend: (_) {}, controller: controller),
            ),
          ),
        );

        await tester.enterText(find.byType(TextField), 'draft');
        await tester.pump();
        expect(controller.text, equals('draft'));

        // Replace the bar with something else; the controller must survive.
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: SizedBox.shrink()),
          ),
        );
        await tester.pump();

        expect(
          () => controller.text,
          returnsNormally,
          reason: 'the bar must not dispose a controller it does not own',
        );
      });

      testWidgets('a restored draft reappears in the field', (tester) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageInputBar(onSend: (_) {}, controller: controller),
            ),
          ),
        );

        controller.text = 'restored after refusal';
        await tester.pump();

        expect(find.text('restored after refusal'), findsOneWidget);
      });
    });

    group('length limit', () {
      Future<void> pumpBar(WidgetTester tester) => tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: MessageInputBar(onSend: (_) {})),
        ),
      );

      testWidgets('truncates a paste longer than the limit', (tester) async {
        await pumpBar(tester);

        await tester.enterText(
          find.byType(TextField),
          'a' * (dmComposerMaxCharacters + 500),
        );
        await tester.pump();

        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.controller!.text.length, equals(dmComposerMaxCharacters));
      });

      testWidgets('hides the counter well below the limit', (tester) async {
        await pumpBar(tester);

        await tester.enterText(find.byType(TextField), 'hello');
        await tester.pump();

        // Anything left over the threshold is noise in a chat composer.
        const remaining = dmComposerMaxCharacters - 5;
        expect(find.text('$remaining'), findsNothing);
      });

      testWidgets('shows the remaining count near the limit', (tester) async {
        await pumpBar(tester);

        const typed = dmComposerMaxCharacters - dmComposerCounterThreshold + 1;
        await tester.enterText(find.byType(TextField), 'a' * typed);
        await tester.pump();

        expect(find.text('${dmComposerMaxCharacters - typed}'), findsOneWidget);
      });

      testWidgets('sends the truncated text, never the full paste', (
        tester,
      ) async {
        String? sentText;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageInputBar(onSend: (text) => sentText = text),
            ),
          ),
        );

        await tester.enterText(
          find.byType(TextField),
          'b' * (dmComposerMaxCharacters * 2),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(findSendButton(l10n));
        await tester.pump();

        expect(sentText!.length, equals(dmComposerMaxCharacters));
      });
    });

    group('options for other composers', () {
      testWidgets('leaves an external focus node undisposed', (tester) async {
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);
        await pumpBar(
          tester,
          MessageInputBar(onSend: (_) {}, focusNode: focusNode),
        );

        await tester.tap(find.byType(TextField));
        await tester.pump();
        expect(focusNode.hasFocus, isTrue);

        await tester.pumpWidget(const SizedBox());
        // A disposed node asserts when a listener is added.
        expect(() => focusNode.addListener(() {}), returnsNormally);
      });

      testWidgets('reports each change to the text', (tester) async {
        final changes = <String>[];
        await pumpBar(
          tester,
          MessageInputBar(onSend: (_) {}, onChanged: changes.add),
        );

        await tester.enterText(find.byType(TextField), 'hi');

        expect(changes, ['hi']);
      });

      testWidgets('offers send for text already in the controller', (
        tester,
      ) async {
        final controller = TextEditingController(text: 'A draft');
        addTearDown(controller.dispose);
        String? sent;
        await pumpBar(
          tester,
          MessageInputBar(controller: controller, onSend: (t) => sent = t),
        );

        expect(sendEnabled(tester), isTrue);
        await tester.tap(sendButton());
        await tester.pump();

        expect(sent, 'A draft');
      });

      testWidgets('starts fresh when it goes back to its own controller', (
        tester,
      ) async {
        final external = TextEditingController();
        addTearDown(external.dispose);
        await pumpBar(tester, MessageInputBar(onSend: (_) {}));
        await tester.enterText(find.byType(TextField), 'Typed before');

        await pumpBar(
          tester,
          MessageInputBar(controller: external, onSend: (_) {}),
        );
        await pumpBar(tester, MessageInputBar(onSend: (_) {}));

        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          isEmpty,
        );
      });

      testWidgets('sends from the keyboard action when asked to', (
        tester,
      ) async {
        String? sent;
        await pumpBar(
          tester,
          MessageInputBar(onSend: (text) => sent = text, sendsOnEnter: true),
        );

        await tester.enterText(find.byType(TextField), 'hello');
        await tester.testTextInput.receiveAction(TextInputAction.send);
        await tester.pump();

        expect(sent, 'hello');
      });

      testWidgets('shows a footer under the text', (tester) async {
        await pumpBar(
          tester,
          MessageInputBar(onSend: (_) {}, footer: const Text('Re: alice')),
        );

        final footer = tester.getRect(find.text('Re: alice'));
        final field = tester.getRect(find.byType(TextField));
        expect(footer.top, greaterThanOrEqualTo(field.bottom));
      });

      testWidgets('names the field and send for screen readers', (
        tester,
      ) async {
        await pumpBar(
          tester,
          MessageInputBar(
            onSend: (_) {},
            fieldSemanticIdentifier: 'comment_field',
            fieldSemanticLabel: 'Comment',
            sendSemanticLabel: 'Post',
            sendSemanticIdentifier: 'post_button',
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();

        expect(find.bySemanticsIdentifier('comment_field'), findsOneWidget);
        expect(find.bySemanticsIdentifier('post_button'), findsOneWidget);
        expect(sendButton(), findsNothing);
      });

      testWidgets('drops the length limit and markdown when asked to', (
        tester,
      ) async {
        await pumpBar(
          tester,
          MessageInputBar(
            onSend: (_) {},
            maxLength: null,
            offersFormatting: false,
            checksSpelling: true,
          ),
        );
        final l10n = lookupAppLocalizations(const Locale('en'));
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.maxLength, isNull);
        expect(
          field.spellCheckConfiguration,
          DivineTextField.defaultSpellCheckConfiguration,
        );

        await tester.enterText(find.byType(TextField), 'hello world');
        final state = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        state.userUpdateTextEditingValue(
          const TextEditingValue(
            text: 'hello world',
            selection: TextSelection(baseOffset: 0, extentOffset: 5),
          ),
          SelectionChangedCause.longPress,
        );
        await tester.pump();
        state.showToolbar();
        await tester.pumpAndSettle();

        expect(find.text(l10n.dmFormatBold), findsNothing);
      });

      testWidgets('keeps DM spell checking and markdown by default', (
        tester,
      ) async {
        await pumpBar(tester, MessageInputBar(onSend: (_) {}));

        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.spellCheckConfiguration, isNull);
        expect(field.maxLength, dmComposerMaxCharacters);
        expect(field.textInputAction, TextInputAction.newline);
      });
    });
  });
}
