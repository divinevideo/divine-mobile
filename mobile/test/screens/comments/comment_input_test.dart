// ABOUTME: Widget tests for CommentInput, the comments sheet's composer
// ABOUTME: built on the DM composer's bar: actions, send, reply, edit, stickers

import 'dart:ui' show SemanticsAction;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mentions/mention_suggestion.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/screens/comments/comments.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_composer_attachments.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_sticker_image.dart';
import 'package:openvine/screens/inbox/conversation/widgets/message_input_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_pubkeys.dart';

const DmStickerContent _balloonDog = (
  name: DivineStickerName.balloonDog,
  animated: false,
);

Finder _send() => find.bySemanticsIdentifier('send_comment_button');
Finder _sticker() => find.bySemanticsIdentifier('comment_sticker_button');
Finder _videoReply() =>
    find.bySemanticsIdentifier('record_video_comment_button');
Finder _emoji() => find.bySemanticsIdentifier('dm_emoji_toggle_button');

void main() {
  group(CommentInput, () {
    late TextEditingController controller;
    late FocusNode focusNode;
    late AppLocalizations l10n;

    setUp(() {
      controller = TextEditingController();
      focusNode = FocusNode();
      l10n = lookupAppLocalizations(const Locale('en'));
    });

    tearDown(() {
      controller.dispose();
      focusNode.dispose();
    });

    Widget input({
      VoidCallback? onSubmit,
      ValueChanged<String>? onChanged,
      String? replyToDisplayName,
      VoidCallback? onCancelReply,
      bool isEditing = false,
      VoidCallback? onCancelEdit,
      VoidCallback? onVideoReplyPressed,
      VoidCallback? onStickerPressed,
      DmStickerContent? pendingSticker,
      VoidCallback? onRemoveSticker,
      List<MentionSuggestion> mentionSuggestions = const [],
      ValueChanged<String>? onMentionQuery,
      void Function(String, String, int, int)? onMentionSelected,
      bool sheetBackdrop = false,
      double? availableHeight,
    }) {
      final composer = Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: availableHeight ?? double.infinity,
          ),
          child: CommentInput(
            controller: controller,
            focusNode: focusNode,
            onSubmit: onSubmit ?? () {},
            onChanged: onChanged,
            replyToDisplayName: replyToDisplayName,
            onCancelReply: onCancelReply ?? () {},
            isEditing: isEditing,
            onCancelEdit: onCancelEdit ?? () {},
            onVideoReplyPressed: onVideoReplyPressed,
            onStickerPressed: onStickerPressed,
            pendingSticker: pendingSticker,
            onRemoveSticker: onRemoveSticker,
            mentionSuggestions: mentionSuggestions,
            onMentionQuery: onMentionQuery,
            onMentionSelected: onMentionSelected,
          ),
        ),
      );
      return ProviderScope(
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            // The sheet wraps its surface in an opaque GestureDetector that
            // takes taps no inner widget claims; without one, a tap beside the
            // field reaches no hit target at all.
            body: sheetBackdrop
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {},
                      ),
                      composer,
                    ],
                  )
                : composer,
          ),
        ),
      );
    }

    Future<void> focus(WidgetTester tester) async {
      focusNode.requestFocus();
      await tester.pumpAndSettle();
    }

    group('accessibility and layout', () {
      testWidgets('exposes the video, sticker and emoji tap actions', (
        tester,
      ) async {
        await tester.pumpWidget(
          input(onVideoReplyPressed: () {}, onStickerPressed: () {}),
        );
        await focus(tester);
        for (final button in [_videoReply(), _sticker(), _emoji()]) {
          expect(
            tester
                .getSemantics(button)
                .getSemanticsData()
                .hasAction(SemanticsAction.tap),
            isTrue,
          );
        }
      });

      testWidgets(
        'keeps Send above the keyboard with a sticker and suggestions',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(400, 800);
          tester.view.viewInsets = const FakeViewPadding(bottom: 350);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetViewInsets);
          await tester.pumpWidget(
            input(
              // Reserve 150 for the sheet top, grab handle, header and inset gap.
              availableHeight: 300,
              pendingSticker: _balloonDog,
              mentionSuggestions: List.generate(
                5,
                (i) => MentionSuggestion(
                  pubkey: testPubkeyFromSeed(i + 1),
                  displayName: 'Person $i',
                ),
              ),
            ),
          );
          await focus(tester);
          expect(tester.takeException(), isNull);
          expect(find.text('Person 0'), findsOneWidget);
          expect(tester.getBottomRight(_send()).dy, lessThanOrEqualTo(450));
          expect(_send().hitTestable(), findsOneWidget);
        },
      );
    });

    group('small phones', () {
      const sixLines = 'one\ntwo\nthree\nfour\nfive\nsix';
      final people = List.generate(
        5,
        (i) => MentionSuggestion(
          pubkey: testPubkeyFromSeed(i + 1),
          displayName: 'Person $i',
        ),
      );

      // Heights the comments sheet can leave its composer above the keyboard
      // on these phones. The composer is given the height directly, so the
      // keyboard column only sets the view inset.
      for (final (size, room, keyboard, sticker, suggestions, reply) in [
        (const Size(375, 667), 284.0, 270.0, true, false, false),
        (const Size(320, 568), 236.0, 216.0, true, false, false),
        (const Size(320, 568), 236.0, 216.0, false, true, false),
        (const Size(320, 568), 236.0, 216.0, true, true, false),
        (const Size(320, 568), 210.0, 216.0, true, false, true),
        (const Size(320, 568), 210.0, 216.0, true, true, true),
        (const Size(320, 568), 192.0, 260.0, true, false, true),
        (const Size(320, 568), 172.0, 280.0, true, false, true),
        (const Size(320, 568), 192.0, 260.0, false, true, true),
        (const Size(320, 568), 172.0, 280.0, false, true, true),
        (const Size(320, 568), 152.0, 300.0, false, true, true),
        (const Size(320, 568), 152.0, 300.0, true, false, false),
      ]) {
        testWidgets(
          'keeps composer usable at $size with $room dp (sticker: $sticker, '
          'suggestions: $suggestions, reply: $reply)',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetViewInsets);

            var submitted = false;
            var cancelledReply = false;
            controller.text = sixLines;
            await tester.pumpWidget(
              input(
                availableHeight: room,
                onVideoReplyPressed: () {},
                onStickerPressed: () {},
                pendingSticker: sticker ? _balloonDog : null,
                mentionSuggestions: suggestions ? people : const [],
                replyToDisplayName: reply ? 'Alice' : null,
                onCancelReply: () => cancelledReply = true,
                onSubmit: () => submitted = true,
              ),
            );
            await focus(tester);

            expect(tester.takeException(), isNull);
            final composer = tester.getRect(find.byType(CommentInput));
            final field = tester.getRect(find.byType(TextField));
            final editable = tester
                .state<EditableTextState>(find.byType(EditableText))
                .renderEditable;
            expect(
              tester.getRect(_send()).bottom,
              lessThanOrEqualTo(composer.bottom),
            );
            expect(_send().hitTestable(), findsOneWidget);
            expect(_emoji().hitTestable(), findsOneWidget);
            // The editable viewport, excluding the decoration's padding,
            // must have enough room to display at least one line.
            expect(
              editable.size.height,
              greaterThanOrEqualTo(editable.preferredLineHeight),
            );
            expect(field.top, greaterThanOrEqualTo(composer.top));
            if (suggestions) {
              expect(find.text('Person 0').hitTestable(), findsOneWidget);
            } else if (sticker) {
              expect(
                find.byType(ComposerRemoveButton).hitTestable(),
                findsOneWidget,
              );
            }
            if (reply) {
              final replyIndicator = find
                  .ancestor(
                    of: find.text('${l10n.commentReplyToPrefix} Alice'),
                    matching: find.byType(GestureDetector),
                  )
                  .first;
              await tester.tap(replyIndicator);
              expect(cancelledReply, isTrue);
            }
            await tester.tap(_send());
            expect(submitted, isTrue);
          },
        );
      }

      for (final withSuggestions in [false, true]) {
        testWidgets(
          'keeps a reply editable during keyboard and emoji transitions '
          '(suggestions: $withSuggestions)',
          (
            tester,
          ) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = const Size(320, 568);
            tester.view.padding = const FakeViewPadding(top: 20);
            tester.view.viewPadding = const FakeViewPadding(top: 20);
            tester.platformDispatcher.textScaleFactorTestValue = 1.3;
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetPadding);
            addTearDown(tester.view.resetViewPadding);
            addTearDown(tester.view.resetViewInsets);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );

            var submitted = false;
            var removed = false;
            var cancelledReply = false;
            final text = withSuggestions ? '$sixLines @Per' : sixLines;
            controller.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
            await tester.pumpWidget(
              ProviderScope(
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: Scaffold(
                    body: Builder(
                      builder: (context) => TextButton(
                        onPressed: () async {
                          await VineBottomSheet.show<void>(
                            context: context,
                            title: const Text('Comments'),
                            leading: const SizedBox(width: 48, height: 24),
                            trailing: const SizedBox(width: 48, height: 24),
                            children: const [],
                            initialChildSize: 0.93,
                            maxChildSize: 0.93,
                            showBottomInputDivider: false,
                            bottomInput: CommentInput(
                              controller: controller,
                              focusNode: focusNode,
                              pendingSticker: _balloonDog,
                              mentionSuggestions: withSuggestions
                                  ? people
                                  : const [],
                              onRemoveSticker: () => removed = true,
                              replyToDisplayName: 'Alice',
                              onCancelReply: () => cancelledReply = true,
                              onSubmit: () => submitted = true,
                            ),
                          );
                        },
                        child: const Text('Open comments'),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.tap(find.text('Open comments'));
            await tester.pumpAndSettle();
            tester.view.viewInsets = const FakeViewPadding(bottom: 236);
            await focus(tester);

            expect(tester.takeException(), isNull);
            final editable = tester
                .state<EditableTextState>(find.byType(EditableText))
                .renderEditable;
            expect(
              editable.size.height,
              greaterThanOrEqualTo(editable.preferredLineHeight),
            );
            if (withSuggestions) {
              expect(find.text('Person 0').hitTestable(), findsOneWidget);
            } else {
              expect(
                find.byType(ComposerRemoveButton).hitTestable(),
                findsOneWidget,
              );
            }
            expect(_send().hitTestable(), findsOneWidget);
            expect(
              tester.getBottomRight(_send()).dy,
              lessThanOrEqualTo(568 - 236),
            );

            await tester.tap(_emoji());
            await tester.pump();
            tester.view.viewInsets = FakeViewPadding.zero;
            for (final elapsed in [0, 16, 32, 80, 64]) {
              await tester.pump(Duration(milliseconds: elapsed));
              expect(tester.takeException(), isNull);
              expect(_send().hitTestable(), findsOneWidget);
              if (withSuggestions) {
                expect(find.text('Person 0').hitTestable(), findsOneWidget);
              }
              expect(
                editable.size.height,
                greaterThanOrEqualTo(editable.preferredLineHeight),
              );
            }
            await tester.pumpAndSettle();
            await tester.tap(_emoji());
            await tester.pump();
            tester.view.viewInsets = const FakeViewPadding(bottom: 236);
            for (final elapsed in [0, 16, 32, 80, 64]) {
              await tester.pump(Duration(milliseconds: elapsed));
              expect(tester.takeException(), isNull);
              expect(_send().hitTestable(), findsOneWidget);
              if (withSuggestions) {
                expect(find.text('Person 0').hitTestable(), findsOneWidget);
              }
              expect(
                tester.getBottomRight(_send()).dy,
                lessThanOrEqualTo(568 - 236),
              );
              expect(
                editable.size.height,
                greaterThanOrEqualTo(editable.preferredLineHeight),
              );
            }
            await tester.pumpAndSettle();
            for (final keyboard in [260.0, 280.0, 300.0, 320.0]) {
              tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              expect(_send().hitTestable(), findsOneWidget);
              expect(
                editable.size.height,
                greaterThanOrEqualTo(editable.preferredLineHeight),
                reason: 'keyboard $keyboard',
              );
              if (withSuggestions) {
                expect(
                  find.text('Person 0').hitTestable(),
                  findsOneWidget,
                  reason: 'keyboard $keyboard',
                );
              } else {
                removed = false;
                final remove = find.byType(ComposerRemoveButton);
                expect(
                  remove.hitTestable(),
                  findsOneWidget,
                  reason: 'keyboard $keyboard',
                );
                await tester.tap(remove);
                expect(removed, isTrue);
              }
            }
            if (withSuggestions) {
              await tester.tap(find.text('Person 0'));
              expect(controller.text, endsWith('@Person 0 '));
            }
            final replyIndicator = find
                .ancestor(
                  of: find.text('${l10n.commentReplyToPrefix} Alice'),
                  matching: find.byType(GestureDetector),
                )
                .first;
            await tester.ensureVisible(replyIndicator);
            await tester.pumpAndSettle();
            await tester.tap(replyIndicator);
            expect(cancelledReply, isTrue);
            await tester.tap(_send());
            expect(submitted, isTrue);
          },
        );
      }

      testWidgets('keeps five lines visible when there is room for them', (
        tester,
      ) async {
        controller.text = sixLines;
        await tester.pumpWidget(input(pendingSticker: _balloonDog));
        await focus(tester);
        final editable = tester
            .state<EditableTextState>(find.byType(EditableText))
            .renderEditable;
        expect(
          editable.size.height,
          closeTo(5 * editable.preferredLineHeight, 1),
        );

        await tester.pumpWidget(
          input(pendingSticker: _balloonDog, availableHeight: 284),
        );
        await tester.pump();

        expect(
          editable.size.height,
          lessThan(5 * editable.preferredLineHeight),
        );
      });
    });

    group('renders', () {
      testWidgets('uses the DM composer bar', (tester) async {
        await tester.pumpWidget(input());

        expect(find.byType(MessageInputBar), findsOneWidget);
      });

      testWidgets('names the field for screen readers', (tester) async {
        await tester.pumpWidget(input());

        expect(find.text(l10n.commentsInputHint), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.identifier == 'comment_text_field' &&
                widget.properties.label == l10n.commentsInputSemanticLabel &&
                widget.properties.hint == l10n.commentsInputSemanticHint,
          ),
          findsOneWidget,
        );
      });

      testWidgets('shows the edit hint and label while editing', (
        tester,
      ) async {
        await tester.pumpWidget(input(isEditing: true));

        expect(find.text(l10n.commentsInputHintEdit), findsOneWidget);
        expect(find.text(l10n.commentsInputEditingLabel), findsOneWidget);
      });

      testWidgets('keeps the row of actions folded until the field is used', (
        tester,
      ) async {
        await tester.pumpWidget(
          input(onStickerPressed: () {}, onVideoReplyPressed: () {}),
        );

        expect(_send(), findsNothing);
        expect(_sticker(), findsNothing);

        await focus(tester);

        expect(_videoReply(), findsOneWidget);
        expect(_sticker(), findsOneWidget);
        expect(_emoji(), findsOneWidget);
        expect(_send(), findsOneWidget);
      });

      testWidgets('enables spell check and has no length limit', (
        tester,
      ) async {
        await tester.pumpWidget(input());

        final field = tester.widget<TextField>(find.byType(TextField));
        expect(
          field.spellCheckConfiguration,
          DivineTextField.defaultSpellCheckConfiguration,
        );
        expect(field.maxLength, isNull);
        expect(field.textCapitalization, TextCapitalization.sentences);
      });
    });

    group('actions', () {
      testWidgets('opens the camera from the video reply button', (
        tester,
      ) async {
        var tapped = false;
        await tester.pumpWidget(
          input(onVideoReplyPressed: () => tapped = true),
        );
        await focus(tester);

        await tester.tap(_videoReply());
        await tester.pump();

        expect(tapped, isTrue);
      });

      testWidgets('opens the sticker sheet from the sticker button', (
        tester,
      ) async {
        var tapped = false;
        await tester.pumpWidget(input(onStickerPressed: () => tapped = true));
        await focus(tester);

        await tester.tap(_sticker());
        await tester.pump();

        expect(tapped, isTrue);
      });

      testWidgets('keeps the buttons while text is typed', (tester) async {
        await tester.pumpWidget(
          input(onStickerPressed: () {}, onVideoReplyPressed: () {}),
        );
        await focus(tester);

        await tester.enterText(find.byType(TextField), 'hello');
        await tester.pump();

        expect(_sticker(), findsOneWidget);
        expect(_videoReply(), findsOneWidget);
      });

      testWidgets('offers only emoji while a comment is edited', (
        tester,
      ) async {
        await tester.pumpWidget(
          input(
            isEditing: true,
            onStickerPressed: () {},
            onVideoReplyPressed: () {},
          ),
        );
        await focus(tester);

        expect(_sticker(), findsNothing);
        expect(_videoReply(), findsNothing);
        expect(_emoji(), findsOneWidget);
      });
    });

    group('send', () {
      testWidgets('is off while there is nothing to send', (tester) async {
        var sent = false;
        await tester.pumpWidget(input(onSubmit: () => sent = true));
        await focus(tester);

        await tester.tap(_send());
        await tester.pump();

        expect(sent, isFalse);
      });

      testWidgets('sends the typed text and leaves clearing to the sheet', (
        tester,
      ) async {
        var sent = false;
        await tester.pumpWidget(input(onSubmit: () => sent = true));
        await focus(tester);

        await tester.enterText(find.byType(TextField), 'Nice loop');
        await tester.pump();
        await tester.tap(_send());
        await tester.pump();

        expect(sent, isTrue);
        expect(controller.text, 'Nice loop');
      });

      testWidgets('sends a draft already in the field', (tester) async {
        controller.text = 'A draft';
        var sent = false;
        await tester.pumpWidget(input(onSubmit: () => sent = true));

        await tester.tap(_send());
        await tester.pump();

        expect(sent, isTrue);
      });

      testWidgets('turns off when the sheet clears the field', (tester) async {
        var sent = false;
        await tester.pumpWidget(input(onSubmit: () => sent = true));
        await focus(tester);
        await tester.enterText(find.byType(TextField), 'Posted');
        await tester.pump();

        // The sheet clears the field this way once a post is accepted, which
        // TextField.onChanged does not report.
        controller.clear();
        await tester.pump();
        await tester.tap(_send());
        await tester.pump();

        expect(sent, isFalse);
      });

      testWidgets('shows no progress while a comment posts', (tester) async {
        // Posting is optimistic, so the send button has no in-flight state.
        await tester.pumpWidget(input());
        await focus(tester);
        await tester.enterText(find.byType(TextField), 'Nice loop');
        await tester.pump();

        await tester.tap(_send());
        await tester.pump();

        expect(find.byType(DivineCircularProgressIndicator), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      });

      testWidgets('sends a waiting sticker with the field empty', (
        tester,
      ) async {
        var sent = false;
        await tester.pumpWidget(
          input(pendingSticker: _balloonDog, onSubmit: () => sent = true),
        );

        await tester.tap(_send());
        await tester.pump();

        expect(sent, isTrue);
      });

      testWidgets('posts a new comment from the keyboard action', (
        tester,
      ) async {
        var sent = false;
        await tester.pumpWidget(input(onSubmit: () => sent = true));

        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.textInputAction, TextInputAction.send);

        await tester.enterText(find.byType(TextField), 'hello');
        await tester.testTextInput.receiveAction(TextInputAction.send);
        await tester.pump();

        expect(sent, isTrue);
      });

      testWidgets('keeps new lines in a reply', (tester) async {
        await tester.pumpWidget(input(replyToDisplayName: 'alice'));

        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.textInputAction, TextInputAction.newline);
        expect(field.onSubmitted, isNull);
      });

      testWidgets('keeps new lines in an edit', (tester) async {
        await tester.pumpWidget(input(isEditing: true));

        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.textInputAction, TextInputAction.newline);
      });
    });

    group('emoji panel', () {
      setUp(() {
        // The panel reads its recently used emoji from preferences.
        SharedPreferences.setMockInitialValues({});
      });

      testWidgets('reports a picked emoji, which the sheet then posts', (
        tester,
      ) async {
        final changes = <String>[];
        await tester.pumpWidget(input(onChanged: changes.add));
        await focus(tester);

        await tester.tap(_emoji());
        await tester.pumpAndSettle();
        await tester.tap(find.text('😀'));
        await tester.pump();

        expect(changes, ['😀']);
      });

      testWidgets('reports the delete key, so a deleted word is not posted', (
        tester,
      ) async {
        final changes = <String>[];
        await tester.pumpWidget(input(onChanged: changes.add));
        await focus(tester);
        await tester.enterText(find.byType(TextField), 'Nice loop');
        changes.clear();

        await tester.tap(_emoji());
        await tester.pumpAndSettle();
        await tester.longPress(find.bySemanticsLabel(l10n.commonDelete));
        await tester.pump();

        expect(changes, ['Nice']);
      });

      testWidgets('updates the mention query from the delete key', (
        tester,
      ) async {
        final queries = <String>[];
        await tester.pumpWidget(input(onMentionQuery: queries.add));
        await focus(tester);
        await tester.enterText(find.byType(TextField), 'hi @ali');
        queries.clear();

        await tester.tap(_emoji());
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel(l10n.commonDelete));
        await tester.pump();

        expect(queries, ['al']);
      });

      // The comments panel beside a wide landscape feed sits in the shell's
      // Scaffold, which resizes for the keyboard, so the sheet footer under
      // the composer reserves nothing for it.
      testWidgets(
        'keeps the bar in place when the keyboard and the panel swap under '
        'a resizing Scaffold',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(1024, 768);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetViewInsets);
          final scrollController = ScrollController();
          addTearDown(scrollController.dispose);
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: Align(
                    alignment: Alignment.centerRight,
                    child: SizedBox(
                      width: 400,
                      child: VineBottomSheet(
                        showDragHandle: false,
                        showBottomInputDivider: false,
                        title: const Text('Comments'),
                        scrollController: scrollController,
                        buildScrollBody: (sheetScrollController) =>
                            ListView(controller: sheetScrollController),
                        bottomInput: CommentInput(
                          controller: controller,
                          focusNode: focusNode,
                          onSubmit: () {},
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await focus(tester);
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          await tester.pumpAndSettle();
          final restingTop = tester.getRect(_send()).top;
          expect(restingTop, lessThan(768 - 300));

          await tester.tap(_emoji());
          await tester.pump();
          expect(tester.getRect(_send()).top, closeTo(restingTop, 0.5));
          tester.view.viewInsets = FakeViewPadding.zero;
          for (final elapsed in [0, 16, 32, 64, 100, 200]) {
            await tester.pump(Duration(milliseconds: elapsed));
            expect(tester.takeException(), isNull);
            expect(
              tester.getRect(_send()).top,
              closeTo(restingTop, 0.5),
              reason: 'panel opening, +$elapsed ms',
            );
          }
          await tester.pumpAndSettle();

          await tester.tap(_emoji());
          await tester.pump();
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          for (final elapsed in [0, 16, 32, 64, 100, 150, 200]) {
            await tester.pump(Duration(milliseconds: elapsed));
            expect(tester.takeException(), isNull);
            expect(
              tester.getRect(_send()).top,
              closeTo(restingTop, 0.5),
              reason: 'keyboard returning, +$elapsed ms',
            );
          }
        },
      );
    });

    group('waiting sticker', () {
      testWidgets('steps aside for mention suggestions and is still sent', (
        tester,
      ) async {
        var sent = false;
        Widget withSuggestions(List<MentionSuggestion> suggestions) => input(
          pendingSticker: _balloonDog,
          mentionSuggestions: suggestions,
          onSubmit: () => sent = true,
        );
        await tester.pumpWidget(
          withSuggestions([
            MentionSuggestion(
              pubkey: testPubkeyFromSeed(1),
              displayName: 'Alice',
            ),
          ]),
        );

        expect(find.text('Alice'), findsOneWidget);
        expect(find.byType(DmStickerImage), findsNothing);

        await tester.tap(_send());
        await tester.pump();
        expect(sent, isTrue);

        await tester.pumpWidget(withSuggestions(const []));
        expect(find.byType(DmStickerImage), findsOneWidget);
      });

      testWidgets('shows in the field and leaves with its X', (tester) async {
        var removed = false;
        await tester.pumpWidget(
          input(
            pendingSticker: _balloonDog,
            onRemoveSticker: () => removed = true,
          ),
        );

        expect(find.byType(DmStickerImage), findsOneWidget);

        await tester.tap(find.byType(ComposerRemoveButton));
        await tester.pump();

        expect(removed, isTrue);
      });

      testWidgets(
        'a tap in the bubble beside it keeps the keyboard on iOS '
        '(regression: issue #3770)',
        (tester) async {
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
          try {
            await tester.pumpWidget(
              input(pendingSticker: _balloonDog, sheetBackdrop: true),
            );
            await focus(tester);
            expect(focusNode.hasFocus, isTrue);

            final sticker = tester.getRect(find.byType(DmStickerImage));
            final field = tester.getRect(find.byType(TextField));
            expect(sticker.bottom, lessThanOrEqualTo(field.top));

            await tester.tapAt(Offset(field.right - 24, sticker.center.dy));
            await tester.pump();

            expect(focusNode.hasFocus, isTrue);
          } finally {
            debugDefaultTargetPlatformOverride = null;
          }
        },
      );
    });

    group('reply and edit', () {
      testWidgets('announces the reply line as a button that cancels', (
        tester,
      ) async {
        await tester.pumpWidget(
          input(replyToDisplayName: 'alice', onCancelReply: () {}),
        );

        final label = '${l10n.commentReplyToPrefix} alice';
        expect(
          tester.getSemantics(find.text(label)),
          isSemantics(
            label: '$label\n${l10n.commonCancel}',
            isButton: true,
            hasTapAction: true,
          ),
        );
      });

      testWidgets('announces the edit line as a button that cancels', (
        tester,
      ) async {
        await tester.pumpWidget(input(isEditing: true, onCancelEdit: () {}));

        expect(
          tester.getSemantics(find.text(l10n.commentsInputEditingLabel)),
          isSemantics(
            label: '${l10n.commentsInputEditingLabel}\n${l10n.commonCancel}',
            isButton: true,
            hasTapAction: true,
          ),
        );
      });

      testWidgets('says who the reply is to and cancels it on tap', (
        tester,
      ) async {
        var cancelled = false;
        await tester.pumpWidget(
          input(
            replyToDisplayName: 'alice',
            onCancelReply: () => cancelled = true,
          ),
        );

        await tester.tap(find.text('${l10n.commentReplyToPrefix} alice'));
        await tester.pump();

        expect(cancelled, isTrue);
      });

      testWidgets('cancels an edit from its label', (tester) async {
        var cancelled = false;
        await tester.pumpWidget(
          input(isEditing: true, onCancelEdit: () => cancelled = true),
        );

        await tester.tap(find.text(l10n.commentsInputEditingLabel));
        await tester.pump();

        expect(cancelled, isTrue);
      });
    });

    group('mentions', () {
      testWidgets('keeps the focused field when suggestions open and close', (
        tester,
      ) async {
        await tester.pumpWidget(input());
        await focus(tester);
        final field = tester.state<EditableTextState>(
          find.byType(EditableText),
        );

        await tester.pumpWidget(
          input(
            mentionSuggestions: [
              MentionSuggestion(
                pubkey: testPubkeyFromSeed(1),
                displayName: 'Alice',
              ),
            ],
          ),
        );
        await tester.pump();
        expect(
          tester.state<EditableTextState>(find.byType(EditableText)),
          same(field),
        );
        expect(focusNode.hasFocus, isTrue);

        await tester.pumpWidget(input());
        await tester.pump();
        expect(
          tester.state<EditableTextState>(find.byType(EditableText)),
          same(field),
        );
        expect(focusNode.hasFocus, isTrue);
      });

      testWidgets('draws its top divider only while no one is suggested', (
        tester,
      ) async {
        await tester.pumpWidget(input());
        expect(
          find.descendant(
            of: find.byType(CommentInput),
            matching: find.byType(Divider),
          ),
          findsOneWidget,
        );

        await tester.pumpWidget(
          input(
            mentionSuggestions: [
              MentionSuggestion(
                pubkey: testPubkeyFromSeed(1),
                displayName: 'Alice',
              ),
            ],
          ),
        );
        expect(
          find.descendant(
            of: find.byType(CommentInput),
            matching: find.byType(Divider),
          ),
          findsNothing,
        );
      });

      testWidgets('fills the suggestions with the color of the field', (
        tester,
      ) async {
        await tester.pumpWidget(
          input(
            mentionSuggestions: [
              MentionSuggestion(
                pubkey: testPubkeyFromSeed(1),
                displayName: 'Alice',
              ),
            ],
          ),
        );

        final colors = tester.element(find.byType(CommentInput)).vineColors;
        expect(
          tester
              .widget<MentionOverlay>(find.byType(MentionOverlay))
              .backgroundColor,
          equals(colors.surfaceContainer),
        );
      });

      testWidgets('keeps the same gap above the suggestions as below them', (
        tester,
      ) async {
        await tester.pumpWidget(
          input(
            mentionSuggestions: [
              MentionSuggestion(
                pubkey: testPubkeyFromSeed(1),
                displayName: 'Alice',
              ),
            ],
          ),
        );

        final composer = tester.getRect(find.byType(CommentInput));
        final panel = tester.getRect(find.byType(MentionOverlay));
        // The bubble the field sits in, below the bar's own top padding.
        final bubble = tester.getRect(
          find
              .ancestor(
                of: find.byType(TextField),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final above = panel.top - composer.top;

        expect(above, greaterThan(0));
        expect(bubble.top - panel.bottom, equals(above));
      });

      testWidgets('reports the query typed after @', (tester) async {
        final queries = <String>[];
        await tester.pumpWidget(input(onMentionQuery: queries.add));

        await tester.enterText(find.byType(TextField), '@gar');
        await tester.pump();

        expect(queries.last, 'gar');
      });

      testWidgets('selected mention callback receives the hex pubkey', (
        tester,
      ) async {
        final pubkey = testPubkeyFromSeed(1);
        String? selectedPubkey;
        String? selectedDisplayName;
        int? selectedStart;
        int? selectedEnd;

        await tester.pumpWidget(
          input(
            mentionSuggestions: [
              MentionSuggestion(pubkey: pubkey, displayName: 'GaryVee'),
            ],
            onMentionSelected: (pubkey, displayName, start, end) {
              selectedPubkey = pubkey;
              selectedDisplayName = displayName;
              selectedStart = start;
              selectedEnd = end;
            },
          ),
        );

        await tester.enterText(find.byType(TextField), '@gar');
        await tester.pump();
        await tester.tap(find.text('GaryVee'));
        await tester.pump();

        expect(controller.text, '@GaryVee ');
        expect(selectedPubkey, pubkey);
        expect(selectedDisplayName, 'GaryVee');
        expect(selectedStart, 0);
        expect(selectedEnd, 8);
      });
    });
  });
}
