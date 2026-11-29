import 'package:quest_api_client/quest_api_client.dart';
import 'package:test/test.dart';

import '../../helpers/fixtures.dart';

final String _inviter = 'd' * 64;

void main() {
  group(QuestReport, () {
    group('toJson', () {
      test('emits exactly questId and day', () {
        final json = const QuestReport(
          questId: 'send_message',
          day: 11,
        ).toJson();

        expect(json.keys, unorderedEquals(['questId', 'day']));
        expect(json, equals(loadFixture('report_request.json')));
      });
    });
  });

  group(QuestReferral, () {
    group('new', () {
      test('rejects an npub', () {
        expect(
          () => QuestReferral(inviterPubkeyHex: 'npub1${'q' * 58}'),
          throwsArgumentError,
        );
      });

      test('rejects uppercase hex', () {
        expect(
          () => QuestReferral(inviterPubkeyHex: _inviter.toUpperCase()),
          throwsArgumentError,
        );
      });

      test('rejects hex of the wrong length', () {
        expect(
          () => QuestReferral(inviterPubkeyHex: _inviter.substring(1)),
          throwsArgumentError,
        );
      });
    });

    group('toJson', () {
      test('encodes the fixture', () {
        expect(
          QuestReferral(inviterPubkeyHex: _inviter).toJson(),
          equals(loadFixture('referral_request.json')),
        );
      });
    });
  });

  group(QuestFeaturingChoice, () {
    group('toJson', () {
      test('encodes the fixture', () {
        expect(
          const QuestFeaturingChoice(optIn: true).toJson(),
          equals(loadFixture('featuring_request.json')),
        );
      });

      test('encodes an opt-out', () {
        expect(
          const QuestFeaturingChoice(optIn: false).toJson(),
          equals({'optIn': false}),
        );
      });
    });
  });
}
