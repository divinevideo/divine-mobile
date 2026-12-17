import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/models/minor_account_review_status.dart';
import 'package:openvine/repositories/minor_account_review_repository.dart';
import 'package:openvine/services/api_service.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
  group('MinorAccountReviewRepository', () {
    late MockApiService apiService;
    late MinorAccountReviewRepository repository;

    setUp(() {
      apiService = MockApiService();
      repository = MinorAccountReviewRepository(apiService: apiService);
    });

    test('returns parsed restricted status from API', () async {
      when(
        () => apiService.getMinorAccountReviewStatus(),
      ).thenAnswer(
        (_) async => {
          'restriction': {'status': 'restricted_minor_review'},
          'minorReviewCase': {
            'id': 'mar_123',
            'state': 'restricted_pending_user_response',
            'suspectedAgeBand': 'age_13_15',
            'allowedResolution': 'parent_video_or_email',
            'supportEmail': 'support@divine.video',
            'instructions': {
              'title': 'We need to review this account',
              'body': 'Follow the parental consent steps.',
            },
          },
        },
      );

      final result = await repository.fetchCurrentStatus();

      expect(result.isRestricted, isTrue);
      expect(result.currentCase, isNotNull);
      expect(result.currentCase!.id, 'mar_123');
      expect(
        result.currentCase!.allowedResolution,
        MinorReviewResolutionType.parentVideoOrEmail,
      );
    });

    test('falls back to active when endpoint is unavailable', () async {
      when(() => apiService.getMinorAccountReviewStatus()).thenThrow(
        const ApiException('not found', statusCode: 404),
      );

      final result = await repository.fetchCurrentStatus();

      expect(result.restrictionStatus, AccountRestrictionStatus.active);
      expect(result.currentCase, isNull);
    });

    test('rethrows when endpoint request has no HTTP status', () async {
      when(() => apiService.getMinorAccountReviewStatus()).thenThrow(
        const ApiException('Network error during moderation status request'),
      );

      await expectLater(
        repository.fetchCurrentStatus(),
        throwsA(isA<ApiException>()),
      );
    });

    test('keeps HTTP server failures visible', () async {
      when(() => apiService.getMinorAccountReviewStatus()).thenThrow(
        const ApiException('server error', statusCode: 500),
      );

      await expectLater(
        repository.fetchCurrentStatus(),
        throwsA(isA<ApiException>()),
      );
    });
  });
}
