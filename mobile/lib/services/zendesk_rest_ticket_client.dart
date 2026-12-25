// ABOUTME: Zendesk REST API fallback and structured ticket payload builders
// ABOUTME: Extracted from ZendeskSupportService for desktop fallback and form formatting

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/config/bug_report_config.dart';
import 'package:openvine/config/zendesk_config.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:unified_logger/unified_logger.dart';

/// Prepared structured ticket payload ready for native SDK or REST submission.
typedef ZendeskStructuredTicketPayload = ({
  String subject,
  String description,
  List<String> tags,
  List<Map<String, dynamic>> customFields,
});

/// Helpers for Zendesk REST API submission and structured report formatting.
abstract final class ZendeskRestTicketClient {
  static List<Map<String, dynamic>>? sanitizeCustomFields(
    List<Map<String, dynamic>>? customFields,
  ) {
    if (customFields == null) return null;
    return [
      for (final field in customFields)
        {
          ...field,
          if (field['value'] is String)
            'value': sanitizeDiagnosticText(field['value'] as String),
        },
    ];
  }

  /// Build requester object with optional `external_id` for JWT identity linking.
  static Map<String, dynamic> buildRequester({
    String? name,
    String? email,
    String? fallbackName,
    String? fallbackEmail,
    String? userNpub,
  }) {
    final requester = <String, dynamic>{
      'name': name ?? fallbackName ?? 'Divine App User',
      'email': email ?? fallbackEmail ?? ZendeskConfig.apiEmail,
    };
    if (userNpub != null) {
      requester['external_id'] = userNpub;
    }
    return requester;
  }

