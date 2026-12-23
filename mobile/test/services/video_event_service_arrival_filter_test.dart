// ABOUTME: Tests which arriving videos VideoEventService lets into a feed
// ABOUTME: Drives a real feed subscription, the way a relay delivers events

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/video_event_service.dart';

import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

final String _author = testPubkeyFromSeed(1);
final String _otherAuthor = testPubkeyFromSeed(2);

Event _video({required String author}) => Event(
  author,
  NIP71VideoKinds.addressableShortVideo,
  [
    ['d', 'clip'],
    ['url', 'https://media.divine.video/clip.mp4'],
    ['m', 'video/mp4'],
  ],
  '',
  createdAt: 1790000000,
);

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
  });

  group('VideoEventService arriving videos', () {
    late StreamController<Event> relay;
    late ContentBlocklistRepository blocklist;
    late VideoEventService service;

    setUp(() {
      relay = StreamController<Event>.broadcast();
      final nostrClient = _MockNostrClient();
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(
        () => nostrClient.subscribe(any(), onEose: any(named: 'onEose')),
      ).thenAnswer((_) => relay.stream);
      blocklist = ContentBlocklistRepository();
      service = VideoEventService(
        nostrClient,
        crashReporter: const SilentCrashReporter(),
      )..setBlocklistRepository(blocklist);
    });

    tearDown(() async {
      service.dispose();
      blocklist.dispose();
      await relay.close();
    });

    for (final type in SubscriptionType.values) {
      test('keeps a blocked author out of the ${type.name} feed', () async {
        await blocklist.blockUser(_author);
        await service.subscribeToVideoFeed(subscriptionType: type);

        relay
          ..add(_video(author: _author))
          ..add(_video(author: _otherAuthor));
        await pumpEventQueue();

        expect(
          service.getVideos(type).map((video) => video.pubkey),
          equals([_otherAuthor]),
        );
      });
    }
  });
}
