// ABOUTME: Tests how VideoEventService holds a relay video under "verified
// ABOUTME: only" until the backend's proof verdict for it arrives.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' hide NIP71VideoKinds;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/proof_verdict_gate.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy;

import '../helpers/test_pubkeys.dart';
import '../helpers/test_video_visibility_policy.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _ProvenanceSetting extends Fake implements VideoProvenanceFilterService {
  bool on = true;

  @override
  bool get showVerifiedOnly => on;
}

const _verified = ProofVerificationSummary(
  status: 'verified',
  level: 'verified_mobile',
  version: 1,
);

final String _author = testPubkeyFromSeed(1);

Event _revision(int createdAt, {List<String> hashtags = const ['cats']}) =>
    Event(
      _author,
      NIP71VideoKinds.addressableShortVideo,
      [
        ['d', 'held-video'],
        ['url', 'https://media.divine.video/held-video.mp4'],
        ['m', 'video/mp4'],
        for (final hashtag in hashtags) ['t', hashtag],
      ],
      'revision $createdAt',
      createdAt: createdAt,
    );

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
  });

  group('VideoEventService under "verified only"', () {
    const feed = SubscriptionType.discovery;

    late _MockNostrClient nostrClient;
    late List<List<String>> requests;
    late VideoEventService service;
    late _ProvenanceSetting setting;
    late VideoVisibilityPolicy policy;

    /// A service whose gate gets [answers] from the backend.
    void build(
      Map<String, ProofVerificationSummary> answers, {
      bool disposeOnTearDown = true,
      DateTime Function()? now,
    }) {
      final gate = ProofVerdictGate(
        verifiedOnly: () => setting.showVerifiedOnly,
        lookUpVerdicts: (ids) async {
          requests.add(ids);
          return {for (final id in ids) id: ?answers[id]};
        },
        batchWindow: Duration.zero,
        now: now,
      );
      addTearDown(gate.dispose);
      policy = testVideoVisibilityPolicy(
        provenanceFilterService: setting,
        proofVerdicts: gate,
      );
      service = VideoEventService(
        nostrClient,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: policy,
        proofVerdicts: gate,
      );
      if (disposeOnTearDown) addTearDown(service.dispose);
    }

    List<String> shown([SubscriptionType type = feed]) => [
      for (final video in service.getVideos(type)) video.id,
    ];

    setUp(() {
      nostrClient = _MockNostrClient();
      when(() => nostrClient.publicKey).thenReturn('');
      requests = [];
      setting = _ProvenanceSetting();
    });

    group('a video a relay sends', () {
      test(
        'is shown, with its verdict, once the backend verifies it',
        () async {
          final event = _revision(1000);
          build({event.id: _verified});

          service.handleEventForTesting(event, feed);
          expect(shown(), isEmpty);
          await pumpEventQueue();

          expect(shown(), equals([event.id]));
          expect(
            service.getVideos(feed).single.proofSummary,
            equals(_verified),
          );
        },
      );

      test('stays out when the backend has no verdict for it', () async {
        final event = _revision(1000);
        build(const {});

        service.handleEventForTesting(event, feed);
        await pumpEventQueue();

        expect(requests, hasLength(1));
        expect(shown(), isEmpty);
      });

      test('comes straight in to a later feed once verified', () async {
        final event = _revision(1000);
        build({event.id: _verified});

        service.handleEventForTesting(event, feed);
        await pumpEventQueue();
        service.handleEventForTesting(event, SubscriptionType.hashtag);

        expect(shown(SubscriptionType.hashtag), equals([event.id]));
        expect(requests, hasLength(1));
      });

      test(
        'stays out of a hashtag feed it no longer matches when answered',
        () async {
          final event = _revision(1000);
          build({event.id: _verified});
          service.setActiveHashtagFilterForTesting(SubscriptionType.hashtag, [
            'cats',
          ]);

          service.handleEventForTesting(event, SubscriptionType.hashtag);
          service.setActiveHashtagFilterForTesting(SubscriptionType.hashtag, [
            'dogs',
          ]);
          await pumpEventQueue();

          expect(requests, hasLength(1));
          expect(shown(SubscriptionType.hashtag), isEmpty);
        },
      );
      test(
        'stored before "verified only" was on is asked about when resent',
        () async {
          final event = _revision(1000);
          setting.on = false;
          build({event.id: _verified});
          service.handleEventForTesting(event, feed);
          expect(shown(), equals([event.id]));

          setting.on = true;
          expect(policy.decide(service.getVideos(feed).single).visible, isNull);
          var notified = 0;
          service
            ..addListener(() => notified++)
            ..handleEventForTesting(event, feed);
          await pumpEventQueue();

          expect(requests, hasLength(1));
          expect(notified, greaterThan(0));
          expect(
            policy.decide(service.getVideos(feed).single).visible,
            isNotNull,
          );
        },
      );
    });

    group('a video the backend has not judged yet', () {
      test('is shown when resent after it was verified', () async {
        final event = _revision(1000);
        const present = ProofVerificationSummary(status: 'present', version: 1);
        final answers = {event.id: present};
        var now = DateTime.utc(2026, 12);
        build(answers, now: () => now);

        service.handleEventForTesting(event, feed);
        await pumpEventQueue();
        expect(requests, hasLength(1));
        expect(shown(), isEmpty);

        now = now.add(const Duration(minutes: 3));
        answers[event.id] = _verified;
        service.handleEventForTesting(event, feed);
        await pumpEventQueue();

        expect(requests, hasLength(2));
        expect(shown(), equals([event.id]));
      });
    });

    group('a video stored with an undecided answer', () {
      test('is asked about again when resent once "verified only" is on, and '
          'shown once verified', () async {
        final event = _revision(1000);
        const present = ProofVerificationSummary(status: 'present', version: 1);
        setting.on = false;
        build({event.id: _verified});
        service.addVideoEvent(
          VideoEvent.fromNostrEvent(event).copyWith(proofSummary: present),
        );
        expect(shown(), equals([event.id]));

        setting.on = true;
        expect(policy.decide(service.getVideos(feed).single).visible, isNull);
        service.handleEventForTesting(event, feed);
        await pumpEventQueue();

        expect(requests, hasLength(1));
        expect(
          policy.decide(service.getVideos(feed).single).visible,
          isNotNull,
        );
      });
    });

    group('an edit', () {
      test('leaves the copy it replaces shown while it waits', () async {
        final older = _revision(1000);
        final newer = _revision(2000);
        build({older.id: _verified, newer.id: _verified});
        service.handleEventForTesting(older, feed);
        await pumpEventQueue();
        expect(shown(), equals([older.id]));

        service.handleEventForTesting(newer, feed);
        expect(shown(), equals([older.id]));
        await pumpEventQueue();

        expect(shown(), equals([newer.id]));
      });

      test(
        'the backend has no verdict for removes the copy it replaces',
        () async {
          final older = _revision(1000);
          final newer = _revision(2000);
          build({older.id: _verified});
          service.handleEventForTesting(older, feed);
          await pumpEventQueue();
          expect(shown(), equals([older.id]));

          service.handleEventForTesting(newer, feed);
          await pumpEventQueue();

          expect(shown(), isEmpty);
        },
      );

      test('keeps out an older revision answered after it', () async {
        final older = _revision(1000);
        final newer = _revision(2000);
        build({older.id: _verified, newer.id: _verified});

        service
          ..handleEventForTesting(newer, feed)
          ..handleEventForTesting(older, feed);
        await pumpEventQueue();

        expect(requests.single, equals([newer.id, older.id]));
        expect(shown(), equals([newer.id]));
      });
    });

    test(
      'asks nothing about a video another service hands it, such as a list '
      'video',
      () async {
        final video = VideoEvent.fromNostrEvent(_revision(1000));
        build({video.id: _verified});

        service.addVideoEvent(video);
        await pumpEventQueue();

        expect(requests, isEmpty);
        expect(shown(), isEmpty);
      },
    );

    test('judges a handed-over video by a verdict a feed learned', () async {
      final event = _revision(1000);
      build({event.id: _verified});
      service.handleEventForTesting(event, SubscriptionType.hashtag);
      await pumpEventQueue();

      service.addVideoEvent(VideoEvent.fromNostrEvent(event));

      expect(shown(), equals([event.id]));
      expect(service.getVideos(feed).single.proofSummary, equals(_verified));
    });

    test('adds nothing once disposed before the backend answers', () async {
      final event = _revision(1000);
      build({event.id: _verified}, disposeOnTearDown: false);

      service
        ..handleEventForTesting(event, feed)
        ..dispose();
      await pumpEventQueue();

      expect(requests, hasLength(1));
      expect(shown(), isEmpty);
    });
  });
}