  /// Create a Zendesk ticket via REST API (no native SDK required).
  static Future<bool> createTicketViaApi({
    required String subject,
    required String description,
    required CrashReporter crashlytics,
    String? requesterEmail,
    String? requesterName,
    String? fallbackName,
    String? fallbackEmail,
    String? userNpub,
    List<String>? tags,
    String? externalId,
  }) async {
    if (!ZendeskConfig.isRestApiConfigured) {
      Log.error(
        '❌ Zendesk REST API not configured - ZENDESK_API_TOKEN not set in build',
        category: LogCategory.system,
      );
      return false;
    }

    final sanitizedSubject = sanitizeDiagnosticText(subject);
    final sanitizedDescription = sanitizeDiagnosticText(description);
    try {
      Log.info(
        'Creating Zendesk ticket via REST API: $sanitizedSubject',
        category: LogCategory.system,
      );

      final requestBody = {
        'ticket': {
          'subject': sanitizedSubject,
          'comment': {'body': sanitizedDescription},
          'requester': buildRequester(
            name: requesterName,
            email: requesterEmail,
            fallbackName: fallbackName,
            fallbackEmail: fallbackEmail,
            userNpub: userNpub,
          ),
          if (tags != null && tags.isNotEmpty) 'tags': tags,
          // Best-effort idempotency handle for retried report tickets (#8053).
          // Zendesk does not upsert on external_id, so this does not prevent a
          // duplicate on a lost-ACK retry; it lets moderation tooling merge the
          // rare duplicate by report id.
          'external_id': ?externalId,
        },
      };

      // Use /api/v2/tickets (agent API) instead of /api/v2/requests (end-user API)
      // to avoid Zendesk's anonymous request email verification (Mar 2026 rollout)
      const apiUrl = '${ZendeskConfig.zendeskUrl}/api/v2/tickets.json';

      // Create Basic Auth header: email/token:api_token
      const credentials =
          '${ZendeskConfig.apiEmail}/token:${ZendeskConfig.apiToken}';
      final encodedCredentials = base64Encode(utf8.encode(credentials));

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Basic $encodedCredentials',
        },
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        final ticketId = responseData['ticket']?['id'];
        Log.info(
          '✅ Zendesk ticket created via API: #$ticketId - $sanitizedSubject',
          category: LogCategory.system,
        );
        return true;
      } else {
        Log.error(
          'Zendesk API error: ${response.statusCode} - ${response.body}',
          category: LogCategory.system,
        );
        crashlytics.log(
          'Zendesk REST API error ${response.statusCode}: $sanitizedSubject',
        );
        unawaited(
          crashlytics.recordError(
            Exception('Zendesk REST API HTTP error'),
            StackTrace.current,
            reason: 'zendesk_rest_api_http_error',
          ),
        );
        return false;
      }
    } catch (e, stackTrace) {
      Log.error(
        'Exception creating Zendesk ticket via API: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      crashlytics.log(
        'Zendesk REST API exception for ticket: $sanitizedSubject',
      );
      unawaited(
        crashlytics.recordError(
          e,
          stackTrace,
          reason: 'zendesk_rest_api_exception',
        ),
      );
      return false;
    }
  }

  /// Create a ticket via REST API with form ID and custom fields.
  static Future<bool> createTicketWithFormViaApi({
    required String subject,
    required String description,
    required List<String> tags,
    required List<Map<String, dynamic>> customFields,
    required int ticketFormId,
    required String label,
    required CrashReporter crashlytics,
    String? fallbackName,
    String? fallbackEmail,
    String? userNpub,
  }) async {
    if (!ZendeskConfig.isRestApiConfigured) {
      Log.error(
        '❌ Zendesk REST API not configured - ZENDESK_API_TOKEN not set',
        category: LogCategory.system,
      );
      return false;
    }

    final sanitizedSubject = sanitizeDiagnosticText(subject);
    final sanitizedDescription = sanitizeDiagnosticText(description);
    final sanitizedCustomFields = sanitizeCustomFields(customFields) ?? [];
    try {
      final requestBody = {
        'ticket': {
          'subject': sanitizedSubject,
          'comment': {'body': sanitizedDescription},
          'requester': buildRequester(
            fallbackName: fallbackName,
            fallbackEmail: fallbackEmail,
            userNpub: userNpub,
          ),
          'ticket_form_id': ticketFormId,
          'tags': tags,
          'custom_fields': sanitizedCustomFields,
        },
      };

      const apiUrl = '${ZendeskConfig.zendeskUrl}/api/v2/tickets.json';
      const credentials =
          '${ZendeskConfig.apiEmail}/token:${ZendeskConfig.apiToken}';
      final encodedCredentials = base64Encode(utf8.encode(credentials));

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Basic $encodedCredentials',
        },
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        final ticketId = responseData['ticket']?['id'];
        Log.info(
          '✅ Zendesk $label created via API: #$ticketId',
          category: LogCategory.system,
        );
        return true;
      } else {
        Log.error(
          'Zendesk API error: ${response.statusCode} - ${response.body}',
          category: LogCategory.system,
        );
        crashlytics.log(
          'Zendesk form API error ${response.statusCode}: $label',
        );
        unawaited(
          crashlytics.recordError(
            Exception('Zendesk form API HTTP error'),
            StackTrace.current,
            reason: 'zendesk_form_api_http_error',
          ),
        );
        return false;
      }
    } catch (e, stackTrace) {
      Log.error(
        'Exception creating Zendesk $label via API: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      crashlytics.log('Zendesk form API exception for: $label');
      unawaited(
        crashlytics.recordError(
          e,
          stackTrace,
          reason: 'zendesk_form_api_exception',
        ),
      );
      return false;
    }
  }

  /// Build sanitized bug-report description, tags, and custom fields.
  static ZendeskStructuredTicketPayload buildBugReportPayload({
    required String subject,
    required String description,
    required String reportId,
    required String appVersion,
    required Map<String, dynamic> deviceInfo,
    String? stepsToReproduce,
    String? expectedBehavior,
    String? currentScreen,
    List<String>? recentScreens,
    String? userPubkey,
    String? fallbackUserNpub,
    Map<String, int>? errorCounts,
    String? logsSummary,
  }) {
    final platform =
        deviceInfo['platform']?.toString().toLowerCase() ?? 'unknown';
    final osVersion =
        deviceInfo['version']?.toString() ??
        deviceInfo['systemVersion']?.toString() ??
        'unknown';
    final buildNumber = appVersion.contains('+')
        ? appVersion.split('+').last
        : appVersion;

    // Lead with subject so Zendesk SDK ticket list preview is recognizable
    // (SDK shows first line of description body, not the subject field).
    final effectiveSubject = subject.isNotEmpty
        ? subject
        : 'Bug Report: $reportId';
    // Every contributed value is sanitized here, before assembly, rather than
    // once over the finished description. Redaction consumes a bounded run of
    // text around what it matches, so sanitizing the assembled blob lets an
    // unbalanced `{` in one typed field erase the fields printed after it -
    // device info, pubkey, logs - and the ticket arrives empty with nothing
    // saying why. Per-field keeps that blast radius inside the field that
    // caused it. `createTicket` sanitizes the assembled result again as
    // defense in depth; the pass is idempotent.
    final buffer = StringBuffer();
    buffer.writeln(sanitizeDiagnosticText(effectiveSubject));
    buffer.writeln();
    buffer.writeln(sanitizeDiagnosticText(description));
    buffer.writeln();
    buffer.writeln('App Version: ${sanitizeDiagnosticText(appVersion)}');
    buffer.writeln();
    if (stepsToReproduce != null && stepsToReproduce.isNotEmpty) {
      buffer.writeln('### Steps to Reproduce');
      buffer.writeln(sanitizeDiagnosticText(stepsToReproduce));
      buffer.writeln();
    }
    if (expectedBehavior != null && expectedBehavior.isNotEmpty) {
      buffer.writeln('### Expected Behavior');
      buffer.writeln(sanitizeDiagnosticText(expectedBehavior));
      buffer.writeln();
    }
    buffer.writeln('### Device Information');
    deviceInfo.forEach((key, value) {
      // The composed line, not the value alone: the rules match a credential
      // *key* next to its value, so sanitizing `$value` by itself hands them a
      // bare string with no key attached and `sessionKey: <secret>` survives.
      // One line is still a tight enough unit to bound the blast radius.
      buffer.writeln(sanitizeDiagnosticText('- **$key:** $value'));
    });
    if (currentScreen != null) {
      buffer.writeln();
      buffer.writeln(
        '**Current Screen:** ${sanitizeDiagnosticText(currentScreen)}',
      );
    }
    if (recentScreens != null && recentScreens.isNotEmpty) {
      final sanitizedScreens = recentScreens
          .take(5)
          .map(sanitizeDiagnosticText);
      buffer.writeln(
        '**Recent Screens:** ${sanitizedScreens.join(' → ')}',
      );
    }
    final effectivePubkey = userPubkey ?? fallbackUserNpub;
    if (effectivePubkey != null) {
      buffer.writeln('**User Pubkey:** ${pubkeyForLogs(effectivePubkey)}');
    }
    if (errorCounts != null && errorCounts.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('### Recent Error Summary');
      final sortedErrors = errorCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      for (final entry in sortedErrors.take(10)) {
        buffer.writeln(
          sanitizeDiagnosticText('- ${entry.key}: ${entry.value} occurrences'),
        );
      }
    }
    if (logsSummary != null && logsSummary.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('### Recent Logs (errors/warnings + recent context)');
      buffer.writeln('```');
      buffer.writeln(logsSummary);
      buffer.writeln('```');
    }

    final tags = ['bug_report', 'divine_app', 'mobile', platform];
    final customFields = <Map<String, dynamic>>[
      {'id': 14332953477519, 'value': 'incident'}, // Ticket Type
      {'id': 14884176561807, 'value': platform}, // Platform
      {'id': 14884157556111, 'value': osVersion}, // OS Version
      {'id': 14884184890511, 'value': buildNumber}, // Build Number
    ];
    if (stepsToReproduce != null && stepsToReproduce.isNotEmpty) {
      customFields.add({
        'id': 14677364166031,
        'value': stepsToReproduce,
      }); // Steps to Reproduce
    }
    if (expectedBehavior != null && expectedBehavior.isNotEmpty) {
      customFields.add({
        'id': 14677341431695,
        'value': expectedBehavior,
      }); // Expected Behavior
    }

    return (
      subject: effectiveSubject,
      description: buffer.toString(),
      tags: tags,
      customFields: customFields,
    );
  }

  /// Build sanitized feature-request description, tags, and custom fields.
  static ZendeskStructuredTicketPayload buildFeatureRequestPayload({
    required String subject,
    required String description,
    String? usefulness,
    String? whenToUse,
    String? userPubkey,
    String? fallbackUserNpub,
  }) {
    // Lead with subject so Zendesk SDK ticket list preview is recognizable
    // (SDK shows first line of description body, not the subject field).
    final effectiveSubject = subject.isNotEmpty ? subject : 'Feature Request';
    // Per-field, before assembly, for the same reason as the bug report
    // builder: redaction spans lines, so sanitizing the finished blob lets one
    // typed field erase the ones printed after it.
    final buffer = StringBuffer();
    buffer.writeln(sanitizeDiagnosticText(effectiveSubject));
    buffer.writeln();
    buffer.writeln(sanitizeDiagnosticText(description));
    if (usefulness != null && usefulness.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('### How would this be useful for you?');
      buffer.writeln(sanitizeDiagnosticText(usefulness));
    }
    if (whenToUse != null && whenToUse.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('### When would you use this?');
      // No test distinguishes this call from the whole-ticket pass in
      // `createTicket`, because nothing user-controlled is appended after it -
      // the containment it provides has nothing left to contain. Keep it: it
      // stops being redundant the moment a section is added below.
      buffer.writeln(sanitizeDiagnosticText(whenToUse));
    }
    final effectivePubkey = userPubkey ?? fallbackUserNpub;
    if (effectivePubkey != null) {
      buffer.writeln();
      buffer.writeln('**User Pubkey:** ${pubkeyForLogs(effectivePubkey)}');
    }

    final tags = ['feature_request', 'divine_app', 'mobile'];
    final customFields = <Map<String, dynamic>>[];
    if (usefulness != null && usefulness.isNotEmpty) {
      customFields.add({
        'id': 15081108558863,
        'value': usefulness,
      }); // How would this be useful for you?
    }
    if (whenToUse != null && whenToUse.isNotEmpty) {
      customFields.add({
        'id': 15081142424847,
        'value': whenToUse,
      }); // When would you use this?
    }

    return (
      subject: effectiveSubject,
      description: buffer.toString(),
      tags: tags,
      customFields: customFields,
    );
  }
}
