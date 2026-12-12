// ABOUTME: Tests RenameGroupView: the name field, when Save works, and what
// ABOUTME: a saved or failed rename and a denied group do, from mocked cubits.

import 'package:bloc_test/bloc_test.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show DmConversation;
import 'package:openvine/blocs/dm/conversation/conversation_participants_cubit.dart';
import 'package:openvine/blocs/dm/rename_group/rename_group_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/screens/inbox/conversation/conversation_page.dart';
import 'package:openvine/screens/inbox/rename_group/rename_group_page.dart';

import '../../../helpers/go_router.dart';
import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockParticipantsCubit extends MockCubit<ConversationParticipantsState>
    implements ConversationParticipantsCubit {}

class _MockRenameGroupCubit extends MockCubit<RenameGroupState>
    implements RenameGroupCubit {}

class _MockDmRepository extends Mock implements DmRepository {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

const _conversationId =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
final String _alice = testPubkeyFromSeed(2);
final String _bob = testPubkeyFromSeed(3);

/// Collects what the screen hands to screen readers.
List<Object?> _captureAnnouncements(WidgetTester tester) {
  final announced = <Object?>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
    SystemChannels.accessibility,
    (message) async {
      if (message is Map && message['type'] == 'announce') {
        announced.add((message['data'] as Map?)?['message']);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(
          SystemChannels.accessibility,
          null,
        ),
  );
  return announced;
}

void main() {
  group(RenameGroupView, () {
    late _MockParticipantsCubit participantsCubit;
    late _MockRenameGroupCubit renameCubit;
    late MockGoRouter goRouter;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() {
      participantsCubit = _MockParticipantsCubit();
      renameCubit = _MockRenameGroupCubit();
      goRouter = MockGoRouter();
      when(() => participantsCubit.conversationId).thenReturn(_conversationId);
      when(() => participantsCubit.state).thenReturn(
        ConversationParticipantsState(
          status: ConversationParticipantsStatus.ready,
          participantPubkeys: [_alice, _bob],
        ),
      );
      when(() => goRouter.canPop()).thenReturn(true);
      when(() => goRouter.pop<Object?>()).thenReturn(null);
      when(() => goRouter.go(any())).thenReturn(null);
      when(() => renameCubit.save(any())).thenAnswer((_) async {});
    });

    void givenRename(
      RenameGroupState state, {
      Stream<RenameGroupState>? stream,
    }) {
      whenListen(
        renameCubit,
        stream ?? const Stream<RenameGroupState>.empty(),
        initialState: state,
      );
    }

    Widget buildSubject() => MockGoRouterProvider(
      goRouter: goRouter,
      child: testMaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ConversationParticipantsCubit>.value(
              value: participantsCubit,
            ),
            BlocProvider<RenameGroupCubit>.value(value: renameCubit),
          ],
          child: RenameGroupView(isBlockedByUs: (_) => false),
        ),
      ),
    );

    DivineButton saveButton(WidgetTester tester) => tester.widget<DivineButton>(
      find.widgetWithText(DivineButton, l10n.inboxRenameGroupSave),
    );

    group('renders', () {
      testWidgets('the title, and a progress indicator while the name loads', (
        tester,
      ) async {
        givenRename(const RenameGroupState());
        await tester.pumpWidget(buildSubject());

        expect(find.text(l10n.inboxRenameGroup), findsOneWidget);
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        expect(find.byType(DivineTextField), findsNothing);
      });

      testWidgets('the field filled with the group name, limited to the '
          'longest name Divine sends', (tester) async {
        givenRename(
          const RenameGroupState(
            status: RenameGroupStatus.editing,
            name: 'Pier crew',
            currentName: 'Pier crew',
          ),
        );
        await tester.pumpWidget(buildSubject());

        expect(find.text(l10n.inboxGroupNameLabel), findsOneWidget);
        expect(
          tester
              .widget<EditableText>(find.byType(EditableText))
              .controller
              .text,
          equals('Pier crew'),
        );
        expect(
          tester
              .widget<DivineTextField>(find.byType(DivineTextField))
              .maxLength,
          equals(maxDmGroupSubjectLength),
        );
      });

      testWidgets('the inbox redirect when the group is denied', (
        tester,
      ) async {
        when(() => participantsCubit.state).thenReturn(
          const ConversationParticipantsState(
            status: ConversationParticipantsStatus.denied,
          ),
        );
        givenRename(const RenameGroupState());
        await tester.pumpWidget(buildSubject());

        expect(find.byType(DeniedConversationRedirect), findsOneWidget);
        expect(find.byType(DivineTextField), findsNothing);
      });
    });

