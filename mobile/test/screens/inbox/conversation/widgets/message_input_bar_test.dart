// ABOUTME: Widget tests for MessageInputBar.
// ABOUTME: Tests rendering of text field, send button visibility,
// ABOUTME: send/clear interactions, the markdown formatting items
// ABOUTME: in the text-selection context menu, and the emoji panel that
// ABOUTME: takes the keyboard's place.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/composer_emoji_panel.dart';
import 'package:openvine/screens/inbox/conversation/widgets/message_input_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Finder findSendButton(AppLocalizations l10n) =>
      find.bySemanticsLabel(l10n.dmMessageSendLabel);

  group(MessageInputBar, () {
    group('renders', () {
      testWidgets('renders $TextField with hint text', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: MessageInputBar(onSend: (_) {})),
          ),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.byType(TextField), findsOneWidget);
        expect(find.text(l10n.dmMessageInputHint), findsOneWidget);
      });

      testWidgets('does not render send button when text is empty', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: MessageInputBar(onSend: (_) {})),
          ),
        );

        expect(find.byType(DivineIcon), findsNothing);
      });

      testWidgets('renders send button after text is entered', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: MessageInputBar(onSend: (_) {})),
          ),
        );

        await tester.enterText(find.byType(TextField), 'Hello');
        // The send button grows in once there is text.
        await tester.pumpAndSettle();

        expect(find.byType(DivineIcon), findsOneWidget);
      });
    });

    group('send button', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      Future<TextEditingController> pumpBar(
        WidgetTester tester, {
        bool disableAnimations = false,
      }) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: disableAnimations),
              child: Scaffold(
                body: MessageInputBar(
                  onSend: (_) {},
                  onAttach: () {},
                  controller: controller,
                ),
              ),
            ),
          ),
        );
        return controller;
      }

      double attachRight(WidgetTester tester) =>
          tester.getTopRight(find.bySemanticsIdentifier('dm_attach_button')).dx;

      testWidgets('grows in, moving the attach button over gradually', (
        tester,
      ) async {
        final controller = await pumpBar(tester);
        final restingRight = attachRight(tester);

        controller.text = 'Hi';
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final midwayRight = attachRight(tester);
        await tester.pumpAndSettle();
        final finalRight = attachRight(tester);

        expect(finalRight, lessThan(restingRight));
        expect(midwayRight, lessThan(restingRight));
        expect(midwayRight, greaterThan(finalRight));
        expect(find.bySemanticsLabel(l10n.dmMessageSendLabel), findsOneWidget);
      });

      testWidgets('leaves a gap between the attach and send buttons', (
        tester,
      ) async {
        final controller = await pumpBar(tester);
        controller.text = 'Hi';
        await tester.pumpAndSettle();

        final attachRightEdge = tester
            .getTopRight(find.bySemanticsIdentifier('dm_attach_button'))
            .dx;
        final sendLeftEdge = tester
            .getTopLeft(find.bySemanticsIdentifier('dm_message_send_button'))
            .dx;
        expect(sendLeftEdge - attachRightEdge, greaterThanOrEqualTo(8));
      });

      testWidgets('shrinks away once the field empties', (tester) async {
        final semantics = tester.ensureSemantics();
        final controller = await pumpBar(tester);
        controller.text = 'Hi';
        await tester.pumpAndSettle();
        expect(find.semantics.byLabel(l10n.dmMessageSendLabel), findsOne);

        controller.clear();
        await tester.pump();
        // On its way out, screen readers no longer offer it.
        expect(find.semantics.byLabel(l10n.dmMessageSendLabel), findsNothing);
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon && widget.icon == DivineIconName.arrowUp,
          ),
          findsNothing,
        );
        semantics.dispose();
      });

      testWidgets('appears at once when motion is reduced', (tester) async {
        final controller = await pumpBar(tester, disableAnimations: true);

        controller.text = 'Hi';
        await tester.pump();
        await tester.pump();

        expect(find.bySemanticsLabel(l10n.dmMessageSendLabel), findsOneWidget);
      });
    });

    group('interactions', () {
      testWidgets('calls onSend with trimmed text when send button is tapped', (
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

        await tester.enterText(find.byType(TextField), '  Hello  ');
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(findSendButton(l10n));
        await tester.pump();

        expect(sentText, equals('Hello'));
      });

      testWidgets('clears text field after sending', (tester) async {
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
        await tester.tap(findSendButton(l10n));
        await tester.pump();

        final textField = tester.widget<TextField>(find.byType(TextField));

        expect(textField.controller!.text, equals(''));
      });

      testWidgets('does not call onSend when text is whitespace only', (
        tester,
      ) async {
        var sendCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageInputBar(onSend: (_) => sendCalled = true),
            ),
          ),
        );

        await tester.enterText(find.byType(TextField), '   ');
        await tester.pump();

        // Send button should not appear for whitespace-only input.
        expect(find.byType(DivineIcon), findsNothing);
        expect(sendCalled, isFalse);
      });
    });

    group('attach', () {
      testWidgets('tapping the attach affordance invokes onAttach', (
        tester,
      ) async {
        var attachCalls = 0;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageInputBar(
                onSend: (_) {},
                onAttach: () => attachCalls++,
              ),
            ),
          ),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.bySemanticsLabel(l10n.dmAttach));
        await tester.pump();

        expect(attachCalls, equals(1));
      });

      testWidgets('hides the attach affordance when no callback is provided', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: MessageInputBar(onSend: (_) {})),
          ),
        );

        expect(find.bySemanticsIdentifier('dm_attach_button'), findsNothing);
      });
    });

    group('emoji panel', () {
      const keyboardHeight = 300.0;
      final l10n = lookupAppLocalizations(const Locale('en'));

      setUp(() {
        // The panel reads its recently used emoji from preferences.
        SharedPreferences.setMockInitialValues({});
      });

      Future<TextEditingController> pumpBar(
        WidgetTester tester, {
        bool showEmojiPicker = true,
      }) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Column(
                children: [
                  const Expanded(child: SizedBox.expand()),
                  MessageInputBar(
                    controller: controller,
                    showEmojiPicker: showEmojiPicker,
                    onSend: (_) {},
                  ),
                ],
              ),
            ),
          ),
        );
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
        await pumpBar(tester, showEmojiPicker: false);

        expect(toggle(), findsNothing);
      });

      testWidgets(
        'opens the panel in place of the keyboard and keeps the cursor',
        (tester) async {
          await pumpBar(tester);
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
        final controller = await pumpBar(tester);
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

      testWidgets('a category tab scrolls the list to its category', (
        tester,
      ) async {
        await pumpBar(tester);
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

      testWidgets('the delete key removes the character before the cursor', (
        tester,
      ) async {
        final controller = await pumpBar(tester);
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
          final controller = await pumpBar(tester);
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

        // A line break or a tab ends a word as a space does, so a held
        // delete never reaches into the line above.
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
        await pumpBar(tester);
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
        await pumpBar(tester);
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
        await pumpBar(tester);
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
        await pumpBar(tester);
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
        await pumpBar(tester);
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
        await pumpBar(tester);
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
  });
}
