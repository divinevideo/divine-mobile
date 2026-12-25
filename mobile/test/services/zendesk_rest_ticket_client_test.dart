// ABOUTME: Unit tests for ZendeskRestTicketClient payload builders and sanitization
// ABOUTME: Verifies requester building, custom field sanitization, and structured forms

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/config/zendesk_config.dart';
import 'package:openvine/services/zendesk_rest_ticket_client.dart';

void main() {
  group('ZendeskRestTicketClient', () {
    test('buildRequester uses explicit values, fallbacks, and external_id', () {
      const npub =
          'npub1qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq92l2j3';
      final requester = ZendeskRestTicketClient.buildRequester(
        fallbackName: 'Fallback Name',
        fallbackEmail: 'fallback@example.com',
        userNpub: npub,
      );

      expect(requester['name'], 'Fallback Name');
      expect(requester['email'], 'fallback@example.com');
      expect(requester['external_id'], npub);

      final defaultRequester = ZendeskRestTicketClient.buildRequester();
      expect(defaultRequester['name'], 'Divine App User');
      expect(defaultRequester['email'], ZendeskConfig.apiEmail);
      expect(defaultRequester.containsKey('external_id'), isFalse);
    });

    test('sanitizeCustomFields redacts secrets while keeping non-strings', () {
      const nsec =
          'nsec1qqqsyrhq4p4d8hf40q7tlujzw87hqhz9axhfnm35s2a3u3rrnwsq9sp5p6';
      final sanitized = ZendeskRestTicketClient.sanitizeCustomFields([
        {'id': 1, 'value': 'Key leaked: $nsec'},
        {'id': 2, 'value': 42},
      ]);

      expect(sanitized, isNotNull);
      expect(sanitized![0]['value'], isNot(contains(nsec)));
      expect(sanitized[1]['value'], 42);
    });

    test('buildBugReportPayload constructs subject, tags, and fields', () {
      final payload = ZendeskRestTicketClient.buildBugReportPayload(
        subject: '',
        description: 'App stalled on home feed',
        reportId: 'rep-42',
        appVersion: '1.0.42+1001',
        deviceInfo: {'platform': 'iOS', 'version': '18.1'},
        stepsToReproduce: 'Open home feed',
        expectedBehavior: 'Smooth scroll',
        currentScreen: '/home',
        recentScreens: const ['/welcome', '/home'],
      );

      expect(payload.subject, 'Bug Report: rep-42');
      expect(payload.description, contains('App stalled on home feed'));
      expect(payload.description, contains('### Steps to Reproduce'));
      expect(payload.description, contains('### Expected Behavior'));
      expect(
        payload.tags,
        equals(['bug_report', 'divine_app', 'mobile', 'ios']),
      );
      expect(
        payload.customFields.map((f) => f['id']),
        containsAll([14884176561807, 14884157556111, 14884184890511]),
      );
    });

    test('buildFeatureRequestPayload constructs subject, tags, and fields', () {
      final payload = ZendeskRestTicketClient.buildFeatureRequestPayload(
        subject: '',
        description: 'Add playback speed control',
        usefulness: 'Faster browsing',
        whenToUse: 'Daily',
      );

      expect(payload.subject, 'Feature Request');
      expect(payload.description, contains('Add playback speed control'));
      expect(
        payload.description,
        contains('### How would this be useful for you?'),
      );
      expect(payload.description, contains('### When would you use this?'));
      expect(
        payload.tags,
        equals(['feature_request', 'divine_app', 'mobile']),
      );
      expect(
        payload.customFields.map((f) => f['id']),
        equals([15081108558863, 15081142424847]),
      );
    });
  });
}
