import 'dart:io';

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

class _Auth extends Mock implements AuthService {}

class _UploadManager extends Mock implements UploadManager {}

class _VideoEventPublisher extends Mock implements VideoEventPublisher {}

void main() {
  const owner =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const other =
      'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
  final file = File('recap.mp4');

  group(YearInReviewPublisher, () {
    late _Auth auth;
    late _UploadManager uploads;
    late _VideoEventPublisher events;
    late int probes;
    late YearInReviewPublisher publisher;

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
            duration: const Duration(seconds: 73),
            width: 720,
            height: 1280,
          );
        },
      );
    });

    test(
      'publishes the measured full-length cut and returns its naddr',
      () async {
        when(() => auth.isAuthenticated).thenReturn(true);
        when(() => auth.currentPublicKeyHex).thenReturn(owner);
        when(() => uploads.findReusableUpload(file.path)).thenReturn(null);
        final upload = PendingUpload(
          id: 'recap-upload',
          localVideoPath: file.path,
          nostrPubkey: owner,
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
            description: 'Here are my top nine.',
            hashtags: const ['yearinreview'],
            videoWidth: 720,
            videoHeight: 1280,
            videoDuration: const Duration(seconds: 73),
          ),
        ).thenAnswer((_) async => upload);
        when(
          () => events.publishVideoEvent(
            upload: upload,
            allowVideoReuse: false,
            videoKind: NIP71VideoKinds.addressableNormalVideo,
            title: 'Your 2026 in Loops',
            description: 'Here are my top nine.',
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
              'Here are my top nine.',
            ),
          );
          return true;
        });

        final link = await publisher.publish(
          file: file,
          ownerPubkey: owner,
          title: 'Your 2026 in Loops',
          caption: 'Here are my top nine.',
          contentWarnings: const ['sensitive', 'sensitive'],
        );

        expect(probes, 1);
        expect(link.host, 'divine.video');
        final reference = NIP19Tlv.decodeNaddr(link.pathSegments.last)!;
        expect(reference.kind, 34235);
        expect(reference.author, owner);
        expect(reference.id, 'my-year-in-review');
      },
    );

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
          videoDuration: const Duration(seconds: 73),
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
        ownerPubkey: owner,
        title: 'My recap',
        caption: 'The highlights',
      );
      await expectLater(publish(), throwsStateError);
      final link = await publish();

      expect(
        NIP19Tlv.decodeNaddr(link.pathSegments.last)?.id,
        'my-year-in-review',
      );
      expect(probes, 1);
    });

    test(
      'refuses before reading or uploading a different account cut',
      () async {
        when(() => auth.isAuthenticated).thenReturn(true);
        when(() => auth.currentPublicKeyHex).thenReturn(other);

        await expectLater(
          publisher.publish(
            file: file,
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
  });
}
