import 'dart:convert';

/// Error codes the quest service returns in `{"error": {"code": ...}}`.
enum QuestApiErrorCode {
  /// The reported day has not unlocked yet.
  questLocked,

  /// The quest is confirmed by the server, not by an app report.
  notAppReportable,

  /// The 45-day window has closed.
  deadlinePassed,

  /// A referral is already recorded for this account.
  alreadyRecorded,

  /// An account tried to record itself as its own inviter.
  selfReferral,

  /// A featuring opt-in from an account that has not finished.
  notFinished,

  /// The request was not authenticated.
  unauthorized,

  /// The body was malformed, or a report's quest does not belong to its day.
  invalidRequest,

  /// A referral arrived more than 24 hours after the account was created.
  referralWindowClosed,

  /// A code this app version does not know, or no code at all.
  unknown,
}

/// A failed response from the quest service.
class QuestApiError implements Exception {
  /// Creates an error.
  const QuestApiError({
    required this.statusCode,
    required this.code,
    this.message,
  });

  /// Parses a failed response. Never throws.
  ///
  /// A body that is not the documented error object yields
  /// [QuestApiErrorCode.unknown], except that a 401 without a code yields
  /// [QuestApiErrorCode.unauthorized].
  factory QuestApiError.fromResponse(int statusCode, String body) {
    final error = _errorObject(body);
    final code = _codeFromWire(error?['code']);
    final message = error?['message'];
    return QuestApiError(
      statusCode: statusCode,
      code: code == QuestApiErrorCode.unknown && statusCode == 401
          ? QuestApiErrorCode.unauthorized
          : code,
      message: message is String ? message : null,
    );
  }

  /// The HTTP status code.
  final int statusCode;

  /// The parsed error code.
  final QuestApiErrorCode code;

  /// The server's developer-facing message. Never shown to users.
  final String? message;

  @override
  String toString() => 'QuestApiError($statusCode, ${code.name})';
}

Map<String, Object?>? _errorObject(String body) {
  try {
    final json = jsonDecode(body);
    if (json is! Map<String, Object?>) return null;
    final error = json['error'];
    return error is Map<String, Object?> ? error : null;
  } on FormatException {
    // A non-JSON body, such as a proxy's HTML error page, has no error code.
    return null;
  }
}

QuestApiErrorCode _codeFromWire(Object? value) => switch (value) {
  'quest_locked' => QuestApiErrorCode.questLocked,
  'not_app_reportable' => QuestApiErrorCode.notAppReportable,
  'deadline_passed' => QuestApiErrorCode.deadlinePassed,
  'already_recorded' => QuestApiErrorCode.alreadyRecorded,
  'self_referral' => QuestApiErrorCode.selfReferral,
  'not_finished' => QuestApiErrorCode.notFinished,
  'unauthorized' => QuestApiErrorCode.unauthorized,
  'invalid_request' => QuestApiErrorCode.invalidRequest,
  'referral_window_closed' => QuestApiErrorCode.referralWindowClosed,
  _ => QuestApiErrorCode.unknown,
};
