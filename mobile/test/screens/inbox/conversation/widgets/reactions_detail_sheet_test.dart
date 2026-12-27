// ABOUTME: Widget tests for the "who reacted" sheet (ReactionsDetailSheet).
// ABOUTME: Covers reactor listing and own-row remove / retry dispatch through
// ABOUTME: the cubit re-provided above the modal via contentWrapper.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/dm/reactions/conversation_reactions_cubit.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/inbox/conversation/widgets/reactions_detail_sheet.dart';
import 'package:openvine/screens/inbox/widgets/moderation_identity.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:riverpod/misc.dart' show Override;

import '../../../../helpers/retired_key_custody.dart';
import '../../../../helpers/test_provider_overrides.dart';

class _MockConversationReactionsCubit
    extends MockBloc<ConversationReactionsEvent, ConversationReactionsState>
    implements ConversationReactionsCubit {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  const ownerPubkey =
      '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
  const otherPubkey =
      'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
  const conversationId =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const messageId =
      'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

  DmReaction makeReaction({
    required String id,
    required String reactorPubkey,
    required String emoji,
    int createdAt = 1_700_000_000,
    DmReactionPublishStatus publishStatus = DmReactionPublishStatus.sent,
  }) {
    return DmReaction(
      id: id,
      conversationId: conversationId,
      targetMessageId: messageId,
      targetMessageAuthor: otherPubkey,
      reactorPubkey: reactorPubkey,
      emoji: emoji,
      createdAt: createdAt,
      ownerPubkey: ownerPubkey,
      publishStatus: publishStatus,
    );
  }

  Widget host(
    _MockConversationReactionsCubit cubit, {
    List<Override> additionalOverrides = const <Override>[],
    Locale? locale,
    bool removalEnabled = true,
  }) {
    return testMaterialApp(
      additionalOverrides: additionalOverrides,
      locale: locale,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => ReactionsDetailSheet.show(
                context: context,
                cubit: cubit,
                conversationId: conversationId,
                messageId: messageId,
                messageAuthorPubkey: otherPubkey,
                ownerPubkey: ownerPubkey,
                removalEnabled: removalEnabled,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
  }

  group('ReactionsDetailSheet', () {
    late _MockConversationReactionsCubit cubit;

    setUp(() {
      cubit = _MockConversationReactionsCubit();
      when(() => cubit.isClosed).thenReturn(false);
    });

    void primeState(List<DmReaction> reactions) {
      final state = ConversationReactionsState(
        reactionsByMessageId: {messageId: reactions},
      );
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, Stream.value(state), initialState: state);
    }

    Future<void> open(
      WidgetTester tester, {
      bool settle = true,
      bool removalEnabled = true,
    }) async {
      await tester.pumpWidget(host(cubit, removalEnabled: removalEnabled));
      await tester.pump();
      await tester.tap(find.text('open'));
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump(const Duration(milliseconds: 500));
      }
    }

    testWidgets('lists each reactor with their emoji and a remove action', (
      tester,
    ) async {
      primeState([
        makeReaction(id: 'own1', reactorPubkey: ownerPubkey, emoji: '🔥'),
        makeReaction(
          id: 'other1',
          reactorPubkey: otherPubkey,
          emoji: '😂',
          createdAt: 1_700_000_001,
          publishStatus: DmReactionPublishStatus.received,
        ),
      ]);

      await open(tester);

      expect(find.text(l10n.dmReactionsSheetTitle), findsOneWidget);
      expect(find.text('🔥'), findsOneWidget);
      expect(find.text('😂'), findsOneWidget);
      // Own row offers remove; the other participant's row does not.
      expect(find.text(l10n.dmReactionRemoveAction), findsOneWidget);
    });

    testWidgets('reactor avatar renders as a circle, not a clipped square', (
      tester,
    ) async {
      primeState([
        makeReaction(id: 'own1', reactorPubkey: ownerPubkey, emoji: '🔥'),
      ]);

      await open(tester);

      // cornerRadius == size / 2 makes the avatar (and its own border) a true
      // circle, so no external clip slices the border into arcs.
      final avatar = tester.widget<UserAvatar>(find.byType(UserAvatar));
      expect(avatar.cornerRadius, avatar.size / 2);
      expect(
        find.ancestor(
          of: find.byType(UserAvatar),
          matching: find.byType(ClipOval),
        ),
        findsNothing,
      );
    });

    testWidgets('tapping own row dispatches a toggle (remove) and closes', (
      tester,
    ) async {
      primeState([
        makeReaction(id: 'own1', reactorPubkey: ownerPubkey, emoji: '🔥'),
      ]);

      await open(tester);
      await tester.tap(find.text(l10n.dmReactionRemoveAction));
      await tester.pumpAndSettle();

      verify(
        () => cubit.add(
          const ConversationReactionToggled(
            conversationId: conversationId,
            messageId: messageId,
            messageAuthorPubkey: otherPubkey,
            emoji: '🔥',
          ),
        ),
      ).called(1);
      // Sheet dismissed after removal.
      expect(find.text(l10n.dmReactionsSheetTitle), findsNothing);
    });

    testWidgets(
      'removing your only reaction closes the sheet without navigating back',
      (tester) async {
        // Reproduces the double-pop: tapping the own row pops the sheet in
        // `_onOwnTap`, then the cubit emits an empty list (the optimistic
        // removal) which made the empty-state auto-close pop a SECOND time —
        // falling through to dismiss the conversation screen underneath.
        final controller =
            StreamController<ConversationReactionsState>.broadcast();
        addTearDown(controller.close);

        final initial = ConversationReactionsState(
          reactionsByMessageId: {
            messageId: [
              makeReaction(id: 'own1', reactorPubkey: ownerPubkey, emoji: '🔥'),
            ],
          },
        );
        when(() => cubit.state).thenReturn(initial);
        whenListen(cubit, controller.stream, initialState: initial);

        await tester.pumpWidget(
          testMaterialApp(
            home: Builder(
              builder: (homeContext) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(homeContext).push(
                      MaterialPageRoute<void>(
                        builder: (pageContext) => Scaffold(
                          body: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('conversation'),
                                ElevatedButton(
                                  onPressed: () => ReactionsDetailSheet.show(
                                    context: pageContext,
                                    cubit: cubit,
                                    conversationId: conversationId,
                                    messageId: messageId,
                                    messageAuthorPubkey: otherPubkey,
                                    ownerPubkey: ownerPubkey,
                                  ),
                                  child: const Text('open'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    child: const Text('go'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('go'));
        await tester.pumpAndSettle();
        expect(find.text('conversation'), findsOneWidget);

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text(l10n.dmReactionsSheetTitle), findsOneWidget);

        // Tap own remove → `_onOwnTap` pops the sheet + dispatches the toggle.
        await tester.tap(find.text(l10n.dmReactionRemoveAction));
        await tester.pump();

        // The real cubit then emits the optimistic-removed (now empty) state.
        controller.add(const ConversationReactionsState());
        await tester.pumpAndSettle();

        // Sheet is dismissed, but the conversation screen stays put — no
        // spurious back-navigation.
        expect(find.text(l10n.dmReactionsSheetTitle), findsNothing);
        expect(find.text('conversation'), findsOneWidget);
      },
    );

    testWidgets('tapping own failed row dispatches a retry request', (
      tester,
    ) async {
      primeState([
        makeReaction(
          id: 'own1',
          reactorPubkey: ownerPubkey,
          emoji: '🔥',
          publishStatus: DmReactionPublishStatus.failed,
        ),
      ]);

      await open(tester);
      expect(find.text(l10n.dmReactionRetryAction), findsOneWidget);

      await tester.tap(find.text(l10n.dmReactionRetryAction));
      await tester.pump();

      verify(
        () => cubit.add(
          const ConversationReactionRetryRequested(
            rumorId: 'own1',
            messageId: messageId,
            messageAuthorPubkey: otherPubkey,
            emoji: '🔥',
          ),
        ),
      ).called(1);
    });

    testWidgets('tapping own unconfirmed row dispatches a retry request '
        '(#8516)', (tester) async {
      primeState([
        makeReaction(
          id: 'own1',
          reactorPubkey: ownerPubkey,
          emoji: '🔥',
          publishStatus: DmReactionPublishStatus.unconfirmed,
        ),
      ]);

      await open(tester);
      expect(find.text(l10n.dmReactionRetryAction), findsOneWidget);
      expect(find.text(l10n.dmReactionRemoveAction), findsNothing);

      await tester.tap(find.text(l10n.dmReactionRetryAction));
      await tester.pump();

      verify(
        () => cubit.add(
          const ConversationReactionRetryRequested(
            rumorId: 'own1',
            messageId: messageId,
            messageAuthorPubkey: otherPubkey,
            emoji: '🔥',
          ),
        ),
      ).called(1);
    });

    testWidgets('own unconfirmed row says it could not be sent (#8516)', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      primeState([
        makeReaction(
          id: 'own1',
          reactorPubkey: ownerPubkey,
          emoji: '🔥',
          publishStatus: DmReactionPublishStatus.unconfirmed,
        ),
      ]);

      await open(tester);

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label ==
                  l10n.dmReactionChipUnconfirmedA11yLabel('🔥'),
        ),
        findsOneWidget,
      );

      semantics.dispose();
    });

    testWidgets('a refused removal offers a confirmed kind-5 retry', (
      tester,
    ) async {
      primeState([
        makeReaction(
          id: 'own1',
          reactorPubkey: ownerPubkey,
          emoji: '🔥',
          publishStatus: DmReactionPublishStatus.removalRefused,
        ),
      ]);

      await open(tester);
      expect(find.text(l10n.dmReactionRetryAction), findsOneWidget);

      await tester.tap(find.text(l10n.dmReactionRetryAction));
      await tester.pumpAndSettle();
      expect(find.text(l10n.dmReactionRemovalRefusedTitle), findsOneWidget);
      expect(find.text(l10n.dmReactionRemovalRefusedDetails), findsOneWidget);

      await tester.tap(find.text(l10n.authTryAgain));
      await tester.pumpAndSettle();

      verify(
        () => cubit.add(
          const ConversationReactionRemovalRetryRequested(
            rumorId: 'own1',
            messageAuthorPubkey: otherPubkey,
          ),
        ),
      ).called(1);
    });

    testWidgets('cancelling a refused removal prompt does not retry', (
      tester,
    ) async {
      primeState([
        makeReaction(
          id: 'own1',
          reactorPubkey: ownerPubkey,
          emoji: '🔥',
          publishStatus: DmReactionPublishStatus.removalRefused,
        ),
      ]);

      await open(tester);
      await tester.tap(find.text(l10n.dmReactionRetryAction));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.commonCancel));
      await tester.pumpAndSettle();

      verifyNever(
        () => cubit.add(
          const ConversationReactionRemovalRetryRequested(
            rumorId: 'own1',
            messageAuthorPubkey: otherPubkey,
          ),
        ),
      );
    });

    testWidgets('own pending and failed rows expose state semantics', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      primeState([
        makeReaction(
          id: 'own-pending',
          reactorPubkey: ownerPubkey,
          emoji: '🔥',
          publishStatus: DmReactionPublishStatus.pending,
        ),
        makeReaction(
          id: 'own-failed',
          reactorPubkey: ownerPubkey,
          emoji: '😂',
          createdAt: 1_700_000_001,
          publishStatus: DmReactionPublishStatus.failed,
        ),
      ]);

      await open(tester, settle: false);

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label ==
                  l10n.dmReactionChipPendingA11yLabel('🔥'),
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label ==
                  l10n.dmReactionChipUnconfirmedA11yLabel('😂'),
        ),
        findsOneWidget,
      );

      semantics.dispose();
    });

    testWidgets('own refused-removal row announces the retry, not the plain '
        'own-reaction label', (tester) async {
      final semantics = tester.ensureSemantics();
      primeState([
        makeReaction(
          id: 'own-removal-refused',
          reactorPubkey: ownerPubkey,
          emoji: '🔥',
          publishStatus: DmReactionPublishStatus.removalRefused,
        ),
      ]);

      await open(tester);

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label ==
                  l10n.dmReactionRemovalRefusedA11yLabel('🔥'),
        ),
        findsOneWidget,
      );
      // Deleting the refused arm falls through to the own-reaction label, which
      // is grammatical and localized — so only its absence proves which arm ran.
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == l10n.dmReactionChipOwnA11yLabel('🔥'),
        ),
        findsNothing,
      );

      semantics.dispose();
    });

    testWidgets('a closed thread keeps the plain own-reaction label on a '
        'refused removal, promising no retry', (tester) async {
      final semantics = tester.ensureSemantics();
      primeState([
        makeReaction(
          id: 'own-removal-refused',
          reactorPubkey: ownerPubkey,
          emoji: '🔥',
          publishStatus: DmReactionPublishStatus.removalRefused,
        ),
      ]);

      await open(tester, removalEnabled: false);

      // `removalEnabled: false` collapses the trailing to a bare emoji, so the
      // row must not announce a retry it cannot perform. Priming the *refused*
      // status is what makes this discriminating: the `!canRetract` guard and
      // the status switch below it disagree, so only the guard running first
      // produces the plain label.
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == l10n.dmReactionChipOwnA11yLabel('🔥'),
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label ==
                  l10n.dmReactionRemovalRefusedA11yLabel('🔥'),
        ),
        findsNothing,
      );

      semantics.dispose();
    });

    // A settled own reaction reads the plain label. `received` is reachable on
    // an own row: a reaction made on another device, or re-synced, arrives
    // from relays with no local publish status (#8697).
    group('settled own reaction', () {
      for (final status in [
        DmReactionPublishStatus.sent,
        DmReactionPublishStatus.blocked,
        DmReactionPublishStatus.received,
      ]) {
        testWidgets('announces the plain own-reaction label when '
            '${status.name}', (tester) async {
          final semantics = tester.ensureSemantics();
          primeState([
            makeReaction(
              id: 'own-${status.name}',
              reactorPubkey: ownerPubkey,
              emoji: '🔥',
              publishStatus: status,
            ),
          ]);

          await open(tester);

          // The row offers Remove, so the label comes from the status
          // switch rather than the closed-thread branch above it.
          expect(find.text(l10n.dmReactionRemoveAction), findsOneWidget);
          // Read from the semantics tree: what a screen reader is given.
          expect(
            find.bySemanticsLabel(
              RegExp(RegExp.escape(l10n.dmReactionChipOwnA11yLabel('🔥'))),
            ),
            findsOneWidget,
          );

          semantics.dispose();
        });
      }
    });

    // Each row is one screen-reader stop. The row's label used to sit on a node
    // with no tap action while the tap went to a second node reading the
    // visible text, so activating the announced label did nothing.
    group('screen reader', () {
      testWidgets('a settled own row is one stop that removes the reaction', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        primeState([
          makeReaction(id: 'own1', reactorPubkey: ownerPubkey, emoji: '🔥'),
        ]);

        await open(tester);

        final label = l10n.dmReactionChipOwnA11yLabel('🔥');
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(
            label: label,
            hint: l10n.dmReactionRemoveAction,
            isButton: true,
            hasTapAction: true,
            isFocusable: true,
          ),
        );
        // The visible "Remove" is not a second stop of its own.
        expect(
          find.bySemanticsLabel(
            RegExp(RegExp.escape(l10n.dmReactionRemoveAction)),
          ),
          findsNothing,
        );

        tester.semantics.tap(find.semantics.byLabel(label));
        await tester.pumpAndSettle();

        verify(
          () => cubit.add(
            const ConversationReactionToggled(
              conversationId: conversationId,
              messageId: messageId,
              messageAuthorPubkey: otherPubkey,
              emoji: '🔥',
            ),
          ),
        ).called(1);
        semantics.dispose();
      });

      testWidgets('a failed own row is one stop that retries the reaction', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        primeState([
          makeReaction(
            id: 'own1',
            reactorPubkey: ownerPubkey,
            emoji: '🔥',
            publishStatus: DmReactionPublishStatus.failed,
          ),
        ]);

        await open(tester);

        final label = l10n.dmReactionChipUnconfirmedA11yLabel('🔥');
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
        expect(
          find.bySemanticsLabel(
            RegExp(RegExp.escape(l10n.dmReactionRetryAction)),
          ),
          findsNothing,
        );

        tester.semantics.tap(find.semantics.byLabel(label));
        await tester.pump();

        verify(
          () => cubit.add(
            const ConversationReactionRetryRequested(
              rumorId: 'own1',
              messageId: messageId,
              messageAuthorPubkey: otherPubkey,
              emoji: '🔥',
            ),
          ),
        ).called(1);
        semantics.dispose();
      });

      testWidgets('a pending own row is announced but cannot be activated', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        primeState([
          makeReaction(
            id: 'own1',
            reactorPubkey: ownerPubkey,
            emoji: '🔥',
            publishStatus: DmReactionPublishStatus.pending,
          ),
        ]);

        await open(tester, settle: false);

        final label = l10n.dmReactionChipPendingA11yLabel('🔥');
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: false, hasTapAction: false),
        );
        semantics.dispose();
      });

      testWidgets('an own row on a closed thread offers no action', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        primeState([
          makeReaction(id: 'own1', reactorPubkey: ownerPubkey, emoji: '🔥'),
        ]);

        await open(tester, removalEnabled: false);

        final label = l10n.dmReactionChipOwnA11yLabel('🔥');
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(
            label: label,
            hint: '',
            isButton: false,
            hasTapAction: false,
          ),
        );
        semantics.dispose();
      });

      testWidgets("another reactor's row reads its label alone", (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        primeState([
          makeReaction(
            id: 'other1',
            reactorPubkey: otherPubkey,
            emoji: '😂',
            publishStatus: DmReactionPublishStatus.received,
          ),
        ]);

        await open(tester);

        // The reactor's name varies with profile resolution; the rest of the
        // label does not, and nothing else may be appended to it.
        final reactedWith = l10n.dmReactionChipOtherA11yLabel('', '😂').trim();
        final row = find.bySemanticsLabel(
          RegExp('${RegExp.escape(reactedWith)}\$'),
        );
        expect(row, findsOneWidget);
        expect(
          tester.getSemantics(row),
          isSemantics(isButton: false, hasTapAction: false),
        );
        semantics.dispose();
      });
    });

    // Official branding follows recorded custody (#9963). A reactor can be any
    // participant, so the sheet resolves it through the same helpers as the
    // inbox row.
    group('a retired moderation key as reactor, by recorded custody (#9963)', () {
      final retired = shippedRetiredKey;

      Future<void> openAs(
        WidgetTester tester,
        RetiredKeyCustody custody,
      ) async {
        primeState([
          makeReaction(
            id: 'retired1',
            reactorPubkey: retired,
            emoji: '😂',
            publishStatus: DmReactionPublishStatus.received,
          ),
        ]);

        await tester.pumpWidget(
          host(
            cubit,
            additionalOverrides: [
              retiredKeyCustody(custody),
              // The key's holder controls its kind-0, so the test gives it one
              // that tries to look official.
              userProfileReactiveProvider(retired).overrideWith(
                (ref) => Stream.value(
                  UserProfile(
                    pubkey: retired,
                    displayName: 'Looks Official',
                    picture: 'https://example.invalid/looks-official.png',
                    rawData: const {},
                    createdAt: DateTime(2026),
                    eventId: 'c' * 64,
                  ),
                ),
              ),
              profileVanishedProvider(retired).overrideWith((ref) => false),
            ],
          ),
        );
        await tester.pump();
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
      }

      for (final custody in keptCustodies) {
        testWidgets("${custody.name}: Divine's name and brand mark", (
          tester,
        ) async {
          await openAs(tester, custody);

          expect(find.text(l10n.inboxSupportRowTitle), findsOneWidget);
          expect(
            tester.widget<UserAvatar>(find.byType(UserAvatar)).contentOverride,
            isA<ModerationAvatar>(),
          );
        });
      }

      for (final custody in withdrawnCustodies) {
        testWidgets('${custody.name}: neutral label, no brand mark, no photo', (
          tester,
        ) async {
          await openAs(tester, custody);

          expect(find.text(l10n.dmFormerModerationAccountName), findsOneWidget);
          expect(find.text('Looks Official'), findsNothing);
          final avatar = tester.widget<UserAvatar>(find.byType(UserAvatar));
          expect(avatar.imageUrl, isNull);
          expect(avatar.contentOverride, isNull);
        });
      }
    });

    group('deleted accounts', () {
      const picture = 'https://example.com/alice.jpg';

      UserProfile aliceProfile() => UserProfile(
        pubkey: otherPubkey,
        displayName: 'Alice',
        picture: picture,
        rawData: const {},
        createdAt: DateTime(2026),
        eventId:
            'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
      );

      Future<void> openWith(
        WidgetTester tester, {
        required bool vanished,
        Locale? locale,
      }) async {
        primeState([
          makeReaction(
            id: 'other1',
            reactorPubkey: otherPubkey,
            emoji: '😂',
            publishStatus: DmReactionPublishStatus.received,
          ),
        ]);

        await tester.pumpWidget(
          host(
            cubit,
            locale: locale,
            additionalOverrides: [
              // A profile row that outlived its vanish tombstone: `watchProfile`
              // is an ungated `select(userProfiles)`, so the sheet sees it.
              userProfileReactiveProvider(
                otherPubkey,
              ).overrideWith((ref) => Stream.value(aliceProfile())),
              profileVanishedProvider(
                otherPubkey,
              ).overrideWith((ref) => vanished),
            ],
          ),
        );
        await tester.pump();
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
      }

      testWidgets('names a vanished reactor for the state, not a handle', (
        tester,
      ) async {
        await openWith(tester, vanished: true);

        expect(find.text(l10n.profileDeletedAccountName), findsOneWidget);
        expect(find.text('Alice'), findsNothing);
        // The vanish evicts the cached profile, so a sheet without the check
        // does not fall back to the last known name — it falls all the way
        // through to a generated "Adjective Animal N" the viewer never saw.
        expect(
          find.text(UserProfile.defaultDisplayNameFor(otherPubkey)),
          findsNothing,
        );
      });

      testWidgets("drops a vanished reactor's avatar", (tester) async {
        await openWith(tester, vanished: true);

        expect(
          tester.widget<UserAvatar>(find.byType(UserAvatar)).imageUrl,
          isNull,
        );
      });

      testWidgets(
        'names the vanished reactor for the state in the a11y label',
        (tester) async {
          await openWith(tester, vanished: true);

          // The row's label is the only place the reactor's name reaches
          // assistive tech, so it has to name the state too — a screen-reader
          // user would otherwise hear the generated handle the sheet no longer
          // shows.
          // The row's one node carries that label alone; the avatar and the
          // title are excluded, so nothing may add the hidden identity back.
          final announced = tester.semantics.find(find.byType(ListTile)).label;
          expect(
            announced,
            equals(
              l10n.dmReactionChipOtherA11yLabel(
                l10n.profileDeletedAccountName,
                '😂',
              ),
            ),
          );
          expect(announced, isNot(contains('Alice')));
          expect(
            announced,
            isNot(contains(UserProfile.defaultDisplayNameFor(otherPubkey))),
          );
        },
      );

      testWidgets('reads the deleted-account copy from l10n', (tester) async {
        await openWith(tester, vanished: true, locale: const Locale('de'));

        final de = lookupAppLocalizations(const Locale('de'));
        expect(find.text(de.profileDeletedAccountName), findsOneWidget);
      });

      testWidgets('leaves a live reactor untouched', (tester) async {
        await openWith(tester, vanished: false);

        expect(find.text('Alice'), findsOneWidget);
        expect(find.text(l10n.profileDeletedAccountName), findsNothing);
        expect(
          tester.widget<UserAvatar>(find.byType(UserAvatar)).imageUrl,
          picture,
        );
      });
    });
  });
}
