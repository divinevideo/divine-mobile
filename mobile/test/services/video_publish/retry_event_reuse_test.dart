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
    }) => Event(owner, kind, [
      ['d', _stableId],
      ['title', 'Plants'],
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

    List<String> publisherLogs() => [
      for (final entry in logs.getRecentLogs())
        if (entry.name == 'VideoEventPublisher') entry.message,
    ];

    test('signs afresh without a log when nothing was signed before', () async {
      final reused = await reusableRetryEvent(
        upload: upload(),
        cached: null,
        videoKind: NIP71VideoKinds.addressableShortVideo,
        contentWarning: null,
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
        contentWarning: null,
      );

      expect(reused, isNull);
      expect(publisherLogs(), [
        'Stored retry event $missingId was missing from personal cache',
      ]);
    });

    test('reuses a matching event and records the reuse', () async {
      final cached = signed();

      final reused = await reusableRetryEvent(
        upload: upload(nostrEventId: cached.id),
        cached: cached,
        videoKind: NIP71VideoKinds.addressableShortVideo,
        contentWarning: null,
      );

      expect(reused, same(cached));
      expect(publisherLogs(), [
        'Reusing cached signed video event for retry: ${cached.id}',
      ]);
    });

    test('reuses an event whose proof holds no PGP signature', () async {
      final cached = signed(proof: '{"videoHash":"abc123"}');

      final reused = await reusableRetryEvent(
        upload: upload(nostrEventId: cached.id),
        cached: cached,
        videoKind: NIP71VideoKinds.addressableShortVideo,
        contentWarning: null,
      );

      expect(reused, same(cached));
    });

    test('signs afresh when an earlier app version signed a PGP proof '
        'into the event', () async {
      final cached = signed(
        proof: '{"videoHash":"abc123","pgpSignature":"signature"}',
      );

      final reused = await reusableRetryEvent(
        upload: upload(nostrEventId: cached.id),
        cached: cached,
        videoKind: NIP71VideoKinds.addressableShortVideo,
        contentWarning: null,
      );

      expect(reused, isNull);
      expect(
        publisherLogs().single,
        allOf(contains(cached.id), contains('PGP proof')),
      );
    });

    test('signs afresh when the event was signed as another kind', () async {
      final cached = signed(kind: NIP71VideoKinds.addressableNormalVideo);

      final reused = await reusableRetryEvent(
        upload: upload(nostrEventId: cached.id),
        cached: cached,
        videoKind: NIP71VideoKinds.addressableShortVideo,
        contentWarning: null,
      );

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

        final reused = await reusableRetryEvent(
          upload: upload(nostrEventId: cached.id),
          cached: cached,
          videoKind: NIP71VideoKinds.addressableNormalVideo,
          contentWarning: 'violence',
        );

        expect(reused, isNull);
        expect(
          publisherLogs().single,
          contains('content warning changed'),
        );
      },
    );

    test(
      'signs afresh when a full-length event names another d-tag',
      () async {
        final cached = Event(
          owner,
          NIP71VideoKinds.addressableNormalVideo,
          [
            ['d', 'another-video'],
            ['title', 'Plants'],
            Nip89ClientTag.tag,
          ],
          'Plants',
        )..sig = 'cached-signature';

        final reused = await reusableRetryEvent(
          upload: upload(nostrEventId: cached.id),
          cached: cached,
          videoKind: NIP71VideoKinds.addressableNormalVideo,
          contentWarning: null,
        );

        expect(reused, isNull);
        expect(publisherLogs().single, contains('another author or d-tag'));
      },
    );

    test(
      'signs afresh when client attribution changed since signing',
      () async {
        final cached = signed(attributed: false);

        final reused = await reusableRetryEvent(
          upload: upload(nostrEventId: cached.id),
          cached: cached,
          videoKind: NIP71VideoKinds.addressableShortVideo,
          contentWarning: null,
        );

        expect(reused, isNull);
        expect(
          publisherLogs().single,
          contains('client attribution is now on'),
        );
      },
    );
  });
}
