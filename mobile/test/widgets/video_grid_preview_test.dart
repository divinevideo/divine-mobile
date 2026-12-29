// ABOUTME: Tests what a warned grid tile shows and says about its video.
// ABOUTME: Flashing lights alone keep the still; every other warning covers it.

import 'dart:async';
import 'dart:ui' as ui;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/repositories/community_content_label_repository.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/widgets/video_grid_preview.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_provider_overrides.dart';

class _MockCommunityLabels extends Mock
    implements CommunityContentLabelRepository {}

class _MockContentFilterService extends Mock implements ContentFilterService {}

/// Stands in for the thumbnail.
class _Picture extends StatelessWidget {
  const _Picture();

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

/// An image whose frames the test sends itself.
class _ManualFrames extends ImageProvider<_ManualFrames> {
  final ImageStreamCompleter completer = _ManualCompleter();

  void send(ui.Image frame) => (completer as _ManualCompleter).send(frame);

  @override
  Future<_ManualFrames> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_ManualFrames key, ImageDecoderCallback _) =>
      completer;
}

class _ManualCompleter extends ImageStreamCompleter {
  void send(ui.Image frame) => setImage(ImageInfo(image: frame.clone()));
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final video = VideoEvent(
    id: 'a' * 64,
    pubkey: 'd' * 64,
    createdAt: 1757385263,
    content: '',
    timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
    dimensions: '1080x1920',
  );
  final flashing = video.copyWith(contentWarningLabels: ['flashing-lights']);

  setUpAll(() => registerFallbackValue(video));

