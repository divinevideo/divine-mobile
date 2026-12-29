import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show NIP71VideoKinds;
import 'package:nostr_client/nostr_client.dart' show Nip89ClientTag;
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_publish/retry_event_reuse.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import '../../helpers/test_pubkeys.dart';

const _stableId = 'recap-video';

void main() {
  group('reusableRetryEvent', () {
    final owner = testPubkeyFromSeed(1);
    late LogCaptureService logs;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      Nip89ClientTag.resetForTest();
      await Nip89ClientTag.setEnabled(enabled: true);
      logs = LogCaptureService();
      await logs.clearAllLogs();
    });

    tearDown(() async {
      Nip89ClientTag.resetForTest();
      await logs.clearAllLogs();
    });

    Event signed({
      int kind = NIP71VideoKinds.addressableShortVideo,
      bool attributed = true,
      String? proof,
      List<List<String>> more = const [],
    }) => Event(owner, kind, [
      ['d', _stableId],
      ['title', 'Plants'],
      ['allow_audio_reuse', 'true'],
      ...more,
      if (proof != null) ['proofmode', proof],
      if (attributed) Nip89ClientTag.tag,
    ], 'Plants')..sig = 'cached-signature';

    PendingUpload upload({String? nostrEventId}) => PendingUpload(
      id: 'upload-1',
      localVideoPath: '',
      nostrPubkey: owner,
      status: UploadStatus.readyToPublish,
      createdAt: DateTime.utc(2026, 12, 7),
      videoId: _stableId,
      title: 'Plants',
      cdnUrl: 'https://cdn.example.com/video.mp4',
      nostrEventId: nostrEventId,
    );

    Future<Event?> retry(
      Event cached, {
      int videoKind = NIP71VideoKinds.addressableShortVideo,
      List<List<String>> more = const [],
      String content = 'Plants',
      bool allowAudioReuse = true,
      bool soundCreditChanged = false,
    }) => reusableRetryEvent(
      upload: upload(nostrEventId: cached.id),
      cached: cached,
      videoKind: videoKind,
      tags: [
        ['d', _stableId],
        ['title', 'Plants'],
        ...more,
      ],
      content: content,
      allowAudioReuse: allowAudioReuse,
      soundCreditChanged: soundCreditChanged,
    );

    List<String> publisherLogs() => [
      for (final entry in logs.getRecentLogs())
        if (entry.name == 'VideoEventPublisher') entry.message,
    ];

    test('signs afresh without a log when nothing was signed before', () async {
      final reused = await reusableRetryEvent(
        upload: upload(),
        cached: null,
        videoKind: NIP71VideoKinds.addressableShortVideo,
        tags: const [],
        content: 'Plants',
        allowAudioReuse: true,
        soundCreditChanged: false,
      );

      expect(reused, isNull);
      expect(publisherLogs(), isEmpty);
    });

    test('warns when the stored event is missing from the cache', () async {
      final missingId = signed().id;

      final reused = await reusableRetryEvent(
        upload: upload(nostrEventId: missingId),
        cached: null,
        videoKind: NIP71VideoKinds.addressableShortVideo,
        tags: const [],
        content: 'Plants',
        allowAudioReuse: true,
        soundCreditChanged: false,
      );

      expect(reused, isNull);
      expect(publisherLogs(), [
        'Stored retry event $missingId was missing from personal cache',
      ]);
    });

    test('reuses a matching event and records the reuse', () async {
      final cached = signed();

      final reused = await retry(cached);

      expect(reused, same(cached));
      expect(publisherLogs(), [
        'Reusing cached signed video event for retry: ${cached.id}',
      ]);
    });

    test('reuses an event whose proof holds no PGP signature', () async {
      final cached = signed(proof: '{"videoHash":"abc123"}');

      final reused = await retry(cached);

      expect(reused, same(cached));
    });

    test('signs afresh when an earlier app version signed a PGP proof '
        'into the event', () async {
      final cached = signed(
        proof: '{"videoHash":"abc123","pgpSignature":"signature"}',
      );

      final reused = await retry(cached);

      expect(reused, isNull);
      expect(
        publisherLogs().single,
        allOf(contains(cached.id), contains('PGP proof')),
      );
    });

    test('reuses an event whose app-stamped tags differ', () async {
      final cached = signed(
        proof: '{"videoHash":"abc123"}',
        more: const [
          [
            'imeta',
            'url https://cdn.example.com/video.mp4',
            'image https://cdn.example.com/cover.jpg',
            'size 10',
          ],
          ['published_at', '1700000000'],
          ['version', '1.0.0'],
        ],
      );

      final reused = await retry(
        cached,
        more: const [
          [
            'imeta',
            'url https://cdn.example.com/video.mp4',
            'image https://cdn.example.com/cover.jpg',
            'size 11',
          ],
          ['published_at', '1700000100'],
          ['version', '1.0.1'],
        ],
      );

      expect(reused, same(cached));
    });

    test('signs afresh when the creator picked another cover', () async {
      final cached = signed(
        more: const [
          [
            'imeta',
            'url https://cdn.example.com/video.mp4',
            'image https://cdn.example.com/cover.jpg',
          ],
        ],
      );

      final reused = await retry(
        cached,
        more: const [
          [
            'imeta',
            'url https://cdn.example.com/video.mp4',
            'image https://cdn.example.com/other-cover.jpg',
          ],
        ],
      );

      expect(reused, isNull);
      expect(publisherLogs().single, contains('its cover changed'));
    });

    test('reuses an event whose sound, poll and RSVP were published with '
        'it', () async {
      final cached = signed(
        more: [
          ['e', 'a' * 64, 'wss://relay.divine.video', 'audio'],
          ['sticker', 'poll', 'b' * 64, '0.5 0.5 0.6 0.3', '0'],
          ['sticker', 'rsvp', '31923:$owner:party', '0.5 0.5 0.6 0.3', '0'],
        ],
      );

      expect(await retry(cached), same(cached));
    });

    test('reuses an event that expires as late as a retry minutes later '
        'asks for', () async {
      final cached = signed(
        more: const [
          ['expiration', '1700086400'],
        ],
      );

      final reused = await retry(
        cached,
        more: const [
          ['expiration', '1700088200'],
        ],
      );

      expect(reused, same(cached));
    });

    test('signs afresh when an event would expire hours before a retry the '
        'next day asks for', () async {
      final cached = signed(
        more: const [
          ['expiration', '1700086400'],
        ],
      );

      final reused = await retry(
        cached,
        more: const [
          ['expiration', '1700129600'],
        ],
      );

      expect(reused, isNull);
      expect(publisherLogs().single, contains('its expiration changed'));
    });

    test('names every detail that changed', () async {
      final cached = signed(
        more: const [
          ['t', 'plants'],
          ['expiration', '1700086400'],
        ],
      );

      final reused = await retry(
        cached,
        more: const [
          ['t', 'garden'],
          ['expiration', '1700604800'],
        ],
        content: 'Garden',
        allowAudioReuse: false,
        soundCreditChanged: true,
      );

      expect(reused, isNull);
      expect(
        publisherLogs().single,
        contains(
          'its content, allow_audio_reuse, t, expiration, sound credit '
          'changed',
        ),
      );
    });

    test('signs afresh over a tag it does not know', () async {
      final cached = signed();

      final reused = await retry(
        cached,
        more: const [
          ['a-later-setting', 'on'],
        ],
      );

      expect(reused, isNull);
      expect(publisherLogs().single, contains('its a-later-setting changed'));
    });

    test('signs afresh when the event was signed as another kind', () async {
      final cached = signed(kind: NIP71VideoKinds.addressableNormalVideo);

      final reused = await retry(cached);

      expect(reused, isNull);
      expect(
        publisherLogs().single,
        allOf(contains(cached.id), contains('signed as kind 34235')),
      );
    });

    test(
      'signs afresh when a full-length video gains a content warning',
      () async {
        final cached = signed(kind: NIP71VideoKinds.addressableNormalVideo);

        final reused = await retry(
          cached,
          videoKind: NIP71VideoKinds.addressableNormalVideo,
          more: const [
            ['content-warning', 'violence'],
          ],
        );

        expect(reused, isNull);
        expect(
          publisherLogs().single,
          contains('its content-warning changed'),
        );
      },
    );

    for (final (name, author, dTag) in [
      ('names another d-tag', owner, 'another-video'),
      ('has another author', testPubkeyFromSeed(2), _stableId),
    ]) {
      test('signs afresh when the event $name', () async {
        final cached = Event(
          author,
          NIP71VideoKinds.addressableShortVideo,
          [
            ['d', dTag],
            ['title', 'Plants'],
            ['allow_audio_reuse', 'true'],
            Nip89ClientTag.tag,
          ],
          'Plants',
        )..sig = 'cached-signature';

        expect(await retry(cached), isNull);
        expect(publisherLogs().single, contains('another author or d-tag'));
      });
    }

    test(
      'signs afresh when client attribution changed since signing',
      () async {
        final cached = signed(attributed: false);

        final reused = await retry(cached);

        expect(reused, isNull);
        expect(
          publisherLogs().single,
          contains('client attribution is now on'),
        );
      },
    );
  });
}
