// ABOUTME: Widget tests for CameraTipsTutorialCard: opening in place, the
// ABOUTME: thumbnail growing into the player, the description and closing.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_tutorial_card.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_video_player.dart';

const _cardWidth = 400.0;
const ValueKey<String> _playerKey = ValueKey('fake-player');

/// A portrait 1080×1920 tutorial plays at 202.5×360: the card caps the
/// player at 360 high.
const _openPlayerSize = Size(202.5, 360);
const _thumbnailSize = Size(56, 76);

VideoEvent _tutorial({String? dimensions = '1080x1920'}) => VideoEvent(
  id: 'censor',
  pubkey: AppConstants.howToDivinePubkey,
  createdAt: 1770000000,
  content:
      'To blur part of your video:\n\n'
      '1. Tap “Edit Video”\n'
      '2. Tap “Censor”\n\n'
      '♪ Elevator Music – YellowTree, CC BY 4.0',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1770000000 * 1000),
  title: 'Need to censor part of your video?',
  videoUrl: 'https://media.divine.video/censor.mp4',
  duration: 6,
  dimensions: dimensions,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  Widget buildCard({
    required bool isOpen,
    VoidCallback? onOpen,
    VoidCallback? onClose,
    VideoEvent? video,
    bool disableAnimations = false,
    double spaceAbove = 0,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    return MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(_cardWidth, 800),
          disableAnimations: disableAnimations,
        ),
        child: Scaffold(
          body: ListView(
            children: [
              SizedBox(height: spaceAbove),
              Directionality(
                textDirection: textDirection,
                child: CameraTipsTutorialCard(
                  video: video ?? _tutorial(),
                  isOpen: isOpen,
                  onOpen: onOpen ?? () {},
                  onClose: onClose ?? () {},
                  playerBuilder: (context, {required video}) =>
                      const SizedBox.expand(key: _playerKey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Size playerSize(WidgetTester tester) =>
      tester.getSize(find.byKey(_playerKey));

  group(CameraTipsTutorialCard, () {
    group('closed', () {
      testWidgets('shows the title and summary without a player', (
        tester,
      ) async {
        await tester.pumpWidget(buildCard(isOpen: false));

        expect(find.text('Need to censor part of your video?'), findsOneWidget);
        expect(find.textContaining('To blur part of your video:'), findsOne);
        expect(find.byKey(_playerKey), findsNothing);
      });

      for (final direction in TextDirection.values) {
        testWidgets('keeps the thumbnail beside the text in '
            '${direction.name}', (tester) async {
          await tester.pumpWidget(
            buildCard(isOpen: false, textDirection: direction),
          );

          final thumbnail = tester.getRect(find.byType(CameraTipsThumbnail));
          final title = tester.getRect(
            find.text('Need to censor part of your video?'),
          );
          expect(thumbnail.overlaps(title), isFalse);
          expect(
            direction == TextDirection.ltr
                ? thumbnail.right <= title.left
                : thumbnail.left >= title.right,
            isTrue,
          );
        });
      }

      testWidgets('opens when tapped', (tester) async {
        var opens = 0;
        await tester.pumpWidget(
          buildCard(isOpen: false, onOpen: () => opens++),
        );

        await tester.tap(find.text('Need to censor part of your video?'));

        expect(opens, equals(1));
      });
    });

    group('open', () {
      testWidgets('plays the tutorial in its own shape above the steps', (
        tester,
      ) async {
        await tester.pumpWidget(buildCard(isOpen: true));

        expect(playerSize(tester), equals(_openPlayerSize));
        expect(find.text('To blur part of your video:'), findsOneWidget);
        expect(find.text('1.'), findsOneWidget);
        expect(find.text('Tap “Edit Video”'), findsOneWidget);
        expect(find.text('2.'), findsOneWidget);
        expect(find.text('Tap “Censor”'), findsOneWidget);
        expect(
          find.text('Elevator Music · YellowTree · CC BY 4.0'),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(find.text('Tap “Edit Video”')).dy,
          greaterThan(tester.getBottomLeft(find.byKey(_playerKey)).dy),
        );
      });

      testWidgets('shows a square tutorial square', (tester) async {
        await tester.pumpWidget(
          buildCard(isOpen: true, video: _tutorial(dimensions: '1080x1080')),
        );

        expect(playerSize(tester), equals(const Size(260, 260)));
      });

      testWidgets('the close button closes it', (tester) async {
        var closes = 0;
        await tester.pumpWidget(
          buildCard(isOpen: true, onClose: () => closes++),
        );

        await tester.tap(
          find.bySemanticsLabel(l10n.cameraTipsClosePlayerLabel),
        );

        expect(closes, equals(1));
      });
    });

    group('animation', () {
      testWidgets('grows the thumbnail into the player as it opens', (
        tester,
      ) async {
        await tester.pumpWidget(buildCard(isOpen: false));
        final closedHeight = tester
            .getSize(find.byType(CameraTipsTutorialCard))
            .height;

        await tester.pumpWidget(buildCard(isOpen: true));
        await tester.pump(const Duration(milliseconds: 210));

        final midway = playerSize(tester);
        expect(midway.width, inExclusiveRange(_thumbnailSize.width, 202.5));
        expect(midway.height, inExclusiveRange(_thumbnailSize.height, 360));
        expect(
          tester.getSize(find.byType(CameraTipsTutorialCard)).height,
          greaterThan(closedHeight),
        );

        await tester.pumpAndSettle();
        expect(playerSize(tester), equals(_openPlayerSize));
      });

      testWidgets('shrinks back to the card it was as it closes', (
        tester,
      ) async {
        await tester.pumpWidget(buildCard(isOpen: false));
        final closedHeight = tester
            .getSize(find.byType(CameraTipsTutorialCard))
            .height;
        await tester.pumpWidget(buildCard(isOpen: true));
        await tester.pumpAndSettle();

        await tester.pumpWidget(buildCard(isOpen: false));
        await tester.pumpAndSettle();

        expect(find.byKey(_playerKey), findsNothing);
        expect(
          tester.getSize(find.byType(CameraTipsTutorialCard)).height,
          equals(closedHeight),
        );
      });

      testWidgets('opens at once when motion is reduced', (tester) async {
        await tester.pumpWidget(
          buildCard(isOpen: false, disableAnimations: true),
        );

        await tester.pumpWidget(
          buildCard(isOpen: true, disableAnimations: true),
        );
        await tester.pump();

        expect(playerSize(tester), equals(_openPlayerSize));
      });

      testWidgets('scrolls an opened card low in the list into view', (
        tester,
      ) async {
        await tester.pumpWidget(buildCard(isOpen: false, spaceAbove: 600));

        await tester.pumpWidget(buildCard(isOpen: true, spaceAbove: 600));
        await tester.pumpAndSettle();

        final card = tester.getRect(find.byType(CameraTipsTutorialCard));
        final list = tester.getRect(find.byType(ListView));
        expect(card.top, greaterThanOrEqualTo(list.top));
        expect(card.bottom, lessThanOrEqualTo(list.bottom));
      });
    });
  });
}
