// ABOUTME: Integration tests for hashtag filtering functionality in VideoEventService
// ABOUTME: Tests server-side filtering and client-side hashtag processing
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy;

// Simple mock for testing basic functionality
class MinimalMockNostrService implements NostrClient {
  @override
  bool get isInitialized => true;

  @override
  bool get isDisposed => false;

  @override
  List<String> get connectedRelays => ['wss://localhost:8080'];

  @override
  String get publicKey => '';

  @override
  bool get hasKeys => false;

  @override
  int get configuredRelayCount => 1;

  @override
  int get connectedRelayCount => 1;

  @override
  List<String> get configuredRelays => ['wss://localhost:8080'];

  @override
  Map<String, RelayConnectionStatus> get relayStatuses => {};

  @override
  Future<void> dispose() async {}

  // Implement required methods as no-ops for testing
  @override
  Future<void> initialize({List<String>? customRelays}) async {}

  Stream<Event> subscribeToEvents({
    required List<Filter> filters,
    bool bypassLimits = false,
    void Function()? onEose,
  }) => const Stream<Event>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('HashtagFiltering Integration Tests', () {
    test('should create Filter with hashtag support', () {
      // Test that our Filter class now supports hashtags
      final filter = Filter(kinds: [22], t: ['bitcoin', 'nostr'], limit: 10);

      final json = filter.toJson();
      expect(json['#t'], equals(['bitcoin', 'nostr']));
      expect(json['kinds'], equals([22]));
      expect(json['limit'], equals(10));
    });

    test('should handle empty hashtag list in Filter', () {
      final filter = Filter(kinds: [22], limit: 10);

      final json = filter.toJson();
      expect(json.containsKey('#t'), false);
      expect(json['kinds'], equals([22]));
    });

    test('VideoEventService should have hashtag filtering method', () {
      // Test that the class has the method without instantiating it
      expect(VideoEventService, isA<Type>());

      // This verifies the method exists in the class definition
      final mockNostrService = MinimalMockNostrService();
      final videoService = VideoEventService(
        mockNostrService,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
      );

      // Quick test without causing disposal issues
      expect(videoService.getVideoEventsByHashtags, isA<Function>());

      // Clean up
      videoService.dispose();
    });
  });
}
