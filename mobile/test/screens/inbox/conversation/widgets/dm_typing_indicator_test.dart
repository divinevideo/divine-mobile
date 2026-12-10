// ABOUTME: Widget tests for DmTypingIndicator: the localized "Typing…" line,
// ABOUTME: its live-region semantics, and the dots' reduced-motion gating.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/dm/conversation/conversation_typing_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_typing_indicator.dart';

class _MockConversationTypingBloc
    extends MockBloc<ConversationTypingEvent, ConversationTypingState>
    implements ConversationTypingBloc {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  const typing = ConversationTypingState(isTyping: true);
  const notTyping = ConversationTypingState(isTyping: false);

  group(DmTypingIndicator, () {
    late _MockConversationTypingBloc bloc;

    setUp(() => bloc = _MockConversationTypingBloc());

    Widget buildSubject({bool disableAnimations = false}) {
      return MaterialApp(
        theme: VineTheme.theme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: disableAnimations),
            child: Scaffold(
              body: BlocProvider<ConversationTypingBloc>.value(
                value: bloc,
                child: const DmTypingIndicator(),
              ),
            ),
          ),
        ),
      );
    }

    group('renders', () {
      testWidgets('the localized typing line as a live region', (
        tester,
      ) async {
        // Disposed in `finally`, not `addTearDown`: flutter_test checks for a
        // live handle before tear-downs run.
        final semantics = tester.ensureSemantics();
        try {
          whenListen(
            bloc,
            const Stream<ConversationTypingState>.empty(),
            initialState: typing,
          );

          await tester.pumpWidget(buildSubject());

          expect(find.text(l10n.dmConversationTyping), findsOneWidget);
          expect(
            tester.getSemantics(
              find.bySemanticsLabel(l10n.dmConversationTyping),
            ),
            isSemantics(
              label: l10n.dmConversationTyping,
              isLiveRegion: true,
            ),
          );
        } finally {
          semantics.dispose();
        }
      });

      testWidgets('nothing until the peer starts typing', (tester) async {
        whenListen(
          bloc,
          Stream<ConversationTypingState>.value(typing),
          initialState: notTyping,
        );

        await tester.pumpWidget(buildSubject());
        expect(find.text(l10n.dmConversationTyping), findsNothing);

        await tester.pump();
        expect(find.text(l10n.dmConversationTyping), findsOneWidget);
      });
    });

    group('motion', () {
      setUp(
        () => whenListen(
          bloc,
          const Stream<ConversationTypingState>.empty(),
          initialState: typing,
        ),
      );

      testWidgets('holds the dots still under reduced motion', (tester) async {
        await tester.pumpWidget(buildSubject(disableAnimations: true));
        await tester.pump();

        expect(find.text(l10n.dmConversationTyping), findsOneWidget);
        expect(tester.hasRunningAnimations, isFalse);

        // Positive control: the same dots animate once motion is allowed.
        await tester.pumpWidget(buildSubject());
        await tester.pump();
        expect(tester.hasRunningAnimations, isTrue);
      });

      testWidgets('stops the dots when reduced motion turns on', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());
        await tester.pump();
        expect(tester.hasRunningAnimations, isTrue);

        await tester.pumpWidget(buildSubject(disableAnimations: true));
        await tester.pump();
        expect(tester.hasRunningAnimations, isFalse);
      });
    });
  });
}
