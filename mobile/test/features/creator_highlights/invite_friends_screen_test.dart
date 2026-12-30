import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/features/creator_highlights/invite_friends_screen.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/thirty_days_quest_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:quest_repository/quest_repository.dart' show QuestAppAction;

import '../../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

const _shareChannel = MethodChannel('dev.fluttercommunity.plus/share');

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(InviteFriendsScreen, () {
    late List<Map<Object?, Object?>> shareCalls;
    late String shareResult;
    // Holds the sheet open until completed, like a person choosing an app.
    Completer<String>? openSheet;
    Object? shareError;
    Exception? questError;
    late List<QuestAppAction> questActions;
    late _MockAuthService authService;

    setUp(() {
      questActions = [];
      authService = _MockAuthService();
      when(
        () => authService.currentPublicKeyHex,
      ).thenReturn(testPubkeyFromSeed(1));
      shareCalls = [];
      shareResult = 'com.apple.UIKit.activity.Message';
      openSheet = null;
      shareError = null;
      questError = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_shareChannel, (call) async {
            if (call.method != 'share') return null;
            shareCalls.add(call.arguments as Map<Object?, Object?>);
            if (shareError case final error?) throw error;
            return openSheet?.future ?? shareResult;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_shareChannel, null);
    });

    Future<void> pumpRouter(
      WidgetTester tester, {
      required String initialLocation,
    }) async {
      final router = GoRouter(
        initialLocation: initialLocation,
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => context.push(RoutePaths.inviteFriends),
                child: const Text('open'),
              ),
            ),
          ),
          GoRoute(
            path: RoutePaths.inviteFriends,
            builder: (_, _) => const InviteFriendsScreen(),
          ),
          GoRoute(
            path: RoutePaths.inbox,
            builder: (_, _) => const Scaffold(body: Text('Inbox destination')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(authService),
            reportQuestActionProvider.overrideWithValue((action) {
              if (questError case final error?) throw error;
              questActions.add(action);
            }),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// Opens the invite page over a home page, as Inbox does.
    Future<void> pumpPushed(WidgetTester tester) async {
      await pumpRouter(tester, initialLocation: '/');
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    /// Opens the invite page with nothing below it, as a link or reload does.
    Future<void> pumpDirect(WidgetTester tester) =>
        pumpRouter(tester, initialLocation: RoutePaths.inviteFriends);

    Future<void> share(WidgetTester tester) async {
      await tester.tap(find.byType(DivineButton));
      await tester.pumpAndSettle();
    }

    group('renders', () {
      testWidgets('starts with the default message and shows the link', (
        tester,
      ) async {
        await pumpPushed(tester);
        expect(find.text(l10n.inviteFriendsTitle), findsOneWidget);
        expect(find.text(l10n.inviteFriendsDefaultMessage), findsOneWidget);
        expect(
          find.text(l10n.inviteFriendsLinkNote(AppConstants.downloadUrl)),
          findsOneWidget,
        );
      });

      for (final scale in [1.0, 2.0]) {
        testWidgets('the link note is never cut off at ${scale}x text', (
          tester,
        ) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MediaQuery(
                data: MediaQueryData(
                  size: const Size(320, 640),
                  textScaler: TextScaler.linear(scale),
                ),
                child: const InviteFriendsScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final note = tester.renderObject<RenderParagraph>(
            find.text(l10n.inviteFriendsLinkNote(AppConstants.downloadUrl)),
          );
          expect(note.didExceedMaxLines, isFalse);
          expect(tester.takeException(), isNull);
        });
      }
    });

    group('interactions', () {
      testWidgets('shares the default message and the link', (tester) async {
        await pumpPushed(tester);
        await share(tester);
        expect(
          shareCalls.single['text'],
          "Remember Vine? It's back, and they banned AI!\n"
          '${AppConstants.downloadUrl}',
        );
      });

      testWidgets('shares the edited message and the link', (tester) async {
        await pumpPushed(tester);
        await tester.enterText(find.byType(TextField), 'Join me!');
        await share(tester);
        expect(shareCalls, hasLength(1));
        expect(
          shareCalls.single['text'],
          'Join me!\n${AppConstants.downloadUrl}',
        );
      });

      testWidgets('reports a confirmed share as an invite quest', (
        tester,
      ) async {
        await pumpPushed(tester);
        await share(tester);

        expect(questActions, equals([QuestAppAction.inviteLinkShared]));
      });

      testWidgets('reports a share confirmed after the page closed', (
        tester,
      ) async {
        openSheet = Completer();
        await pumpPushed(tester);
        await tester.tap(find.byType(DivineButton));
        await tester.pump();
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();
        expect(find.byType(InviteFriendsScreen), findsNothing);
        expect(questActions, isEmpty);

        openSheet!.complete('com.apple.UIKit.activity.Message');
        await tester.pumpAndSettle();

        expect(questActions, equals([QuestAppAction.inviteLinkShared]));
      });

      testWidgets('reports nothing when the account changed during the share', (
        tester,
      ) async {
        openSheet = Completer();
        await pumpPushed(tester);
        await tester.tap(find.byType(DivineButton));
        await tester.pump();
        when(
          () => authService.currentPublicKeyHex,
        ).thenReturn(testPubkeyFromSeed(2));

        openSheet!.complete('com.apple.UIKit.activity.Message');
        await tester.pumpAndSettle();

        expect(shareCalls, hasLength(1));
        expect(questActions, isEmpty);
      });

      testWidgets('a failed quest report does not make the share look failed', (
        tester,
      ) async {
        questError = Exception('quests unavailable');
        await pumpPushed(tester);
        await share(tester);

        expect(shareCalls, hasLength(1));
        expect(find.text(l10n.inviteFriendsShareFailed), findsNothing);
        expect(find.byType(InviteFriendsScreen), findsNothing);
      });

      testWidgets('reports nothing when the sheet is dismissed', (
        tester,
      ) async {
        shareResult = '';
        await pumpPushed(tester);
        await share(tester);

        expect(shareCalls, hasLength(1));
        expect(questActions, isEmpty);
      });

      testWidgets(
        'reports nothing when the platform cannot confirm the share outcome',
        (tester) async {
          shareResult = 'dev.fluttercommunity.plus/share/unavailable';
          await pumpPushed(tester);
          await share(tester);

          expect(shareCalls, hasLength(1));
          expect(find.byType(InviteFriendsScreen), findsNothing);
          expect(questActions, isEmpty);
        },
      );

      testWidgets('a second tap while the sheet is open does not share again', (
        tester,
      ) async {
        openSheet = Completer();
        await pumpPushed(tester);
        await tester.tap(find.byType(DivineButton));
        await tester.pump();
        await tester.tap(find.byType(DivineButton), warnIfMissed: false);
        await tester.pump();
        expect(shareCalls, hasLength(1));
        openSheet!.complete('');
        await tester.pumpAndSettle();
        expect(find.byType(InviteFriendsScreen), findsOneWidget);
      });

      testWidgets('anchors the share sheet for iPad', (tester) async {
        await pumpPushed(tester);
        final button = tester.getRect(find.byType(DivineButton));
        await share(tester);
        final call = shareCalls.single;
        expect(call['originX'], button.left);
        expect(call['originY'], button.top);
        expect(call['originWidth'], button.width);
        expect(call['originHeight'], button.height);
      });

      testWidgets('a double tap within one frame shares once', (tester) async {
        openSheet = Completer();
        await pumpPushed(tester);
        await tester.tap(find.byType(DivineButton));
        await tester.tap(find.byType(DivineButton));
        await tester.pump();
        expect(shareCalls, hasLength(1));
        openSheet!.complete('');
        await tester.pumpAndSettle();
      });

      testWidgets('a share failure keeps the page open and says so', (
        tester,
      ) async {
        shareError = PlatformException(code: 'Share failed');
        await pumpPushed(tester);
        await share(tester);
        expect(tester.takeException(), isNull);
        expect(find.text(l10n.inviteFriendsShareFailed), findsOneWidget);
        expect(find.byType(InviteFriendsScreen), findsOneWidget);
        expect(
          tester.widget<DivineButton>(find.byType(DivineButton)).onPressed,
          isNotNull,
        );
      });

      testWidgets('a share failure stays on the invite page', (tester) async {
        openSheet = Completer();
        await pumpPushed(tester);
        await tester.tap(find.byType(DivineButton));
        await tester.pump();
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('over')),
          ),
        );
        await tester.pumpAndSettle();

        openSheet!.completeError(PlatformException(code: 'Share failed'));
        await tester.pumpAndSettle();
        expect(find.text('over'), findsOneWidget);
        expect(find.text(l10n.inviteFriendsShareFailed), findsNothing);

        navigator.pop();
        await tester.pumpAndSettle();
        expect(find.text(l10n.inviteFriendsShareFailed), findsOneWidget);
      });

      testWidgets('a cleared message shares only the link', (tester) async {
        await pumpPushed(tester);
        await tester.enterText(find.byType(TextField), '');
        await share(tester);
        expect(shareCalls.single['text'], AppConstants.downloadUrl);
      });
    });

    group('navigation', () {
      testWidgets('a completed share returns', (tester) async {
        await pumpPushed(tester);
        await share(tester);
        expect(find.byType(InviteFriendsScreen), findsNothing);
      });

      testWidgets('an unknown share outcome returns', (tester) async {
        shareResult = 'dev.fluttercommunity.plus/share/unavailable';
        await pumpPushed(tester);
        await share(tester);
        expect(find.byType(InviteFriendsScreen), findsNothing);
      });

      testWidgets('a page pushed over it while sharing is not popped', (
        tester,
      ) async {
        openSheet = Completer();
        await pumpPushed(tester);
        await tester.tap(find.byType(DivineButton));
        await tester.pump();
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('over')),
              ),
            );
        await tester.pumpAndSettle();
        openSheet!.complete('com.apple.UIKit.activity.Message');
        await tester.pumpAndSettle();
        expect(find.text('over'), findsOneWidget);
      });

      testWidgets('back with nothing below goes to Inbox', (tester) async {
        await pumpDirect(tester);
        await tester.tap(find.bySemanticsLabel(l10n.commonBack));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Inbox destination'), findsOneWidget);
      });

      testWidgets('a completed share with nothing below goes to Inbox', (
        tester,
      ) async {
        await pumpDirect(tester);
        await share(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Inbox destination'), findsOneWidget);
      });

      testWidgets('a dismissed share stays', (tester) async {
        shareResult = '';
        await pumpPushed(tester);
        await share(tester);
        expect(shareCalls, hasLength(1));
        expect(find.byType(InviteFriendsScreen), findsOneWidget);
      });
    });
  });
}
