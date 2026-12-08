import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/profile_masonry_grid.dart';

import '../../helpers/large_screen_layout.dart';

VideoEvent _video({String? dimensions, Map<String, String>? rawTags}) {
  final now = DateTime(2026, 10, 28);
  return VideoEvent(
    id: 'video-id',
    pubkey: 'a' * 64,
    createdAt: now.millisecondsSinceEpoch ~/ 1000,
    content: '',
    timestamp: now,
    dimensions: dimensions,
    rawTags: rawTags ?? const {},
  );
}

void main() {
  group('profileTileAspectRatio', () {
    test('returns a 2:3 tile for a vertical video', () {
      expect(
        profileTileAspectRatio('1080x1920'),
        equals(profileVerticalTileAspectRatio),
      );
    });

    test('returns a square tile for a square video', () {
      expect(
        profileTileAspectRatio('480x480'),
        equals(profileSquareTileAspectRatio),
      );
    });

    test('returns a square tile for a landscape video', () {
      expect(
        profileTileAspectRatio('1920x1080'),
        equals(profileSquareTileAspectRatio),
      );
    });

    test('returns the fallback for missing or malformed dimensions', () {
      expect(profileTileAspectRatio(null, fallback: 1), equals(1));
      expect(profileTileAspectRatio('wide', fallback: 1), equals(1));
      expect(profileTileAspectRatio('0x100', fallback: 1), equals(1));
    });
  });

  group('profileTileAspectRatioForRatio', () {
    test('gives a vertical ratio a 2:3 tile', () {
      expect(
        profileTileAspectRatioForRatio(9 / 16),
        equals(profileVerticalTileAspectRatio),
      );
    });

    test('gives a square or landscape ratio a square tile', () {
      expect(
        profileTileAspectRatioForRatio(1),
        equals(profileSquareTileAspectRatio),
      );
      expect(
        profileTileAspectRatioForRatio(16 / 9),
        equals(profileSquareTileAspectRatio),
      );
    });

    test('falls back when the ratio is missing or unusable', () {
      expect(profileTileAspectRatioForRatio(null, fallback: 1), equals(1));
      expect(profileTileAspectRatioForRatio(0, fallback: 1), equals(1));
      expect(
        profileTileAspectRatioForRatio(double.nan, fallback: 1),
        equals(1),
      );
    });
  });

  group('profileTileAspectRatioForVideo', () {
    test('uses the video dimensions when present', () {
      expect(
        profileTileAspectRatioForVideo(_video(dimensions: '720x720')),
        equals(profileSquareTileAspectRatio),
      );
    });

    test('falls back to vertical for a video without dimensions', () {
      expect(
        profileTileAspectRatioForVideo(_video()),
        equals(profileVerticalTileAspectRatio),
      );
    });

    test('falls back to square for an original Vine without dimensions', () {
      expect(
        profileTileAspectRatioForVideo(
          _video(rawTags: const {'platform': 'vine'}),
        ),
        equals(profileSquareTileAspectRatio),
      );
    });
  });

  group(ProfileMasonryGrid, () {
    testWidgets('sizes each tile by its aspect ratio across three columns', (
      tester,
    ) async {
      const ratios = [
        profileVerticalTileAspectRatio,
        profileSquareTileAspectRatio,
        profileVerticalTileAspectRatio,
      ];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 308,
              height: 600,
              child: CustomScrollView(
                slivers: [
                  ProfileMasonryGrid(
                    childCount: ratios.length,
                    aspectRatioOf: (index) => ratios[index],
                    itemBuilder: (context, index) =>
                        ColoredBox(key: ValueKey(index), color: Colors.black),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // (308 - 2 gaps of 4) / 3 columns = 100 wide.
      expect(
        tester.getSize(find.byKey(const ValueKey(0))),
        const Size(100, 150),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey(1))),
        const Size(100, 100),
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey(2))).dx,
        equals(208),
      );
    });

    /// A [width] wide grid of square tiles, in a window [width] wide under
    /// the app's adaptive layout scope. Counts each tile's builds in [builds].
    Future<void> pumpWideGrid(
      WidgetTester tester, {
      required double width,
      Map<int, int>? builds,
    }) async {
      setTestWindowSize(tester, width);
      await tester.pumpWidget(
        largeScreenLayoutApp(
          home: CustomScrollView(
            slivers: [
              ProfileMasonryGrid(
                childCount: 60,
                aspectRatioOf: (_) => profileSquareTileAspectRatio,
                itemBuilder: (context, index) {
                  builds?.update(index, (n) => n + 1, ifAbsent: () => 1);
                  return ColoredBox(
                    key: ValueKey(index),
                    color: Colors.black,
                  );
                },
              ),
            ],
          ),
        ),
      );
    }

    testWidgets('adds a column on a wide window', (tester) async {
      await pumpWideGrid(tester, width: 700);

      // (700 - 3 gaps of 4) / 4 columns.
      expect(
        tester.getSize(find.byKey(const ValueKey(0))).width,
        moreOrLessEquals(172),
      );
    });

    testWidgets('does not rebuild its tiles while scrolling', (tester) async {
      final builds = <int, int>{};
      await pumpWideGrid(tester, width: 700, builds: builds);
      expect(builds[0], equals(1));

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -40));
      await tester.pump();

      expect(find.byKey(const ValueKey(0)), findsOneWidget);
      expect(builds[0], equals(1));
    });
  });
}
