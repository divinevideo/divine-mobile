// ABOUTME: Pins how the viewer's blocks, settings and labels reach the policy
// ABOUTME: that relay and REST videos share.

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/moderation_label.dart';
import 'package:openvine/services/broken_video_tracker.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/feed_aspect_ratio_preference_service.dart';
import 'package:openvine/services/moderation_label_service.dart'
    show ModerationLabelService;
import 'package:openvine/services/proof_verdict_gate.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/synced_viewer.dart';
import '../helpers/test_pubkeys.dart';
import '../helpers/test_video_visibility_policy.dart';

class _MockBlocklist extends Mock implements ContentBlocklistRepository {}

class _MockModerationLabelService extends Mock
    implements ModerationLabelService {}

final String _viewer = testPubkeyFromSeed(1);
final String _author = testPubkeyFromSeed(2);
final String _reposter = testPubkeyFromSeed(3);

VideoEvent _video({
  String? pubkey,
  String? reposter,
  String host = 'media.divine.video',
  String dimensions = '720x720',
  List<String> labels = const [],
}) => VideoEvent(
  id: '1' * 64,
  pubkey: pubkey ?? _author,
  createdAt: 1790000000,
  timestamp: DateTime.utc(2026, 9, 21),
  content: '',
  videoUrl: 'https://$host/clip.mp4',
  dimensions: dimensions,
  contentWarningLabels: labels,
  reposterPubkey: reposter,
);