  // The real filter service loads its choices from here, and another file in
  // the same merged run can leave some behind.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget buildSubject(
    VideoEvent video, {
    CommunityContentLabelRepository? communityLabels,
    ModerationLabelService? trustedLabels,
    ContentFilterService? filters,
    double topInset = 0,
    double bottomInset = 0,
    Size size = const Size(128, 192),
    Widget child = const _Picture(),
  }) => testMaterialApp(
    mockModerationLabelService: trustedLabels,
    additionalOverrides: [
      if (communityLabels != null) ...[
        isFeatureEnabledProvider(FeatureFlag.communityContentWarnings)
            .overrideWithValue(true),
        communityContentLabelRepositoryProvider.overrideWithValue(
          communityLabels,
        ),
      ],
      if (filters != null)
        contentFilterServiceProvider.overrideWithValue(filters),
    ],
    home: Center(
      child: SizedBox.fromSize(
        size: size,
        child: VideoGridPreview(
          video: video,
          topInset: topInset,
          bottomInset: bottomInset,
          child: child,
        ),
      ),
    ),
  );

  final picture = find.byType(_Picture);
  final warningIcon = find.byWidgetPredicate(
    (widget) => widget is DivineIcon && widget.icon == DivineIconName.warning,
  );

  group(VideoGridPreview, () {
    group('renders', () {
      testWidgets('the picture alone without a warning', (tester) async {
        await tester.pumpWidget(buildSubject(video));

        expect(picture, findsOneWidget);
        expect(warningIcon, findsNothing);
      });

      testWidgets('the reasons in place of the picture', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            video.copyWith(contentWarningLabels: ['alcohol', 'tobacco']),
          ),
        );

        expect(picture, findsNothing);
        expect(warningIcon, findsOneWidget);
        expect(
          find.text(
            '${l10n.contentWarningAlcohol}, ${l10n.contentWarningTobacco}',
          ),
          findsOneWidget,
        );
      });

      testWidgets('the reason above the text of a short tile', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            video.copyWith(
              contentWarningLabels: ['alcohol'],
              dimensions: '1920x1080',
            ),
            size: const Size(180, 101),
            bottomInset: 44,
          ),
        );

        final tile = tester.getRect(find.byType(VideoGridPreview));
        final reason = tester.getRect(find.text(l10n.contentWarningAlcohol));
        expect(reason.bottom, lessThanOrEqualTo(tile.bottom - 44));
        expect(tester.getRect(warningIcon).top, greaterThan(tile.top));
      });
    });

    group('flashing lights', () {
      testWidgets('keep the picture under a badge with the reason', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(flashing));

        expect(picture, findsOneWidget);
        expect(warningIcon, findsOneWidget);
        final tile = tester.getRect(find.byType(VideoGridPreview));
        final reason = tester.getRect(
          find.text(l10n.contentWarningFlashingLights),
        );
        expect(reason.top, greaterThan(tile.center.dy));
      });

      testWidgets('move the badge above the tile text and below its badges', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(flashing, topInset: 34, bottomInset: 44),
        );

        final tile = tester.getRect(find.byType(VideoGridPreview));
        final reason = tester.getRect(
          find.text(l10n.contentWarningFlashingLights),
        );
        expect(reason.top, greaterThan(tile.top + 34));
        expect(reason.bottom, lessThan(tile.center.dy));
      });

      testWidgets('give the fullscreen transition no picture to grow', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(flashing));

        expect(picture, findsOneWidget);
        expect(find.byType(VideoTileThumbnailBoundary), findsNothing);
      });

      testWidgets('hold an animated thumbnail on its first frame', (
        tester,
      ) async {
        final (first, second) = (await tester.runAsync(
          () async => (
            await createTestImage(cache: false),
            await createTestImage(width: 2, height: 2, cache: false),
          ),
        ))!;
        addTearDown(first.dispose);
        addTearDown(second.dispose);

        Future<int?> widthAfterSecondFrame(VideoEvent video) async {
          final frames = _ManualFrames();
          await tester.pumpWidget(
            buildSubject(video, child: Image(image: frames)),
          );
          frames.send(first);
          await tester.pump();
          frames.send(second);
          await tester.pump();
          return tester.widget<RawImage>(find.byType(RawImage)).image?.width;
        }

        expect(await widthAfterSecondFrame(video), 2);
        await tester.pumpWidget(const SizedBox());
        expect(await widthAfterSecondFrame(flashing), 1);
      });

      testWidgets('cover the picture beside another warning', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            video.copyWith(
              contentWarningLabels: ['flashing-lights', 'alcohol'],
            ),
          ),
        );

        expect(picture, findsNothing);
        expect(
          find.text(
            '${l10n.contentWarningFlashingLights}, '
            '${l10n.contentWarningAlcohol}',
          ),
          findsOneWidget,
        );
      });

      testWidgets('cover the picture for someone who hides them', (
        tester,
      ) async {
        final filters = _MockContentFilterService();
        when(() => filters.getPreference(ContentLabel.flashingLights))
            .thenReturn(ContentFilterPreference.hide);
        when(
          () => filters.getCreatorSelfLabelPreference(
            ContentLabel.flashingLights,
            isOwner: false,
          ),
        ).thenReturn(ContentFilterPreference.hide);

        await tester.pumpWidget(buildSubject(flashing, filters: filters));

        expect(picture, findsNothing);
        expect(find.text(l10n.contentWarningFlashingLights), findsOneWidget);
      });

      testWidgets('cover the picture once a trusted label adds a warning', (
        tester,
      ) async {
        final trusted = createMockModerationLabelService();
        final changes = StreamController<void>.broadcast();
        addTearDown(changes.close);
        when(() => trusted.labelChanges).thenAnswer((_) => changes.stream);
        // Feeds stamp the labels they resolved when they loaded the video.
        final stamped = flashing.copyWith(warnLabels: ['flashing-lights']);
        await tester.pumpWidget(buildSubject(stamped, trustedLabels: trusted));
        expect(picture, findsOneWidget);

        when(() => trusted.getContentWarnings(video.id)).thenReturn([
          ModerationLabel(
            labelerPubkey: 'e' * 64,
            labelValue: 'alcohol',
            targetEventId: video.id,
          ),
        ]);
        changes.add(null);
        await tester.pumpAndSettle();

        expect(picture, findsNothing);
        expect(warningIcon, findsOneWidget);
      });
    });

    group('community check', () {
      // Created in the test body: a completer from setUp would complete
      // outside the zone that pump() drives.
      (CommunityContentLabelRepository, Completer<Set<String>>) pending() {
        final labels = _MockCommunityLabels();
        final answer = Completer<Set<String>>();
        when(() => labels.communityLabelsForVideo(any()))
            .thenAnswer((_) => answer.future);
        return (labels, answer);
      }

      testWidgets('shows neither picture nor warning until it answers', (
        tester,
      ) async {
        final (labels, answer) = pending();
        await tester.pumpWidget(buildSubject(video, communityLabels: labels));

        expect(picture, findsNothing);
        expect(warningIcon, findsNothing);

        answer.complete({});
        await tester.pumpAndSettle();
        expect(picture, findsOneWidget);
      });

      testWidgets('keeps a flashing video covered until it answers', (
        tester,
      ) async {
        final (labels, answer) = pending();
        await tester.pumpWidget(
          buildSubject(flashing, communityLabels: labels),
        );

        expect(picture, findsNothing);
        expect(find.text(l10n.contentWarningFlashingLights), findsOneWidget);

        answer.complete({});
        await tester.pumpAndSettle();
        expect(picture, findsOneWidget);
        expect(find.text(l10n.contentWarningFlashingLights), findsOneWidget);
      });

      testWidgets('covers a flashing video with what it adds', (tester) async {
        final (labels, answer) = pending();
        await tester.pumpWidget(
          buildSubject(flashing, communityLabels: labels),
        );
        answer.complete({'alcohol'});
        await tester.pumpAndSettle();

        expect(picture, findsNothing);
        expect(
          find.text(
            '${l10n.contentWarningFlashingLights}, '
            '${l10n.contentWarningAlcohol}',
          ),
          findsOneWidget,
        );
      });
    });
  });
}
