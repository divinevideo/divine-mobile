// ABOUTME: Tests the social sticker sheet: its preview, a crew's people, the
// ABOUTME: hashtag limit, links, and the sound a sound credit credits.

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/widgets/user_picker_sheet.dart';
import 'package:openvine/widgets/video_editor/social_sticker/interactive_sticker_card.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_sheet.dart';

import '../../../helpers/test_pubkeys.dart';

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockHashtagRepository extends Mock implements HashtagRepository {}

void main() {
  group(SocialStickerSheet, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _MockHashtagRepository hashtagRepository;

    setUp(() {
      hashtagRepository = _MockHashtagRepository();
      when(
        () => hashtagRepository.searchHashtags(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
        ),
      ).thenAnswer((_) async => const []);
    });

    /// Opens the sheet from a button and records what it resolves with.
    Future<List<SocialStickerData?>> pumpSheet(
      WidgetTester tester, {
      required SocialStickerData initial,
      Set<String> otherHashtags = const {},
      List<SocialStickerData> soundChoices = const [],
    }) async {
      final results = <SocialStickerData?>[];
      final blocklistRepository = _MockContentBlocklistRepository();
      when(() => blocklistRepository.isBlocked(any())).thenReturn(false);
      when(() => blocklistRepository.hasBlockedUs(any())).thenReturn(false);
      when(() => blocklistRepository.hasMutedUs(any())).thenReturn(false);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
            hashtagRepositoryProvider.overrideWithValue(hashtagRepository),
          ],
          child: MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async => results.add(
                    await showSocialStickerSheet(
                      context,
                      initial: initial,
                      isNew: true,
                      otherHashtags: otherHashtags,
                      soundChoices: soundChoices,
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return results;
    }

    SocialStickerData crewOf(List<String> names) => SocialStickerData(
      kind: SocialStickerKind.crew,
      people: [
        for (final (index, name) in names.indexed)
          SocialStickerPerson(
            pubkey: testPubkeyFromSeed(index + 1),
            name: name,
          ),
      ],
    );

    group('renders', () {
      testWidgets('a crew with everyone on it and how it reads', (
        tester,
      ) async {
        await pumpSheet(tester, initial: crewOf(['Anna', 'Tom', 'Lia']));

        expect(find.text('Anna'), findsOneWidget);
        expect(find.text('Tom'), findsOneWidget);
        expect(find.text('Lia'), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            '${l10n.videoEditorSocialStickerCrewNames('Anna', 'Tom')}, '
            '${l10n.videoEditorSocialStickerCrewOthers(1)}',
          ),
          findsOneWidget,
        );
        expect(
          find.text(l10n.videoEditorSocialStickerCrewNote),
          findsOneWidget,
        );
      });

      testWidgets('the line being typed in whole above the button', (
        tester,
      ) async {
        // An iPhone SE with its keyboard up, at the largest iOS text size.
        tester.view.physicalSize = const Size(375, 667);
        tester.view.devicePixelRatio = 1;
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        tester.platformDispatcher.textScaleFactorTestValue = 3.12;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpSheet(
          tester,
          initial: SocialStickerData.poll(SocialStickerKind.poll),
        );
        // The question has the keyboard as the sheet opens.
        final field = find.byType(EditableText).first;
        await tester.showKeyboard(field);
        await tester.pumpAndSettle();

        final options = tester.getRect(
          find
              .ancestor(of: field, matching: find.byType(SingleChildScrollView))
              .first,
        );
        final fieldRect = tester.getRect(field);
        expect(fieldRect.top, greaterThanOrEqualTo(options.top));
        expect(fieldRect.bottom, lessThanOrEqualTo(options.bottom));
      });

      testWidgets('a preview of a replies sticker with sample repliers', (
        tester,
      ) async {
        await pumpSheet(
          tester,
          initial: SocialStickerData.interactive(
            SocialStickerKind.replies,
            prompt: 'Reply with a video',
          ),
        );

        expect(
          find.text(l10n.videoStickerRepliesCount(maxStickerAvatars)),
          findsOneWidget,
        );
      });
    });

    group('interactions', () {
      testWidgets('adds the hashtag picked from the suggestions', (
        tester,
      ) async {
        when(
          () => hashtagRepository.searchHashtags(
            query: 'sum',
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).thenAnswer((_) async => ['Summer', 'summertime']);
        final results = await pumpSheet(
          tester,
          initial: const SocialStickerData(kind: SocialStickerKind.hashtag),
        );

        await tester.enterText(find.byType(TextField), 'sum');
        await tester.pump(searchDebounceDuration);
        await tester.pumpAndSettle();
        await tester.tap(find.text('#summer'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorInfoStickerAdd));
        await tester.pumpAndSettle();

        expect(results.single?.hashtag, equals('summer'));
      });

      testWidgets('keeps a hashtag the post has no room for off the video', (
        tester,
      ) async {
        final results = await pumpSheet(
          tester,
          initial: const SocialStickerData(kind: SocialStickerKind.hashtag),
          otherHashtags: {for (var i = 0; i < 10; i++) 'tag$i'},
        );

        await tester.enterText(find.byType(TextField), 'summer');
        await tester.pump(searchDebounceDuration);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorInfoStickerAdd));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoMetadataTagsPickerTagLimitReached(10)),
          findsOneWidget,
        );
        expect(results, isEmpty);
      });
      testWidgets('takes someone off a crew before placing it', (
        tester,
      ) async {
        final results = await pumpSheet(
          tester,
          initial: crewOf(['Anna', 'Tom', 'Lia']),
        );

        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorSocialStickerCrewRemove('Tom')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorInfoStickerAdd));
        await tester.pumpAndSettle();

        expect(
          results.single?.people.map((person) => person.name),
          equals(['Anna', 'Lia']),
        );
      });

      testWidgets('puts whoever is dragged to the top first on the crew', (
        tester,
      ) async {
        final results = await pumpSheet(
          tester,
          initial: crewOf(['Anna', 'Tom', 'Lia']),
        );

        final drag = await tester.startGesture(
          tester.getCenter(
            find.bySemanticsLabel(
              l10n.videoEditorSocialStickerCrewReorder('Lia'),
            ),
          ),
        );
        for (var step = 0; step < 6; step++) {
          await drag.moveBy(const Offset(0, -30));
          await tester.pump();
        }
        await drag.up();
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorInfoStickerAdd));
        await tester.pumpAndSettle();

        expect(
          results.single?.people.map((person) => person.name),
          equals(['Lia', 'Anna', 'Tom']),
        );
      });

      testWidgets('places no crew of one person, and asks for another', (
        tester,
      ) async {
        final results = await pumpSheet(
          tester,
          initial: crewOf(['Anna', 'Tom']),
        );

        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorSocialStickerCrewRemove('Tom')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorInfoStickerAdd));
        await tester.pumpAndSettle();

        expect(results, isEmpty);
        expect(
          find.text(l10n.videoEditorSocialStickerCrewMinimum),
          findsOneWidget,
        );
      });

      testWidgets('opens no people search once the crew is full', (
        tester,
      ) async {
        await pumpSheet(
          tester,
          initial: crewOf([for (var i = 0; i < 10; i++) 'Person $i']),
        );

        await tester.ensureVisible(
          find.text(l10n.videoEditorSocialStickerCrewAdd),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorSocialStickerCrewAdd));
        await tester.pumpAndSettle();

        expect(find.byType(UserPickerSheet), findsNothing);
        expect(
          find.text(l10n.videoEditorSocialStickerCrewFull),
          findsOneWidget,
        );
      });

      testWidgets('adds a link typed without its scheme', (tester) async {
        final results = await pumpSheet(
          tester,
          initial: const SocialStickerData(kind: SocialStickerKind.link),
        );

        await tester.enterText(find.byType(TextField).first, 'divine.video');
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorInfoStickerAdd));
        await tester.pumpAndSettle();

        expect(results.single?.url, equals('https://divine.video'));
      });

      testWidgets('credits the sound picked among those in the video', (
        tester,
      ) async {
        const song = SocialStickerData(
          kind: SocialStickerKind.soundCredit,
          soundTitle: 'Song',
          soundArtist: 'Artist',
        );
        const other = SocialStickerData(
          kind: SocialStickerKind.soundCredit,
          soundTitle: 'Other',
          soundArtist: 'Band',
        );
        final results = await pumpSheet(
          tester,
          initial: song,
          soundChoices: const [song, other],
        );

        await tester.tap(find.text('Other · Band'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorInfoStickerAdd));
        await tester.pumpAndSettle();

        expect(results.single?.soundTitle, equals('Other'));
      });
    });
  });
}
