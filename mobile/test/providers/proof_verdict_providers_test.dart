// ABOUTME: Tests that the app-wide proof verdict gate asks the backend's bulk
// ABOUTME: stats for verdicts, and asks nothing while the backend is away.

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/proof_verdict_providers.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

const _verified = ProofVerificationSummary(
  status: 'verified',
  level: 'verified_mobile',
  version: 1,
);

final _video = VideoEvent(
  id: '1' * 64,
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1704067200,
  content: '',
  timestamp: DateTime.utc(2024),
);

void main() {
  group('proofVerdictGateProvider', () {
    late _MockFunnelcakeApiClient client;
    late VideoProvenanceFilterService provenanceFilter;
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        VideoProvenanceFilterService.showVerifiedOnlyStorageKey: true,
      });
      provenanceFilter = VideoProvenanceFilterService(
        await SharedPreferences.getInstance(),
      );
      client = _MockFunnelcakeApiClient();
      container = ProviderContainer(
        overrides: [
          funnelcakeApiClientProvider.overrideWithValue(client),
          videoProvenanceFilterServiceProvider.overrideWithValue(
            provenanceFilter,
          ),
        ],
      );
    });

    tearDown(() {
      container.dispose();
      provenanceFilter.dispose();
    });

    test('hands a held video the verdict the bulk stats carry', () {
      when(() => client.isAvailable).thenReturn(true);
      when(() => client.getBulkVideoStats(any())).thenAnswer(
        (_) async => BulkVideoStatsResponse(
          stats: {
            _video.id: BulkVideoStatsEntry(
              eventId: _video.id,
              reactions: 0,
              comments: 0,
              reposts: 0,
              proofSummary: _verified,
            ),
          },
        ),
      );

      fakeAsync((async) {
        final gate = container.read(proofVerdictGateProvider);
        VideoEvent? answered;

        expect(gate.hold(_video, (video) => answered = video), isTrue);
        async.elapse(const Duration(seconds: 1));

        expect(answered?.proofSummary, equals(_verified));
        verify(() => client.getBulkVideoStats([_video.id])).called(1);
      });
    });

    test('asks nothing while the backend is unavailable', () {
      when(() => client.isAvailable).thenReturn(false);

      fakeAsync((async) {
        final gate = container.read(proofVerdictGateProvider);
        VideoEvent? answered;

        expect(gate.hold(_video, (video) => answered = video), isTrue);
        async.elapse(const Duration(seconds: 1));

        expect(answered, isNull);
        expect(gate.awaitsVerdict(_video), isTrue);
        verifyNever(() => client.getBulkVideoStats(any()));
      });
    });

    test('hands a held video back once "verified only" is turned off', () {
      when(() => client.isAvailable).thenReturn(false);

      fakeAsync((async) {
        final gate = container.read(proofVerdictGateProvider);
        VideoEvent? answered;
        gate.hold(_video, (video) => answered = video);
        async.elapse(const Duration(seconds: 1));
        expect(answered, isNull);

        provenanceFilter.setShowVerifiedOnly(false).ignore();
        async.flushMicrotasks();

        expect(answered?.id, equals(_video.id));
        expect(answered?.proofSummary, isNull);
      });
    });
  });
}