void main() {
  group('createVideoVisibilityPolicy', () {
    group('blocks', () {
      late _MockBlocklist blocklist;

      VideoVisibilityRule? ruleHiding(VideoEvent video) =>
          testVideoVisibilityPolicy(
            blocklistRepository: blocklist,
            viewerPubkey: () => _viewer,
          ).decide(video).hiddenBy;

      setUp(() {
        blocklist = _MockBlocklist();
        when(() => blocklist.shouldFilterFromFeeds(any())).thenReturn(false);
        when(() => blocklist.isBlocked(any())).thenReturn(false);
        when(() => blocklist.isMutedByUs(any())).thenReturn(false);
      });

      test('hides a video by an account that is hidden from feeds', () {
        expect(ruleHiding(_video()), isNull);

        when(() => blocklist.shouldFilterFromFeeds(_author)).thenReturn(true);

        expect(ruleHiding(_video()), equals(VideoVisibilityRule.blocked));
      });

      test('hides a repost by an account the viewer blocked', () {
        when(() => blocklist.isBlocked(_reposter)).thenReturn(true);

        expect(
          ruleHiding(_video(reposter: _reposter)),
          equals(VideoVisibilityRule.blocked),
        );
      });

      test('hides a repost by an account the viewer muted', () {
        when(() => blocklist.isMutedByUs(_reposter)).thenReturn(true);

        expect(
          ruleHiding(_video(reposter: _reposter)),
          equals(VideoVisibilityRule.blocked),
        );
      });

      test('keeps a repost by an account that only blocked the viewer', () {
        when(() => blocklist.shouldFilterFromFeeds(_reposter)).thenReturn(true);

        expect(ruleHiding(_video(reposter: _reposter)), isNull);
        expect(
          ruleHiding(_video(pubkey: _reposter)),
          equals(VideoVisibilityRule.blocked),
        );
      });

      test("keeps the viewer's own videos and reposts when a list names the "
          'viewer', () {
        for (final account in [_viewer, _author]) {
          when(() => blocklist.shouldFilterFromFeeds(account)).thenReturn(true);
          when(() => blocklist.isBlocked(account)).thenReturn(true);
          when(() => blocklist.isMutedByUs(account)).thenReturn(true);
        }

        expect(ruleHiding(_video(pubkey: _viewer)), isNull);
        expect(
          ruleHiding(_video(pubkey: _reposter, reposter: _viewer)),
          isNull,
        );
        expect(ruleHiding(_video()), equals(VideoVisibilityRule.blocked));
      });

      test('names a block only when the viewer can undo it', () {
        FeedHiddenReason reason() => testVideoVisibilityPolicy(
          blocklistRepository: blocklist,
          viewerPubkey: () => _viewer,
        ).hiddenReasonFor(_video(), VideoVisibilityRule.blocked);
        when(() => blocklist.shouldFilterFromFeeds(_author)).thenReturn(true);
        when(() => blocklist.canUnblock(_author)).thenReturn(true);

        expect(reason(), equals(FeedHiddenReason.blocked));

        // The author blocked the viewer, who must not learn of it.
        when(() => blocklist.canUnblock(_author)).thenReturn(false);

        expect(reason(), equals(FeedHiddenReason.unavailable));
      });
    });

    group('viewer settings', () {
      late SharedPreferences preferences;

      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        preferences = await SharedPreferences.getInstance();
      });

      test("hides media on another host, except the viewer's own", () async {
        final hosting = DivineHostFilterService(preferences);
        addTearDown(hosting.dispose);
        await hosting.setShowDivineHostedOnly(true);
        final policy = testVideoVisibilityPolicy(
          divineHostFilterService: hosting,
          viewerPubkey: () => _viewer,
        );

        expect(
          policy.decide(_video(host: 'example.com')).hiddenBy,
          equals(VideoVisibilityRule.source),
        );
        expect(
          policy.decide(_video(host: 'example.com', pubkey: _viewer)).hiddenBy,
          isNull,
        );

        expect(
          policy.hiddenReasonFor(
            _video(host: 'example.com'),
            VideoVisibilityRule.source,
          ),
          FeedHiddenReason.hosting,
        );
        await hosting.setShowDivineHostedOnly(false);

        expect(policy.decide(_video(host: 'example.com')).hiddenBy, isNull);
      });

      test('hides footage no camera vouches for', () async {
        final provenance = VideoProvenanceFilterService(preferences);
        addTearDown(provenance.dispose);
        final policy = testVideoVisibilityPolicy(
          provenanceFilterService: provenance,
        );
        expect(policy.decide(_video()).hiddenBy, isNull);

        await provenance.setShowVerifiedOnly(true);

        expect(
          policy.decide(_video()).hiddenBy,
          equals(VideoVisibilityRule.source),
        );
        expect(
          policy.hiddenReasonFor(_video(), VideoVisibilityRule.source),
          FeedHiddenReason.camera,
        );
      });

      test(
        'judges a relay copy by a verdict learned for another copy, asking '
        'for none',
        () async {
          final provenance = VideoProvenanceFilterService(preferences);
          addTearDown(provenance.dispose);
          await provenance.setShowVerifiedOnly(true);
          final requests = <List<String>>[];
          final gate = ProofVerdictGate(
            verifiedOnly: () => provenance.showVerifiedOnly,
            lookUpVerdicts: (ids) async {
              requests.add(ids);
              return {
                for (final id in ids)
                  id: const ProofVerificationSummary(
                    status: 'verified',
                    version: 1,
                  ),
              };
            },
            batchWindow: Duration.zero,
          );
          addTearDown(gate.dispose);
          final policy = testVideoVisibilityPolicy(
            provenanceFilterService: provenance,
            proofVerdicts: gate,
          );

          expect(
            policy.decide(_video()).hiddenBy,
            equals(VideoVisibilityRule.source),
          );
          await pumpEventQueue();
          expect(requests, isEmpty);

          expect(gate.hold(_video(), (_) {}), isTrue);
          await pumpEventQueue();

          expect(policy.decide(_video()).hiddenBy, isNull);
          expect(requests, hasLength(1));
        },
      );

      test('hides videos that are not square', () async {
        final shape = FeedAspectRatioPreferenceService(preferences);
        addTearDown(shape.dispose);
        final policy = testVideoVisibilityPolicy(
          feedAspectRatioPreferenceService: shape,
        );
        final portrait = _video(dimensions: '720x1280');
        expect(policy.decide(portrait).hiddenBy, isNull);

        await shape.setPreference(FeedAspectRatioPreference.squareOnly);

        expect(
          policy.decide(portrait).hiddenBy,
          equals(VideoVisibilityRule.feedShape),
        );
        expect(policy.decide(_video()).hiddenBy, isNull);
      });
    });

    group('content labels', () {
      late SyncedViewer viewer;

      VideoVisibilityDecision decide(VideoEvent video) =>
          testVideoVisibilityPolicy(
            contentFilterService: viewer.filters,
            viewerPubkey: () => _viewer,
          ).decide(video);

      setUp(() async => viewer = await createSyncedViewer(pubkey: _viewer));

      test('hide a video whose label the viewer hides', () {
        expect(
          decide(_video(labels: [ContentLabel.nudity.value])).hiddenBy,
          equals(VideoVisibilityRule.contentLabel),
        );
      });

      test('reach the warning overlay of a video that stays visible', () {
        final flashing = ContentLabel.flashingLights.value;

        final decision = decide(_video(labels: [flashing]));

        expect(decision.hiddenBy, isNull);
        expect(decision.visible?.warnLabels, equals([flashing]));
      });

      // Decided on #10435: a warning Divine cannot read counts as nudity.
      test('hide a video whose only warnings are unrecognized', () {
        expect(
          decide(_video(labels: ['some-unknown-label'])).hiddenBy,
          equals(VideoVisibilityRule.contentLabel),
        );
        expect(
          decide(
            _video(
              labels: ['some-unknown-label', ContentLabel.flashingLights.value],
            ),
          ).hiddenBy,
          isNull,
        );
      });
    });

    group('labels on a repost event', () {
      late SyncedViewer viewer;

      Event repost(List<List<String>> tags, {String? by}) => Event(
        by ?? _reposter,
        EventKind.genericRepost,
        tags,
        '',
        createdAt: 1790000000,
      );
      bool hides(Event repost) => testVideoVisibilityPolicy(
        contentFilterService: viewer.filters,
        viewerPubkey: () => _viewer,
      ).isRepostHiddenByLabels(repost);

      setUp(() async => viewer = await createSyncedViewer(pubkey: _viewer));

      test('hide it when the viewer hides them', () {
        expect(hides(repost(const [])), isFalse);
        for (final tag in const [
          ['content-warning', 'nudity'],
          ['l', 'nudity', 'content-warning'],
          ['t', 'NSFW'],
        ]) {
          expect(hides(repost([tag])), isTrue, reason: '$tag');
        }
      });

      test('keep it when they only ask for a warning', () {
        for (final tag in const [
          ['content-warning', 'flashing-lights'],
          ['content-warning', 'content-warning'],
          ['content-warning', ''],
          ['content-warning'],
        ]) {
          expect(hides(repost([tag])), isFalse, reason: '$tag');
        }
      });

      test('hide it when none is recognized, as on a video', () {
        for (final tag in const [
          ['content-warning', 'some-unknown-label'],
          ['l', 'some-unknown-label', 'content-warning'],
        ]) {
          expect(hides(repost([tag])), isTrue, reason: '$tag');
        }
      });

      test("keep the viewer's own repost where a self-label only warns", () {
        const profanity = [
          ['content-warning', 'profanity'],
        ];

        expect(hides(repost(profanity)), isTrue);
        expect(hides(repost(profanity, by: _viewer)), isFalse);
      });

      test("hide a protected minor's own age-restricted repost", () async {
        viewer = await createSyncedViewer(
          pubkey: _viewer,
          protectedMinor: true,
        );

        expect(
          hides(
            repost(const [
              ['content-warning', 'profanity'],
            ], by: _viewer),
          ),
          isTrue,
        );
      });

      test("leave out labels on the reposter's account", () {
        final moderation = _MockModerationLabelService();
        when(() => moderation.getContentWarnings(any())).thenReturn(const []);
        when(() => moderation.getLabelsForPubkey(_reposter)).thenReturn([
          ModerationLabel(
            labelerPubkey: _author,
            labelValue: 'nudity',
            targetEventId: null,
            targetPubkey: _reposter,
          ),
        ]);
        final policy = testVideoVisibilityPolicy(
          contentFilterService: viewer.filters,
          moderationLabelService: moderation,
          viewerPubkey: () => _viewer,
        );

        expect(
          policy.decide(_video(pubkey: _reposter)).hiddenBy,
          equals(VideoVisibilityRule.contentLabel),
        );
        expect(policy.isRepostHiddenByLabels(repost(const [])), isFalse);
      });
    });

    test('hides media found gone, as soon as the marks have loaded', () async {
      SharedPreferences.setMockInitialValues({});
      BrokenVideoTracker? loaded;
      final policy = testVideoVisibilityPolicy(
        brokenVideoTracker: () => loaded,
      );
      final tracker = BrokenVideoTracker(ownerPubkey: _viewer);
      addTearDown(tracker.dispose);
      await tracker.initialize();
      await tracker.markVideoBroken(_video().id, 'gone');
      expect(policy.decide(_video()).hiddenBy, isNull);

      loaded = tracker;

      expect(
        policy.decide(_video()).hiddenBy,
        equals(VideoVisibilityRule.unavailable),
      );
    });
  });
}
