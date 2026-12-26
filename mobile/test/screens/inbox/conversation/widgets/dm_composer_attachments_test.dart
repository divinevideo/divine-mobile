// ABOUTME: Tests for DmComposerAttachments: a pick taken out with its X
// ABOUTME: shrinks away, and a sent pick flies off while its place closes.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart'
    show LocalizedText, StickerAnimation, StickerData, StickerPackData;
import 'package:openvine/blocs/dm/composer/dm_composer_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_draft.dart' show PublishStatus;
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_composer_attachments.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_draft_badge.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_send_flight.dart';
import 'package:openvine/services/draft_dm_sender.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker.dart';

import '../../../../helpers/animated_sticker_fixture.dart';

const _balloonDog = StickerData(
  assetPath: 'assets/divine_stickers/balloon_dog.webp',
  description: LocalizedText({'en': 'Balloon dog'}),
  tags: [],
  packData: StickerPackData.fallback,
);

void main() {
  group(DmComposerAttachments, () {
    final en = lookupAppLocalizations(const Locale('en'));
    late DmComposerCubit cubit;

    setUp(() {
      cubit = DmComposerCubit(
        sendClips: (_, _) {},
        sendVideo: (_, _) {},
        sendDraft: (_, _) async => DraftDmSendOutcome.queued,
        sendSticker: (_, _) {},
        readFrame: (_) async => null,
      );
    });

    tearDown(() => cubit.close());

    Future<void> pumpRow(WidgetTester tester, {bool reduceMotion = false}) =>
        tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(disableAnimations: reduceMotion),
              child: child!,
            ),
            home: Scaffold(
              body: DmSendFlightScope(
                child: BlocProvider.value(
                  value: cubit,
                  child: const Align(
                    alignment: Alignment.bottomLeft,
                    child: DmComposerAttachments(),
                  ),
                ),
              ),
            ),
          ),
        );

    Finder sticker() => find.bySemanticsLabel(en.dmStickerLabel('Balloon dog'));

    Finder stickerPictures() => find.image(
      const AssetImage(
        'assets/divine_stickers/balloon_dog.webp',
      ),
    );

    testWidgets('shows a sticker picked moving as the moving one', (
      tester,
    ) async {
      serveAnimatedStickers();
      addTearDown(stopServingAnimatedStickers);
      cubit.addSticker(
        _balloonDog.copyWith(
          animation: const StickerAnimation(width: 512, height: 512),
        ),
      );
      await pumpRow(tester);
      await tester.pumpAndSettle();

      expect(find.byType(VideoEditorSticker), findsOneWidget);
      expect(sticker(), findsOneWidget);
    });

    testWidgets('grows a new pick into the row', (tester) async {
      await pumpRow(tester);

      cubit.addSticker(_balloonDog);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final growing = tester.getSize(find.byType(DmComposerAttachments));

      await tester.pumpAndSettle();
      final grown = tester.getSize(find.byType(DmComposerAttachments));
      expect(growing.height, greaterThan(0));
      expect(growing.height, lessThan(grown.height));
      expect(sticker(), findsOneWidget);
    });

    testWidgets('shrinks a pick taken out with its X away', (tester) async {
      cubit.addSticker(_balloonDog);
      await pumpRow(tester);
      final before = tester.getSize(find.byType(DmComposerAttachments));

      await tester.tap(find.bySemanticsLabel(en.dmPendingVideoRemove));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(cubit.state.attachments, isEmpty);
      // Still on its way out.
      expect(sticker(), findsOneWidget);
      expect(
        tester.getSize(find.byType(DmComposerAttachments)).height,
        lessThan(before.height),
      );

      await tester.pumpAndSettle();
      expect(sticker(), findsNothing);
      expect(
        tester.getSize(find.byType(DmComposerAttachments)).height,
        equals(0),
      );
    });

    testWidgets('sends a sent pick flying while its place closes', (
      tester,
    ) async {
      cubit.addSticker(_balloonDog);
      await pumpRow(tester);
      expect(stickerPictures(), findsOneWidget);

      await cubit.send(createdAt: 100);
      await tester.pump();

      // The tile's own picture, hidden in its closing place, and the one
      // flying.
      expect(stickerPictures(), findsNWidgets(2));
      expect(
        tester
            .widget<Opacity>(
              find
                  .ancestor(
                    of: stickerPictures().first,
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        equals(0),
      );

      // Nothing in this test catches it, so it fades where it waits.
      await tester.pump(DmSendFlightScopeState.arrivalTimeout);
      await tester.pumpAndSettle();
      expect(stickerPictures(), findsNothing);
    });

    testWidgets(
      'flies a sent sticker to its bubble without turning back, while the '
      'field closes and the thread opens its row',
      (tester) async {
        final name = DmSticker.fromAssetPath(_balloonDog.assetPath)!;
        final showRow = ValueNotifier(false);
        addTearDown(showRow.dispose);
        cubit.addSticker(_balloonDog);
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: DmSendFlightScope(
                child: BlocProvider.value(
                  value: cubit,
                  child: Column(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomRight,
                          child: ValueListenableBuilder<bool>(
                            valueListenable: showRow,
                            builder: (_, show, _) => show
                                ? DmSendFlightTarget(
                                    flightKey: DmSendFlightKeys.message(
                                      DmSticker.contentFor(name),
                                    ),
                                    canShowFirst: false,
                                    child: DmSendFlightTarget(
                                      flightKey: DmSendFlightKeys.sticker(
                                        name.fileName,
                                      ),
                                      child: const SizedBox.square(
                                        dimension: 120,
                                        child: Text('bubble'),
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ),
                      ),
                      const DmComposerAttachments(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        await cubit.send(createdAt: 100);
        await tester.pump();
        showRow.value = true;
        await tester.pump();

        // The flying picture is the last one: the field's own is hidden in
        // its closing place, before the flight in the tree.
        double flyingTop() => tester.getTopLeft(stickerPictures().last).dy;
        final tops = [flyingTop()];
        while (tops.length * 16 <
            DmSendFlightScopeState.flightDuration.inMilliseconds) {
          await tester.pump(const Duration(milliseconds: 16));
          tops.add(flyingTop());
        }
        final steps = [
          for (var i = 1; i < tops.length; i++) tops[i] - tops[i - 1],
        ];
        final direction = (tops.last - tops.first).sign;
        expect(direction, isNot(0));
        expect(
          steps.where((step) => step * direction < -0.5),
          isEmpty,
          reason: 'the sticker turned back on its way: $tops',
        );

        await tester.pumpAndSettle();
      },
    );

    testWidgets('marks a draft in the field with the draft badge in its '
        'bottom start corner', (tester) async {
      cubit
        ..addDraft(
          DraftSummary(
            id: 'draft',
            title: 'Beach cut',
            lastModified: DateTime.utc(2026, 12, 16),
            publishStatus: PublishStatus.draft,
            clipCount: 1,
          ),
        )
        ..addSticker(_balloonDog);
      await pumpRow(tester);

      final picture = tester.getRect(
        find.bySemanticsLabel(en.dmComposerAttachmentDraft),
      );
      final badge = tester.getRect(find.byType(DmDraftBadge));
      expect(badge.left, picture.left + DmDraftBadge.inset);
      expect(badge.bottom, picture.bottom - DmDraftBadge.inset);
      // The sticker beside it gets none.
      expect(find.byType(DmDraftBadge), findsOneWidget);
    });

    testWidgets('takes a pick out at once under reduced motion', (
      tester,
    ) async {
      cubit.addSticker(_balloonDog);
      await pumpRow(tester, reduceMotion: true);

      await tester.tap(find.bySemanticsLabel(en.dmPendingVideoRemove));
      await tester.pump();

      expect(sticker(), findsNothing);
    });
  });
}
