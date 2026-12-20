// ABOUTME: Tests for CuratedListRow: which image covers a list, and that the
// ABOUTME: episode chosen to cover a series goes through the viewer's settings.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/repositories/community_content_label_repository.dart';
import 'package:openvine/services/community_content_label_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/widgets/curated_list_row.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _Labels extends Mock implements CommunityContentLabelRepository {}

class _Filters extends Mock implements ContentFilterService {}

final String _creator = testPubkeyFromSeed(1);
const _imageUrl = 'https://example.com/saved.jpg';
const _thumbnailUrl = 'https://example.com/resolved.jpg';

CuratedList _series({String? chosen, List<String> thumbnails = const []}) =>
    CuratedList(
      id: 'story',
      name: 'Story',
      videoEventIds: [
        '34236:$_creator:one',
        '34236:$_creator:two',
        '34236:$_creator:three',
      ],
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      imageUrl: _imageUrl,
      thumbnailEventId: chosen,
      thumbnailUrls: thumbnails,
      preservedTags: const [
        ['series', 'true'],
      ],
    );

void main() {
  group(CuratedListRow, () {
    setUp(() => debugImageCacheOverride = createMockMediaCacheManager());
    tearDown(() => debugImageCacheOverride = null);

    Future<String?> coverOf(WidgetTester tester, CuratedList list) async {
      await tester.pumpWidget(
        testMaterialApp(
          home: Scaffold(
            body: CuratedListRow(list: list, onTap: () {}),
          ),
        ),
      );
      await tester.pump();
      final image = find.byType(VineCachedImage);
      return image.evaluate().isEmpty
          ? null
          : tester.widget<VineCachedImage>(image.first).imageUrl;
    }

    testWidgets('is covered by its own image before a thumbnail', (
      tester,
    ) async {
      expect(
        await coverOf(tester, _series(thumbnails: [_thumbnailUrl])),
        equals(_imageUrl),
      );
    });

    testWidgets('a community warning withholds the chosen episode even '
        'with the cover picker disabled', (tester) async {
      final episode = VideoEvent(
        id: testPubkeyFromSeed(3),
        pubkey: _creator,
        createdAt: 1778000000,
        timestamp: DateTime.utc(2026),
        content: '',
        eventKind: 34236,
        addressableDTag: 'three',
        thumbnailUrl: _thumbnailUrl,
      );
      final list = _series(
        chosen: '34236:$_creator:three',
        thumbnails: [_thumbnailUrl],
      ).copyWith(pubkey: _creator);
      final source = _Labels();
      final filters = _Filters();
      when(() => source.communityLabelsForVideo(episode))
          .thenAnswer((_) async => {'gambling'});
      when(() => filters.getPreference(ContentLabel.gambling))
          .thenReturn(ContentFilterPreference.warn);
      when(() => filters.getPreferenceForLabels(episode.contentWarningLabels))
          .thenReturn(ContentFilterPreference.show);
      final labels = CommunityContentLabelService(
        repository: source,
        now: tester.binding.clock.now,
        contentFilterService: filters,
      );
      await labels.prefetch(episode);
      expect(labels.warnLabelsFor(episode), {'gambling'});
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            isFeatureEnabledProvider(FeatureFlag.seriesCover)
                .overrideWithValue(false),
            isFeatureEnabledProvider(FeatureFlag.communityContentWarnings)
                .overrideWithValue(true),
            communityContentLabelServiceProvider.overrideWith((_) => labels),
            contentFilterServiceProvider.overrideWithValue(filters),
            curatedListThumbnailFilterProvider.overrideWith(
              (_) =>
                  (_) => false,
            ),
          ],
          home: Scaffold(
            body: CuratedListRow(
              list: list,
              coverEpisode: episode,
              onTap: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      final image = find.byType(VineCachedImage);
      expect(image, findsNothing);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(CuratedListRow)),
        listen: false,
      );
      when(() => filters.getPreference(ContentLabel.gambling))
          .thenReturn(ContentFilterPreference.show);
      container.read(contentFilterVersionProvider.notifier).increment();
      await tester.pump();
      expect(tester.widget<VineCachedImage>(image).imageUrl, _thumbnailUrl);
      when(() => filters.getPreference(ContentLabel.gambling))
          .thenReturn(ContentFilterPreference.warn);
      container.read(contentFilterVersionProvider.notifier).increment();
      await tester.pump();
      expect(image, findsNothing);

      // A mounted row follows changed community answers at cache expiry.
      when(() => source.communityLabelsForVideo(episode))
          .thenAnswer((_) async => <String>{});
      await tester.pump(const Duration(minutes: 5));
      await tester.pump();
      expect(tester.widget<VineCachedImage>(image).imageUrl, _thumbnailUrl);
      when(() => source.communityLabelsForVideo(episode))
          .thenAnswer((_) async => {'gambling'});
      await tester.pump(const Duration(minutes: 5));
      await tester.pump();
      expect(image, findsNothing);
    });

    for (final isSeries in [false, true]) {
      final kind = isSeries ? 'series' : 'ordinary list';
      testWidgets('uses only checked artwork in $kind rows', (tester) async {
        final episode = VideoEvent(
          id: testPubkeyFromSeed(3),
          pubkey: _creator,
          createdAt: 1778000000,
          timestamp: DateTime.utc(2026),
          content: '',
          eventKind: 34236,
          addressableDTag: 'one',
          thumbnailUrl: _imageUrl,
        );
        final list = _series().copyWith(
          pubkey: _creator,
          preservedTags: isSeries
              ? const [
                  ['series', 'true'],
                ]
              : const [],
        );
        final preview =
            ValueNotifier<({CuratedList list, VideoEvent? episode})>(
              (list: list, episode: null),
            );
        addTearDown(preview.dispose);
        final source = _Labels();
        final filters = _Filters();
        when(() => source.communityLabelsForVideo(episode))
            .thenAnswer((_) async => {'gambling'});
        when(() => filters.getPreference(ContentLabel.gambling))
            .thenReturn(ContentFilterPreference.warn);
        when(() => filters.getPreferenceForLabels(episode.contentWarningLabels))
            .thenReturn(ContentFilterPreference.show);
        final labels = CommunityContentLabelService(
          repository: source,
          now: tester.binding.clock.now,
          contentFilterService: filters,
        );
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              isFeatureEnabledProvider(FeatureFlag.communityContentWarnings)
                  .overrideWithValue(true),
              communityContentLabelServiceProvider.overrideWith((_) => labels),
              contentFilterServiceProvider.overrideWithValue(filters),
              curatedListThumbnailFilterProvider.overrideWith(
                (_) =>
                    (_) => false,
              ),
            ],
            home: Scaffold(
              body: ValueListenableBuilder(
                valueListenable: preview,
                builder: (_, value, _) => CuratedListRow(
                  list: value.list,
                  coverEpisode: value.episode,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );
        final image = find.byType(VineCachedImage);
        expect(image, findsNothing);
        preview.value = (list: list, episode: episode);
        await tester.pump();
        await tester.pump();
        expect(labels.warnLabelsFor(episode), {'gambling'});
        expect(image, findsNothing);

        final container = ProviderScope.containerOf(
          tester.element(find.byType(CuratedListRow)),
        );
        when(() => filters.getPreference(ContentLabel.gambling))
            .thenReturn(ContentFilterPreference.show);
        container.read(contentFilterVersionProvider.notifier).increment();
        await tester.pump();
        expect(tester.widget<VineCachedImage>(image).imageUrl, _imageUrl);

        preview.value = (
          list: list.copyWith(imageUrl: _thumbnailUrl),
          episode: episode,
        );
        await tester.pump();
        expect(tester.widget<VineCachedImage>(image).imageUrl, _imageUrl);
      });
    }

    for (final warned in [false, true]) {
      testWidgets(
        '${warned ? 'withholds' : 'shows'} the first video covering a list '
        'with no artwork of its own',
        (tester) async {
          final video = VideoEvent(
            id: testPubkeyFromSeed(4),
            pubkey: _creator,
            createdAt: 1778000000,
            timestamp: DateTime.utc(2026),
            content: '',
            eventKind: 34236,
            addressableDTag: 'one',
            thumbnailUrl: _thumbnailUrl,
          );
          final list = CuratedList(
            id: 'plain',
            name: 'Plain',
            pubkey: _creator,
            videoEventIds: [video.id],
            createdAt: DateTime.utc(2026),
            updatedAt: DateTime.utc(2026),
          );
          final source = _Labels();
          final filters = _Filters();
          when(
            () => source.communityLabelsForVideo(video),
          ).thenAnswer((_) async => {if (warned) 'gambling'});
          when(
            () => filters.getPreference(ContentLabel.gambling),
          ).thenReturn(ContentFilterPreference.warn);
          when(
            () => filters.getPreferenceForLabels(video.contentWarningLabels),
          ).thenReturn(ContentFilterPreference.show);
          final labels = CommunityContentLabelService(
            repository: source,
            now: tester.binding.clock.now,
            contentFilterService: filters,
          );
          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                isFeatureEnabledProvider(
                  FeatureFlag.communityContentWarnings,
                ).overrideWithValue(true),
                communityContentLabelServiceProvider.overrideWith(
                  (_) => labels,
                ),
                contentFilterServiceProvider.overrideWithValue(filters),
                curatedListThumbnailFilterProvider.overrideWith(
                  (_) =>
                      (_) => false,
                ),
              ],
              home: Scaffold(
                body: CuratedListRow(
                  list: list,
                  coverEpisode: video,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          final image = find.byType(VineCachedImage);
          if (warned) {
            expect(image, findsNothing);
          } else {
            expect(
              tester.widget<VineCachedImage>(image).imageUrl,
              _thumbnailUrl,
            );
          }
        },
      );
    }

    testWidgets('withholds a cover video the viewer settings hide', (
      tester,
    ) async {
      final video = VideoEvent(
        id: testPubkeyFromSeed(4),
        pubkey: _creator,
        createdAt: 1778000000,
        timestamp: DateTime.utc(2026),
        content: '',
        eventKind: 34236,
        addressableDTag: 'one',
        thumbnailUrl: _thumbnailUrl,
      );
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            curatedListThumbnailFilterProvider.overrideWith(
              (_) =>
                  (hidden) => hidden.id == video.id,
            ),
          ],
          home: Scaffold(
            body: CuratedListRow(
              list: CuratedList(
                id: 'plain',
                name: 'Plain',
                pubkey: _creator,
                videoEventIds: [video.id],
                createdAt: DateTime.utc(2026),
                updatedAt: DateTime.utc(2026),
              ),
              coverEpisode: video,
              onTap: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(VineCachedImage), findsNothing);
    });

    testWidgets('withholds a chosen cover when only a bare URL is available', (
      tester,
    ) async {
      final list = _series(
        chosen: '34236:$_creator:two',
        thumbnails: [_thumbnailUrl],
      ).copyWith(pubkey: _creator);

      expect(await coverOf(tester, list), isNull);
    });

    testWidgets('keeps the saved image of a chosen episode off screen while '
        'its thumbnail is withheld', (tester) async {
      final list = _series(
        chosen: '34236:$_creator:two',
      ).copyWith(pubkey: _creator);

      expect(await coverOf(tester, list), isNull);
    });
  });
}
