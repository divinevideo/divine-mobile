// ABOUTME: Tests how a video that was kept private is posted for everyone.
// ABOUTME: It must count as new and only as posted once a relay took it.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/video_publish/private_post_publisher.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

void main() {
  group(PrivatePostPublisher, () {
    final owner = testPubkeyFromSeed(1);
    final kept = Event(
      owner,
      34236,
      const [
        ['d', 'video-id'],
        ['title', 'Plants'],
        ['published_at', '1700000000'],
      ],
      'Watering day',
      createdAt: 1700000000,
    );
    late List<Event> sent;
    late List<Event> recorded;

    PrivatePostPublisher build({
      EventPublishOutcome outcome = EventPublishOutcome.published,
      String? signer,
      LatestVideoRevision revision = const LatestVideoRevisionAbsent(),
    }) {
      final authService = _MockAuthService();
      when(
        () => authService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer(
        (invocation) async => Event(
          signer ?? owner,
          invocation.namedArguments[#kind] as int,
          invocation.namedArguments[#tags] as List<List<String>>,
          invocation.namedArguments[#content] as String,
          createdAt: invocation.namedArguments[#createdAt] as int,
        ),
      );
      return PrivatePostPublisher(
        authService: authService,
        readRevision: (address, {notOlderThan}) async {
          expect(address, equals('34236:$owner:video-id'));
          return revision;
        },
        broadcast: (event) async {
          sent.add(event);
          return outcome;
        },
        recordPublish: (event) async => recorded.add(event),
      );
    }

    setUp(() {
      sent = [];
      recorded = [];
    });

    test('posts the video as new under its old address', () async {
      expect(await build().publish(kept), isTrue);

      final event = sent.single;
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      expect(event.createdAt, closeTo(now, 120));
      expect(event.kind, equals(34236));
      expect(event.content, equals('Watering day'));
      expect(
        event.tags,
        equals([
          ['d', 'video-id'],
          ['title', 'Plants'],
          ['published_at', '${event.createdAt}'],
        ]),
      );
      expect(recorded, equals([event]));
    });

    test('posts it although a relay did not answer the read', () async {
      expect(
        await build(revision: const LatestVideoRevisionUnknown()).publish(kept),
        isTrue,
      );
      expect(sent, hasLength(1));
    });

    test('leaves a video alone that another device has posted', () async {
      final edited = Event(
        owner,
        34236,
        const [
          ['d', 'video-id'],
          ['title', 'Plants, edited'],
        ],
        '',
        createdAt: 1700009999,
      );

      expect(
        await build(revision: LatestVideoRevisionFound(edited)).publish(kept),
        isTrue,
      );
      expect(sent, isEmpty);
    });

    test('reports a post that no relay took', () async {
      expect(
        await build(outcome: EventPublishOutcome.rejected).publish(kept),
        isFalse,
      );
      expect(recorded, isEmpty);
    });

    test('never posts the video of another account', () async {
      expect(
        await build(signer: testPubkeyFromSeed(2)).publish(kept),
        isFalse,
      );
      expect(sent, isEmpty);
    });
  });
}
