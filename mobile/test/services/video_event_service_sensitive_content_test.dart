import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/nsfw_content_filter.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

final String _viewer = testPubkeyFromSeed(1);
final String _creator = testPubkeyFromSeed(2);

List<List<String>> _videoTags(List<List<String>> warningTags) => [
  ['d', 'sensitive-video'],
  ['url', 'https://media.divine.video/sensitive.mp4'],
  ...warningTags,
];

Event _relayEvent(List<List<String>> warningTags) =>
    Event(
        _creator,
        34236,
        _videoTags(warningTags),
        'a video',
        createdAt: 1700000000,
      )
      ..id = 'a' * 64
      ..sig = 'sig';

VideoEvent _restVideo(List<List<String>> warningTags) => VideoStats.fromJson({
  'event': {
    'id': 'b' * 64,
    'pubkey': _creator,
    'created_at': 1700000000,
    'kind': 34236,
    'content': 'a video',
    'tags': _videoTags(warningTags),
  },
  'stats': const {
    'reactions': 0,
    'comments': 0,
    'reposts': 0,
    'engagement_score': 0,
  },
}).toVideoEvent();

/// Warnings that ask for Divine's catch-all Sensitive Content label.
const _sensitiveContentWarnings = <String, List<List<String>>>{
  'a bare content-warning tag': [
    ['content-warning'],
  ],
  'an empty content-warning reason': [
    ['content-warning', ''],
  ],
  "Divine's own Sensitive Content label": [
    ['content-warning', 'content-warning'],
    ['L', 'content-warning'],
    ['l', 'content-warning', 'content-warning'],
  ],
};

/// Warnings whose every label names no Divine category (nudity fallback).
const _unrecognisedOnlyWarnings = <String, List<List<String>>>{
  'a free-text content-warning reason': [
    ['content-warning', 'flashing images'],
  ],
  'an unrecognised NIP-32 content-warning label': [
    ['L', 'content-warning'],
    ['l', 'flashing images', 'content-warning'],
  ],
};

void main() {
  group('sensitive content warnings (#10435)', () {
    late VideoEventService videoEventService;
    late ContentFilterService contentFilterService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final nostrClient = _MockNostrClient();
      when(() => nostrClient.publicKey).thenReturn(_viewer);
      final ageVerification = AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: prefs,
        isProtectedMinor: () => false,
        currentPubkeyHex: () => _viewer,
      );
      await ageVerification.initialize();
      contentFilterService = ContentFilterService(
        ageVerificationService: ageVerification,
      );
      await contentFilterService.initialize();
      videoEventService =
          VideoEventService(
              nostrClient,
              crashReporter: const SilentCrashReporter(),
            )
            ..setContentFilterService(contentFilterService)
            ..setCurrentUserPubkeyProvider(() => _viewer);
    });

    group('ContentFilterService', () {
      test('Sensitive Content starts at warn on a fresh install', () {
        expect(
          contentFilterService.getPreference(ContentLabel.other),
          equals(ContentFilterPreference.warn),
        );
      });
    });

    group('filterVideoList', () {
      for (final MapEntry(key: name, value: tags)
          in _sensitiveContentWarnings.entries) {
        test('puts a relay video with $name behind a warning', () {
          final video = VideoEvent.fromNostrEvent(_relayEvent(tags));

          final result = videoEventService.filterVideoList([video]);

          expect(result, hasLength(1));
          expect(result.single.warnLabels, equals(['content-warning']));
        });

        test('puts a REST video with $name behind a warning', () {
          final result = videoEventService.filterVideoList([_restVideo(tags)]);

          expect(result, hasLength(1));
          expect(result.single.warnLabels, equals(['content-warning']));
        });
      }

      for (final MapEntry(key: name, value: tags)
          in _unrecognisedOnlyWarnings.entries) {
        test('hides a relay video with $name as nudity', () {
          final video = VideoEvent.fromNostrEvent(_relayEvent(tags));

          expect(videoEventService.filterVideoList([video]), isEmpty);
        });

        test('hides a REST video with $name as nudity', () {
          expect(
            videoEventService.filterVideoList([_restVideo(tags)]),
            isEmpty,
          );
        });
      }

      test('warns for flashing-lights, as today (control)', () {
        final video = VideoEvent.fromNostrEvent(
          _relayEvent(const [
            ['content-warning', 'flashing-lights'],
          ]),
        );

        final result = videoEventService.filterVideoList([video]);

        expect(result.single.warnLabels, equals(['flashing-lights']));
      });

      test('shows a video with no warning (control)', () {
        final video = VideoEvent.fromNostrEvent(_relayEvent(const []));

        final result = videoEventService.filterVideoList([video]);

        expect(result, hasLength(1));
        expect(result.single.warnLabels, isEmpty);
      });
    });

    group('REST repository filter', () {
      for (final MapEntry(key: name, value: tags)
          in _sensitiveContentWarnings.entries) {
        test('keeps a REST video with $name behind a warning', () {
          final video = _restVideo(tags);
          final isHidden = createNsfwFilter(
            contentFilterService,
            viewerPubkey: () => _viewer,
          );
          final warnLabelsOf = createNsfwWarnLabels(
            contentFilterService,
            viewerPubkey: () => _viewer,
          );

          expect(isHidden(video), isFalse);
          expect(warnLabelsOf(video), equals(['content-warning']));
        });
      }

      for (final MapEntry(key: name, value: tags)
          in _unrecognisedOnlyWarnings.entries) {
        test('hides a REST video with $name as nudity', () {
          final isHidden = createNsfwFilter(
            contentFilterService,
            viewerPubkey: () => _viewer,
          );

          expect(isHidden(_restVideo(tags)), isTrue);
        });
      }
    });

    group('getFilterAction', () {
      for (final MapEntry(key: name, value: tags)
          in _sensitiveContentWarnings.entries) {
        test('warns for an event with $name', () {
          final (preference, labels) = videoEventService.getFilterAction(
            _relayEvent(tags),
          );

          expect(preference, equals(ContentFilterPreference.warn));
          expect(labels, equals(['content-warning']));
        });
      }

      for (final MapEntry(key: name, value: tags)
          in _unrecognisedOnlyWarnings.entries) {
        test('hides an event with $name as nudity', () {
          final (preference, _) = videoEventService.getFilterAction(
            _relayEvent(tags),
          );

          expect(preference, equals(ContentFilterPreference.hide));
        });
      }
    });
  });
}
