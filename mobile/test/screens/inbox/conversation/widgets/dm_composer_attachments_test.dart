// ABOUTME: Tests for DmComposerAttachments: a pick taken out with its X
// ABOUTME: shrinks away, and a sent pick flies off while its place closes.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart'
    show LocalizedText, StickerData, StickerPackData;
import 'package:openvine/blocs/dm/composer/dm_composer_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_composer_attachments.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_send_flight.dart';
import 'package:openvine/services/draft_dm_sender.dart';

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
        sendClips: (_) {},
        sendVideo: (_) {},
        sendDraft: (_) async => DraftDmSendOutcome.queued,
        sendSticker: (_) {},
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

      await cubit.send();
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
