// ABOUTME: Tests for choosing a series' cover in the list info sheet: when the
// ABOUTME: row shows, what it names, and picking an episode from the grid.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/curated_list_info/curated_list_info_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_cover_row.dart';
import 'package:openvine/widgets/series/series_cover_picker_sheet.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

import '../../helpers/large_screen_layout.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockCuratedListService extends Mock implements CuratedListService {
  @override
  bool get recoveryNeedsRepair => false;
}

final String _owner = testPubkeyFromSeed(1);

String _episode(String dTag) => '34236:$_owner:$dTag';

String _thumbnail(String dTag) => 'https://example.com/$dTag.jpg';

CuratedList _series({String? cover, bool isSeries = true}) => CuratedList(
  id: 'road-trip',
  name: 'Road trip',
  pubkey: _owner,
  videoEventIds: ['one', 'two', 'three'].map(_episode).toList(),
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
  thumbnailEventId: cover == null ? null : _episode(cover),
  preservedTags: [
    if (isSeries) ['series', 'true'],
  ],
);

VideoEvent _video(
  String dTag, {
  bool hasThumbnail = true,
  List<String> contentWarningLabels = const [],
  List<String> moderationLabels = const [],
  List<String> warnLabels = const [],
}) => VideoEvent(
  id: 'id-$dTag',
  pubkey: _owner,
  eventKind: 34236,
  addressableDTag: dTag,
  title: 'Video $dTag',
  content: '',
  videoUrl: 'https://example.com/$dTag.mp4',
  thumbnailUrl: hasThumbnail ? _thumbnail(dTag) : null,
  createdAt: 1704067200,
  timestamp: DateTime.utc(2024, 1, 10, 12),
  contentWarningLabels: contentWarningLabels,
  moderationLabels: moderationLabels,
  warnLabels: warnLabels,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(ListInfoCoverRow, () {
    late List<VideoEvent> videos;

    setUp(() {
      debugImageCacheOverride = createMockMediaCacheManager();
      videos = [_video('one'), _video('two'), _video('three')];
    });
    tearDown(() => debugImageCacheOverride = null);

    Future<CuratedListInfoCubit> pumpRow(
      WidgetTester tester,
      CuratedList list, {
      bool enabled = true,
      double textScale = 1,
    }) async {
      setTestWindowSize(tester, 402, height: 874);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final service = _MockCuratedListService();
      when(() => service.getListById(any())).thenReturn(list);
      final cubit = CuratedListInfoCubit(
        resolveService: () => service,
        currentOwnerPubkey: () => _owner,
        existingList: list,
      );
      addTearDown(cubit.close);
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            isFeatureEnabledProvider(
              FeatureFlag.seriesCover,
            ).overrideWithValue(enabled),
            // Not the loader for discovered lists, which would send a private
            // series' episodes to Funnelcake.
            curatedListVideoEventsProvider(
              list.authorScopedId,
            ).overrideWith((ref) => Stream.value(videos)),
          ],
          home: BlocProvider<CuratedListInfoCubit>.value(
            value: cubit,
            child: const Scaffold(body: ListInfoCoverRow()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return cubit;
    }

    String episodeName(int number) =>
        l10n.videoSeriesEpisodeBadgeSemanticLabel('$number');

    Finder tile(int number) => find.descendant(
      of: find.byType(SeriesCoverPicker),
      matching: find.bySemanticsLabel(episodeName(number)),
    );

    Future<void> openPicker(WidgetTester tester) async {
      await tester.tap(find.text(l10n.seriesCoverLabel));
      await tester.pumpAndSettle();
    }

    group('renders', () {
      testWidgets('nothing while its flag is off', (tester) async {
        await pumpRow(tester, _series(), enabled: false);

        expect(find.text(l10n.seriesCoverLabel), findsNothing);
      });

      testWidgets('nothing for a list that is not a series', (tester) async {
        await pumpRow(tester, _series(isSeries: false));

        expect(find.text(l10n.seriesCoverLabel), findsNothing);
      });

      testWidgets('the first episode until one is chosen', (tester) async {
        await pumpRow(tester, _series());

        expect(find.text(l10n.seriesCoverLabel), findsOneWidget);
        expect(find.text(episodeName(1)), findsOneWidget);
        expect(_shownThumbnails(tester), contains(_thumbnail('one')));
      });

      testWidgets('the chosen episode', (tester) async {
        await pumpRow(tester, _series(cover: 'three'));

        expect(find.text(episodeName(3)), findsOneWidget);
        expect(_shownThumbnails(tester), contains(_thumbnail('three')));
      });

      testWidgets('without overflowing at a large text size', (tester) async {
        await pumpRow(tester, _series(), textScale: 3);
        await openPicker(tester);

        expect(tester.takeException(), isNull);
        expect(tile(1), findsOneWidget);
      });
    });

    group('picking', () {
      testWidgets('an episode closes the grid and names it as the cover', (
        tester,
      ) async {
        final cubit = await pumpRow(tester, _series());
        await openPicker(tester);
        expect(find.text(l10n.seriesCoverPickerTitle), findsOneWidget);

        await tester.tap(tile(2));
        await tester.pumpAndSettle();

        expect(find.byType(SeriesCoverPicker), findsNothing);
        expect(find.text(episodeName(2)), findsOneWidget);
        expect(
          cubit.state.coverToSave,
          equals((episode: _episode('two'), imageUrl: _thumbnail('two'))),
        );
      });

      testWidgets('nothing keeps the cover', (tester) async {
        final cubit = await pumpRow(tester, _series(cover: 'three'));
        await openPicker(tester);

        await tester.tapAt(const Offset(200, 20));
        await tester.pumpAndSettle();

        expect(find.byType(SeriesCoverPicker), findsNothing);
        expect(cubit.state.pickedCover, isNull);
        expect(find.text(episodeName(3)), findsOneWidget);
      });

      testWidgets('marks the episode that covers the series now', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpRow(tester, _series(cover: 'two'));
        await openPicker(tester);

        expect(
          tester.getSemantics(tile(2)),
          isSemantics(isButton: true, isSelected: true, hasTapAction: true),
        );
        expect(tester.getSemantics(tile(1)), isSemantics(isSelected: false));
        expect(
          find.byWidgetPredicate(
            (widget) => widget is DivineIcon && widget.icon == .check,
          ),
          findsOneWidget,
        );
        semantics.dispose();
      });

      // The image tag is read by apps that apply no warning to it, so an
      // episode's warning has to keep its thumbnail out of the tag.
      for (final (name, labelled) in [
        ('a content warning', _video('two', contentWarningLabels: ['nudity'])),
        ('a moderation label', _video('two', moderationLabels: ['nudity'])),
        ('a warning for the creator', _video('two', warnLabels: ['nudity'])),
      ]) {
        testWidgets('an episode with $name publishes no image', (
          tester,
        ) async {
          videos = [_video('one'), labelled, _video('three')];
          final cubit = await pumpRow(tester, _series());
          await openPicker(tester);

          await tester.tap(tile(2));
          await tester.pumpAndSettle();

          expect(
            cubit.state.coverToSave,
            equals((episode: _episode('two'), imageUrl: null)),
          );
        });
      }

      testWidgets('takes no episode whose thumbnail is missing', (
        tester,
      ) async {
        videos = [_video('one'), _video('two', hasThumbnail: false)];
        final cubit = await pumpRow(tester, _series());
        await openPicker(tester);

        for (final number in [2, 3]) {
          await tester.tap(tile(number), warnIfMissed: false);
          await tester.pumpAndSettle();
        }

        expect(find.byType(SeriesCoverPicker), findsOneWidget);
        expect(cubit.state.pickedCover, isNull);
      });

      testWidgets('is off while the series is private', (tester) async {
        final cubit = await pumpRow(tester, _series());
        cubit.visibilityChanged(isPublic: false);
        await tester.pumpAndSettle();

        await openPicker(tester);

        expect(find.byType(SeriesCoverPicker), findsNothing);
      });
    });
  });
}

Iterable<String> _shownThumbnails(WidgetTester tester) => tester
    .widgetList<VineCachedImage>(find.byType(VineCachedImage))
    .map((image) => image.imageUrl);
