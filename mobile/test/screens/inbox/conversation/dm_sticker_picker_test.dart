// ABOUTME: Tests for DmStickerGrid: the Divine stickers from the sticker bloc,
// ABOUTME: and picking one.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show LocalizedText, StickerAnimation, StickerData, StickerPackData;
import 'package:openvine/blocs/video_editor/sticker/video_editor_sticker_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/supporter_providers.dart';
import 'package:openvine/screens/inbox/conversation/dm_sticker_picker.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker_sheet.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _MockStickerBloc
    extends MockBloc<VideoEditorStickerEvent, VideoEditorStickerState>
    implements VideoEditorStickerBloc {}

StickerData _sticker(String name, String description) => StickerData(
  assetPath: 'assets/divine_stickers/$name.webp',
  description: LocalizedText({'en': description}),
  tags: const [],
  packData: StickerPackData.fallback,
);

void main() {
  group(DmStickerGrid, () {
    final en = lookupAppLocalizations(const Locale('en'));
    late _MockStickerBloc bloc;
    late List<StickerData> picked;

    setUp(() {
      bloc = _MockStickerBloc();
      picked = [];
    });

    Future<void> pumpGrid(
      WidgetTester tester,
      VideoEditorStickerState state,
    ) async {
      when(() => bloc.state).thenReturn(state);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider<VideoEditorStickerBloc>.value(
              value: bloc,
              child: DmStickerGrid(
                onSelected: (_, sticker) => picked.add(sticker),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('picks the sticker tapped', (tester) async {
      final cat = _sticker('cat', 'Cat');
      final avocado = _sticker('avocado', 'Avocado');
      await pumpGrid(
        tester,
        VideoEditorStickerLoaded(
          stickers: [cat, avocado],
          allStickers: [cat, avocado],
        ),
      );

      expect(find.text(en.videoEditorStickersDivineOriginals), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Avocado'));

      expect(picked, equals([avocado]));
    });

    testWidgets('offers the moving stickers beside the still ones', (
      tester,
    ) async {
      final visibility = VisibilityDetectorController.instance;
      final interval = visibility.updateInterval;
      visibility.updateInterval = Duration.zero;
      addTearDown(() => visibility.updateInterval = interval);
      final cat = _sticker('cat', 'Cat');
      final movingCat = cat.copyWith(
        animation: const StickerAnimation(width: 512, height: 512),
      );
      await pumpGrid(
        tester,
        VideoEditorStickerLoaded(
          stickers: [movingCat],
          allStickers: [movingCat],
          mode: VideoEditorStickerMode.animated,
        ),
      );

      expect(find.text(en.videoEditorStickersAnimated), findsOneWidget);
      expect(find.byType(StickerMovesOnScreen), findsOneWidget);
      await tester.tap(find.text(en.videoEditorStickersStill));
      verify(
        () => bloc.add(
          const VideoEditorStickerModeChanged(VideoEditorStickerMode.still),
        ),
      ).called(1);

      await tester.tap(find.bySemanticsLabel('Cat'));
      expect(picked, equals([movingCat]));
    });

    testWidgets('says the stickers could not load', (tester) async {
      await pumpGrid(tester, const VideoEditorStickerError());

      expect(find.text(en.videoEditorFailedLoadStickers), findsOneWidget);
    });

    testWidgets('shows a spinner while the stickers load', (tester) async {
      await pumpGrid(tester, const VideoEditorStickerLoading());

      expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
    });
  });

  group('showDmStickerPicker', () {
    final en = lookupAppLocalizations(const Locale('en'));

    /// Pumps a button that opens the sheet, and returns what it resolved to.
    Future<List<StickerData?>> pumpOpener(WidgetTester tester) async {
      final results = <StickerData?>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [supporterApiConfiguredProvider.overrideWithValue(false)],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            // A still spinner, so the sheet settles while the stickers load.
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async =>
                      results.add(await showDmStickerPicker(context)),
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

    testWidgets('opens at full height', (tester) async {
      await pumpOpener(tester);

      final screenHeight =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(
        tester.getTopLeft(find.text(en.dmAttachSticker)).dy,
        lessThan(screenHeight * 0.2),
      );
    });

    testWidgets('closes with nothing picked from its close button', (
      tester,
    ) async {
      final results = await pumpOpener(tester);

      await tester.tap(find.bySemanticsLabel(en.commonClose));
      await tester.pumpAndSettle();

      expect(find.text(en.dmAttachSticker), findsNothing);
      expect(results, equals([null]));
    });
  });
}
