// ABOUTME: Pins what creator, trusted and server labels do to a video under the
// ABOUTME: viewer's settings, whichever feed path the video came by.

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
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy;

import '../helpers/test_video_visibility_policy.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _FakeFilter extends Fake implements Filter {}

class _FakeLabelEvent extends Fake implements Event {
  _FakeLabelEvent({required this.pubkey, required this.tags});

  @override
  String get id =>
      '7777777777777777777777777777777777777777777777777777777777777777';

  @override
  int get createdAt => 0;

  @override
  final String pubkey;

  @override
  final List<List<String>> tags;
}

VideoEvent _createVideo({
  required String id,
  String pubkey =
      '1111111111111111111111111111111111111111111111111111111111111111',
  String? sha256,
  String? vineId,
  List<String> contentWarningLabels = const [],
  List<String> moderationLabels = const [],
}) {
  return VideoEvent(
    id: id,
    pubkey: pubkey,
    createdAt: DateTime(2025).millisecondsSinceEpoch,
    content: '',
    timestamp: DateTime(2025),
    sha256: sha256,
    vineId: vineId,
    addressableDTag: vineId,
    contentWarningLabels: contentWarningLabels,
    moderationLabels: moderationLabels,
  );
}

void main() {
  const otherPubkey =
      '2222222222222222222222222222222222222222222222222222222222222222';
  late _MockNostrClient mockNostrClient;
  late _MockAuthService mockAuthService;
  late VideoVisibilityPolicy policy;
  late String? viewer;
  late ModerationLabelService moderationLabelService;
  late ContentFilterService contentFilterService;
  late AgeVerificationService ageVerificationService;
  var isProtectedMinor = false;

  /// The [videos] the settings show, with the labels their warnings name.
  List<VideoEvent> filterVideoList(
    List<VideoEvent> videos, {
    bool includeFeedShape = true,
  }) => [
    for (final video in videos)
      ?policy
          .decideBySettings(video, includeFeedShape: includeFeedShape)
          .visible,
  ];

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
    isProtectedMinor = false;
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    mockNostrClient = _MockNostrClient();
    mockAuthService = _MockAuthService();
    viewer = '1111111111111111111111111111111111111111111111111111111111111111';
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

    ageVerificationService = AgeVerificationService(
      hasProtectedMinorClearance: () => true,
      preferences: prefs,
      isProtectedMinor: () => isProtectedMinor,
      currentPubkeyHex: () =>
          '1111111111111111111111111111111111111111111111111111111111111111',
    );
    await ageVerificationService.initialize();
    contentFilterService = ContentFilterService(
      ageVerificationService: ageVerificationService,
    );
    await contentFilterService.initialize();

    moderationLabelService = ModerationLabelService(
      nostrClient: mockNostrClient,
      authService: mockAuthService,
      sharedPreferences: prefs,
    );

    policy = testVideoVisibilityPolicy(
      contentFilterService: contentFilterService,
      moderationLabelService: moderationLabelService,
      viewerPubkey: () => viewer,
    );
  });

  group('owner hosting preference', () {
    test(
      'keeps own off-host video visible and follows account switches',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final hosting = DivineHostFilterService(prefs);
        addTearDown(hosting.dispose);
        policy = testVideoVisibilityPolicy(
          divineHostFilterService: hosting,
          viewerPubkey: () => viewer,
        );
        final video = _createVideo(id: 'own-off-host').copyWith(
          videoUrl: 'https://example.com/video.mp4',
        );
        expect(filterVideoList([video]), [video]);
        viewer = otherPubkey;
        expect(filterVideoList([video]), isEmpty);
        viewer = null;
        expect(filterVideoList([video]), isEmpty);
      },
    );

    test(
      'still hides own off-host video for provenance or moderation',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final hosting = DivineHostFilterService(prefs);
        final provenance = VideoProvenanceFilterService(prefs);
        addTearDown(hosting.dispose);
        addTearDown(provenance.dispose);
        policy = testVideoVisibilityPolicy(
          contentFilterService: contentFilterService,
          divineHostFilterService: hosting,
          provenanceFilterService: provenance,
          viewerPubkey: () => viewer,
        );
        final video = _createVideo(id: 'own-off-host').copyWith(
          videoUrl: 'https://example.com/video.mp4',
        );
        await provenance.setShowVerifiedOnly(true);
        expect(filterVideoList([video]), isEmpty);
        await provenance.setShowVerifiedOnly(false);
        expect(filterVideoList([video]), [video]);
        expect(
          filterVideoList([
            video.copyWith(moderationLabels: ['nudity']),
          ]),
          isEmpty,
        );
      },
    );
  });

  group('trusted labels', () {
    test('hides videos labeled via trusted kind-1985 event labels', () async {
      await seedModerationLabels([
        ['L', 'content-warning'],
        ['l', 'nudity', 'content-warning'],
        ['e', 'video-1'],
      ]);

      final result = filterVideoList([
        _createVideo(id: 'video-1'),
      ]);

      expect(result, isEmpty);
      expect(
        filterVideoList([
          _createVideo(id: 'video-1'),
        ], includeFeedShape: false),
        isEmpty,
      );
    });

    test(
      'applies warn labels from trusted hash-based kind-1985 labels',
      () async {
        await seedModerationLabels([
          ['L', 'content-warning'],
          ['l', 'flashing-lights', 'content-warning'],
          ['x', 'sha-flashing-lights'],
        ]);

        final result = filterVideoList([
          _createVideo(id: 'video-2', sha256: 'sha-flashing-lights'),
        ]);

        expect(result, hasLength(1));
        expect(result.single.contentWarningLabels, isEmpty);
        expect(result.single.warnLabels, equals(['flashing-lights']));
        final profileResult = filterVideoList([
          _createVideo(id: 'video-2', sha256: 'sha-flashing-lights'),
        ], includeFeedShape: false);
        expect(profileResult.single.warnLabels, ['flashing-lights']);
      },
    );

    test('applies trusted addressable labels to replaceable videos', () async {
      await seedModerationLabels([
        ['L', 'content-warning'],
        ['l', 'flashing-lights', 'content-warning'],
        ['a', '34236:creator_pubkey_hex:replaceable-video-d-tag'],
      ]);

      final result = filterVideoList([
        _createVideo(
          id: 'video-3',
          pubkey: 'creator_pubkey_hex',
          vineId: 'replaceable-video-d-tag',
        ),
      ]);

      expect(result, hasLength(1));
      expect(result.single.contentWarningLabels, isEmpty);
      expect(result.single.warnLabels, equals(['flashing-lights']));
    });
  });

  group('creator self-labels (#5062)', () {
    final nonAdultAgeRestrictedLabels = ContentFilterService
        .ageRestrictedCategories
        .where((label) => !ContentFilterService.adultCategories.contains(label))
        .toList();
    const ownerPubkey =
        '1111111111111111111111111111111111111111111111111111111111111111';
    const legacyOwnerWarningLabels = [
      ContentLabel.alcohol,
      ContentLabel.tobacco,
      ContentLabel.profanity,
      ContentLabel.gambling,
    ];

    test('a self-labeled warn-category video stays visible behind the overlay '
        'for a non-age-verified viewer', () async {
      expect(ageVerificationService.isAdultContentVerified, isFalse);

      // flashing-lights is a warn category, not age-gated: the creator's
      // self-label must keep the video visible (behind the overlay), not
      // make it disappear. This is the reported behaviour in #5062.
      final result = filterVideoList([
        _createVideo(
          id: 'video-flashing',
          contentWarningLabels: const ['flashing-lights'],
        ),
      ]);

      expect(result, hasLength(1));
      expect(result.single.warnLabels, equals(['flashing-lights']));
    });

    test('self-labeled non-adult age-restricted videos are hidden for '
        'non-age-verified viewers', () async {
      expect(ageVerificationService.isAdultContentVerified, isFalse);

      for (final label in nonAdultAgeRestrictedLabels) {
        final result = filterVideoList([
          _createVideo(
            id: 'video-${label.value}',
            pubkey: otherPubkey,
            contentWarningLabels: [label.value],
          ),
        ]);

        expect(
          result,
          isEmpty,
          reason:
              '${label.value} should stay hidden for non-age-verified '
              'viewers even when applied as a creator self-label.',
        );
      }
    });

    test('adult owner keeps a warning preference behind the overlay', () async {
      await ageVerificationService.setAdultContentVerified(true);
      final result = filterVideoList([
        _createVideo(
          id: 'owner-profanity',
          contentWarningLabels: const ['profanity'],
        ),
      ]);

      expect(result, hasLength(1));
      expect(result.single.warnLabels, equals(['profanity']));
    });

    test('adult owner keeps their repost with a warning preference', () async {
      await ageVerificationService.setAdultContentVerified(true);
      viewer =
          'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
      final hidden = policy.isRepostHiddenByLabels(
        _FakeLabelEvent(
          pubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          tags: const [
            ['content-warning', 'profanity'],
          ],
        ),
      );

      expect(hidden, isFalse);
    });

    test('adult owner keeps their repost when they chose a drugs '
        'warning', () async {
      await ageVerificationService.setAdultContentVerified(true);
      await contentFilterService.setPreference(
        ContentLabel.drugs,
        ContentFilterPreference.warn,
      );
      final hidden = policy.isRepostHiddenByLabels(
        _FakeLabelEvent(
          pubkey: '1111111111111111111111111111111111111111111111111111111111111111',
          tags: const [
            ['content-warning', 'drugs'],
          ],
        ),
      );

      expect(hidden, isFalse);
    });

    test('non-owner remains hidden by an age-restricted self-label', () {
      final result = filterVideoList([
        _createVideo(
          id: 'other-profanity',
          pubkey: otherPubkey,
          contentWarningLabels: const ['profanity'],
        ),
      ]);

      expect(result, isEmpty);
    });

    test('unattested owner keeps the four legacy age-restricted self-labels '
        'behind the overlay while other authors stay hidden', () {
      expect(ageVerificationService.isAdultContentVerified, isFalse);

      for (final label in legacyOwnerWarningLabels) {
        final ownerResult = filterVideoList([
          _createVideo(
            id: 'owner-${label.value}',
            contentWarningLabels: [label.value],
          ),
        ]);
        final otherResult = filterVideoList([
          _createVideo(
            id: 'other-${label.value}',
            pubkey: otherPubkey,
            contentWarningLabels: [label.value],
          ),
        ]);

        expect(ownerResult, hasLength(1), reason: label.value);
        expect(ownerResult.single.warnLabels, [label.value]);
        expect(otherResult, isEmpty, reason: label.value);
      }
    });

    test('unattested owner keeps their repost with the four legacy '
        'age-restricted self-labels while other reposters stay hidden', () {
      expect(ageVerificationService.isAdultContentVerified, isFalse);

      for (final label in legacyOwnerWarningLabels) {
        final tags = [
          ['content-warning', label.value],
        ];
        final ownerHidden = policy.isRepostHiddenByLabels(
          _FakeLabelEvent(pubkey: ownerPubkey, tags: tags),
        );
        final otherHidden = policy.isRepostHiddenByLabels(
          _FakeLabelEvent(pubkey: otherPubkey, tags: tags),
        );

        expect(ownerHidden, isFalse, reason: label.value);
        expect(otherHidden, isTrue, reason: label.value);
      }
    });

    test('owner keeps a non-age-restricted self-label behind the overlay', () {
      final result = filterVideoList([
        _createVideo(
          id: 'owner-violence',
          contentWarningLabels: const ['violence'],
        ),
      ]);

      expect(result, hasLength(1));
      expect(result.single.warnLabels, equals(['violence']));
    });

    test('ordinary owner adult self-label stays hidden before adult '
        'self-attestation', () {
      expect(ageVerificationService.isAdultContentVerified, isFalse);

      final result = filterVideoList([
        _createVideo(
          id: 'owner-nudity',
          contentWarningLabels: const ['nudity'],
        ),
      ]);

      expect(result, isEmpty);
    });

    test('protected-minor ownership cannot bypass any age-restricted label '
        'on a video or a repost', () async {
      await ageVerificationService.setAdultContentVerified(true);
      for (final label in ContentFilterService.ageRestrictedCategories) {
        await contentFilterService.setPreference(
          label,
          ContentFilterPreference.show,
        );
      }
      isProtectedMinor = true;
      expect(ageVerificationService.isAdultContentVerified, isFalse);

      for (final label in ContentFilterService.ageRestrictedCategories) {
        final repostHidden = policy.isRepostHiddenByLabels(
          _FakeLabelEvent(
            pubkey: '1111111111111111111111111111111111111111111111111111111111111111',
            tags: [
              ['content-warning', label.value],
            ],
          ),
        );
        expect(repostHidden, isTrue, reason: label.value);
        expect(
          filterVideoList([
            _createVideo(
              id: 'protected-owner-${label.value}',
              contentWarningLabels: [label.value],
            ),
          ]),
          isEmpty,
          reason: '${label.value} bypassed the protected-minor restriction',
        );
      }
    });

    test('server drug-use category follows adult hide warn and show choices '
        'without adding an ML warning overlay', () async {
      await ageVerificationService.setAdultContentVerified(true);
      for (final preference in ContentFilterPreference.values) {
        await contentFilterService.setPreference(
          ContentLabel.drugs,
          preference,
        );
        final result = filterVideoList([
          _createVideo(
            id: 'classified-drug-use',
            pubkey: otherPubkey,
            moderationLabels: const ['recreational-drug'],
          ),
        ]);

        if (preference == ContentFilterPreference.hide) {
          expect(result, isEmpty);
        } else {
          expect(result, hasLength(1));
          expect(result.single.warnLabels, isEmpty);
        }
      }

      await contentFilterService.setPreference(
        ContentLabel.drugs,
        ContentFilterPreference.show,
      );
      final classified = _createVideo(
        id: 'protected-classified-drug-use',
        moderationLabels: const ['recreational-drug'],
      );
      expect(filterVideoList([classified]), hasLength(1));
      isProtectedMinor = true;
      expect(filterVideoList([classified]), isEmpty);
    });

    test('server drug-use hide still wins over a creator warning', () async {
      await ageVerificationService.setAdultContentVerified(true);
      expect(
        contentFilterService.getPreference(ContentLabel.drugs),
        ContentFilterPreference.hide,
      );
      expect(
        filterVideoList([
          _createVideo(
            id: 'creator-and-classified-drug-use',
            contentWarningLabels: const ['violence'],
            moderationLabels: const ['recreational-drug'],
          ),
        ]),
        isEmpty,
      );
    });

    test('owner remains hidden by a Funnelcake moderation label', () {
      final result = filterVideoList([
        _createVideo(
          id: 'owner-moderated',
          moderationLabels: const ['violence'],
        ),
      ]);

      expect(result, isEmpty);
    });

    test('moderation hide wins over an owner self-label warning', () {
      final result = filterVideoList([
        _createVideo(
          id: 'owner-self-and-moderated',
          contentWarningLabels: const ['violence'],
          moderationLabels: const ['violence'],
        ),
      ]);

      expect(result, isEmpty);
    });

    test('owner remains hidden by a trusted kind-1985 label', () async {
      await seedModerationLabels([
        ['L', 'content-warning'],
        ['l', 'profanity', 'content-warning'],
        ['e', 'owner-trusted-moderation'],
      ]);

      final result = filterVideoList([
        _createVideo(id: 'owner-trusted-moderation'),
      ]);

      expect(result, isEmpty);
    });

    test('self-labeled non-adult age-restricted videos become visible behind '
        'the overlay once the viewer is age-verified', () async {
      await ageVerificationService.setAdultContentVerified(true);

      for (final label in nonAdultAgeRestrictedLabels) {
        await contentFilterService.setPreference(
          label,
          ContentFilterPreference.warn,
        );
        final result = filterVideoList([
          _createVideo(
            id: 'video-${label.value}-verified',
            pubkey: otherPubkey,
            contentWarningLabels: [label.value],
          ),
        ]);

        expect(
          result,
          hasLength(1),
          reason: '${label.value} should be visible after age verification.',
        );
        expect(result.single.warnLabels, equals([label.value]));
      }
    });
  });
}
