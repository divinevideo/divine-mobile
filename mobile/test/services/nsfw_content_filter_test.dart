import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/nsfw_content_filter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _FakeFilter extends Fake implements Filter {}

class _FakeLabelEvent extends Fake implements Event {
  _FakeLabelEvent({required this.pubkey, required this.tags});

  @override
  String get id =>
      '8888888888888888888888888888888888888888888888888888888888888888';

  @override
  int get createdAt => 0;

  @override
  final String pubkey;

  @override
  final List<List<String>> tags;
}

const _testPubkey =
    'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2';

const _otherPubkey =
    'b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3';

VideoEvent _createVideo({
  List<String> contentWarningLabels = const [],
  List<String> moderationLabels = const [],
  List<String> hashtags = const [],
  String? sha256,
  String? vineId,
  String pubkey = _testPubkey,
}) {
  return VideoEvent(
    id: 'f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2',
    pubkey: pubkey,
    createdAt: DateTime(2025).millisecondsSinceEpoch,
    content: '',
    timestamp: DateTime(2025),
    contentWarningLabels: contentWarningLabels,
    moderationLabels: moderationLabels,
    hashtags: hashtags,
    sha256: sha256,
    vineId: vineId,
    addressableDTag: vineId,
  );
}

void main() {
  group('createNsfwFilter', () {
    late AgeVerificationService ageService;
    late ContentFilterService contentFilterService;
    late _MockNostrClient mockNostrClient;
    late _MockAuthService mockAuthService;
    late ModerationLabelService moderationLabelService;

    Future<void> seedModerationLabels(List<List<String>> tags) async {
      when(
        () => mockNostrClient.readEvents(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          preserveAllPageEvents: any(named: 'preserveAllPageEvents'),
        ),
      ).thenAnswer(
        (_) async => QueryResult(
          events: <Event>[
            _FakeLabelEvent(
              pubkey: moderationLabelService.divineModerationPubkeyHex,
              tags: tags,
            ),
          ],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
          sentTo: const ['wss://relay.example'],
          confirmedExhaustive: true,
          relays: const [
            QueryRelaySummary(
              url: 'wss://relay.example',
              oldestCreatedAt: 0,
              capped: false,
            ),
          ],
        ),
      );

      await moderationLabelService.subscribeToLabeler(
        moderationLabelService.divineModerationPubkeyHex,
      );
    }

    setUpAll(() {
      registerFallbackValue(<Filter>[_FakeFilter()]);
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      ageService = AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: prefs,
        currentPubkeyHex: () => _testPubkey,
      );
      contentFilterService = ContentFilterService(
        ageVerificationService: ageService,
      );
      await contentFilterService.initialize();
      mockNostrClient = _MockNostrClient();
      mockAuthService = _MockAuthService();
      // The moderation labeler opens a live tail after its backfill (#8255).
      when(
        () => mockNostrClient.subscribe(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          onEose: any(named: 'onEose'),
          onStoredEventsStart: any(named: 'onStoredEventsStart'),
          onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
          onCoverageChanged: any(named: 'onCoverageChanged'),
        ),
      ).thenAnswer((_) => StreamController<Event>.broadcast().stream);
      moderationLabelService = ModerationLabelService(
        nostrClient: mockNostrClient,
        authService: mockAuthService,
        sharedPreferences: prefs,
      );
    });

    group('with default preferences', () {
      test('keeps adult owner profanity behind a warning during cache '
          'restore', () async {
        await ageService.setAdultContentVerified(true);
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _testPubkey.toUpperCase(),
        );
        final resolver = createContentFilterDecision(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _testPubkey.toUpperCase(),
        );
        final cached = VideoEvent.fromJson(
          _createVideo(contentWarningLabels: ['profanity']).toJson(),
        );

        expect(filter(cached), isFalse);
        expect(resolver(cached).warnLabels, ['profanity']);
      });

      test('keeps owner adult content and drug use hidden before adult '
          'self-attestation', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _testPubkey,
        );
        final resolver = createContentFilterDecision(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _testPubkey,
        );

        for (final label in [
          'nudity',
          'sexual',
          'porn',
          'drugs',
        ]) {
          final video = _createVideo(contentWarningLabels: [label]);

          expect(filter(video), isTrue);
          expect(resolver(video).warnLabels, isEmpty);
        }
      });

      test('warns an unattested owner for the four legacy age-restricted '
          'self-labels while other viewers still hide them', () {
        expect(ageService.isAdultContentVerified, isFalse);
        final ownerFilter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _testPubkey,
        );
        final ownerResolver = createContentFilterDecision(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _testPubkey,
        );
        final otherFilter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _otherPubkey,
        );
        final otherResolver = createContentFilterDecision(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _otherPubkey,
        );

        for (final label in ['alcohol', 'tobacco', 'profanity', 'gambling']) {
          final video = _createVideo(contentWarningLabels: [label]);

          expect(ownerFilter(video), isFalse, reason: label);
          expect(ownerResolver(video).warnLabels, [label], reason: label);
          expect(otherFilter(video), isTrue, reason: label);
          expect(otherResolver(video).warnLabels, isEmpty, reason: label);
        }
      });

      test('returns false for video without content labels or hashtags', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo();

        expect(filter(video), isFalse);
      });

      test('returns true for video with nudity label', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(contentWarningLabels: ['nudity']);

        expect(filter(video), isTrue);
      });

      test('returns true for video with sexual label', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(contentWarningLabels: ['sexual']);

        expect(filter(video), isTrue);
      });

      test('returns true for video with porn label', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(contentWarningLabels: ['porn']);

        expect(filter(video), isTrue);
      });

      test('returns true for video with violence label', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(contentWarningLabels: ['violence']);

        expect(filter(video), isTrue);
      });

      test('returns true for video with drugs label', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(contentWarningLabels: ['drugs']);

        expect(filter(video), isTrue);
      });

      test('still hides a video whose moderationLabels survived a cache '
          'round-trip', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        // The home-feed cache stores videos via toJson and rehydrates them
        // via fromJson on cold start. The ML "hide" signal must survive that
        // trip, otherwise a moderated video slips past the filter while the
        // cached window is served.
        final original = _createVideo(moderationLabels: ['nudity']);
        final cached = VideoEvent.fromJson(original.toJson());

        expect(filter(original), isTrue);
        expect(cached.moderationLabels, equals(['nudity']));
        expect(filter(cached), isTrue);
      });
    });

    group('NSFW hashtag detection', () {
      test('returns true for video with #nsfw hashtag', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(hashtags: ['nsfw']);

        expect(filter(video), isTrue);
      });

      test('returns true for video with #adult hashtag', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(hashtags: ['adult']);

        expect(filter(video), isTrue);
      });

      test('returns true for case-insensitive #NSFW hashtag', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(hashtags: ['NSFW']);

        expect(filter(video), isTrue);
      });

      test('returns false for unrelated hashtags', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(hashtags: ['funny', 'cats', 'viral']);

        expect(filter(video), isFalse);
      });
    });

    group('unrecognized content-warning labels', () {
      test('adds nudity fallback for unrecognized labels', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        // 'some-unknown-label' is not in ContentLabel enum
        final video = _createVideo(
          contentWarningLabels: ['some-unknown-label'],
        );

        // Unrecognized labels trigger conservative nudity fallback → hide
        expect(filter(video), isTrue);
      });

      test('does not add nudity fallback when recognized label present', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        // 'flashing-lights' is recognized and defaults to warn, which does
        // not hide.
        final video = _createVideo(
          contentWarningLabels: ['flashing images', 'flashing-lights'],
        );

        expect(filter(video), isFalse);
      });

      test('keeps an own video hidden before adult self-attestation '
          'when '
          'only the creator applied an unrecognized label', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _testPubkey,
        );
        final resolver = createContentFilterDecision(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _testPubkey,
        );
        final video = _createVideo(
          contentWarningLabels: ['some-unknown-label'],
        );

        expect(filter(video), isTrue);
        expect(resolver(video).warnLabels, isEmpty);
      });

      test('still hides an own video when only a trusted labeler applied an '
          'unrecognized label', () async {
        await seedModerationLabels([
          ['L', 'content-warning'],
          ['l', 'some-unknown-label', 'content-warning'],
          ['x', 'trusted-unknown-hash'],
        ]);
        final video = _createVideo(sha256: 'trusted-unknown-hash');

        final viewerFilter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final ownerFilter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _testPubkey,
        );

        expect(
          viewerFilter(video),
          isTrue,
          reason: 'the trusted unknown label must reach the filter at all',
        );
        expect(ownerFilter(video), isTrue);
      });

      test('still hides an own video when the creator and a trusted labeler '
          'both applied unrecognized labels', () async {
        await seedModerationLabels([
          ['L', 'content-warning'],
          ['l', 'another-unknown-label', 'content-warning'],
          ['x', 'trusted-unknown-hash'],
        ]);
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _testPubkey,
        );
        final video = _createVideo(
          contentWarningLabels: ['some-unknown-label'],
          sha256: 'trusted-unknown-hash',
        );

        expect(filter(video), isTrue);
      });
    });

    group('with changed preferences', () {
      test(
        'returns false for nudity when age-verified user sets to show',
        () async {
          await ageService.initialize();
          await ageService.setAdultContentVerified(true);
          await contentFilterService.setPreference(
            ContentLabel.nudity,
            ContentFilterPreference.show,
          );

          final filter = createNsfwFilter(
            contentFilterService,
            moderationLabelService: moderationLabelService,
          );
          final video = _createVideo(contentWarningLabels: ['nudity']);

          expect(filter(video), isFalse);
        },
      );

      test('returns true for flashing lights when user sets to hide', () async {
        await contentFilterService.setPreference(
          ContentLabel.flashingLights,
          ContentFilterPreference.hide,
        );

        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(contentWarningLabels: ['flashing-lights']);

        expect(filter(video), isTrue);
      });
    });

    group('mixed labels', () {
      test('returns true when any label maps to hide', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        // alcohol=hide while unverified, nudity=hide -> hide wins
        final video = _createVideo(contentWarningLabels: ['alcohol', 'nudity']);

        expect(filter(video), isTrue);
      });

      test('returns false when all labels map to warn', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        // flashing-lights=warn, misleading=warn -> most restrictive is warn.
        final video = _createVideo(
          contentWarningLabels: ['flashing-lights', 'misleading'],
        );

        expect(filter(video), isFalse);
      });

      test(
        'does not double-add nudity when hashtag and label both present',
        () {
          final filter = createNsfwFilter(
            contentFilterService,
            moderationLabelService: moderationLabelService,
          );
          final video = _createVideo(
            contentWarningLabels: ['nudity'],
            hashtags: ['nsfw'],
          );

          // Should still filter because nudity is age-gated to hide.
          expect(filter(video), isTrue);
        },
      );

      test(
        'returns true for replaceable video with trusted addressable label',
        () async {
          await seedModerationLabels([
            ['L', 'content-warning'],
            ['l', 'nudity', 'content-warning'],
            ['a', '34236:$_testPubkey:replaceable-video-d-tag'],
          ]);

          final filter = createNsfwFilter(
            contentFilterService,
            moderationLabelService: moderationLabelService,
          );
          final video = _createVideo(vineId: 'replaceable-video-d-tag');

          expect(filter(video), isTrue);
        },
      );
    });

    group('ML moderation labels (video.moderationLabels)', () {
      test('keeps videos with only unknown ML moderation labels', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(
          moderationLabels: const ['some-new-server-label'],
        );

        expect(filter(video), isFalse);
      });

      test('still hides videos with known hide labels', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(moderationLabels: const ['nudity']);

        expect(filter(video), isTrue);
      });

      test(
        'respects sexual show preference for sexual-content alias',
        () async {
          await ageService.initialize();
          await ageService.setAdultContentVerified(true);
          await contentFilterService.setPreference(
            ContentLabel.sexual,
            ContentFilterPreference.show,
          );

          final filter = createNsfwFilter(
            contentFilterService,
            moderationLabelService: moderationLabelService,
          );
          final video = _createVideo(
            moderationLabels: const ['sexual-content'],
          );

          expect(filter(video), isFalse);
        },
      );

      test('does not hide videos with no moderation labels', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo();

        expect(filter(video), isFalse);
      });

      test('hides when moderationLabels contains a known hide label '
          'alongside an unknown label', () {
        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(
          moderationLabels: const ['nudity', 'unknown-x'],
        );

        expect(filter(video), isTrue);
      });

      test('ignores unknown labels when the user preferenced recognized '
          'labels as show', () async {
        // Simulate an age-verified user who has explicitly opted in to
        // seeing alcohol content. Unknown ML labels should not override that
        // recognized preference.
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        await contentFilterService.setPreference(
          ContentLabel.alcohol,
          ContentFilterPreference.show,
        );

        final filter = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final video = _createVideo(
          moderationLabels: const ['alcohol', 'unknown-x'],
        );

        expect(filter(video), isFalse);
      });

      test(
        'still hides an unknown creator label without server moderation labels',
        () {
          final filter = createNsfwFilter(
            contentFilterService,
            moderationLabelService: moderationLabelService,
          );
          final video = _createVideo(
            contentWarningLabels: const ['some-unknown-self-label'],
          );

          expect(filter(video), isTrue);
        },
      );
    });

    group('createNsfwReviewLabels', () {
      test('keeps the nudity fallback on a hidden review item', () {
        final resolver = createNsfwReviewLabels(contentFilterService);
        final video = _createVideo(contentWarningLabels: ['flashing images']);

        expect(resolver(video), equals(['flashing images', 'nudity']));
      });

      test('blurs what the preferences would hide or warn about, and leaves '
          'what they show', () async {
        await contentFilterService.setPreference(
          ContentLabel.violence,
          ContentFilterPreference.warn,
        );
        await contentFilterService.setPreference(
          ContentLabel.spoiler,
          ContentFilterPreference.show,
        );
        final resolver = createNsfwReviewLabels(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _testPubkey,
        );
        final hide = createNsfwFilter(
          contentFilterService,
          moderationLabelService: moderationLabelService,
          viewerPubkey: () => _testPubkey,
        );
        final nudity = _createVideo(
          contentWarningLabels: ['nudity'],
          pubkey: _otherPubkey,
        );

        // A pin on it would otherwise be lost: the feeds hide it.
        expect(hide(nudity), isTrue);
        expect(resolver(nudity), equals(['nudity']));
        expect(
          resolver(
            _createVideo(
              contentWarningLabels: ['violence'],
              pubkey: _otherPubkey,
            ),
          ),
          equals(['violence']),
        );
        expect(
          resolver(
            _createVideo(
              contentWarningLabels: ['spoiler'],
              pubkey: _otherPubkey,
            ),
          ),
          isEmpty,
        );
      });
    });

    group('createContentFilterDecision', () {
      test('returns trusted hash-based warn labels', () async {
        await seedModerationLabels([
          ['L', 'content-warning'],
          ['l', 'flashing-lights', 'content-warning'],
          ['x', 'trusted-warning-hash'],
        ]);

        final resolver = createContentFilterDecision(
          contentFilterService,
          moderationLabelService: moderationLabelService,
        );
        final labels = resolver(_createVideo(sha256: 'trusted-warning-hash'))
            .warnLabels;

        expect(labels, equals(['flashing-lights']));
      });
    });
  });

  group('per-video content preference resolvers', () {
    late AgeVerificationService ageService;
    late ContentFilterService contentFilterService;
    var protectedMinor = false;

    setUp(() async {
      protectedMinor = false;
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      ageService = AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: prefs,
        currentPubkeyHex: () => _testPubkey,
        isProtectedMinor: () => protectedMinor,
      );
      contentFilterService = ContentFilterService(
        ageVerificationService: ageService,
      );
      addTearDown(contentFilterService.dispose);
      await contentFilterService.initialize();
    });

    group('createContentFilterDecision', () {
      test('names the age gate for an unverified viewer', () {
        final decide = createContentFilterDecision(contentFilterService);

        expect(
          decide(_createVideo(contentWarningLabels: ['nudity'])).hideReason,
          ContentFilterHideReason.ageVerificationRequired,
        );
        expect(decide(_createVideo()).hideReason, ContentFilterHideReason.none);
      });

      test('treats the viewer as the owner when their key matches', () {
        protectedMinor = true;
        final decide = createContentFilterDecision(
          contentFilterService,
          viewerPubkey: () => _testPubkey,
        );

        expect(
          decide(_createVideo(contentWarningLabels: ['profanity'])).hideReason,
          ContentFilterHideReason.protectedMinor,
        );
      });

      test('names a server moderation label Divine always filters', () async {
        await ageService.setAdultContentVerified(true);
        final decide = createContentFilterDecision(contentFilterService);

        expect(
          decide(_createVideo(moderationLabels: ['graphic-media'])).hideReason,
          ContentFilterHideReason.alwaysFiltered,
        );
      });
    });

    group('createContentPreferenceApplier', () {
      test('drops a video the preferences hide', () {
        final apply = createContentPreferenceApplier(contentFilterService);

        expect(apply(_createVideo(contentWarningLabels: ['nudity'])), isNull);
        expect(apply(_createVideo(moderationLabels: ['porn'])), isNull);
      });

      test('keeps a warned video with its warning labels', () async {
        await ageService.setAdultContentVerified(true);
        await contentFilterService.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.warn,
        );
        final apply = createContentPreferenceApplier(contentFilterService);

        expect(
          apply(_createVideo(contentWarningLabels: ['nudity']))?.warnLabels,
          ['nudity'],
        );
      });

      test('clears warning labels the preferences no longer apply', () async {
        final apply = createContentPreferenceApplier(contentFilterService);
        final unlabeled = _createVideo();

        expect(apply(unlabeled), same(unlabeled));
        expect(
          apply(unlabeled.copyWith(warnLabels: ['nudity']))?.warnLabels,
          isEmpty,
        );
      });

      test('treats the viewer as the owner when their key matches', () {
        final apply = createContentPreferenceApplier(
          contentFilterService,
          viewerPubkey: () => _testPubkey,
        );

        expect(
          apply(_createVideo(contentWarningLabels: ['profanity']))?.warnLabels,
          ['profanity'],
        );
      });
    });
  });
}
