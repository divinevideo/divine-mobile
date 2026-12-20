import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show NIP71VideoKinds;
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/nip19/nip19_tlv.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/features/year_in_review/year_in_review_publish.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_publisher.dart';

import '../../helpers/test_pubkeys.dart';

class _Auth extends Mock implements AuthService {}

class _UploadManager extends Mock implements UploadManager {}

class _VideoEventPublisher extends Mock implements VideoEventPublisher {}

void main() {
  const owner =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const other = syntheticOtherTestPubkey;
  final file = File('recap.mp4');

  group(YearInReviewPublisher, () {
    late _Auth auth;
    late _UploadManager uploads;
    late _VideoEventPublisher events;
    late int probes;
    late YearInReviewPublisher publisher;

    PendingUpload failedRecapUpload({int retryCount = 0}) => PendingUpload(
      id: 'recap-upload',
      localVideoPath: file.path,
      nostrPubkey: owner,
      hashtags: const ['yearinreview'],
      status: UploadStatus.failed,
      createdAt: DateTime.utc(2026, 12),
      retryCount: retryCount,
      resumableSession: const BlossomResumableUploadSession(
        uploadId: 'recap-session',
        uploadUrl: 'https://media.divine.video/sessions/recap-session',
        chunkSize: 1048576,
        nextOffset: 1048576,
      ),
    );

    setUp(() {
      auth = _Auth();
      uploads = _UploadManager();
      events = _VideoEventPublisher();
      probes = 0;
      publisher = YearInReviewPublisher(
        uploadManager: uploads,
        eventPublisher: events,
        authService: auth,
        readMetadata: (_) async {
          probes++;
          return (
            duration: const Duration(seconds: 79),
            width: 720,
            height: 1280,
          );
        },
      );
    });

    test(
      'publishes a new full-length cut after the previous transfer reaches its retry limit',
      () async {
        when(() => auth.isAuthenticated).thenReturn(true);
        when(() => auth.currentPublicKeyHex).thenReturn(owner);
        final exhausted = failedRecapUpload(retryCount: 3);
        when(() => uploads.findReusableUpload(file.path)).thenReturn(exhausted);
        final upload = PendingUpload(
          id: 'new-recap-upload',
          localVideoPath: file.path,
          nostrPubkey: owner,
          hashtags: const ['yearinreview'],
          status: UploadStatus.readyToPublish,
          createdAt: DateTime.utc(2026, 12),
          videoId: 'my-year-in-review',
          cdnUrl: 'https://media.divine.video/recap.mp4',
          thumbnailPath: 'https://media.divine.video/recap.jpg',
        );
        when(
          () => uploads.startUpload(
            videoFile: file,
            nostrPubkey: owner,
            onProgress: any(named: 'onProgress'),
            title: 'Your 2026 in Loops',
            description: 'Here are my top ten.',
            hashtags: const ['yearinreview'],
            videoWidth: 720,
            videoHeight: 1280,
            videoDuration: const Duration(seconds: 79),
          ),
        ).thenAnswer((_) async => upload);
        when(
          () => events.publishVideoEvent(
            upload: upload,
            allowVideoReuse: false,
            videoKind: NIP71VideoKinds.addressableNormalVideo,
            title: 'Your 2026 in Loops',
            description: 'Here are my top ten.',
            hashtags: const ['yearinreview'],
            contentWarning: 'sensitive',
            onPublishedEvent: any(named: 'onPublishedEvent'),
          ),
        ).thenAnswer((invocation) async {
          final notify =
              invocation.namedArguments[#onPublishedEvent]
                  as void Function(Event);
          notify(
            Event(
              owner,
              34235,
              const [
                ['d', 'my-year-in-review'],
              ],
              'Here are my top ten.',
            ),
          );
          return true;
        });

        final link = await publisher.publish(
          file: file,
          checkSounds: () async {},
          ownerPubkey: owner,
          title: 'Your 2026 in Loops',
          caption: 'Here are my top ten.',
          contentWarnings: const ['sensitive', 'sensitive'],
        );

        expect(probes, 1);
        expect(link.host, 'divine.video');
        final reference = NIP19Tlv.decodeNaddr(link.pathSegments.last)!;
        expect(reference.kind, 34235);
        expect(reference.author, owner);
        expect(reference.id, 'my-year-in-review');
        verifyNever(() => uploads.retryUpload(exhausted.id));
      },
    );

    test('checks the sounds after the upload and before the post', () async {
      when(() => auth.isAuthenticated).thenReturn(true);
      when(() => auth.currentPublicKeyHex).thenReturn(owner);
      final failed = failedRecapUpload();
      final steps = <String>[];
      when(() => uploads.findReusableUpload(file.path)).thenReturn(null);
      when(
        () => uploads.startUpload(
          videoFile: file,
          nostrPubkey: owner,
          title: 'My recap',
          description: 'The highlights',
          hashtags: const ['yearinreview'],
          videoWidth: 720,
          videoHeight: 1280,
          videoDuration: const Duration(seconds: 79),
        ),
      ).thenAnswer((_) async {
        steps.add('upload');
        return failed.copyWith(
          status: UploadStatus.readyToPublish,
          videoId: 'my-year-in-review',
          thumbnailPath: 'https://media.divine.video/recap.jpg',
        );
      });

      await expectLater(
        publisher.publish(
          file: file,
          ownerPubkey: owner,
          title: 'My recap',
          caption: 'The highlights',
          checkSounds: () async {
            steps.add('check');
            throw StateError('taken down');
          },
        ),
        throwsStateError,
      );

      expect(steps, ['upload', 'check']);
      verifyZeroInteractions(events);
    });

    test('a failed acknowledgement retries the same ready upload', () async {
      when(() => auth.isAuthenticated).thenReturn(true);
      when(() => auth.currentPublicKeyHex).thenReturn(owner);
      final ready = PendingUpload(
        id: 'recap-upload',
        localVideoPath: file.path,
        nostrPubkey: owner,
        title: 'My recap',
        description: 'The highlights',
        hashtags: const ['yearinreview'],
        status: UploadStatus.readyToPublish,
        createdAt: DateTime.utc(2026, 12),
        videoId: 'my-year-in-review',
        cdnUrl: 'https://media.divine.video/recap.mp4',
        thumbnailPath: 'https://media.divine.video/recap.jpg',
      );
      final signed = Event(
        owner,
        34235,
        const [
          ['d', 'my-year-in-review'],
        ],
        'The highlights',
      );
      final previousPublish = ready.copyWith(nostrEventId: signed.id);
      PendingUpload? reusable;
      when(() => uploads.findReusableUpload(file.path))
          .thenAnswer((_) => reusable);
      when(
        () => uploads.startUpload(
          videoFile: file,
          nostrPubkey: owner,
          title: 'My recap',
          description: 'The highlights',
          hashtags: const ['yearinreview'],
          videoWidth: 720,
          videoHeight: 1280,
          videoDuration: const Duration(seconds: 79),
        ),
      ).thenAnswer((_) async => ready);
      when(
        () => events.publishVideoEvent(
          upload: ready,
          allowVideoReuse: false,
          videoKind: NIP71VideoKinds.addressableNormalVideo,
          title: 'My recap',
          description: 'The highlights',
          hashtags: const ['yearinreview'],
          onPublishedEvent: any(named: 'onPublishedEvent'),
        ),
      ).thenAnswer((invocation) async {
        final attempt = invocation.namedArguments[#upload] as PendingUpload;
        if (attempt.nostrEventId == null) {
          reusable = previousPublish;
          return false;
        }
        expect(attempt.nostrEventId, signed.id);
        final notify =
            invocation.namedArguments[#onPublishedEvent]
                as void Function(Event);
        notify(signed);
        return true;
      });

      Future<Uri> publish() => publisher.publish(
        file: file,
        checkSounds: () async {},
        ownerPubkey: owner,
        title: 'My recap',
        caption: 'The highlights',
      );
      await expectLater(
        publish(),
        throwsA(
          isA<YearInReviewPublishException>().having(
            (error) => error.reason,
            'reason',
            YearInReviewPublishFailure.notConfirmed,
          ),
        ),
      );
      final link = await publish();

      expect(
        NIP19Tlv.decodeNaddr(link.pathSegments.last)?.id,
        'my-year-in-review',
      );
      expect(probes, 1);
    });

    test('resumes a failed recap transfer and posts the same upload', () async {
      when(() => auth.isAuthenticated).thenReturn(true);
      when(() => auth.currentPublicKeyHex).thenReturn(owner);
      final failed = failedRecapUpload();
      final ready = failed.copyWith(
        status: UploadStatus.readyToPublish,
        videoId: 'my-year-in-review',
        cdnUrl: 'https://media.divine.video/recap.mp4',
        thumbnailPath: 'https://media.divine.video/recap.jpg',
        resumableSession: null,
      );
      PendingUpload stored = failed;
      when(() => uploads.findReusableUpload(file.path)).thenReturn(failed);
      when(() => uploads.getUpload(failed.id)).thenAnswer((_) => stored);
      when(() => uploads.retryUpload(failed.id)).thenAnswer((_) async {
        stored = ready;
      });
      when(
        () => uploads.startUpload(
          videoFile: file,
          nostrPubkey: owner,
          title: 'My recap',
          description: 'The highlights',
          hashtags: const ['yearinreview'],
          videoWidth: 720,
          videoHeight: 1280,
          videoDuration: const Duration(seconds: 79),
        ),
      ).thenThrow(StateError('Started a new upload'));
      when(
        () => events.publishVideoEvent(
          upload: ready,
          allowVideoReuse: false,
          videoKind: NIP71VideoKinds.addressableNormalVideo,
          title: 'My recap',
          description: 'The highlights',
          hashtags: const ['yearinreview'],
          onPublishedEvent: any(named: 'onPublishedEvent'),
        ),
      ).thenAnswer((invocation) async {
        final notify =
            invocation.namedArguments[#onPublishedEvent]
                as void Function(Event);
        notify(
          Event(
            owner,
            34235,
            const [
              ['d', 'my-year-in-review'],
            ],
            'The highlights',
          ),
        );
        return true;
      });

      final link = await publisher.publish(
        file: file,
        checkSounds: () async {},
        ownerPubkey: owner,
        title: 'My recap',
        caption: 'The highlights',
      );

      expect(
        NIP19Tlv.decodeNaddr(link.pathSegments.last)?.id,
        'my-year-in-review',
      );
      expect(probes, 0);
      verify(() => uploads.retryUpload(failed.id)).called(1);
    });

    test(
      'refuses before reading or uploading a different account cut',
      () async {
        when(() => auth.isAuthenticated).thenReturn(true);
        when(() => auth.currentPublicKeyHex).thenReturn(other);

        await expectLater(
          publisher.publish(
            file: file,
            checkSounds: () async {},
            ownerPubkey: owner,
            title: 'Your recap',
            caption: '',
          ),
          throwsA(isA<VideoPublishIdentityException>()),
        );

        expect(probes, 0);
        verifyZeroInteractions(uploads);
        verifyZeroInteractions(events);
      },
    );

    group('publish', () {
      PendingUpload readyRecapUpload({
        String id = 'new-recap-upload',
        String videoId = 'my-year-in-review',
        String nostrPubkey = owner,
        List<String> hashtags = const ['yearinreview'],
        UploadStatus status = UploadStatus.readyToPublish,
      }) => PendingUpload(
        id: id,
        localVideoPath: file.path,
        nostrPubkey: nostrPubkey,
        hashtags: hashtags,
        status: status,
        createdAt: DateTime.utc(2026, 12),
        videoId: videoId,
        cdnUrl: 'https://media.divine.video/$videoId.mp4',
        thumbnailPath: 'https://media.divine.video/$videoId.jpg',
      );

      void signInAs(String Function() currentPubkey) {
        when(() => auth.isAuthenticated).thenReturn(true);
        when(() => auth.currentPublicKeyHex).thenAnswer((_) => currentPubkey());
      }

      void stubStartUpload(Future<PendingUpload> Function() answer) {
        when(
          () => uploads.startUpload(
            videoFile: file,
            nostrPubkey: owner,
            title: 'My recap',
            description: 'The highlights',
            hashtags: const ['yearinreview'],
            videoWidth: 720,
            videoHeight: 1280,
            videoDuration: const Duration(seconds: 79),
          ),
        ).thenAnswer((_) => answer());
      }

      void stubPostedEvent(PendingUpload upload) {
        when(
          () => events.publishVideoEvent(
            upload: upload,
            allowVideoReuse: false,
            videoKind: NIP71VideoKinds.addressableNormalVideo,
            title: 'My recap',
            description: 'The highlights',
            hashtags: const ['yearinreview'],
            onPublishedEvent: any(named: 'onPublishedEvent'),
          ),
        ).thenAnswer((invocation) async {
          final notify =
              invocation.namedArguments[#onPublishedEvent]
                  as void Function(Event);
          notify(
            Event(
              owner,
              34235,
              [
                ['d', upload.videoId!],
              ],
              'The highlights',
            ),
          );
          return true;
        });
      }

      Future<Uri> publishRecap([YearInReviewPublisher? using]) =>
          (using ?? publisher).publish(
            file: file,
            checkSounds: () async {},
            ownerPubkey: owner,
            title: 'My recap',
            caption: 'The highlights',
          );

      Matcher throwsPublishFailure(YearInReviewPublishFailure reason) =>
          throwsA(
            isA<YearInReviewPublishException>().having(
              (error) => error.reason,
              'reason',
              reason,
            ),
          );

      test(
        'does not post when the account switches during the upload',
        () async {
          var active = owner;
          signInAs(() => active);
          when(() => uploads.findReusableUpload(file.path)).thenReturn(null);
          var started = 0;
          stubStartUpload(() async {
            started++;
            active = other;
            return readyRecapUpload();
          });

          await expectLater(
            publishRecap(),
            throwsA(isA<VideoPublishIdentityException>()),
          );

          expect(started, 1);
          verifyZeroInteractions(events);
        },
      );

      test('refuses a signed-out session before any upload work', () async {
        when(() => auth.isAuthenticated).thenReturn(false);
        when(() => auth.currentPublicKeyHex).thenReturn(owner);

        await expectLater(
          publishRecap(),
          throwsA(isA<VideoPublishIdentityException>()),
        );

        expect(probes, 0);
        verifyZeroInteractions(uploads);
        verifyZeroInteractions(events);
      });

      for (final (description, reusable) in [
        (
          'another account',
          readyRecapUpload(
            id: 'stale-upload',
            videoId: 'stale-recap',
            nostrPubkey: other,
          ),
        ),
        (
          'no recap hashtag',
          readyRecapUpload(
            id: 'stale-upload',
            videoId: 'stale-recap',
            hashtags: const [],
          ),
        ),
      ]) {
        test('uploads afresh instead of reusing an upload with '
            '$description', () async {
          signInAs(() => owner);
          when(
            () => uploads.findReusableUpload(file.path),
          ).thenReturn(reusable);
          final fresh = readyRecapUpload();
          var started = 0;
          stubStartUpload(() async {
            started++;
            return fresh;
          });
          stubPostedEvent(fresh);

          final link = await publishRecap();

          expect(started, 1);
          expect(
            NIP19Tlv.decodeNaddr(link.pathSegments.last)?.id,
            'my-year-in-review',
          );
        });
      }

      test('rejects a rendered file with no duration', () async {
        signInAs(() => owner);
        when(() => uploads.findReusableUpload(file.path)).thenReturn(null);
        final zeroLength = YearInReviewPublisher(
          uploadManager: uploads,
          eventPublisher: events,
          authService: auth,
          readMetadata: (_) async =>
              (duration: Duration.zero, width: 720, height: 1280),
        );

        await expectLater(
          publishRecap(zeroLength),
          throwsPublishFailure(YearInReviewPublishFailure.invalidMetadata),
        );

        verify(() => uploads.findReusableUpload(file.path)).called(1);
        verifyNoMoreInteractions(uploads);
        verifyZeroInteractions(events);
      });

      test('does not post an upload that ended before it was ready', () async {
        signInAs(() => owner);
        when(() => uploads.findReusableUpload(file.path)).thenReturn(null);
        stubStartUpload(
          () async => readyRecapUpload(status: UploadStatus.failed),
        );

        await expectLater(
          publishRecap(),
          throwsPublishFailure(YearInReviewPublishFailure.uploadNotReady),
        );

        expect(probes, 1);
        verifyZeroInteractions(events);
      });
    });
  });
}
