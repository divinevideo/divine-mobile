// ABOUTME: Tests the sticker sheet's panels: which info, social and interactive
// ABOUTME: stickers each offers, and how a tap, a name and a swipe act on them.

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/utils/sticker_emoji_font.dart';
import 'package:openvine/widgets/video_editor/social_sticker/interactive_sticker_card.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_labels.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/sticker_sample_panels.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/sticker_samples.dart';

const _challenge = SocialStickerData(
  kind: SocialStickerKind.challenge,
  challengeAddress:
      '31923:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
      ':loop',
  challengeTitle: 'Loop challenge',
);
const _reply = SocialStickerData(
  kind: SocialStickerKind.reply,
  name: 'friend',
  replyText: 'Do it again!',
);

/// For a video that has something to show for every kind.
const _everySticker = StickerSampleOptions(
  soundCredit: SocialStickerData(
    kind: SocialStickerKind.soundCredit,
    soundTitle: 'Summer loop',
  ),
  challenge: _challenge,
  reply: _reply,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  // A slider's emoji loads the sticker emoji font, which outlives the test.
  tearDown(resetStickerEmojiFontForTesting);

  /// Pumps the panels for [options] and returns the kinds tapped.
  Future<List<Enum>> pump(
    WidgetTester tester, {
    StickerSampleOptions options = const StickerSampleOptions(),
    Locale locale = const Locale('en'),
    Size size = const Size(393, 852),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final selected = <Enum>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Builder(
              builder: (context) => StickerSamplePanels(
                samples: stickerSamplesOf(context, options),
                onSelected: selected.add,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return selected;
  }

  /// The kinds each panel offers, in the order of the panels.
  Map<StickerSampleGroup, List<Enum>> offered(WidgetTester tester) => {
    for (final MapEntry(:key, :value)
        in tester
            .widget<StickerSamplePanels>(find.byType(StickerSamplePanels))
            .samples
            .entries)
      key: [for (final sample in value) sample.kind],
  };

  Finder sample(String label) => find.bySemanticsLabel(label);

  bool isLit(WidgetTester tester, String name) => tester
      .getSemantics(find.text(name))
      .flagsCollection
      .isSelected
      .toBoolOrNull()!;

  group('stickerSamplesOf', () {
    testWidgets('offers every kind a video can take, each once', (
      tester,
    ) async {
      await pump(
        tester,
        options: _everySticker,
      );

      expect(
        offered(tester).values.expand((kinds) => kinds),
        unorderedEquals([
          ...SocialStickerKind.values,
          ...InfoStickerKind.values,
        ]),
      );
    });

    testWidgets('leaves out what the video has nothing to show for', (
      tester,
    ) async {
      await pump(tester);

      expect(
        offered(tester).values.expand((kinds) => kinds),
        isNot(
          anyOf(
            contains(SocialStickerKind.soundCredit),
            contains(SocialStickerKind.challenge),
            contains(SocialStickerKind.reply),
          ),
        ),
      );
    });

    testWidgets('starts the social ones with the challenge the video is '
        'recorded for', (tester) async {
      await pump(
        tester,
        options: const StickerSampleOptions(challenge: _challenge),
      );

      expect(
        offered(tester)[StickerSampleGroup.social]!.first,
        SocialStickerKind.challenge,
      );
      expect(find.text('Loop challenge'), findsOneWidget);
    });

    testWidgets('offers no question and no event to an account that may have '
        'neither', (tester) async {
      await pump(
        tester,
        options: const StickerSampleOptions(
          canAskQuestion: false,
          canPlanEvent: false,
        ),
      );

      final interactive = offered(tester)[StickerSampleGroup.interactive]!;
      expect(interactive, contains(SocialStickerKind.addYours));
      expect(interactive, isNot(contains(SocialStickerKind.question)));
      expect(interactive, isNot(contains(SocialStickerKind.rsvp)));
    });

    testWidgets('offers no second interactive card, and what is left last', (
      tester,
    ) async {
      await pump(
        tester,
        options: const StickerSampleOptions(
          reply: _reply,
          hasInteractiveCard: true,
        ),
      );

      expect(
        offered(tester).entries.last,
        isA<MapEntry<StickerSampleGroup, List<Enum>>>()
            .having((e) => e.key, 'key', StickerSampleGroup.interactive)
            .having((e) => e.value, 'value', [
              SocialStickerKind.countdown,
              SocialStickerKind.reply,
            ]),
      );
    });

    testWidgets('shows sample people who answered', (tester) async {
      await pump(tester);

      expect(
        find.text(l10n.videoStickerRepliesCount(maxStickerAvatars)),
        findsOneWidget,
      );
      expect(
        find.text(l10n.videoStickerAddYoursJoined(maxStickerAvatars)),
        findsOneWidget,
      );
    });
  });

  group(StickerSamplePanels, () {
    group('renders', () {
      testWidgets('the name of each interactive card whole on a small phone '
          'with large text', (tester) async {
        await pump(
          tester,
          locale: const Locale('de'),
          size: const Size(320, 640),
          textScale: 2,
        );
        final de = lookupAppLocalizations(const Locale('de'));

        for (final kind in offered(tester)[StickerSampleGroup.interactive]!) {
          final label = de.socialStickerKindLabel(kind as SocialStickerKind);
          final name = tester.renderObject<RenderParagraph>(
            find
                .descendant(
                  of: find.bySemanticsLabel(label),
                  matching: find.text(label),
                )
                .last,
          );
          expect(name.didExceedMaxLines, isFalse, reason: label);
        }
        expect(tester.takeException(), isNull);
      });

      for (final (name, options) in [
        ('with every sticker', _everySticker),
        ('with few on the social panel', const StickerSampleOptions()),
        (
          'with an interactive card on the video',
          const StickerSampleOptions(hasInteractiveCard: true),
        ),
      ]) {
        testWidgets('every sticker in a cell large enough to tap $name', (
          tester,
        ) async {
          await pump(tester, size: const Size(320, 640), options: options);

          for (final group
              in tester
                  .widget<StickerSamplePanels>(find.byType(StickerSamplePanels))
                  .samples
                  .values) {
            for (final item in group) {
              final size = tester.getSize(
                find.ancestor(
                  of: find.byWidget(item.child),
                  matching: find.byType(GestureDetector),
                ),
              );
              expect(
                size.shortestSide,
                greaterThanOrEqualTo(48),
                reason: item.label,
              );
            }
          }
        });
      }
    });

    group('interactions', () {
      testWidgets('a tap on a sticker hands on its kind', (tester) async {
        final selected = await pump(tester);

        await tester.tap(sample(l10n.videoEditorSocialStickerQuestion));

        expect(selected, equals([SocialStickerKind.question]));
      });

      testWidgets('a tap on a name shows its panel', (tester) async {
        final selected = await pump(tester);

        await tester.tap(find.text(l10n.videoEditorInfoStickersTitle));
        await tester.pumpAndSettle();

        expect(isLit(tester, l10n.videoEditorInfoStickersTitle), isTrue);
        await tester.tap(sample(l10n.videoEditorInfoStickerBattery));
        expect(selected, equals([InfoStickerKind.battery]));
      });

      testWidgets('a swipe stops at the next panel and lights its name', (
        tester,
      ) async {
        final selected = await pump(tester);
        expect(isLit(tester, l10n.videoEditorInteractiveStickersTitle), isTrue);

        await tester.fling(
          find.byType(StickerSamplePanels),
          const Offset(-120, 0),
          800,
        );
        await tester.pumpAndSettle();

        expect(isLit(tester, l10n.videoEditorSocialStickersTitle), isTrue);
        expect(
          isLit(tester, l10n.videoEditorInteractiveStickersTitle),
          isFalse,
        );
        await tester.tap(sample(l10n.videoEditorSocialStickerCrew));
        expect(selected, equals([SocialStickerKind.crew]));
      });
    });
  });
}
