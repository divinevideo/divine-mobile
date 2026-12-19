// ABOUTME: Tests the list share helper: the link it hands the share sheet
// ABOUTME: and the snackbar it shows when the sheet cannot open.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/thirty_days_quest_providers.dart';
import 'package:openvine/utils/share_list_link.dart';
import 'package:quest_repository/quest_repository.dart' show QuestAppAction;

import '../helpers/late_signer_quests.dart';
import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

const _listOwner =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

const _shareChannel = MethodChannel('dev.fluttercommunity.plus/share');

void main() {
  group('shareListLink', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late List<Map<Object?, Object?>> shareCalls;
    late bool sheetOpens;
    late String shareOutcome;
    late List<QuestAppAction> questActions;

    setUp(() {
      shareCalls = <Map<Object?, Object?>>[];
      sheetOpens = true;
      shareOutcome = 'com.apple.UIKit.activity.CopyToPasteboard';
      questActions = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_shareChannel, (call) async {
            if (call.method != 'share') return null;
            if (!sheetOpens) {
              throw PlatformException(code: 'share_unavailable');
            }
            shareCalls.add(call.arguments as Map<Object?, Object?>);
            return shareOutcome;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_shareChannel, null);
    });

    Future<BuildContext> pumpHost(
      WidgetTester tester, {
      List<Override>? overrides,
      MockAuthService? mockAuthService,
    }) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        testMaterialApp(
          mockAuthService: mockAuthService,
          additionalOverrides:
              overrides ??
              [reportQuestActionProvider.overrideWithValue(questActions.add)],
          home: Scaffold(body: SizedBox(key: key, width: 120, height: 48)),
        ),
      );
      return key.currentContext!;
    }

    testWidgets('shares the list link under the web origin, named', (
      tester,
    ) async {
      final context = await pumpHost(tester);

      await shareListLink(
        context,
        name: 'Skate',
        path: '/people-lists/$_listOwner/skate',
      );
      await tester.pump();

      expect(shareCalls, hasLength(1));
      const url = '${AppConstants.webOrigin}/people-lists/$_listOwner/skate';
      expect(url, startsWith('https://divine.video/'));
      expect(
        shareCalls.single['text'],
        equals(l10n.listShareText('Skate', url)),
      );
      expect(
        shareCalls.single['subject'],
        equals(l10n.listShareSubject('Skate')),
      );
      expect(find.text(l10n.listShareFailed), findsNothing);
    });

    group('30 Days of Divine', () {
      testWidgets('reports a confirmed share as the list quest', (
        tester,
      ) async {
        final context = await pumpHost(tester);

        await shareListLink(context, name: 'Skate', path: '/lists/skate');

        expect(questActions, equals([QuestAppAction.listShared]));
      });

      testWidgets('reports nothing when the sheet is dismissed', (
        tester,
      ) async {
        shareOutcome = '';
        final context = await pumpHost(tester);

        await shareListLink(context, name: 'Skate', path: '/lists/skate');

        expect(shareCalls, hasLength(1));
        expect(questActions, isEmpty);
      });

      testWidgets('credits a signer that became ready while sharing', (
        tester,
      ) async {
        final shareResult = Completer<String>();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_shareChannel, (_) => shareResult.future);
        final quests = LateSignerQuests();
        final context = await pumpHost(tester, overrides: quests.overrides);
        final sharing = shareListLink(
          context,
          name: 'Skate',
          path: '/lists/skate',
        );
        await tester.pump();

        quests.signerReady(context);
        shareResult.complete('com.apple.UIKit.activity.Message');
        await sharing;

        expect(quests.reported, equals([QuestAppAction.listShared]));
      });

      testWidgets('reports nothing when the account changed while sharing', (
        tester,
      ) async {
        final shareResult = Completer<String>();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_shareChannel, (_) => shareResult.future);
        final auth = createMockAuthService();
        when(
          () => auth.currentPublicKeyHex,
        ).thenReturn(testPubkeyFromSeed(1));
        final context = await pumpHost(tester, mockAuthService: auth);
        final sharing = shareListLink(
          context,
          name: 'Skate',
          path: '/lists/skate',
        );
        await tester.pump();

        when(
          () => auth.currentPublicKeyHex,
        ).thenReturn(testPubkeyFromSeed(2));
        shareResult.complete('com.apple.UIKit.activity.Message');
        await sharing;

        expect(questActions, isEmpty);
      });

      testWidgets('credits a share that outlives its tab page', (tester) async {
        final shareResult = Completer<String>();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_shareChannel, (_) => shareResult.future);
        final tabScope = Provider<int>((ref) => 0);
        final key = GlobalKey();
        final tabOpen = ValueNotifier(true);
        addTearDown(tabOpen.dispose);
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              reportQuestActionProvider.overrideWithValue(questActions.add),
            ],
            home: Scaffold(
              body: ValueListenableBuilder(
                valueListenable: tabOpen,
                // A tab page has its own scope, disposed with the page.
                builder: (_, open, _) => open
                    ? ProviderScope(
                        overrides: [tabScope.overrideWithValue(1)],
                        child: SizedBox(key: key, width: 120, height: 48),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        );
        final sharing = shareListLink(
          key.currentContext!,
          name: 'Skate',
          path: '/lists/skate',
        );
        await tester.pump();

        tabOpen.value = false;
        await tester.pumpAndSettle();
        shareResult.complete('com.apple.UIKit.activity.Message');
        await sharing;

        expect(questActions, equals([QuestAppAction.listShared]));
        expect(tester.takeException(), isNull);
      });

      testWidgets('reports nothing when the sheet cannot open', (
        tester,
      ) async {
        sheetOpens = false;
        final context = await pumpHost(tester);

        await shareListLink(context, name: 'Skate', path: '/lists/skate');

        expect(questActions, isEmpty);
      });
    });

    testWidgets('ignores a share failure after the messenger is disposed', (
      tester,
    ) async {
      final shareResult = Completer<String>();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_shareChannel, (_) => shareResult.future);
      final context = await pumpHost(tester);
      final sharing = shareListLink(
        context,
        name: 'Skate',
        path: '/people-lists/$_listOwner/skate',
      );
      await tester.pumpWidget(const SizedBox.shrink());

      shareResult.completeError(PlatformException(code: 'share_unavailable'));
      await sharing;
      expect(tester.takeException(), isNull);
    });

    for (final replace in [false, true]) {
      testWidgets(
        'ignores late failure after ${replace ? 'pushReplacement' : 'push with origin mounted'}',
        (tester) async {
          final shareResult = Completer<String>();
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(
                _shareChannel,
                (_) => shareResult.future,
              );
          final context = await pumpHost(tester);
          final originRoute = ModalRoute.of(context)!;
          final sharing = shareListLink(
            context,
            name: 'Skate',
            path: '/people-lists/$_listOwner/skate',
          );
          final target = MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Destination')),
          );
          final navigator = Navigator.of(context);
          if (replace) {
            navigator.pushReplacement(target);
          } else {
            navigator.push(target);
          }
          await tester.pumpAndSettle();
          expect(originRoute.isCurrent, isFalse);
          expect(context.mounted, !replace);
          shareResult.completeError(
            PlatformException(code: 'share_unavailable'),
          );
          await sharing;
          await tester.pump();
          expect(find.text('Destination'), findsOneWidget);
          expect(find.text(l10n.listShareFailed), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
    testWidgets(
      'reports late failure after returning to the originating route',
      (tester) async {
        final shareResult = Completer<String>();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_shareChannel, (_) => shareResult.future);
        final context = await pumpHost(tester);
        final sharing = shareListLink(
          context,
          name: 'Skate',
          path: '/people-lists/$_listOwner/skate',
        );
        final navigator = Navigator.of(context);
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Destination')),
          ),
        );
        await tester.pumpAndSettle();
        navigator.pop();
        await tester.pumpAndSettle();
        expect(ModalRoute.of(context)!.isCurrent, isTrue);
        shareResult.completeError(PlatformException(code: 'share_unavailable'));
        await sharing;
        await tester.pump();
        expect(find.text(l10n.listShareFailed), findsOneWidget);
      },
    );

    testWidgets('reports a sheet that cannot open in a snackbar', (
      tester,
    ) async {
      sheetOpens = false;
      final context = await pumpHost(tester);

      await shareListLink(
        context,
        name: 'Skate',
        path: '/people-lists/$_listOwner/skate',
      );
      await tester.pump();

      expect(shareCalls, isEmpty);
      expect(find.text(l10n.listShareFailed), findsOneWidget);
    });
  });
}
