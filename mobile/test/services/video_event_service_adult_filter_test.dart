// ABOUTME: Tests that withdrawing the 18+ confirmation takes loaded videos out
// ABOUTME: of the feeds by the viewer's content settings, on every platform.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';

import '../helpers/synced_viewer.dart';
import '../helpers/test_pubkeys.dart';
import '../helpers/test_video_visibility_policy.dart';

class _MockNostrClient extends Mock implements NostrClient {}

VideoEvent _video({
  required String id,
  required ContentLabel label,
  Map<String, String> rawTags = const {},
}) => VideoEvent(
  id: id,
  pubkey: testPubkeyFromSeed(2),
  createdAt: 1704067200,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
  videoUrl: 'https://example.com/$id.mp4',
  moderationLabels: [label.value],
  rawTags: rawTags,
);

void main() {
  group('VideoEventService filterAdultContentFromExistingVideos', () {
    final alcohol = _video(id: '7' * 64, label: ContentLabel.alcohol);
    final spoiler = _video(
      id: '8' * 64,
      label: ContentLabel.spoiler,
      rawTags: const {'L': 'content-warning'},
    );
    late SyncedViewer viewer;
    late VideoEventService service;

    /// Loads both videos for an adult who chose to see their labels.
    Future<void> load() async {
      viewer = await createSyncedViewer(pubkey: testPubkeyFromSeed(1));
      await viewer.age.setMatureContentVerified(true);
      for (final label in [ContentLabel.alcohol, ContentLabel.spoiler]) {
        await viewer.filters.setPreference(label, ContentFilterPreference.show);
      }
      final nostrClient = _MockNostrClient();
      when(() => nostrClient.publicKey).thenReturn('');
      service = VideoEventService(
        nostrClient,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: testVideoVisibilityPolicy(
          contentFilterService: viewer.filters,
        ),
      );
      addTearDown(service.dispose);
      service.injectTestVideos([alcohol, spoiler]);
    }

    for (final webOnlyControls in [true, false]) {
      test(
        'takes out only what the settings now hide '
        '(${webOnlyControls ? 'iOS and macOS' : 'Android and web'})',
        () async {
          debugUsesWebOnlyNsfwControlsOverride = webOnlyControls;
          addTearDown(() => debugUsesWebOnlyNsfwControlsOverride = null);
          await load();

          await viewer.age.setMatureContentVerified(false);
          await viewer.filters.lockAdultCategories();

          expect(service.filterAdultContentFromExistingVideos(), equals(1));
          expect(service.discoveryVideos, equals([spoiler]));
        },
      );
    }

    test('keeps labelled videos the settings show', () async {
      await load();

      expect(service.filterAdultContentFromExistingVideos(), isZero);
      expect(service.discoveryVideos, unorderedEquals([alcohol, spoiler]));
    });
  });
}
