// ABOUTME: Widget tests for VideoEditorStickerSheet - sticker selection bottom sheet.
// ABOUTME: Tests search, grid display, empty states, and sticker selection.

import 'dart:math' as math;

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show LocalizedText, StickerData, StickerPackData;
import 'package:openvine/blocs/video_editor/sticker/video_editor_sticker_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/utils/sticker_emoji_font.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_labels.dart';
import 'package:openvine/widgets/video_editor/info_sticker/sticker_sheet_controls.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_kind_row.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_labels.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker_sheet.dart';

class MockVideoEditorStickerBloc
    extends MockBloc<VideoEditorStickerEvent, VideoEditorStickerState>
    implements VideoEditorStickerBloc {}

void main() {
  group('VideoEditorStickerSheet', () {
    late MockVideoEditorStickerBloc mockBloc;

    final testStickers = [
      const StickerData(
        assetPath: 'assets/stickers/happy.png',
        description: LocalizedText({'en': 'Happy face'}),
        tags: ['happy', 'smile'],
        packData: StickerPackData.fallback,
      ),
      const StickerData(
        assetPath: 'assets/stickers/sad.png',
        description: LocalizedText({'en': 'Sad face'}),
        tags: ['sad', 'cry'],
        packData: StickerPackData.fallback,
      ),
      const StickerData(
        assetPath: 'assets/stickers/star.png',
        description: LocalizedText({'en': 'Golden star'}),
        tags: ['star', 'gold'],
        packData: StickerPackData.fallback,
      ),
    ];

    setUp(() {
      mockBloc = MockVideoEditorStickerBloc();
    });

    // A slider's emoji loads the sticker emoji font, which outlives the test.
    tearDown(resetStickerEmojiFontForTesting);

    Widget buildSubject({
      VideoEditorStickerState? state,
      bool canAskQuestion = true,
    }) {
      when(
        () => mockBloc.state,
      ).thenReturn(
        state ??
            VideoEditorStickerLoaded(
              stickers: testStickers,
              allStickers: testStickers,
            ),
      );

      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        home: Scaffold(
          body: BlocProvider<VideoEditorStickerBloc>.value(
            value: mockBloc,
            child: VideoEditorStickerSheet(
              enableSearchBar: true,
              canAskQuestion: canAskQuestion,
              setUpInfoSticker: (_) async => null,
              setUpSocialSticker: (_) async => null,
            ),
          ),
        ),
      );
    }

    group('loading state', () {
      testWidgets('shows loading indicator when state is initial', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(state: const VideoEditorStickerInitial()),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });

      testWidgets('shows loading indicator when state is loading', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(state: const VideoEditorStickerLoading()),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });
    });

    group('loaded state', () {
      testWidgets('displays sticker grid when stickers are loaded', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: VideoEditorStickerLoaded(
              stickers: testStickers,
              allStickers: testStickers,
            ),
          ),
        );

        // Should find GestureDetectors for each sticker (tappable items)
        expect(find.byType(GestureDetector), findsWidgets);
      });

      testWidgets('builds stickers a screen below the visible ones', (
        tester,
      ) async {
        // Each sticker decodes when its cell is built; building cells only
        // just before they scroll in makes them pop in while scrolling.
        final manyStickers = List.generate(
          80,
          (index) => StickerData(
            assetPath: 'assets/divine_stickers/heart.webp',
            description: LocalizedText({'en': 'Heart $index'}),
            tags: const ['heart'],
            packData: StickerPackData.fallback,
          ),
        );
        await tester.pumpWidget(
          buildSubject(
            state: VideoEditorStickerLoaded(
              stickers: manyStickers,
              allStickers: manyStickers,
            ),
          ),
        );

        final viewportHeight =
            tester.view.physicalSize.height / tester.view.devicePixelRatio;
        // Cells in the lookahead are built and laid out but offstage, so
        // their position is read from the render object.
        final lowestBuiltTop = find
            .byType(VideoEditorSticker, skipOffstage: false)
            .evaluate()
            .map(
              (element) => (element.renderObject! as RenderBox)
                  .localToGlobal(Offset.zero)
                  .dy,
            )
            .reduce(math.max);
        expect(lowestBuiltTop, greaterThan(viewportHeight * 1.5));
      });

      testWidgets('shows empty state message when no stickers available', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: const VideoEditorStickerLoaded(
              stickers: [],
              allStickers: [],
            ),
          ),
        );

        expect(find.text('No stickers available'), findsOneWidget);
      });

      testWidgets('shows "No stickers found" when search returns empty', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: const VideoEditorStickerLoaded(
              stickers: [],
              allStickers: [],
              searchQuery: 'nonexistent',
            ),
          ),
        );

        expect(find.text('No stickers found'), findsOneWidget);
      });
    });

    group('interactive stickers', () {
      testWidgets('offers no question to an account that may not ask one', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(buildSubject(canAskQuestion: false));

        expect(
          find.text(l10n.videoEditorSocialStickerReplies),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.text(l10n.videoEditorSocialStickerSlider),
          200,
          scrollable: find
              .descendant(
                of: find.byType(InteractiveStickerKindRow),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pump();
        expect(find.text(l10n.videoEditorSocialStickerQuestion), findsNothing);
      });
    });

    group('setting up a sticker', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      /// Opens the sheet on a route of its own, so its pop can be seen, and
      /// returns what it popped with.
      Future<List<Object?>> pumpSheet(
        WidgetTester tester, {
        Future<InfoStickerData?> Function(InfoStickerKind kind)?
        setUpInfoSticker,
        Future<SocialStickerData?> Function(SocialStickerKind kind)?
        setUpSocialSticker,
      }) async {
        when(() => mockBloc.state).thenReturn(
          const VideoEditorStickerLoaded(stickers: [], allStickers: []),
        );
        final popped = <Object?>[];
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () async =>
                        popped.add(await context.push<Object>('/sheet')),
                    child: const Text('open'),
                  ),
                ),
              ),
              routes: [
                GoRoute(
                  path: 'sheet',
                  builder: (_, _) => Scaffold(
                    body: BlocProvider<VideoEditorStickerBloc>.value(
                      value: mockBloc,
                      child: VideoEditorStickerSheet(
                        setUpInfoSticker: setUpInfoSticker ?? (_) async => null,
                        setUpSocialSticker:
                            setUpSocialSticker ?? (_) async => null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData.dark(),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        return popped;
      }

      testWidgets('stays open when the creator backs out of an info sticker', (
        tester,
      ) async {
        final requested = <InfoStickerKind>[];
        final popped = await pumpSheet(
          tester,
          setUpInfoSticker: (kind) async {
            requested.add(kind);
            return null;
          },
        );

        await tester.tap(
          find.widgetWithText(
            StickerKindTile,
            l10n.infoStickerKindLabel(InfoStickerKind.date),
          ),
        );
        await tester.pumpAndSettle();

        expect(requested, equals([InfoStickerKind.date]));
        expect(popped, isEmpty);
        expect(find.byType(VideoEditorStickerSheet), findsOneWidget);
      });

      testWidgets('closes with the info sticker once it is set up', (
        tester,
      ) async {
        final date = InfoStickerData.initial(
          kind: InfoStickerKind.date,
          locale: const Locale('en'),
          use24HourFormat: false,
        );
        final popped = await pumpSheet(
          tester,
          setUpInfoSticker: (_) async => date,
        );

        await tester.tap(
          find.widgetWithText(
            StickerKindTile,
            l10n.infoStickerKindLabel(InfoStickerKind.date),
          ),
        );
        await tester.pumpAndSettle();

        expect(popped, equals([date]));
        expect(find.byType(VideoEditorStickerSheet), findsNothing);
      });

      testWidgets('closes with the social sticker once it is set up', (
        tester,
      ) async {
        const hashtag = SocialStickerData(
          kind: SocialStickerKind.hashtag,
          hashtag: 'divine',
        );
        final popped = await pumpSheet(
          tester,
          setUpSocialSticker: (_) async => hashtag,
        );

        await tester.tap(
          find.widgetWithText(
            StickerKindTile,
            l10n.socialStickerKindLabel(SocialStickerKind.hashtag),
          ),
        );
        await tester.pumpAndSettle();

        expect(popped, equals([hashtag]));
        expect(find.byType(VideoEditorStickerSheet), findsNothing);
      });
    });

    group('error state', () {
      testWidgets('shows error message when loading fails', (tester) async {
        await tester.pumpWidget(
          buildSubject(state: const VideoEditorStickerError()),
        );

        expect(find.text('Failed to load stickers'), findsOneWidget);
      });
    });

    group('search functionality', () {
      testWidgets('has search text field', (tester) async {
        await tester.pumpWidget(buildSubject());
        // Use pump() instead of pumpAndSettle() to avoid SliverAppBar animation timeout
        await tester.pump();

        expect(find.byType(TextField), findsOneWidget);
      });

      testWidgets('dispatches search event when text changes', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        await tester.enterText(find.byType(TextField), 'happy');
        await tester.pump();

        verify(
          () => mockBloc.add(const VideoEditorStickerSearch('happy')),
        ).called(1);
      });

      testWidgets('shows clear button when search query is active', (
        tester,
      ) async {
        final stateWithQuery = VideoEditorStickerLoaded(
          stickers: testStickers,
          allStickers: testStickers,
          searchQuery: 'test',
        );
        whenListen(
          mockBloc,
          Stream.value(stateWithQuery),
          initialState: stateWithQuery,
        );

        await tester.pumpWidget(buildSubject(state: stateWithQuery));
        await tester.pump();

        expect(
          find.byWidgetPredicate(
            (widget) => widget is DivineIcon && widget.icon == DivineIconName.x,
          ),
          findsOneWidget,
        );
      });

      testWidgets('names the clear button', (tester) async {
        final stateWithQuery = VideoEditorStickerLoaded(
          stickers: testStickers,
          allStickers: testStickers,
          searchQuery: 'test',
        );
        whenListen(
          mockBloc,
          Stream.value(stateWithQuery),
          initialState: stateWithQuery,
        );

        await tester.pumpWidget(buildSubject(state: stateWithQuery));
        await tester.pump();
        final l10n = lookupAppLocalizations(const Locale('en'));

        expect(
          tester.getSemantics(
            find.byTooltip(l10n.userPickerClearSearchSemantics),
          ),
          isSemantics(
            tooltip: l10n.userPickerClearSearchSemantics,
            isButton: true,
            hasTapAction: true,
          ),
        );
      });

      testWidgets('hides clear button when no search query', (tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(
          VideoEditorStickerLoaded(
            stickers: testStickers,
            allStickers: testStickers,
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.byIcon(Icons.close_rounded), findsNothing);
      });
    });
  });
}
