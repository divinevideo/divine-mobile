// ABOUTME: Tests that VideoEventPublisher signs the series a video is an
// ABOUTME: episode of into the video event, and nothing for a lone video.

import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show videoSeriesTagMarker;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:openvine/services/video_event_service.dart';

import '../helpers/test_pubkeys.dart';

class _MockUploadManager extends Mock implements UploadManager {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _FakeEvent extends Fake implements Event {}

class _FakeFilter extends Fake implements Filter {}

void main() {
  late _MockUploadManager uploadManager;
  late _MockNostrClient nostrClient;
  late _MockAuthService authService;
  late VideoEventPublisher publisher;
  late List<List<String>> signedTags;

  final creator = testPubkeyFromSeed(1);
  final series = '30005:$creator:9c1d4e2a-series';

  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(_FakeFilter());
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(UploadStatus.pending);
    registerFallbackValue(Duration.zero);
  });

  PendingUpload upload() => PendingUpload(
    id: 'upload-id',
    localVideoPath: '',
    nostrPubkey: creator,
    status: UploadStatus.readyToPublish,
    createdAt: DateTime.now(),
    videoId: 'video-id',
    cdnUrl: 'https://cdn.example.com/video.mp4',
    fallbackUrl: 'https://cdn.example.com/video.mp4',
  );

  List<List<String>> seriesTagsIn(List<List<String>> tags) => tags
      .where((tag) => tag.length == 4 && tag[3] == videoSeriesTagMarker)
      .toList();

  group(VideoEventPublisher, () {
    group('publishVideoEvent', () {
      setUp(() {
        uploadManager = _MockUploadManager();
        nostrClient = _MockNostrClient();
        authService = _MockAuthService();
        signedTags = [];
        publisher = VideoEventPublisher(
          uploadManager: uploadManager,
          nostrService: nostrClient,
          authService: authService,
          videoEventService: _MockVideoEventService(),
        );

        when(() => nostrClient.isInitialized).thenReturn(true);
        when(() => nostrClient.configuredRelayCount).thenReturn(1);
        when(() => nostrClient.connectedRelayCount).thenReturn(1);
        when(
          () => nostrClient.configuredRelays,
        ).thenReturn(['wss://relay.divine.video']);
        when(
          () => nostrClient.connectedRelays,
        ).thenReturn(['wss://relay.divine.video']);
        when(() => nostrClient.publicKey).thenReturn('');
        when(() => authService.isAuthenticated).thenReturn(true);
        when(() => authService.currentPublicKeyHex).thenReturn(creator);
        when(
          () => uploadManager.updateUploadStatus(
            any(),
            any(),
            nostrEventId: any(named: 'nostrEventId'),
          ),
        ).thenAnswer((_) async {});

        late Event signed;
        when(
          () => authService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((invocation) async {
          signedTags = invocation.namedArguments[#tags] as List<List<String>>;
          return signed = Event(
            creator,
            NIP71VideoKinds.getPreferredAddressableKind(),
            signedTags,
            'Episode',
          );
        });
        when(
          () => nostrClient.publishEventAwaitOk(
            any(),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: signed.id,
            acceptedBy: const ['wss://relay.divine.video'],
            rejectedBy: const {},
            noResponseFrom: const [],
          ),
        );
        when(
          () => nostrClient.queryEvents(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
            tempRelays: any(named: 'tempRelays'),
            relayTypes: any(named: 'relayTypes'),
            sendAfterAuth: any(named: 'sendAfterAuth'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => <Event>[signed]);
      });

      test('signs the series the video is an episode of', () async {
        final published = await publisher.publishVideoEvent(
          upload: upload(),
          allowVideoReuse: false,
          seriesCoordinate: series,
        );

        expect(published, isTrue);
        expect(
          const DeepCollectionEquality().equals(seriesTagsIn(signedTags), [
            ['a', series, '', videoSeriesTagMarker],
          ]),
          isTrue,
          reason: 'tags: $signedTags',
        );
      });

      test('signs no series tag for a video outside any series', () async {
        final published = await publisher.publishVideoEvent(
          upload: upload(),
          allowVideoReuse: false,
        );

        expect(published, isTrue);
        expect(signedTags, isNotEmpty);
        expect(seriesTagsIn(signedTags), isEmpty);
      });
    });
  });
}
