import 'dart:convert';

import 'package:quest_api_client/quest_api_client.dart';
import 'package:test/test.dart';

import '../../helpers/fixtures.dart';

void main() {
  group(QuestApiError, () {
    group('fromResponse', () {
      test('parses quest_locked', () {
        final error = QuestApiError.fromResponse(
          409,
          jsonEncode(loadFixture('error_quest_locked.json')),
        );

        expect(error.statusCode, equals(409));
        expect(error.code, equals(QuestApiErrorCode.questLocked));
        expect(error.message, equals('Day 12 unlocks tomorrow'));
      });

      test('maps every documented code', () {
        const codes = {
          'quest_locked': QuestApiErrorCode.questLocked,
          'not_app_reportable': QuestApiErrorCode.notAppReportable,
          'deadline_passed': QuestApiErrorCode.deadlinePassed,
          'already_recorded': QuestApiErrorCode.alreadyRecorded,
          'self_referral': QuestApiErrorCode.selfReferral,
          'not_finished': QuestApiErrorCode.notFinished,
          'unauthorized': QuestApiErrorCode.unauthorized,
          'invalid_request': QuestApiErrorCode.invalidRequest,
          'referral_window_closed': QuestApiErrorCode.referralWindowClosed,
        };

        for (final MapEntry(:key, :value) in codes.entries) {
          final body = jsonEncode({
            'error': {'code': key},
          });
          expect(
            QuestApiError.fromResponse(400, body).code,
            equals(value),
            reason: key,
          );
        }
      });

      test('maps an unknown code to unknown', () {
        final body = jsonEncode({
          'error': {'code': 'quest_on_fire'},
        });

        expect(
          QuestApiError.fromResponse(422, body).code,
          equals(QuestApiErrorCode.unknown),
        );
      });

      test('tolerates a non-JSON body', () {
        final error = QuestApiError.fromResponse(502, '<html>');

        expect(error.code, equals(QuestApiErrorCode.unknown));
        expect(error.message, isNull);
        expect(error.statusCode, equals(502));
      });

      test('treats a bare 401 as unauthorized', () {
        expect(
          QuestApiError.fromResponse(401, '').code,
          equals(QuestApiErrorCode.unauthorized),
        );
      });
    });

    group('toString', () {
      test('names the status and code', () {
        final error = QuestApiError.fromResponse(
          409,
          jsonEncode(loadFixture('error_quest_locked.json')),
        );

        expect(error.toString(), contains('409'));
        expect(error.toString(), contains('questLocked'));
      });
    });
  });
}
