// ABOUTME: Tests a sticker's preview while it is set up: a lighter sample stands
// ABOUTME: in for what is empty, and a screen reader is not read the sample.

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/utils/sticker_emoji_font.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_labels.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_view.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_labels.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_view.dart';
import 'package:openvine/widgets/video_editor/social_sticker/sticker_avatar.dart';
import 'package:openvine/widgets/video_editor/social_sticker/sticker_sample_scope.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/sticker_previews.dart';

import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

/// A new sticker of [kind] as its sheet opens, with nothing filled in.
SocialStickerData _emptySocial(SocialStickerKind kind) => switch (kind) {
  SocialStickerKind.poll ||
  SocialStickerKind.quiz ||
  SocialStickerKind.slider => SocialStickerData.poll(kind),
  SocialStickerKind.countdown => SocialStickerData.countdown(
    now: clock.now(),
    localeName: 'en',
  ),
  SocialStickerKind.rsvp => SocialStickerData.rsvp(
    now: clock.now(),
    localeName: 'en',
  ),
  _ => SocialStickerData(kind: kind),
};

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  // A slider's emoji loads the sticker emoji font, which outlives the test.
  tearDown(resetStickerEmojiFontForTesting);

  Future<void> pump(
    WidgetTester tester,
    Widget preview, {
    Locale? locale,
  }) => tester.pumpWidget(
    testMaterialApp(
      locale: locale,
      home: Center(
        child: SizedBox(
          width: 360,
          height: 300,
          child: FittedBox(child: preview),
        ),
      ),
    ),
  );

  /// Whether [text] is drawn as a sample.
  bool isSample(WidgetTester tester, String text) => tester
      .widget<StickerSampleFade>(
        find
            .ancestor(
              of: find.text(text),
              matching: find.byType(StickerSampleFade),
            )
            .first,
      )
      .isSample;

  group(SocialStickerPreview, () {
    group('renders', () {
      // A sound credit, a challenge and a reply start with what the video
      // gives them; a reply can lose it, which has a test of its own.
      for (final kind in SocialStickerKind.values.toSet().difference({
        SocialStickerKind.soundCredit,
        SocialStickerKind.challenge,
        SocialStickerKind.reply,
      })) {
        testWidgets('an empty ${kind.name} with a sample', (tester) async {
          final semantics = tester.ensureSemantics();
          final empty = _emptySocial(kind);
          await pump(tester, SocialStickerPreview(data: empty));

          final shown = tester
              .widget<SocialStickerView>(find.byType(SocialStickerView))
              .data;
          expect(
            SocialStickerView.textOf(shown),
            isNot(equals(SocialStickerView.textOf(empty))),
          );
          expect(
            tester
                .widgetList<StickerTextLine>(find.byType(StickerTextLine))
                .map((line) => line.text),
            everyElement(isNotEmpty),
          );
          expect(
            tester
                .widgetList<StickerSampleFade>(find.byType(StickerSampleFade))
                .where((fade) => fade.isSample),
            isNotEmpty,
          );
          expect(
            find.bySemanticsLabel(l10n.socialStickerKindLabel(kind)),
            findsOneWidget,
          );
          expect(
            find.bySemanticsLabel(SocialStickerView.textOf(shown)),
            findsNothing,
          );
          semantics.dispose();
        });
      }

      testWidgets('what is filled in as it will look, beside the sample for '
          'the rest', (tester) async {
        await pump(
          tester,
          const SocialStickerPreview(
            data: SocialStickerData(
              kind: SocialStickerKind.poll,
              pollQuestion: 'Pizza or pasta?',
              pollOptions: ['Pizza', '', ''],
            ),
          ),
        );

        expect(isSample(tester, 'Pizza or pasta?'), isFalse);
        expect(isSample(tester, 'Pizza'), isFalse);
        expect(
          isSample(tester, l10n.videoEditorSocialStickerPollSampleNo),
          isTrue,
        );
        // The sample has no third answer, so it reads as its field does.
        expect(
          isSample(tester, l10n.videoEditorSocialStickerPollOptionHint('3')),
          isTrue,
        );
      });

      testWidgets('the hashtag an Add yours would take from its prompt', (
        tester,
      ) async {
        await pump(
          tester,
          const SocialStickerPreview(
            data: SocialStickerData(
              kind: SocialStickerKind.addYours,
              prompt: 'Show your cat',
              hashtag: '',
            ),
          ),
        );

        expect(isSample(tester, 'Show your cat'), isFalse);
        expect(isSample(tester, '#showyourcat'), isTrue);
      });

      testWidgets('a hashtag of its own for an Add yours whose prompt makes '
          'none', (tester) async {
        await pump(
          tester,
          const SocialStickerPreview(
            data: SocialStickerData(
              kind: SocialStickerKind.addYours,
              prompt: '猫を見せて',
              hashtag: '',
            ),
          ),
        );

        expect(isSample(tester, '猫を見せて'), isFalse);
        expect(
          isSample(tester, '#${l10n.videoEditorSocialStickerHashtagSample}'),
          isTrue,
        );
      });

      testWidgets('a hashtag for an empty Add yours in a language whose '
          'sample prompt makes none', (tester) async {
        const japanese = Locale('ja');
        await pump(
          tester,
          const SocialStickerPreview(
            data: SocialStickerData(kind: SocialStickerKind.addYours),
          ),
          locale: japanese,
        );

        final sample = lookupAppLocalizations(
          japanese,
        ).videoEditorSocialStickerHashtagSample;
        expect(isSample(tester, '#$sample'), isTrue);
      });

      testWidgets('what a reply is called, lighter, once its author is '
          'blocked', (tester) async {
        await pump(
          tester,
          const SocialStickerPreview(
            // What the sheet keeps of it then.
            data: SocialStickerData(kind: SocialStickerKind.reply),
          ),
        );

        final fades = tester.widgetList<StickerSampleFade>(
          find.ancestor(
            of: find.text(l10n.socialStickerKindLabel(SocialStickerKind.reply)),
            matching: find.byType(StickerSampleFade),
          ),
        );
        expect(fades.where((fade) => fade.isSample), hasLength(1));
      });

      testWidgets('a crew of one beside a sample second person', (
        tester,
      ) async {
        await pump(
          tester,
          SocialStickerPreview(
            data: SocialStickerData(
              kind: SocialStickerKind.crew,
              people: [
                SocialStickerPerson(pubkey: testPubkeyFromSeed(1), name: 'Lia'),
              ],
            ),
          ),
        );

        final second = l10n.videoEditorSocialStickerCrewSampleSecond;
        final names = l10n.videoEditorSocialStickerCrewNames('Lia', second);
        final line = tester.widget<StickerTextLine>(
          find.byType(StickerTextLine),
        );
        expect(line.text, equals(names));
        expect(line.isSample, isFalse);
        expect(names.substring(line.sampleFrom!), equals(second));
        expect(
          {
            for (final avatar in tester.widgetList<StickerAvatar>(
              find.byType(StickerAvatar),
            ))
              avatar.pubkey == testPubkeyFromSeed(1): avatar.isSample,
          },
          equals({true: false, false: true}),
        );
      });

      testWidgets('a complete sticker without any sample', (tester) async {
        final semantics = tester.ensureSemantics();
        await pump(
          tester,
          const SocialStickerPreview(
            data: SocialStickerData(
              kind: SocialStickerKind.link,
              url: 'https://example.com',
            ),
          ),
        );

        expect(isSample(tester, 'example.com'), isFalse);
        expect(find.bySemanticsLabel('example.com'), findsOneWidget);
        semantics.dispose();
      });
    });
  });

  group(InfoStickerPreview, () {
    group('renders', () {
      // A REC timer has everything it shows from the start.
      for (final kind in InfoStickerKind.values.toSet().difference({
        InfoStickerKind.recTimer,
      })) {
        testWidgets('a ${kind.name} without its value with a sample', (
          tester,
        ) async {
          final semantics = tester.ensureSemantics();
          await pump(
            tester,
            InfoStickerPreview(
              data: InfoStickerData(kind: kind, localeName: 'en'),
            ),
          );

          final sticker = tester.widget<InfoStickerView>(
            find.byType(InfoStickerView),
          );
          expect(sticker.data.isComplete, isTrue);
          expect(sticker.isSample, isTrue);
          expect(
            find.bySemanticsLabel(l10n.infoStickerKindLabel(kind)),
            findsOneWidget,
          );
          semantics.dispose();
        });
      }

      testWidgets('no sample day past the last day of a counter', (
        tester,
      ) async {
        await pump(
          tester,
          const InfoStickerPreview(
            data: InfoStickerData(
              kind: InfoStickerKind.dayCount,
              localeName: 'en',
              dayTotal: 7,
            ),
          ),
        );

        expect(
          isSample(
            tester,
            l10n.videoEditorInfoStickerDayCountOfValue('7', '7'),
          ),
          isTrue,
        );
      });

      testWidgets('a value that is in as it will look', (tester) async {
        await pump(
          tester,
          const InfoStickerPreview(
            data: InfoStickerData(
              kind: InfoStickerKind.altitude,
              localeName: 'en',
              altitudeMeters: 540,
            ),
          ),
        );

        expect(isSample(tester, '540 m'), isFalse);
      });
    });
  });
}
