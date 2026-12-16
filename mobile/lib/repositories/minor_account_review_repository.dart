// ABOUTME: Repository for fetching the current account's parental consent /
// ABOUTME: minor-account review restriction status from the backend.

import 'dart:convert';

import 'package:openvine/models/minor_account_review_status.dart';
import 'package:openvine/services/api_service.dart';
import 'package:openvine/services/consent_upload_session.dart';
import 'package:openvine/services/minor_account_review_override_service.dart';
import 'package:unified_logger/unified_logger.dart';

/// The server no longer accepts Divine Greenlight applications.
///
/// Thrown when a Greenlight start, parent-contact or parent-consent request is
/// refused with HTTP 410 and the `greenlight_retired` code. Accounts are for
/// people 16 and older, so there is nothing to retry.
class GreenlightRetiredException implements Exception {
  const GreenlightRetiredException();

  @override
  String toString() => 'GreenlightRetiredException';
}

/// One confirmation form's submission lifetime, including its retry snapshot.
class ParentConsentSubmission {
  ConsentUploadSession _uploadSession = ConsentUploadSession();

  /// Starts a new body only after the server definitively refused the old one.
  Future<void> resetAfterRejection() async {
    await _uploadSession.dispose();
    _uploadSession = ConsentUploadSession();
  }

  /// Releases private upload bytes after any active transport finishes.
  Future<void> dispose() => _uploadSession.dispose();
}

class MinorAccountReviewRepository {
  MinorAccountReviewRepository({
    required ApiService apiService,
    required MinorAccountReviewOverrideService overrideService,
    bool allowLocalOverrides = false,
  }) : _apiService = apiService,
       _overrideService = overrideService,
       _allowLocalOverrides = allowLocalOverrides;

  final bool _allowLocalOverrides;
  final ApiService _apiService;
  final MinorAccountReviewOverrideService _overrideService;

  Future<MinorAccountReviewStatus> fetchCurrentStatus() async {
    try {
      final response = await _apiService.getMinorAccountReviewStatus();
      return MinorAccountReviewStatus.fromJson(response);
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 501) {
        Log.warning(
          'Minor account review endpoint unavailable, falling back to active',
          name: 'MinorAccountReviewRepository',
          category: LogCategory.api,
        );
        return MinorAccountReviewStatus.active();
      }
      rethrow;
    }
  }

  /// Submits the parent's contact email for [caseId].
  ///
  /// Throws [GreenlightRetiredException] when the server no longer accepts
  /// Greenlight applications.
  ///
  /// [localReceipt] is the copy written into the developer override when one
  /// is simulating this case locally; see [_completedLocally].
  Future<void> submitParentContact({
    required String caseId,
    required String email,
    MinorReviewInstructions? localReceipt,
  }) async {
    if (await _completedLocally(caseId, localReceipt)) return;
    await _translateRetired(
      () => _apiService.submitMinorAccountReviewParentContact(
        caseId: caseId,
        email: email,
      ),
    );
  }

  /// Submits the recorded parent-consent clip at [videoPath] for [caseId].
  ///
  /// Throws [GreenlightRetiredException] when the server no longer accepts
  /// Greenlight applications.
  ///
  /// Retain [submission] across retries and dispose it when the form closes.
  ///
  /// [localReceipt] is the copy written into the developer override when one
  /// is simulating this case locally; see [_completedLocally].
  Future<void> submitParentConsent({
    required String? caseId,
    required String email,
    required String videoPath,
    MinorReviewInstructions? localReceipt,
    ParentConsentSubmission? submission,
  }) async {
    var submissionCaseId = submission?._uploadSession.caseId ?? caseId;
    if (submissionCaseId == null) {
      final status = MinorAccountReviewStatus.fromJson(
        await _translateRetired(_apiService.startGreenlight),
      );
      final reviewCase = status.currentCase;
      if (reviewCase == null ||
          reviewCase.id.isEmpty ||
          reviewCase.suspectedAgeBand != SuspectedAgeBand.age13To15 ||
          !reviewCase.allowsParentVideoOrEmail) {
        throw const ApiException('Greenlight review case is unavailable');
      }
      submissionCaseId = reviewCase.id;
    }
    submission?._uploadSession.caseId = submissionCaseId;
    if (await _completedLocally(submissionCaseId, localReceipt)) return;
    final consentCaseId = submissionCaseId;
    await _translateRetired(
      () => _apiService.submitMinorAccountReviewParentConsent(
        caseId: consentCaseId,
        email: email,
        videoPath: videoPath,
        session: submission?._uploadSession,
      ),
    );
  }

  /// Runs [request], turning the server's "Greenlight has ended" refusal into
  /// a [GreenlightRetiredException]. Every other failure is rethrown as is.
  Future<T> _translateRetired<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ApiException catch (e) {
      if (_isGreenlightRetired(e)) throw const GreenlightRetiredException();
      rethrow;
    }
  }

  static bool _isGreenlightRetired(ApiException e) {
    final body = e.responseBody;
    if (e.statusCode != 410 || body == null) return false;
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> &&
          decoded['code'] == greenlightRetiredCode;
    } on FormatException {
      return false;
    }
  }

  /// The `code` the server sends when it refuses a Greenlight request.
  static const greenlightRetiredCode = 'greenlight_retired';

  /// Marks a locally simulated case submitted instead of calling the backend.
  ///
  /// A developer running against a local override has no server-side case to
  /// submit to, so the override is advanced in place. Returns whether that
  /// happened; in release builds, and for any case the override does not
  /// describe, it returns false and the caller goes to the API.
  ///
  /// This selection belongs here rather than at each call site: both consent
  /// paths need it, and duplicating it once per screen is how the two copies
  /// drift apart.
  Future<bool> _completedLocally(
    String caseId,
    MinorReviewInstructions? localReceipt,
  ) async {
    if (!_allowLocalOverrides || localReceipt == null) return false;
    final localOverride = _overrideService.getOverride();
    final localCase = localOverride?.currentCase;
    if (localCase == null || localCase.id != caseId) return false;

    await _overrideService.setOverride(
      localOverride!.copyWith(
        currentCase: localCase.copyWith(
          state: MinorReviewCaseState.submittedForReview,
          instructions: localReceipt,
        ),
      ),
    );
    return true;
  }
}
