// ABOUTME: Tests for confirmDmShareNotices: what the recipient can do with
// ABOUTME: clips and drafts is said once, before the first such send.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/dm_share_notice.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('confirmDmShareNotices', () {
    final en = lookupAppLocalizations(const Locale('en'));
    late SharedPreferences preferences;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
    });

    /// Pumps a button that asks, and returns what the last ask resolved to.
    Future<List<bool>> pumpAsker(
      WidgetTester tester, {
      required bool sendsClips,
      required bool sendsDrafts,
    }) async {
      final results = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => results.add(
                  await confirmDmShareNotices(
                    context,
                    preferences,
                    sendsClips: sendsClips,
                    sendsDrafts: sendsDrafts,
                  ),
                ),
                child: const Text('send'),
              ),
            ),
          ),
        ),
      );
      return results;
    }

    Future<void> ask(WidgetTester tester) async {
      await tester.tap(find.text('send'));
      await tester.pumpAndSettle();
    }

    testWidgets('goes ahead without a sheet when neither clips nor a draft '
        'are sent', (tester) async {
      final results = await pumpAsker(
        tester,
        sendsClips: false,
        sendsDrafts: false,
      );

      await ask(tester);

      expect(find.text(en.dmShareNoticeTitle), findsNothing);
      expect(results, equals([true]));
    });

    testWidgets('explains clips once, and sends when confirmed', (
      tester,
    ) async {
      final results = await pumpAsker(
        tester,
        sendsClips: true,
        sendsDrafts: false,
      );

      await ask(tester);
      expect(find.text(en.dmShareNoticeTitle), findsOneWidget);
      expect(find.text(en.dmAttachReuseNotice), findsOneWidget);
      expect(find.text(en.libraryDraftShareNotice), findsNothing);

      await tester.tap(find.text(en.videoStickerQuestionAnswerSend));
      await tester.pumpAndSettle();
      expect(results, equals([true]));
      expect(
        preferences.getBool(DmShareNoticePrefs.clipsNoticeShownKey),
        isTrue,
      );

      await ask(tester);
      expect(find.text(en.dmShareNoticeTitle), findsNothing);
      expect(results, equals([true, true]));
    });

    testWidgets('holds the send and asks again when the sheet is dismissed', (
      tester,
    ) async {
      final results = await pumpAsker(
        tester,
        sendsClips: true,
        sendsDrafts: false,
      );

      await ask(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(results, equals([false]));
      expect(
        preferences.getBool(DmShareNoticePrefs.clipsNoticeShownKey),
        isNull,
      );

      await ask(tester);
      expect(find.text(en.dmShareNoticeTitle), findsOneWidget);
    });

    testWidgets('holds the send and asks again when cancelled', (
      tester,
    ) async {
      final results = await pumpAsker(
        tester,
        sendsClips: true,
        sendsDrafts: false,
      );

      await ask(tester);
      await tester.tap(find.text(en.commonCancel));
      await tester.pumpAndSettle();

      expect(find.text(en.dmShareNoticeTitle), findsNothing);
      expect(results, equals([false]));
      expect(
        preferences.getBool(DmShareNoticePrefs.clipsNoticeShownKey),
        isNull,
      );
    });

    testWidgets('explains a draft on its own after clips were explained', (
      tester,
    ) async {
      await preferences.setBool(DmShareNoticePrefs.clipsNoticeShownKey, true);
      final results = await pumpAsker(
        tester,
        sendsClips: true,
        sendsDrafts: true,
      );

      await ask(tester);
      expect(find.text(en.libraryDraftShareNotice), findsOneWidget);
      expect(find.text(en.dmAttachReuseNotice), findsNothing);

      await tester.tap(find.text(en.videoStickerQuestionAnswerSend));
      await tester.pumpAndSettle();
      expect(results, equals([true]));
      expect(
        preferences.getBool(DmShareNoticePrefs.draftsNoticeShownKey),
        isTrue,
      );
    });

    testWidgets('explains clips and a draft in one sheet', (tester) async {
      await pumpAsker(tester, sendsClips: true, sendsDrafts: true);

      await ask(tester);

      expect(find.text(en.dmShareNoticeTitle), findsOneWidget);
      expect(find.text(en.dmAttachReuseNotice), findsOneWidget);
      expect(find.text(en.libraryDraftShareNotice), findsOneWidget);
    });
  });
}