    group('interactions', () {
      testWidgets('typing goes to the cubit', (tester) async {
        givenRename(const RenameGroupState(status: RenameGroupStatus.editing));
        await tester.pumpWidget(buildSubject());

        await tester.enterText(find.byType(EditableText), 'Night swim');

        verify(() => renameCubit.nameChanged('Night swim')).called(1);
      });

      // A name is one line: a pasted line break would go out inside it.
      testWidgets('keeps a pasted name on one line', (tester) async {
        givenRename(const RenameGroupState(status: RenameGroupStatus.editing));
        await tester.pumpWidget(buildSubject());

        await tester.enterText(find.byType(EditableText), 'Night\nswim');

        verify(() => renameCubit.nameChanged('Nightswim')).called(1);
      });

      // Flutter's own one-line filter takes out a line feed only, and the
      // thread lays out every other hard break as a new line.
      testWidgets('turns each other pasted line break into a space', (
        tester,
      ) async {
        givenRename(const RenameGroupState(status: RenameGroupStatus.editing));
        await tester.pumpWidget(buildSubject());

        await tester.enterText(
          find.byType(EditableText),
          'Night\rswim\u2028at\u0085dawn',
        );

        verify(() => renameCubit.nameChanged('Night swim at dawn')).called(1);
      });

      testWidgets('Save is off for a name Save refuses', (tester) async {
        givenRename(
          const RenameGroupState(
            status: RenameGroupStatus.editing,
            name: 'Pier crew',
            currentName: 'Pier crew',
          ),
        );
        await tester.pumpWidget(buildSubject());

        expect(saveButton(tester).onPressed, isNull);
      });

      testWidgets('Save is off until the members are known', (tester) async {
        when(
          () => participantsCubit.state,
        ).thenReturn(const ConversationParticipantsState());
        givenRename(
          const RenameGroupState(
            status: RenameGroupStatus.editing,
            name: 'Night swim',
            currentName: 'Pier crew',
          ),
        );
        await tester.pumpWidget(buildSubject());

        expect(saveButton(tester).onPressed, isNull);
      });

      testWidgets('Save sends the name to the other members', (tester) async {
        givenRename(
          const RenameGroupState(
            status: RenameGroupStatus.editing,
            name: 'Night swim',
            currentName: 'Pier crew',
          ),
        );
        await tester.pumpWidget(buildSubject());

        await tester.tap(find.text(l10n.inboxRenameGroupSave));
        await tester.pump();

        verify(() => renameCubit.save([_alice, _bob])).called(1);
      });

      testWidgets('Done on the keyboard saves too', (tester) async {
        givenRename(
          const RenameGroupState(
            status: RenameGroupStatus.editing,
            name: 'Night swim',
            currentName: 'Pier crew',
          ),
        );
        await tester.pumpWidget(buildSubject());

        await tester.showKeyboard(find.byType(EditableText));
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        verify(() => renameCubit.save([_alice, _bob])).called(1);
      });

      testWidgets('a saved rename closes the screen', (tester) async {
        const editing = RenameGroupState(
          status: RenameGroupStatus.editing,
          name: 'Night swim',
          currentName: 'Pier crew',
        );
        givenRename(
          editing,
          stream: Stream.value(
            editing.copyWith(status: RenameGroupStatus.saved),
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        verify(() => goRouter.pop<Object?>()).called(1);
      });

      testWidgets('a failed rename says so and stays open', (tester) async {
        const editing = RenameGroupState(
          status: RenameGroupStatus.editing,
          name: 'Night swim',
          currentName: 'Pier crew',
        );
        givenRename(
          editing,
          stream: Stream.value(
            editing.copyWith(status: RenameGroupStatus.failed),
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.text(l10n.inboxRenameGroupFailed), findsOneWidget);
        verifyNever(() => goRouter.pop<Object?>());
      });

      testWidgets('a failed rename tells a screen reader too', (tester) async {
        final announced = _captureAnnouncements(tester);
        const editing = RenameGroupState(
          status: RenameGroupStatus.editing,
          name: 'Night swim',
          currentName: 'Pier crew',
        );
        givenRename(
          editing,
          stream: Stream.value(
            editing.copyWith(status: RenameGroupStatus.failed),
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(announced, contains(l10n.inboxRenameGroupFailed));
      });

      testWidgets('back from a screen opened by link goes to the group', (
        tester,
      ) async {
        when(() => goRouter.canPop()).thenReturn(false);
        givenRename(const RenameGroupState(status: RenameGroupStatus.editing));
        await tester.pumpWidget(buildSubject());

        await tester.tap(find.byType(DiVineAppBarLeading));
        await tester.pump();

        verify(
          () => goRouter.go(ConversationPage.pathForId(_conversationId)),
        ).called(1);
      });
    });
  });

  // The real page, so the blocklist it reads is the one Save obeys. A rename
  // is a message to every member, so it is allowed only where the thread
  // itself can be written (#7025, #10150).
  group(RenameGroupPage, () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    group('Save', () {
      late _MockDmRepository dmRepository;
      late _MockContentBlocklistRepository blocklist;

      setUp(() {
        dmRepository = _MockDmRepository();
        blocklist = _MockContentBlocklistRepository();
        when(() => blocklist.isBlocked(any())).thenReturn(false);
      });

      Widget buildPage({List<String>? participantPubkeys}) => testMaterialApp(
        home: RenameGroupPage(
          conversationId: _conversationId,
          participantPubkeys: participantPubkeys ?? [_alice, _bob],
          currentName: 'Pier crew',
        ),
        additionalOverrides: [
          dmRepositoryProvider.overrideWithValue(dmRepository),
          isDmRestrictedProvider.overrideWithValue(false),
          contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
        ],
      );

      Future<void> typeNewName(
        WidgetTester tester, {
        List<String>? participantPubkeys,
      }) async {
        await tester.pumpWidget(
          buildPage(participantPubkeys: participantPubkeys),
        );
        await tester.enterText(find.byType(EditableText), 'Night swim');
        await tester.pump();
      }

      VoidCallback? onSave(WidgetTester tester) => tester
          .widget<DivineButton>(
            find.widgetWithText(DivineButton, l10n.inboxRenameGroupSave),
          )
          .onPressed;

      testWidgets('works once a new name is typed', (tester) async {
        await typeNewName(tester);

        expect(onSave(tester), isNotNull);
      });

      testWidgets('stays on when only some members are blocked', (
        tester,
      ) async {
        when(() => blocklist.isBlocked(_bob)).thenReturn(true);
        await typeNewName(tester);

        expect(onSave(tester), isNotNull);
      });

      testWidgets('is off in a group whose every member is blocked', (
        tester,
      ) async {
        when(() => blocklist.isBlocked(_alice)).thenReturn(true);
        when(() => blocklist.isBlocked(_bob)).thenReturn(true);
        await typeNewName(tester);

        expect(onSave(tester), isNull);
      });

      testWidgets('Done on the keyboard sends nothing to a group whose every '
          'member is blocked', (tester) async {
        when(() => blocklist.isBlocked(_alice)).thenReturn(true);
        when(() => blocklist.isBlocked(_bob)).thenReturn(true);
        await typeNewName(tester);

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        verifyNever(
          () => dmRepository.renameGroup(
            recipientPubkeys: any(named: 'recipientPubkeys'),
            subject: any(named: 'subject'),
            backgroundDelivery: any(named: 'backgroundDelivery'),
          ),
        );
      });

      // A one-to-one's id reaches this screen by link too.
      testWidgets('is off in a one-to-one conversation', (tester) async {
        await typeNewName(tester, participantPubkeys: [_alice]);

        expect(onSave(tester), isNull);
      });

      testWidgets('is off when no member could be resolved', (tester) async {
        when(
          () => dmRepository.getConversation(_conversationId),
        ).thenAnswer((_) async => null);
        await typeNewName(tester, participantPubkeys: const []);

        expect(onSave(tester), isNull);
      });
    });

    // A link carries neither the name nor the members, so the page reads them
    // from the conversation.
    group('opened from a link', () {
      final owner = testPubkeyFromSeed(1);
      late _MockDmRepository dmRepository;
      late _MockContentBlocklistRepository blocklist;

      setUp(() {
        dmRepository = _MockDmRepository();
        blocklist = _MockContentBlocklistRepository();
        when(() => blocklist.isBlocked(any())).thenReturn(false);
        when(() => dmRepository.userPubkey).thenReturn(owner);
        when(() => dmRepository.getConversation(_conversationId)).thenAnswer(
          (_) async => DmConversation(
            id: _conversationId,
            participantPubkeys: [owner, _alice, _bob],
            isGroup: true,
            createdAt: 1700000000,
            subject: 'Pier crew',
          ),
        );
      });

      testWidgets('fills the field with the group name', (tester) async {
        await tester.pumpWidget(
          testMaterialApp(
            home: const RenameGroupPage(
              conversationId: _conversationId,
              participantPubkeys: [],
            ),
            additionalOverrides: [
              dmRepositoryProvider.overrideWithValue(dmRepository),
              isDmRestrictedProvider.overrideWithValue(false),
              contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
            ],
          ),
        );
        await tester.pump();

        expect(find.byType(DivineCircularProgressIndicator), findsNothing);
        expect(
          tester
              .widget<EditableText>(find.byType(EditableText))
              .controller
              .text,
          equals('Pier crew'),
        );
      });
    });
  });
}
