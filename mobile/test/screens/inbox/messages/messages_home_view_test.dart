import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/messages/messages_navigation_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/messages/messages_home_view.dart';
import 'package:openvine/services/messages_preference_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group(MessagesHomeView, () {
    late MessagesNavigationCubit cubit;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      cubit = MessagesNavigationCubit(
        account: 'a' * 64,
        preferences: MessagesPreferenceService(
          await SharedPreferences.getInstance(),
        ),
      );
    });
    tearDown(() => cubit.close());

    Widget subject({
      double textScale = 1,
      ThemeData? theme,
      int roomsUnreadCount = 0,
      bool roomsUnreadLimited = false,
    }) => MaterialApp(
      theme: theme,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: BlocProvider.value(
            value: cubit,
            child: MessagesHomeView(
              direct: const TextField(key: Key('direct-draft')),
              rooms: const Text('rooms-content'),
              roomsUnreadCount: roomsUnreadCount,
              roomsUnreadLimited: roomsUnreadLimited,
            ),
          ),
        ),
      ),
    );

    testWidgets('switches panes and preserves the Direct draft', (
      tester,
    ) async {
      await tester.pumpWidget(subject());
      await tester.enterText(
        find.byKey(const Key('direct-draft')),
        'unfinished',
      );
      await cubit.select(MessagesSection.rooms);
      await tester.pump();
      expect(find.byKey(const Key('direct-draft')), findsNothing);
      expect(find.text('rooms-content'), findsOneWidget);
      await cubit.select(MessagesSection.direct);
      await tester.pump();
      expect(find.text('unfinished'), findsOneWidget);
      expect(find.text('rooms-content'), findsNothing);
    });

    testWidgets(
      'shows aggregate room unread count without changing navigation',
      (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(subject(roomsUnreadCount: 124));
        final l10n = lookupAppLocalizations(const Locale('en'));

        expect(find.text(l10n.messagesRoomsWithUnread('99+')), findsOneWidget);
        expect(
          find.bySemanticsLabel(l10n.messagesRoomsUnreadLabel(124, '124')),
          findsOneWidget,
        );
        await tester.tap(find.text(l10n.messagesRoomsWithUnread('99+')));
        await tester.pump();
        expect(find.text('rooms-content'), findsOneWidget);

        await tester.pumpWidget(subject());
        expect(find.text(l10n.messagesRooms), findsOneWidget);
        expect(find.text(l10n.messagesRoomsWithUnread('0')), findsNothing);
        semantics.dispose();
      },
    );

    testWidgets(
      'marks the aggregate count as a lower bound for limited history',
      (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          subject(
            roomsUnreadCount: 12,
            roomsUnreadLimited: true,
          ),
        );
        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.messagesRoomsWithUnread('12+')), findsOneWidget);
        expect(
          find.bySemanticsLabel(l10n.messagesRoomsUnreadLabel(12, '12+')),
          findsOneWidget,
        );
        semantics.dispose();
      },
    );

    testWidgets('pauses animations in the hidden section', (tester) async {
      bool? directAnimates;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider.value(
              value: cubit,
              child: MessagesHomeView(
                direct: Builder(
                  builder: (context) {
                    directAnimates = TickerMode.valuesOf(context).enabled;
                    return const SizedBox.shrink();
                  },
                ),
                rooms: const Text('rooms-content'),
              ),
            ),
          ),
        ),
      );
      expect(directAnimates, isTrue);
      await cubit.select(MessagesSection.rooms);
      await tester.pump();
      expect(directAnimates, isFalse);
    });

    for (final unread in [0, 124]) {
      testWidgets('announces the open section on its navigation control with '
          '$unread unread rooms', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(subject(roomsUnreadCount: unread));
        final l10n = lookupAppLocalizations(const Locale('en'));
        final direct = find.text(l10n.messagesDirect);
        final rooms = find.text(
          unread == 0
              ? l10n.messagesRooms
              : l10n.messagesRoomsWithUnread('99+'),
        );
        void expectOpen({required bool isRooms}) {
          expect(
            tester.getSemantics(direct),
            isSemantics(
              label: l10n.messagesDirect,
              isButton: true,
              hasSelectedState: true,
              isSelected: !isRooms,
              hasTapAction: true,
            ),
          );
          expect(
            tester.getSemantics(rooms),
            isSemantics(
              label: unread == 0
                  ? l10n.messagesRooms
                  : l10n.messagesRoomsUnreadLabel(unread, '$unread'),
              isButton: true,
              hasSelectedState: true,
              isSelected: isRooms,
              hasTapAction: true,
            ),
          );
        }

        expectOpen(isRooms: false);
        await tester.tap(rooms);
        await tester.pump();
        expectOpen(isRooms: true);
        semantics.dispose();
      });
    }

    for (final theme in [VineTheme.theme, VineTheme.lightTheme]) {
      testWidgets('controls support large text in ${theme.brightness}', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          subject(
            textScale: 2,
            theme: theme,
            roomsUnreadCount: 124,
          ),
        );
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.messagesRoomsWithUnread('99+')));
        await tester.pump();
        expect(find.text('rooms-content'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
