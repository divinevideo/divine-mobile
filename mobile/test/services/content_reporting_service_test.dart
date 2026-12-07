// ABOUTME: Unit tests for ContentReportingService
// ABOUTME: Tests NIP-56 content reporting including AI-generated content reports

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart'
    show NIP17MessageService, dmRumorBytes, dmSendBatchTagKey, maxDmRumorBytes;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/nip19/nip19.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/content_moderation_types.dart';
import 'package:openvine/services/content_reporting_service.dart';
import 'package:openvine/services/report_retry_service.dart';
import 'package:openvine/services/zendesk_support_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockPendingReportsDao extends Mock implements PendingReportsDao {}

class _MockNostrSigner extends Mock implements NostrSigner {}

class _FakeEvent extends Fake implements Event {}

/// A database error whose text repeats the row it failed to write, as
/// sqlite3's `SqliteException.toString()` does with its bound parameters.
class _PayloadEchoingException implements Exception {
  _PayloadEchoingException(this.report);

  final PendingReport report;

  @override
  String toString() => 'insert failed, parameters: ${report.moderationPayload}';
}

String _validEventId(String hexDigit) => List.filled(64, hexDigit).join();

void main() {
  setUp(() async {
    ZendeskSupportService.resetForTesting();
    await ZendeskSupportService.initialize(
      appId: '',
      clientId: '',
      zendeskUrl: '',
    );
  });
  tearDown(ZendeskSupportService.resetForTesting);

  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(ReportChannel.relay);
    registerFallbackValue(
      PendingReport(
        reportId: 'fallback',
        userPubkey: 'fallback',
        eventJson: '{}',
        zendeskPayload: '{}',
        createdAt: DateTime.utc(2026),
      ),
    );
  });

  // Outside the ContentReportingService group on purpose: these tags are a
  // pure function of the reason and the blob hash, so the test needs none of
  // that group's mocks, keys, or SharedPreferences setup.
  group('ContentReportingService.moderationDmTags', () {
    test('emits the L, l and report_type rows in the frozen order', () {
      // aiGenerated is the reason the whole change exists for: NIP-56
      // collapses it to 'other' while the NIP-32 label stays granular, so a
      // swapped or collapsed value cannot pass this assertion.
      expect(
        ContentReportingService.moderationDmTags(
          reason: ContentFilterReason.aiGenerated,
        ),
        equals([
          ['L', 'social.nos.ontology'],
          ['l', 'NS-aiGenerated', 'social.nos.ontology'],
          ['report_type', 'other'],
        ]),
      );
    });

    test('appends sha256 as the last tag when a blob hash is present', () {
      final tags = ContentReportingService.moderationDmTags(
        reason: ContentFilterReason.spam,
        sha256: 'a' * 64,
      );

      expect(tags, hasLength(4));
      expect(tags.last, equals(['sha256', 'a' * 64]));
    });

    for (final (label, sha256) in [
      ('null', null),
      ('empty', ''),
      ('whitespace only', '   '),
      ('too short', 'a' * 63),
      ('too long', 'a' * 65),
      ('not hex', 'g' * 64),
    ]) {
      test('omits sha256 when the hash is $label', () {
        expect(
          ContentReportingService.moderationDmTags(
            reason: ContentFilterReason.spam,
            sha256: sha256,
          ).where((tag) => tag.first == 'sha256'),
          isEmpty,
          reason:
              'user_reports.sha256 is NOT NULL server-side; a malformed tag '
              'would let a bad report through instead of degrading cleanly to '
              'no report row',
        );
      });
    }

    test('normalizes a valid hash the publishing client wrote oddly', () {
      // VideoEvent.sha256 is the imeta `x` tag verbatim, unvalidated. A padded
      // hash is a real hash that fails the backend's anchored check, silently
      // filing no report at all. Case is canonicalised for the same reason a
      // key should be canonical, not because the backend needs it to be.
      expect(
        ContentReportingService.moderationDmTags(
          reason: ContentFilterReason.spam,
          sha256: '  ${'AB' * 32}  ',
        ).last,
        equals(['sha256', 'ab' * 32]),
      );
    });

    test('falls back to the Blossom URL when the explicit hash is absent', () {
      expect(
        ContentReportingService.moderationDmTags(
          reason: ContentFilterReason.spam,
          videoUrl: 'https://blossom.example/${'b' * 64}.mp4',
        ).last,
        equals(['sha256', 'b' * 64]),
      );
    });

    test('prefers the explicit hash over the Blossom URL fallback', () {
      expect(
        ContentReportingService.moderationDmTags(
          reason: ContentFilterReason.spam,
          sha256: 'a' * 64,
          videoUrl: 'https://blossom.example/${'b' * 64}.mp4',
        ).last,
        equals(['sha256', 'a' * 64]),
      );
    });
  });

  group('ContentReportingService', () {
    late _MockNostrClient mockNostrService;
    late _MockAuthService mockAuthService;
    late ContentReportingService service;
    late SharedPreferences prefs;
    late String testPrivateKey;
    late String testPublicKey;

    Event createTestEvent({
      required String pubkey,
      required int kind,
      required List<List<String>> tags,
      required String content,
    }) {
      final event = Event(
        pubkey,
        kind,
        tags,
        content,
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
      event.id = 'test_event_${DateTime.now().millisecondsSinceEpoch}';
      event.sig = 'test_signature';
      return event;
    }

    setUp(() async {
      // Generate valid keys for testing
      testPrivateKey = generatePrivateKey();
      testPublicKey = getPublicKey(testPrivateKey);

      // Setup SharedPreferences mock
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();

      mockNostrService = _MockNostrClient();
      mockAuthService = _MockAuthService();

      // Setup common mocks
      when(() => mockAuthService.isAuthenticated).thenReturn(true);
      when(() => mockAuthService.currentPublicKeyHex).thenReturn(testPublicKey);
      when(() => mockNostrService.isInitialized).thenReturn(true);

      service = ContentReportingService(
        nostrService: mockNostrService,
        authService: mockAuthService,
        prefs: prefs,
        moderationRelayUrl: 'wss://relay.divine.video',
      );

      await service.initialize();
    });

    test(
      'initialize() sets service ready when Nostr service is ready',
      () async {
        // Service should be initialized (report history starts empty)
        expect(service.reportHistory, isEmpty);
      },
    );

    test(
      'initialize() fails gracefully when Nostr service not ready',
      () async {
        when(() => mockNostrService.isInitialized).thenReturn(false);

        final uninitializedService = ContentReportingService(
          nostrService: mockNostrService,
          authService: mockAuthService,
          prefs: prefs,
          moderationRelayUrl: 'wss://relay.divine.video',
        );

        await uninitializedService.initialize();

        // Should not throw, but won't be fully initialized
        expect(uninitializedService.reportHistory, isEmpty);
      },
    );

    test(
      'reportContent() fails when service not initialized '
      'and Nostr client still unready',
      () async {
        when(() => mockNostrService.isInitialized).thenReturn(false);

        final uninitializedService = ContentReportingService(
          nostrService: mockNostrService,
          authService: mockAuthService,
          prefs: prefs,
          moderationRelayUrl: 'wss://relay.divine.video',
        );

        final result = await uninitializedService.reportContent(
          eventId: 'test_event_id',
          authorPubkey: 'test_author',
          reason: ContentFilterReason.spam,
          details: 'Spam content',
        );

        expect(result.success, isFalse);
        expect(result.error, 'Reporting service not initialized');
      },
    );

    test(
      'reportContent() recovers via late initialization when '
      'Nostr client becomes ready after construction',
      () async {
        when(() => mockNostrService.isInitialized).thenReturn(false);

        final lateInitService = ContentReportingService(
          nostrService: mockNostrService,
          authService: mockAuthService,
          prefs: prefs,
          moderationRelayUrl: 'wss://relay.divine.video',
        );

        await lateInitService.initialize();
        expect(lateInitService.isInitialized, isFalse);

        when(() => mockNostrService.isInitialized).thenReturn(true);

        final reportEvent = createTestEvent(
          pubkey: testPublicKey,
          kind: 1984,
          tags: [
            ['e', _validEventId('a')],
            ['p', 'test_author'],
          ],
          content: 'Spam content',
        );

        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => reportEvent);

        when(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

        final result = await lateInitService.reportContent(
          eventId: _validEventId('a'),
          authorPubkey: 'test_author',
          reason: ContentFilterReason.spam,
          details: 'Spam content',
        );

        expect(result.success, isTrue);
      },
    );

    test(
      'reportContent() succeeds for AI-generated content after initialization',
      () async {
        // Arrange
        final reportEvent = createTestEvent(
          pubkey: testPublicKey,
          kind: 1984,
          tags: [
            ['e', _validEventId('a')],
            ['p', 'suspicious_author'],
          ],
          content: 'Suspected AI-generated content',
        );

        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => reportEvent);

        when(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

        // Act
        final result = await service.reportContent(
          eventId: _validEventId('a'),
          authorPubkey: 'suspicious_author',
          reason: ContentFilterReason.other,
          details: 'Suspected AI-generated content',
        );

        // Assert
        expect(result.success, true);
        expect(result.error, isNull);

        // Verify createAndSignEvent was called with kind 1984 (NIP-56)
        verify(
          () => mockAuthService.createAndSignEvent(
            kind: 1984,
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).called(1);

        // Verify Nostr event was published to moderation relay
        verify(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).called(1);
      },
    );

    test(
      'reportContent() silently refuses a self-report (target == reporter) '
      'without building or publishing any event (#8352)',
      () async {
        // Publishing WOULD succeed here — the point is that the guard refuses
        // before we ever reach signing or the relay.
        final wouldBeEvent = createTestEvent(
          pubkey: testPublicKey,
          kind: 1984,
          tags: const <List<String>>[],
          content: '',
        );
        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => wouldBeEvent);
        when(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((_) async => PublishSuccess(event: wouldBeEvent));

        // Act: target the reporter's own pubkey (== currentPublicKeyHex).
        final result = await service.reportContent(
          eventId: _validEventId('a'),
          authorPubkey: testPublicKey,
          reason: ContentFilterReason.other,
          details: 'accidental self-report',
        );

        // Silent success to the caller, nothing left the device, and neither
        // signing nor publishing was ever attempted.
        expect(result.success, isTrue);
        expect(result.delivery, ReportDelivery.refused);
        verifyNever(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        );
        verifyNever(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        );
      },
    );

    test(
      'reportContent() self-report guard is case-insensitive (#8352)',
      () async {
        // authorPubkey can arrive uppercased (it is copied from Event.pubkey),
        // while currentPublicKeyHex is lowercase. The guard must still catch it.
        final result = await service.reportContent(
          eventId: _validEventId('a'),
          authorPubkey: testPublicKey.toUpperCase(),
          reason: ContentFilterReason.other,
          details: 'accidental self-report, upper-cased target',
        );

        expect(result.success, isTrue);
        expect(result.delivery, ReportDelivery.refused);
        verifyNever(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        );
      },
    );

    test('reportContent() handles all ContentFilterReason types including '
        'aiGenerated', () async {
      // Arrange
      final reportEvent = createTestEvent(
        pubkey: testPublicKey,
        kind: 1984,
        tags: [],
        content: 'Test report',
      );

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      const reasons = ContentFilterReason.values;

      for (final reason in reasons) {
        final result = await service.reportContent(
          eventId: _validEventId(reason.index.toRadixString(16)),
          authorPubkey: 'author_123',
          reason: reason,
          details: 'Test report for ${reason.name}',
        );

        expect(
          result.success,
          true,
          reason: 'Failed for reason: ${reason.name}',
        );
      }

      // Should have called createAndSignEvent once per reason
      verify(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).called(reasons.length);
    });

    test('reportContent() includes NIP-32 l/L tags for each reason', () async {
      const expectedNip32Labels = {
        ContentFilterReason.spam: 'NS-spam',
        ContentFilterReason.harassment: 'NS-harassment',
        ContentFilterReason.impersonation: 'NS-impersonation',
        ContentFilterReason.violence: 'NS-violence',
        ContentFilterReason.sexualContent: 'NS-sexualContent',
        ContentFilterReason.copyright: 'NS-copyright',
        ContentFilterReason.falseInformation: 'NS-falseInformation',
        ContentFilterReason.childSafety: 'NS-childSafety',
        ContentFilterReason.csam: 'NS-csam',
        ContentFilterReason.underageUser: 'NS-underageUser',
        ContentFilterReason.aiGenerated: 'NS-aiGenerated',
        ContentFilterReason.other: 'NS-other',
      };

      final capturedTags = <List<List<String>>>[];

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((invocation) async {
        final tags = invocation.namedArguments[#tags] as List<List<String>>;
        capturedTags.add(tags);
        return createTestEvent(
          pubkey: testPublicKey,
          kind: 1984,
          tags: tags,
          content: 'test',
        );
      });

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer(
        (_) async => PublishSuccess(
          event: createTestEvent(
            pubkey: testPublicKey,
            kind: 1984,
            tags: [],
            content: 'test',
          ),
        ),
      );

      for (final reason in ContentFilterReason.values) {
        final _ = await service.reportContent(
          eventId: _validEventId(reason.index.toRadixString(16)),
          authorPubkey: 'author_${reason.name}',
          reason: reason,
          details: 'Test ${reason.name}',
        );
      }

      expect(
        capturedTags,
        hasLength(ContentFilterReason.values.length),
        reason: 'Should have captured tags for each reason',
      );

      for (var i = 0; i < ContentFilterReason.values.length; i++) {
        final reason = ContentFilterReason.values[i];
        final tags = capturedTags[i];

        final eTags = tags.where((t) => t[0] == 'e').toList();
        expect(eTags, hasLength(1), reason: 'Missing e tag for ${reason.name}');

        final pTags = tags.where((t) => t[0] == 'p').toList();
        expect(pTags, hasLength(1), reason: 'Missing p tag for ${reason.name}');

        final clientTags = tags.where((t) => t[0] == 'client').toList();
        expect(
          clientTags,
          isEmpty,
          reason:
              'Client tag should be injected during signing for ${reason.name}',
        );

        final lNamespaceTags = tags.where((t) => t[0] == 'L').toList();
        expect(
          lNamespaceTags,
          hasLength(1),
          reason: 'Expected exactly one L tag for ${reason.name}',
        );
        expect(lNamespaceTags.single, ['L', 'social.nos.ontology']);

        final lTags = tags.where((t) => t[0] == 'l').toList();
        expect(
          lTags,
          hasLength(1),
          reason: 'Expected exactly one l tag for ${reason.name}',
        );
        expect(lTags.single, [
          'l',
          expectedNip32Labels[reason]!,
          'social.nos.ontology',
        ], reason: 'Missing or incorrect l tag for ${reason.name}');

        // Both report channels must label a reason identically, or the
        // backend resolves one report to two types depending on which
        // channel it ingested first (#6593). Compared against the tags this
        // kind-1984 event actually carried, so it fails if either channel
        // stops sharing the pair.
        expect(
          ContentReportingService.moderationDmTags(
            reason: reason,
          ).take(2).toList(),
          equals([lNamespaceTags.single, lTags.single]),
          reason:
              'Moderation DM and kind-1984 report disagree on the NIP-32 '
              'label for ${reason.name}',
        );
      }
    });

    test('reportContent() specifically tests aiGenerated reason', () async {
      // Arrange
      final reportEvent = createTestEvent(
        pubkey: testPublicKey,
        kind: 1984,
        tags: [
          ['e', 'ai_content'],
          ['p', 'ai_creator'],
        ],
        content: 'Detected AI generation patterns',
      );

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      // Act - This should not throw an exception due to missing switch case
      final result = await service.reportContent(
        eventId: _validEventId('b'),
        authorPubkey: 'ai_creator',
        reason: ContentFilterReason.other,
        details: 'Detected AI generation patterns',
      );

      // Assert
      expect(result.success, true);
      expect(result.error, isNull);
    });

    test('keeps only the redacted copy in local history', () async {
      // Nothing reads this history today, which is exactly why the raw copy
      // should not sit there waiting for the first feature that surfaces,
      // exports or replays it.
      final reportEvent = createTestEvent(
        pubkey: testPublicKey,
        kind: 1984,
        tags: [
          ['e', _validEventId('e')],
          ['p', 'reported_author'],
        ],
        content: 'spam',
      );
      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);
      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      final _ = await service.reportContent(
        eventId: _validEventId('e'),
        authorPubkey: 'reported_author',
        reason: ContentFilterReason.other,
        details: 'they posted my password: hunter2',
        additionalContext: 'and my api_key=SECRETKEY123',
      );

      final stored = service.reportHistory.last;
      expect(stored.details, contains('[REDACTED]'));
      expect(stored.details, isNot(contains('hunter2')));
      expect(stored.additionalContext, isNot(contains('SECRETKEY123')));
    });

    test('never publishes a credential in the kind 1984 event', () async {
      // The NIP-56 event goes to public relays: world-readable, permanent and
      // unretractable, so it is a worse destination for a pasted secret than
      // the Zendesk ticket. Both the content body and the `alt` tag carry
      // user-typed text.
      String? capturedContent;
      List<List<String>>? capturedTags;

      final reportEvent = createTestEvent(
        pubkey: testPublicKey,
        kind: 1984,
        tags: [
          ['e', _validEventId('d')],
          ['p', 'reported_author'],
        ],
        content: 'spam',
      );
      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((invocation) async {
        capturedContent =
            invocation.namedArguments[const Symbol('content')] as String?;
        capturedTags =
            invocation.namedArguments[const Symbol('tags')]
                as List<List<String>>?;
        return reportEvent;
      });
      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      final _ = await service.reportContent(
        eventId: _validEventId('d'),
        authorPubkey: 'reported_author',
        reason: ContentFilterReason.other,
        details: 'they posted my password: hunter2 and my token: abc123',
        additionalContext: 'also my api_key=SECRETKEY123',
      );

      expect(capturedContent, contains('[REDACTED]'));
      expect(capturedContent, isNot(contains('hunter2')));
      expect(capturedContent, isNot(contains('abc123')));
      expect(capturedContent, isNot(contains('SECRETKEY123')));
      // Redacting is not the same as deleting. Without these, dropping the
      // reporter's context entirely would satisfy the assertions above and
      // moderation would silently lose what the report was about.
      expect(capturedContent, contains('they posted my'));
      expect(capturedContent, contains('also my'));
      final altTag = capturedTags!.firstWhere((tag) => tag.first == 'alt');
      expect(altTag.last, contains('also my'));
      expect(altTag.last, contains('[REDACTED]'));
    });

    test(
      'a stray brace in details cannot erase the reporter context',
      () async {
        // Redaction spans lines, so sanitizing only the assembled ticket let a
        // credential key with an unclosed brace in `details` consume the
        // additional-context section printed after it. A moderation ticket that
        // silently loses the reporter's context is the same failure as a bug
        // report that arrives empty.
        const zendeskChannel = MethodChannel('com.openvine/zendesk_support');
        String? capturedDescription;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(zendeskChannel, (MethodCall call) async {
              if (call.method == 'initialize') return true;
              if (call.method == 'createTicket') {
                capturedDescription = call.arguments['description'] as String?;
                return true;
              }
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(zendeskChannel, null);
        });

        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );

        final reportEvent = createTestEvent(
          pubkey: testPublicKey,
          kind: 1984,
          tags: [
            ['e', _validEventId('c')],
            ['p', 'reported_author'],
          ],
          content: 'spam',
        );
        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => reportEvent);
        when(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

        final _ = await service.reportContent(
          eventId: _validEventId('c'),
          authorPubkey: 'reported_author',
          reason: ContentFilterReason.other,
          details: 'they posted my password: {and then more',
          // A closing brace downstream is what an unclosed one reaches for.
          additionalContext: 'this happened in a reply {twice}',
        );

        final description = capturedDescription!;

        expect(description, contains('[REDACTED]'));
        expect(description, contains('this happened in a reply'));
      },
    );

    test('reportContent() handles broadcast failures gracefully', () async {
      // Arrange
      final reportEvent = createTestEvent(
        pubkey: testPublicKey,
        kind: 1984,
        tags: [],
        content: 'Spam content',
      );

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      // Mock failed publish - returns null on failure
      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => const PublishFailed());

      // Act
      final result = await service.reportContent(
        eventId: _validEventId('1'),
        authorPubkey: 'author_456',
        reason: ContentFilterReason.spam,
        details: 'Spam content',
      );

      // Assert - Service is resilient: saves report locally even if broadcast
      // fails
      expect(result.success, true);
      expect(result.error, isNull);
      expect(result.reportId, isNotNull);
      // #6387: but resilient is not the same as delivered. Zendesk is not
      // initialized under test, so with the relay refusing too, nothing
      // left the device and the UI must not claim otherwise.
      expect(result.delivery, ReportDelivery.localOnly);

      // Verify report was saved to local history
      expect(service.reportHistory, isNotEmpty);
    });

    test('reportContent() saves report locally when PublishNoRelays', () async {
      // Arrange
      final reportEvent = createTestEvent(
        pubkey: testPublicKey,
        kind: 1984,
        tags: [],
        content: 'Spam content',
      );

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => const PublishNoRelays());

      // Act
      final result = await service.reportContent(
        eventId: _validEventId('2'),
        authorPubkey: 'author_456',
        reason: ContentFilterReason.spam,
        details: 'Spam content',
      );

      // Assert — report is still saved locally regardless of relay state
      expect(result.success, isTrue);
      expect(result.error, isNull);
      expect(service.reportHistory, isNotEmpty);
      // #6387: with no relay connected and Zendesk uninitialized, the
      // report is a local dead letter — nothing replays reportHistory.
      expect(result.delivery, ReportDelivery.localOnly);
    });

    test('reportContent() reports delivery when the relay accepts', () async {
      final reportEvent = createTestEvent(
        pubkey: testPublicKey,
        kind: 1984,
        tags: [],
        content: 'Spam content',
      );

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      final result = await service.reportContent(
        eventId: _validEventId('3'),
        authorPubkey: 'author_456',
        reason: ContentFilterReason.spam,
        details: 'Spam content',
      );

      // The relay leg alone is enough — Zendesk is uninitialized under
      // test, so this also pins that delivery is a disjunction, not a
      // conjunction, of the two channels.
      expect(result.success, isTrue);
      expect(result.delivery, ReportDelivery.reached);
    });

    test('reportContent() stores report in history on success', () async {
      // Arrange
      final reportEvent = createTestEvent(
        pubkey: testPublicKey,
        kind: 1984,
        tags: [],
        content: 'AI detection',
      );

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      // Act
      final _ = await service.reportContent(
        eventId: _validEventId('3'),
        authorPubkey: 'bad_actor',
        reason: ContentFilterReason.other,
        details: 'AI detection',
      );

      // Assert
      expect(service.reportHistory, isNotEmpty);
      expect(service.reportHistory.first.reason, ContentFilterReason.other);
    });

    test('reportContent() fails when not authenticated', () async {
      // Arrange
      when(() => mockAuthService.isAuthenticated).thenReturn(false);

      // Act
      final result = await service.reportContent(
        eventId: 'test_event',
        authorPubkey: 'test_author',
        reason: ContentFilterReason.spam,
        details: 'Test',
      );

      // Assert
      expect(result.success, false);
      expect(result.error, contains('Not authenticated'));

      // Verify createAndSignEvent was NOT called
      verifyNever(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      );
    });

    test(
      'reportContent() fails when createAndSignEvent returns null',
      () async {
        // Arrange
        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => null);

        // Act
        final result = await service.reportContent(
          eventId: 'test_event',
          authorPubkey: 'test_author',
          reason: ContentFilterReason.spam,
          details: 'Test',
        );

        // Assert
        expect(result.success, false);
        expect(result.error, contains('Failed to create report event'));

        // Verify publishEvent was NOT called
        verifyNever(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        );
      },
    );

    test(
      'a private report without a durable queue still never signs or '
      'publishes a kind-1984 event (#7340)',
      () async {
        final result = await service.reportContent(
          eventId: _validEventId('a'),
          authorPubkey: _validEventId('c'),
          reason: ContentFilterReason.harassment,
          details: 'reporter note',
          publishToRelays: false,
        );

        // A private report has no event or ticket, and without a queue its
        // DM is never sent, so nothing left the device.
        expect(result.delivery, ReportDelivery.localOnly);
        verifyNever(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        );
        verifyNever(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        );
      },
    );
  });

  group('NIP-56 tag compliance', () {
    late _MockNostrClient mockNostrService;
    late _MockAuthService mockAuthService;
    late ContentReportingService service;
    late String testPublicKey;

    setUp(() async {
      final testPrivateKey = generatePrivateKey();
      testPublicKey = getPublicKey(testPrivateKey);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      mockNostrService = _MockNostrClient();
      mockAuthService = _MockAuthService();

      when(() => mockAuthService.isAuthenticated).thenReturn(true);
      when(() => mockAuthService.currentPublicKeyHex).thenReturn(testPublicKey);
      when(() => mockNostrService.isInitialized).thenReturn(true);

      service = ContentReportingService(
        nostrService: mockNostrService,
        authService: mockAuthService,
        prefs: prefs,
        moderationRelayUrl: 'wss://relay.divine.video',
      );
      await service.initialize();
    });

    test('uses EventKind.report (1984) as kind', () async {
      final reportEvent = Event(
        testPublicKey,
        EventKind.report,
        [],
        'test',
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
      reportEvent.id = 'test_id';
      reportEvent.sig = 'test_sig';

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      final _ = await service.reportContent(
        eventId: _validEventId('4'),
        authorPubkey: 'author_1',
        reason: ContentFilterReason.spam,
        details: 'test',
      );

      verify(
        () => mockAuthService.createAndSignEvent(
          kind: EventKind.report,
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).called(1);

      verify(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: ['wss://relay.divine.video'],
        ),
      ).called(1);
    });

    test('publishes report to the configured moderation relay', () async {
      const customRelay = 'wss://relay.staging.divine.video';
      SharedPreferences.setMockInitialValues({});
      final testPrefs = await SharedPreferences.getInstance();
      final stagingService = ContentReportingService(
        nostrService: mockNostrService,
        authService: mockAuthService,
        prefs: testPrefs,
        moderationRelayUrl: customRelay,
      );
      await stagingService.initialize();

      final reportEvent = Event(
        testPublicKey,
        EventKind.report,
        [],
        'test',
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
      reportEvent.id = 'test_id';
      reportEvent.sig = 'test_sig';

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      final _ = await stagingService.reportContent(
        eventId: _validEventId('5'),
        authorPubkey: 'author_relay',
        reason: ContentFilterReason.other,
        details: 'relay routing test',
      );

      verify(
        () => mockNostrService.publishEvent(any(), targetRelays: [customRelay]),
      ).called(1);
    });

    test(
      'publishes report to moderation and source relays when provided',
      () async {
        const sourceRelay = 'wss://relay.staging.dvines.org';
        final reportEvent = Event(
          testPublicKey,
          EventKind.report,
          [],
          'test',
          createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        );
        reportEvent.id = 'test_id';
        reportEvent.sig = 'test_sig';

        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => reportEvent);

        when(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

        final _ = await service.reportContent(
          eventId: _validEventId('5'),
          authorPubkey: 'author_source_relay',
          reason: ContentFilterReason.other,
          details: 'source relay routing test',
          sourceRelay: '  $sourceRelay  ',
        );

        verify(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: ['wss://relay.divine.video', sourceRelay],
          ),
        ).called(1);
      },
    );

    test('dedupes source relay when it matches configured relay', () async {
      const sourceRelay = 'wss://relay.divine.video';
      final reportEvent = Event(
        testPublicKey,
        EventKind.report,
        [],
        'test',
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
      reportEvent.id = 'test_id';
      reportEvent.sig = 'test_sig';

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      final _ = await service.reportContent(
        eventId: _validEventId('6'),
        authorPubkey: 'author_source_relay',
        reason: ContentFilterReason.other,
        details: 'source relay dedupe test',
        sourceRelay: sourceRelay,
      );

      verify(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: ['wss://relay.divine.video'],
        ),
      ).called(1);
    });

    test('author supplied relay cannot remove moderation relay', () async {
      const unmonitoredRelay = 'wss://unmonitored.relay.example';
      final reportEvent = Event(
        testPublicKey,
        EventKind.report,
        [],
        'test',
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
      reportEvent.id = 'test_id';
      reportEvent.sig = 'test_sig';

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      final _ = await service.reportContent(
        eventId: _validEventId('7'),
        authorPubkey: 'author_relay_hint',
        reason: ContentFilterReason.other,
        details: 'author relay hint routing test',
        sourceRelay: unmonitoredRelay,
      );

      verify(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: ['wss://relay.divine.video', unmonitoredRelay],
        ),
      ).called(1);
    });

    test('falls back to configured relay for invalid source relay', () async {
      final reportEvent = Event(
        testPublicKey,
        EventKind.report,
        [],
        'test',
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
      reportEvent.id = 'test_id';
      reportEvent.sig = 'test_sig';

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      final _ = await service.reportContent(
        eventId: _validEventId('6'),
        authorPubkey: 'author_invalid_relay',
        reason: ContentFilterReason.other,
        details: 'invalid relay routing test',
        sourceRelay: 'https://relay.staging.dvines.org',
      );

      verify(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: ['wss://relay.divine.video'],
        ),
      ).called(1);
    });

    test('falls back to configured relay for plaintext source relay', () async {
      final reportEvent = Event(
        testPublicKey,
        EventKind.report,
        [],
        'test',
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
      reportEvent.id = 'test_id';
      reportEvent.sig = 'test_sig';

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      final _ = await service.reportContent(
        eventId: _validEventId('8'),
        authorPubkey: 'author_plaintext_relay',
        reason: ContentFilterReason.other,
        details: 'plaintext relay routing test',
        sourceRelay: 'ws://relay.staging.dvines.org',
      );

      verify(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: ['wss://relay.divine.video'],
        ),
      ).called(1);
    });

    test('places NIP-56 report type as 3rd element of e and p tags', () async {
      List<List<String>>? capturedTags;

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((invocation) async {
        capturedTags = invocation.namedArguments[#tags] as List<List<String>>?;
        final event = Event(
          testPublicKey,
          EventKind.report,
          capturedTags ?? [],
          'test',
          createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        );
        event.id = 'test_id';
        event.sig = 'test_sig';
        return event;
      });

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer(
        (_) async => PublishSuccess(
          event: Event(
            testPublicKey,
            EventKind.report,
            [],
            '',
            createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          ),
        ),
      );

      const validSpamEventId =
          '6666666666666666666666666666666666666666666666666666666666666666';
      final _ = await service.reportContent(
        eventId: validSpamEventId,
        authorPubkey: 'author_spam',
        reason: ContentFilterReason.spam,
        details: 'Spam content',
      );

      expect(capturedTags, isNotNull);

      // Find e and p tags
      final eTag = capturedTags!.firstWhere((t) => t[0] == 'e');
      final pTag = capturedTags!.firstWhere((t) => t[0] == 'p');

      // NIP-56: report type is the 3rd element
      expect(eTag, hasLength(3));
      expect(eTag[1], equals(validSpamEventId));
      expect(eTag[2], equals('spam'));

      expect(pTag, hasLength(3));
      expect(pTag[1], equals('author_spam'));
      expect(pTag[2], equals('spam'));

      // No separate ['report', ...] tag should exist
      final reportTags = capturedTags!.where((t) => t[0] == 'report');
      expect(reportTags, isEmpty);
    });

    test('names a reported list by its coordinate in an a tag', () async {
      List<List<String>>? capturedTags;
      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((invocation) async {
        capturedTags = invocation.namedArguments[#tags] as List<List<String>>?;
        final event = Event(
          testPublicKey,
          EventKind.report,
          capturedTags ?? [],
          'test',
          createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        );
        event.id = 'test_id';
        event.sig = 'test_sig';
        return event;
      });
      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer(
        (_) async => PublishSuccess(
          event: Event(
            testPublicKey,
            EventKind.report,
            [],
            '',
            createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          ),
        ),
      );
      // Full-length hex, never truncated.
      final listEventId = _validEventId('7');
      final listAuthor = 'b' * 64;
      final coordinate = '30005:$listAuthor:faves';

      final _ = await service.reportContent(
        eventId: listEventId,
        authorPubkey: listAuthor,
        reason: ContentFilterReason.harassment,
        details: 'Targets someone',
        addressableCoordinate: coordinate,
      );

      expect(capturedTags, contains(equals(['a', coordinate])));
      // The NIP-56 targets stay: the list's current event and its author.
      expect(capturedTags, contains(equals(['e', listEventId, 'profanity'])));
      expect(capturedTags, contains(equals(['p', listAuthor, 'profanity'])));
    });

    test('reportUser() reports impersonation without e tags', () async {
      const reportedPubkey =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      List<List<String>>? capturedTags;

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((invocation) async {
        capturedTags = invocation.namedArguments[#tags] as List<List<String>>?;
        final event = Event(
          testPublicKey,
          EventKind.report,
          capturedTags ?? [],
          'test',
          createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        );
        event.id = 'test_id';
        event.sig = 'test_sig';
        return event;
      });

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer(
        (_) async => PublishSuccess(
          event: Event(
            testPublicKey,
            EventKind.report,
            [],
            '',
            createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          ),
        ),
      );

      final _ = await service.reportUser(
        userPubkey: reportedPubkey,
        reason: ContentFilterReason.impersonation,
        details: 'pretending to be someone else',
      );

      expect(capturedTags, isNotNull);
      expect(capturedTags!.where((t) => t[0] == 'e'), isEmpty);

      final pTag = capturedTags!.singleWhere((t) => t[0] == 'p');
      expect(pTag, ['p', reportedPubkey, 'impersonation']);

      expect(
        capturedTags,
        contains(equals(['l', 'NS-impersonation', 'social.nos.ontology'])),
      );

      expect(service.reportHistory.single.eventId, 'user_$reportedPubkey');
    });

    test('reportUser() emits e tags only for valid related event ids', () async {
      const reportedPubkey =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
      const validEventId1 =
          '1111111111111111111111111111111111111111111111111111111111111111';
      const validEventId2 =
          'abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcd';
      const invalidSyntheticUserTarget =
          'user_bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
      List<List<String>>? capturedTags;

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((invocation) async {
        capturedTags = invocation.namedArguments[#tags] as List<List<String>>?;
        final event = Event(
          testPublicKey,
          EventKind.report,
          capturedTags ?? [],
          'test',
          createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        );
        event.id = 'test_id';
        event.sig = 'test_sig';
        return event;
      });

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer(
        (_) async => PublishSuccess(
          event: Event(
            testPublicKey,
            EventKind.report,
            [],
            '',
            createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          ),
        ),
      );

      final _ = await service.reportUser(
        userPubkey: reportedPubkey,
        reason: ContentFilterReason.spam,
        details: 'Spam reports from this user',
        relatedEventIds: [
          invalidSyntheticUserTarget,
          validEventId1,
          'not-an-event-id',
          validEventId2,
        ],
      );

      expect(capturedTags, isNotNull);
      final eTags = capturedTags!.where((t) => t[0] == 'e').toList();
      expect(eTags, [
        ['e', validEventId1, 'spam'],
        ['e', validEventId2, 'spam'],
      ]);

      final pTag = capturedTags!.singleWhere((t) => t[0] == 'p');
      expect(pTag, ['p', reportedPubkey, 'spam']);
    });

    test(
      'reportContent() omits invalid event ids from emitted e tags',
      () async {
        List<List<String>>? capturedTags;

        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((invocation) async {
          capturedTags =
              invocation.namedArguments[#tags] as List<List<String>>?;
          final event = Event(
            testPublicKey,
            EventKind.report,
            capturedTags ?? [],
            'test',
            createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          );
          event.id = 'test_id';
          event.sig = 'test_sig';
          return event;
        });

        when(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer(
          (_) async => PublishSuccess(
            event: Event(
              testPublicKey,
              EventKind.report,
              [],
              '',
              createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            ),
          ),
        );

        final _ = await service.reportContent(
          eventId: 'user_not_a_real_event_id',
          authorPubkey: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
          reason: ContentFilterReason.other,
          details: 'User-only report preserved for local history',
        );

        expect(capturedTags, isNotNull);
        // This locks in the follow-up hardening: reportContent() itself now
        // refuses to publish invalid e tags even if a caller passes one in.
        expect(capturedTags!.where((t) => t[0] == 'e'), isEmpty);

        final pTag = capturedTags!.singleWhere((t) => t[0] == 'p');
        expect(pTag, [
          'p',
          'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
          'other',
        ]);
      },
    );

    test('maps ContentFilterReason to NIP-56 standard types', () async {
      final expectedMappings = {
        ContentFilterReason.spam: 'spam',
        ContentFilterReason.harassment: 'profanity',
        ContentFilterReason.impersonation: 'impersonation',
        ContentFilterReason.violence: 'illegal',
        ContentFilterReason.sexualContent: 'nudity',
        ContentFilterReason.copyright: 'illegal',
        ContentFilterReason.falseInformation: 'other',
        ContentFilterReason.childSafety: 'other',
        ContentFilterReason.csam: 'illegal',
        ContentFilterReason.underageUser: 'other',
        ContentFilterReason.aiGenerated: 'other',
        ContentFilterReason.other: 'other',
      };

      for (final entry in expectedMappings.entries) {
        List<List<String>>? capturedTags;

        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((invocation) async {
          capturedTags =
              invocation.namedArguments[#tags] as List<List<String>>?;
          final event = Event(
            testPublicKey,
            EventKind.report,
            capturedTags ?? [],
            'test',
            createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          );
          event.id = 'id_${entry.key.name}';
          event.sig = 'sig';
          return event;
        });

        when(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer(
          (_) async => PublishSuccess(
            event: Event(
              testPublicKey,
              EventKind.report,
              [],
              '',
              createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            ),
          ),
        );

        final _ = await service.reportContent(
          eventId: _validEventId(entry.key.index.toRadixString(16)),
          authorPubkey: 'author_${entry.key.name}',
          reason: entry.key,
          details: 'Test ${entry.key.name}',
        );

        final eTag = capturedTags!.firstWhere((t) => t[0] == 'e');
        expect(
          eTag[2],
          equals(entry.value),
          reason:
              '${entry.key.name} should map to NIP-56 type "${entry.value}"',
        );
      }
    });
  });

  group('ContentReportingService Provider Integration', () {
    test('provider pattern calls initialize() on service creation', () async {
      // This test validates that the provider pattern we fixed actually works
      // The fix was adding: await service.initialize(); in the provider

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final mockNostrService = _MockNostrClient();
      final mockAuthService = _MockAuthService();

      // Generate valid keys
      final testPrivateKey = generatePrivateKey();
      final testPublicKey = getPublicKey(testPrivateKey);

      when(() => mockNostrService.isInitialized).thenReturn(true);
      when(() => mockAuthService.isAuthenticated).thenReturn(true);
      when(() => mockAuthService.currentPublicKeyHex).thenReturn(testPublicKey);

      // Simulate what the provider does
      final service = ContentReportingService(
        nostrService: mockNostrService,
        authService: mockAuthService,
        prefs: prefs,
        moderationRelayUrl: 'wss://relay.divine.video',
      );
      await service.initialize(); // This is what the provider now does

      // Setup mocks for reportContent
      final reportEvent = Event(
        testPublicKey,
        1984,
        [],
        'test',
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
      reportEvent.id = 'test_id';
      reportEvent.sig = 'test_sig';

      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);

      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      // Now reportContent should work
      final result = await service.reportContent(
        eventId: 'test',
        authorPubkey: 'test',
        reason: ContentFilterReason.other,
        details: 'test',
      );

      expect(result.success, true);
    });
  });

  group('ContentReportingService durable queue (#8053)', () {
    late _MockNostrClient mockNostrService;
    late _MockAuthService mockAuthService;
    late SharedPreferences prefs;
    late AppDatabase database;
    late PendingReportsDao dao;
    late String tempDbPath;
    late ContentReportingService service;
    late String testPublicKey;

    Event signedEvent(String id) {
      final event = Event(
        testPublicKey,
        1984,
        [
          ['e', _validEventId('a')],
          ['p', _validEventId('b')],
        ],
        'report content',
        createdAt: 1700000000,
      )..sig = 'sig';
      event.id = id;
      return event;
    }

    setUp(() async {
      testPublicKey = getPublicKey(generatePrivateKey());
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();

      final tempDir = Directory.systemTemp.createTempSync('crs_queue_test_');
      tempDbPath = '${tempDir.path}/test.db';
      database = AppDatabase.test(NativeDatabase(File(tempDbPath)));
      dao = database.pendingReportsDao;

      mockNostrService = _MockNostrClient();
      mockAuthService = _MockAuthService();
      when(() => mockAuthService.isAuthenticated).thenReturn(true);
      when(() => mockAuthService.currentPublicKeyHex).thenReturn(testPublicKey);
      when(() => mockNostrService.isInitialized).thenReturn(true);

      service = ContentReportingService(
        nostrService: mockNostrService,
        authService: mockAuthService,
        prefs: prefs,
        moderationRelayUrl: 'wss://relay.divine.video',
        pendingReportsDao: dao,
      );
      await service.initialize();
    });

    tearDown(() async {
      await database.close();
      final file = File(tempDbPath);
      if (file.existsSync()) file.deleteSync();
      final dir = Directory(tempDbPath).parent;
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    test('accepts an offline report before asking a remote signer', () async {
      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => null);
      final result = await service.reportContent(
        eventId: _validEventId('a'),
        authorPubkey: _validEventId('b'),
        reason: ContentFilterReason.spam,
        details: 'Report saved offline',
      );
      expect(result.isSilentSuccess, isTrue);
      expect(await dao.getById(result.reportId!), isNotNull);
      verifyNever(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      );
    });

    test('enqueues a row and, on a relay success with Zendesk unavailable, '
        'keeps it with relay done and zendesk queued', () async {
      final reportEvent = signedEvent('a' * 64);
      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((_) async => reportEvent);
      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      final result = await service.reportContent(
        eventId: _validEventId('a'),
        authorPubkey: _validEventId('c'),
        reason: ContentFilterReason.spam,
        details: 'spam',
      );

      // Optimistic: the report is reported reached as soon as it is durably
      // queued, before the channels are driven.
      expect(result.delivery, ReportDelivery.queued);

      // The channels are driven unawaited in the background; let that run.
      await ReportRetryService(
        driver: service,
        pendingReportsDao: dao,
        userPubkey: testPublicKey,
        appForegroundStream: const Stream.empty(),
      ).sweep();

      // Zendesk is not configured under test, so its leg stays queued for the
      // background sweep while the relay leg is retired.
      final row = await dao.getById(result.reportId!);
      expect(row, isNotNull);
      expect(row!.relayStatus, PendingReportChannelStatus.done);
      expect(row.zendeskStatus, PendingReportChannelStatus.pending);
      expect(row.zendeskAttempts, 1);
      expect(row.eventJson, contains('"id":"${'a' * 64}"'));
    });

    test('a relay failure leaves the relay channel queued for retry', () async {
      final reportEvent = signedEvent('d' * 64);
      when(
        () => mockAuthService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((_) async => reportEvent);
      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => const PublishNoRelays());

      final result = await service.reportContent(
        eventId: _validEventId('a'),
        authorPubkey: _validEventId('c'),
        reason: ContentFilterReason.spam,
        details: 'spam',
      );

      // The background drive runs unawaited; let it attempt and fail.
      await ReportRetryService(
        driver: service,
        pendingReportsDao: dao,
        userPubkey: testPublicKey,
        appForegroundStream: const Stream.empty(),
      ).sweep();

      final row = await dao.getById(result.reportId!);
      expect(row!.relayStatus, PendingReportChannelStatus.pending);
      expect(row.relayAttempts, 1);
    });

    test('deliverReportChannel republishes the stored relay event', () async {
      final reportEvent = signedEvent('e' * 64);
      when(
        () => mockNostrService.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => PublishSuccess(event: reportEvent));

      final row = PendingReport(
        reportId: 'report_x',
        userPubkey: testPublicKey,
        eventJson:
            '{"id":"${'e' * 64}","pubkey":"$testPublicKey",'
            '"created_at":1700000000,"kind":1984,"tags":[],'
            '"content":"c","sig":"s"}',
        targetRelays: '["wss://relay.divine.video"]',
        zendeskPayload: '{}',
        createdAt: DateTime.utc(2026),
      );

      await dao.enqueue(row);
      final ok = await service.deliverReportChannel(row, ReportChannel.relay);

      expect(ok, isTrue);
      final captured = verify(
        () => mockNostrService.publishEvent(
          captureAny(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).captured;
      expect((captured.single as Event).id, 'e' * 64);
    });

    group('support ticket delivery', () {
      const zendeskChannel = MethodChannel('com.openvine/zendesk_support');
      late PlatformException ticketFailure;

      setUp(() async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(zendeskChannel, (MethodCall call) async {
              if (call.method == 'createTicket') throw ticketFailure;
              return true;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(zendeskChannel, null);
        });
        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );
        ZendeskSupportService.setUserIdentity(
          npub: Nip19.encodePubKey(testPublicKey),
        );
      });

      Future<PendingReport> queuedRow() async {
        final row = PendingReport(
          reportId: 'report_t',
          userPubkey: testPublicKey,
          eventJson: '',
          zendeskPayload: jsonEncode({
            'subject': 'Content Report: spam',
            'description': 'Content Report - NIP-56',
            'tags': ['content-report'],
          }),
          createdAt: DateTime.utc(2026),
        );
        await dao.enqueue(row);
        return row;
      }

      test('reports a ticket Zendesk refused as refused, so it is not '
          'retried', () async {
        ticketFailure = PlatformException(
          code: 'CREATE_FAILED',
          message: 'Bad Request',
          details: {'status': 400, 'networkError': false, 'authFailed': false},
        );
        final row = await queuedRow();

        await expectLater(
          service.deliverReportChannel(row, ReportChannel.zendesk),
          throwsA(isA<ReportChannelRejectedException>()),
        );
      });

      test('reports a ticket that failed offline as undelivered, so it is '
          'retried', () async {
        ticketFailure = PlatformException(
          code: 'CREATE_FAILED',
          message: 'Unable to resolve host',
          details: {'status': -1, 'networkError': true, 'authFailed': false},
        );
        final row = await queuedRow();

        expect(
          await service.deliverReportChannel(row, ReportChannel.zendesk),
          isFalse,
        );
      });
    });

    test(
      'a failed disk write never claims acceptance or starts a send',
      () async {
        final throwingDao = _MockPendingReportsDao();
        when(() => throwingDao.enqueue(any()))
            .thenThrow(StateError('disk full'));
        final crs = ContentReportingService(
          nostrService: mockNostrService,
          authService: mockAuthService,
          prefs: prefs,
          moderationRelayUrl: 'wss://relay.divine.video',
          pendingReportsDao: throwingDao,
        );
        final result = await crs.reportContent(
          eventId: _validEventId('a'),
          authorPubkey: _validEventId('c'),
          reason: ContentFilterReason.spam,
          details: 'spam',
        );
        expect(result.success, isFalse);
        verifyNever(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        );
      },
    );

    test('stores all delivery intents while the signer and relay are unavailable', () async {
      when(() => mockNostrService.isInitialized).thenReturn(false);
      final crs = ContentReportingService(
        nostrService: mockNostrService,
        authService: mockAuthService,
        prefs: prefs,
        moderationRelayUrl: 'wss://relay.divine.video',
        pendingReportsDao: dao,
        currentModerationPubkey: () => _validEventId('f'),
      );
      final result = await crs.reportContent(
        eventId: _validEventId('a'),
        authorPubkey: _validEventId('c'),
        reason: ContentFilterReason.aiGenerated,
        details: 'api_key=secret-value',
        moderationContent: 'Private report: api_key=secret-value',
      );
      expect(result.delivery, ReportDelivery.queued);
      final row = (await dao.getById(result.reportId!))!;
      expect(row.moderationStatus, PendingReportChannelStatus.pending);
      expect(row.moderationPayload, contains('NS-aiGenerated'));
      expect(row.moderationPayload, isNot(contains('secret-value')));
      expect(row.eventJson, isNot(contains('secret-value')));
      expect(row.zendeskPayload, isNot(contains('secret-value')));
      expect(row.userPubkey, testPublicKey);
      // A newly opened connection sees the accepted report after process loss.
      final reopened = AppDatabase.test(NativeDatabase(File(tempDbPath)));
      expect(
        await reopened.pendingReportsDao.getById(result.reportId!),
        isNotNull,
      );
      await reopened.close();
    });

    test('addresses the moderation DM to the key current when the report '
        'is filed, not when the service was built', () async {
      when(() => mockNostrService.isInitialized).thenReturn(false);
      var moderationKey = _validEventId('f');
      final crs = ContentReportingService(
        nostrService: mockNostrService,
        authService: mockAuthService,
        prefs: prefs,
        moderationRelayUrl: 'wss://relay.divine.video',
        pendingReportsDao: dao,
        currentModerationPubkey: () => moderationKey,
      );
      moderationKey = _validEventId('9');

      final result = await crs.reportContent(
        eventId: _validEventId('a'),
        authorPubkey: _validEventId('c'),
        reason: ContentFilterReason.spam,
        details: 'spam',
      );

      final row = (await dao.getById(result.reportId!))!;
      final payload =
          jsonDecode(row.moderationPayload!) as Map<String, dynamic>;
      expect(payload['recipientPubkey'], _validEventId('9'));
    });

    test(
      'a user report without prepared text names the account by its pubkey',
      () async {
        final crs = ContentReportingService(
          nostrService: mockNostrService,
          authService: mockAuthService,
          prefs: prefs,
          moderationRelayUrl: 'wss://relay.divine.video',
          pendingReportsDao: dao,
          currentModerationPubkey: () => _validEventId('f'),
        );
        final result = await crs.reportUser(
          userPubkey: _validEventId('c'),
          reason: ContentFilterReason.other,
          details: 'keeps sending unwanted messages',
        );
        final row = (await dao.getById(result.reportId!))!;
        final dm = jsonDecode(row.moderationPayload!) as Map<String, dynamic>;
        expect(
          dm['content'],
          equals(
            'User Report\n'
            'Reason: other\n'
            'User Pubkey: '
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc\n'
            'Details: keeps sending unwanted messages',
          ),
        );
      },
    );

    // The note is optional for every reason but Other, and an empty one is
    // sent empty rather than filled in with the reason's label (#10003). Each
    // projection then leaves its Details line out, so a moderator can tell
    // "the reporter said nothing" from "the reporter wrote this".
    group('an empty note', () {
      late ContentReportingService crs;

      setUp(() {
        crs = ContentReportingService(
          nostrService: mockNostrService,
          authService: mockAuthService,
          prefs: prefs,
          moderationRelayUrl: 'wss://relay.divine.video',
          pendingReportsDao: dao,
          currentModerationPubkey: () => _validEventId('f'),
        );
      });

      Future<({String reportContent, String ticket, String moderationDm})>
      projections(ReportResult result) async {
        final row = (await dao.getById(result.reportId!))!;
        final event = jsonDecode(row.eventJson) as Map<String, dynamic>;
        final ticket = jsonDecode(row.zendeskPayload) as Map<String, dynamic>;
        final dm = jsonDecode(row.moderationPayload!) as Map<String, dynamic>;
        return (
          reportContent: event['content'] as String,
          ticket: ticket['description'] as String,
          moderationDm: dm['content'] as String,
        );
      }

      for (final details in ['', '   ']) {
        test('"$details" leaves the Details line out of every projection '
            'of a content report', () async {
          final sent = await projections(
            await crs.reportContent(
              eventId: _validEventId('a'),
              authorPubkey: _validEventId('c'),
              reason: ContentFilterReason.spam,
              details: details,
            ),
          );

          expect(sent.reportContent, isNot(contains('Details')));
          expect(sent.reportContent, contains('Reason: spam'));
          expect(sent.ticket, isNot(contains('Details')));
          expect(sent.ticket, contains('Violation Type: spam'));
          expect(
            sent.moderationDm,
            equals(
              'Content Report\n'
              'Reason: spam\n'
              'Event: ${'a' * 64}',
            ),
          );
        });

        test('"$details" leaves the Details line out of a user report\'s '
            'moderation DM', () async {
          final sent = await projections(
            await crs.reportUser(
              userPubkey: _validEventId('c'),
              reason: ContentFilterReason.harassment,
              details: details,
            ),
          );

          expect(
            sent.moderationDm,
            equals(
              'User Report\n'
              'Reason: harassment\n'
              'User Pubkey: ${'c' * 64}',
            ),
          );
        });
      }

      // Positive control: the same projections carry a note that was written.
      test('a written note appears in every projection', () async {
        final sent = await projections(
          await crs.reportContent(
            eventId: _validEventId('a'),
            authorPubkey: _validEventId('c'),
            reason: ContentFilterReason.spam,
            details: 'weird DM',
          ),
        );

        expect(sent.reportContent, contains('Details: weird DM'));
        expect(sent.ticket, contains('Reporter Details:\nweird DM'));
        expect(sent.moderationDm, endsWith('Details: weird DM'));
      });
    });

    group('support ticket', () {
      // divine-relay-manager links a ticket to moderation by parsing these
      // lines: `Event ID:` followed by 64 hex, and `Author Pubkey:`.
      Future<List<String>> ticketLines(ReportResult result) async {
        final row = (await dao.getById(result.reportId!))!;
        final ticket = jsonDecode(row.zendeskPayload) as Map<String, dynamic>;
        return (ticket['description'] as String).split('\n');
      }

      test('a user report names the account and no event', () async {
        final lines = await ticketLines(
          await service.reportUser(
            userPubkey: _validEventId('c'),
            reason: ContentFilterReason.harassment,
            details: 'harassing me',
          ),
        );
        expect(
          lines,
          contains(
            'Author Pubkey: '
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
          ),
        );
        expect(lines.where((line) => line.startsWith('Event ID:')), isEmpty);
      });

      test('a content report still names the reported event', () async {
        final lines = await ticketLines(
          await service.reportContent(
            eventId: _validEventId('a'),
            authorPubkey: _validEventId('b'),
            reason: ContentFilterReason.spam,
            details: 'spam',
          ),
        );
        expect(
          lines,
          contains(
            'Event ID: '
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          ),
        );
      });

      // The published report event's id is not known yet when the ticket is
      // written: it is signed later, and signing can add tags.
      test(
        'a content report names its event once, as the reported one',
        () async {
          final lines = await ticketLines(
            await service.reportContent(
              eventId: _validEventId('a'),
              authorPubkey: _validEventId('b'),
              reason: ContentFilterReason.spam,
              details: 'spam',
            ),
          );
          expect(
            lines.where((line) => line.contains(_validEventId('a'))),
            equals(['Event ID: ${'a' * 64}']),
          );
        },
      );

      test('a user report carries no local history key', () async {
        final lines = await ticketLines(
          await service.reportUser(
            userPubkey: _validEventId('c'),
            reason: ContentFilterReason.harassment,
            details: 'harassing me',
          ),
        );
        expect(lines.where((line) => line.contains('user_')), isEmpty);
      });
    });

    test(
      'does not deliver a queued report under a different account',
      () async {
        final result = await service.reportContent(
          eventId: _validEventId('a'),
          authorPubkey: _validEventId('c'),
          reason: ContentFilterReason.spam,
          details: 'spam',
        );
        final row = (await dao.getById(result.reportId!))!;
        when(() => mockAuthService.currentPublicKeyHex)
            .thenReturn(_validEventId('e'));
        for (final channel in ReportChannel.values) {
          expect(await service.deliverReportChannel(row, channel), isFalse);
        }
        verifyNever(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        );
      },
    );

    // A kind-1984 is public and signed by the reporter, and its `p` tag names
    // the reported account, so a report made from a direct message would
    // tie the reporter to the person they message (#7340). Those reports go
    // only through the private channels.
    group('private reports (#7340)', () {
      final rumorId = _validEventId('a');
      final sender = _validEventId('c');
      final moderator = _validEventId('f');
      late List<PendingReport> deliveredDms;
      late ContentReportingService private;

      setUp(() async {
        deliveredDms = [];
        private = ContentReportingService(
          nostrService: mockNostrService,
          authService: mockAuthService,
          prefs: prefs,
          moderationRelayUrl: 'wss://relay.divine.video',
          pendingReportsDao: dao,
          currentModerationPubkey: () => moderator,
          deliverModerationDm: (report) async {
            deliveredDms.add(report);
            return true;
          },
        );
        await private.initialize();
      });

      Future<void> sweep() => ReportRetryService(
        driver: private,
        pendingReportsDao: dao,
        userPubkey: testPublicKey,
        appForegroundStream: const Stream.empty(),
      ).sweep();

      Map<String, dynamic> moderationPayload(PendingReport row) =>
          jsonDecode(row.moderationPayload!) as Map<String, dynamic>;

      test('a DM report is delivered privately and never builds, signs or '
          'publishes a kind-1984 event', () async {
        final result = await private.reportContent(
          eventId: rumorId,
          authorPubkey: sender,
          reason: ContentFilterReason.harassment,
          details: 'reporter note',
          publishToRelays: false,
        );
        expect(result.delivery, ReportDelivery.queued);

        final row = (await dao.getById(result.reportId!))!;
        expect(row.relayStatus, PendingReportChannelStatus.done);
        expect(row.eventJson, isEmpty);
        expect(row.targetRelays, isNull);
        // A support ticket can be mirrored into a public GitHub issue
        // (docs/DIAGNOSTIC_DATA_POLICY.md), so a private report files none.
        expect(row.zendeskStatus, PendingReportChannelStatus.done);
        expect(row.zendeskPayload, isEmpty);

        await sweep();

        // The private channel did run, so the absences below are not an idle
        // sweep.
        expect(deliveredDms.map((dm) => dm.reportId), [result.reportId]);
        expect(await dao.getById(result.reportId!), isNull);
        verifyNever(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        );
        verifyNever(
          () => mockNostrService.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
          ),
        );
      });

      test(
        'a user report made from a DM screen is delivered privately',
        () async {
          final result = await private.reportUser(
            userPubkey: sender,
            reason: ContentFilterReason.harassment,
            details: '',
            publishToRelays: false,
          );

          final row = (await dao.getById(result.reportId!))!;
          expect(row.relayStatus, PendingReportChannelStatus.done);
          expect(row.eventJson, isEmpty);
          expect(row.moderationStatus, PendingReportChannelStatus.pending);
          await sweep();
          verifyNever(
            () => mockNostrService.publishEvent(
              any(),
              targetRelays: any(named: 'targetRelays'),
            ),
          );
        },
      );

      test('the unverified excerpt travels only in the moderation DM, '
          'labelled and tagged', () async {
        const excerpt = 'the message they sent me';
        final result = await private.reportContent(
          eventId: rumorId,
          authorPubkey: sender,
          reason: ContentFilterReason.harassment,
          details: 'reporter note',
          publishToRelays: false,
          moderationContent: 'DM Message Report\nReason: Harassment',
          unverifiedMessageExcerpt: excerpt,
        );

        final row = (await dao.getById(result.reportId!))!;
        final payload = moderationPayload(row);
        expect(
          payload['content'],
          'DM Message Report\nReason: Harassment\n\n'
          '${ContentReportingService.unverifiedExcerptHeading}\n$excerpt',
        );
        expect(
          payload['tags'],
          contains(equals(ContentReportingService.unverifiedExcerptTag)),
        );
        expect(row.zendeskPayload, isNot(contains(excerpt)));
        expect(row.eventJson, isNot(contains(excerpt)));
      });

      // Only moderators read the excerpt, so it is evidence: an email or a
      // handle in a doxxing message has to reach them as sent. A private key
      // is still never forwarded.
      test('the excerpt reaches moderators as sent, except for private keys, '
          'whatever the note before it holds', () async {
        final nsec = 'nsec1${'q' * 58}';
        final excerpt = 'write to me at someone@example.com $nsec';
        final result = await private.reportContent(
          eventId: rumorId,
          authorPubkey: sender,
          reason: ContentFilterReason.harassment,
          details: '',
          publishToRelays: false,
          // A credential-shaped key at the end would swallow what follows it
          // if the excerpt were redacted together with the body.
          moderationContent: 'DM Message Report\nDetails: my password:',
          unverifiedMessageExcerpt: excerpt,
        );

        final content =
            moderationPayload((await dao.getById(result.reportId!))!)['content']
                as String;
        expect(
          content,
          endsWith(
            '\n\n${ContentReportingService.unverifiedExcerptHeading}\n'
            'write to me at someone@example.com [REDACTED]',
          ),
        );
      });

      test('a private report with nowhere private to go is refused', () async {
        final noModerator = ContentReportingService(
          nostrService: mockNostrService,
          authService: mockAuthService,
          prefs: prefs,
          moderationRelayUrl: 'wss://relay.divine.video',
          pendingReportsDao: dao,
        );
        await noModerator.initialize();

        final result = await noModerator.reportContent(
          eventId: rumorId,
          authorPubkey: sender,
          reason: ContentFilterReason.harassment,
          details: '',
          publishToRelays: false,
        );

        expect(result.success, isFalse);
        expect(
          await dao.getRetryableForUser(userPubkey: testPublicKey),
          isEmpty,
        );
      });

      test(
        'a public report is never refused for its size',
        () async {
          final result = await private.reportContent(
            eventId: _validEventId('b'),
            authorPubkey: sender,
            reason: ContentFilterReason.spam,
            details: '',
            moderationContent: 'x' * maxDmRumorBytes,
          );

          expect(result.delivery, ReportDelivery.queued);
        },
      );

      test('a DM without the excerpt carries no evidence tag', () async {
        final result = await private.reportContent(
          eventId: rumorId,
          authorPubkey: sender,
          reason: ContentFilterReason.harassment,
          details: '',
          publishToRelays: false,
        );

        final payload = moderationPayload(
          (await dao.getById(result.reportId!))!,
        );
        expect(
          payload['content'],
          isNot(contains(ContentReportingService.unverifiedExcerptHeading)),
        );
        expect(
          payload['tags'],
          isNot(contains(equals(ContentReportingService.unverifiedExcerptTag))),
        );
      });

      group('the reported account tag', () {
        List<List<String>> reportedAccountTags(PendingReport row) => [
          for (final tag in moderationPayload(row)['tags'] as List)
            if ((tag as List).first ==
                ContentReportingService.reportedPubkeyTagKey)
              tag.cast<String>(),
        ];

        test('names the sender of a privately reported message, so the '
            'moderation service can queue the account for review', () async {
          final result = await private.reportContent(
            eventId: rumorId,
            authorPubkey: sender,
            reason: ContentFilterReason.childSafety,
            details: '',
            publishToRelays: false,
          );

          expect(reportedAccountTags((await dao.getById(result.reportId!))!), [
            [ContentReportingService.reportedPubkeyTagKey, sender],
          ]);
        });

        test('names the account in a private account report', () async {
          final result = await private.reportUser(
            userPubkey: sender,
            reason: ContentFilterReason.underageUser,
            details: '',
            publishToRelays: false,
          );

          expect(reportedAccountTags((await dao.getById(result.reportId!))!), [
            [ContentReportingService.reportedPubkeyTagKey, sender],
          ]);
        });

        // A public report reaches the review queue through its kind-1984, so
        // naming the account in its DM as well would queue it twice.
        test('is left off a public report', () async {
          final result = await private.reportUser(
            userPubkey: sender,
            reason: ContentFilterReason.harassment,
            details: '',
          );

          final row = (await dao.getById(result.reportId!))!;
          expect(row.relayStatus, PendingReportChannelStatus.pending);
          expect(reportedAccountTags(row), isEmpty);
        });
      });

      test('refuses an excerpt on a report that would also be published, '
          'without repeating the excerpt in the error', () {
        const excerpt = 'the message they sent me';
        expect(
          () => private.reportContent(
            eventId: rumorId,
            authorPubkey: sender,
            reason: ContentFilterReason.harassment,
            details: '',
            unverifiedMessageExcerpt: excerpt,
          ),
          throwsA(
            isA<ArgumentError>().having(
              (error) => error.toString(),
              'toString',
              isNot(contains(excerpt)),
            ),
          ),
        );
      });

      test(
        'a failed save keeps the excerpt out of the error and the log',
        () async {
          const excerpt = 'the message they sent me';
          final logCapture = LogCaptureService();
          await logCapture.clearAllLogs();
          addTearDown(logCapture.clearAllLogs);
          final failingDao = _MockPendingReportsDao();
          when(() => failingDao.enqueue(any())).thenAnswer(
            (invocation) async => throw _PayloadEchoingException(
              invocation.positionalArguments.single as PendingReport,
            ),
          );
          final crs = ContentReportingService(
            nostrService: mockNostrService,
            authService: mockAuthService,
            prefs: prefs,
            moderationRelayUrl: 'wss://relay.divine.video',
            pendingReportsDao: failingDao,
            currentModerationPubkey: () => moderator,
          );

          final result = await crs.reportContent(
            eventId: rumorId,
            authorPubkey: sender,
            reason: ContentFilterReason.harassment,
            details: '',
            publishToRelays: false,
            unverifiedMessageExcerpt: excerpt,
          );

          expect(result.success, isFalse);
          expect(result.error, isNot(contains(excerpt)));
          final messages = logCapture.getRecentLogs().map(
            (entry) => entry.message,
          );
          expect(
            messages,
            contains(startsWith('Failed to submit content report')),
          );
          expect(messages, everyElement(isNot(contains(excerpt))));
        },
      );

      test('refuses a report whose moderation DM the NIP-17 wrap cannot carry, '
          'before anything is saved', () async {
        final result = await private.reportContent(
          eventId: rumorId,
          authorPubkey: sender,
          reason: ContentFilterReason.harassment,
          details: '',
          publishToRelays: false,
          unverifiedMessageExcerpt: 'x' * maxDmRumorBytes,
        );

        expect(result.success, isFalse);
        expect(result.delivery, ReportDelivery.tooLong);
        expect(
          await dao.getRetryableForUser(userPubkey: testPublicKey),
          isEmpty,
        );
      });

      test('an excerpt that fits is accepted', () async {
        final result = await private.reportContent(
          eventId: rumorId,
          authorPubkey: sender,
          reason: ContentFilterReason.harassment,
          details: '',
          publishToRelays: false,
          unverifiedMessageExcerpt: 'x' * (maxDmRumorBytes ~/ 2),
        );

        expect(result.delivery, ReportDelivery.queued);
      });

      // The note field caps characters, not bytes: 10,000 four-byte emoji
      // fill a DM by themselves, and the DM is a private report's only
      // channel, so it would be shown as sent and never arrive.
      test('refuses a private report whose details alone the NIP-17 wrap '
          'cannot carry, before anything is saved', () async {
        final result = await private.reportContent(
          eventId: rumorId,
          authorPubkey: sender,
          reason: ContentFilterReason.harassment,
          details: '😀' * 10000,
          publishToRelays: false,
        );

        expect(result.success, isFalse);
        expect(result.delivery, ReportDelivery.detailsTooLong);
        expect(
          await dao.getRetryableForUser(userPubkey: testPublicKey),
          isEmpty,
        );
      });

      test('blames the details rather than the included message when the '
          'details alone are too large', () async {
        final result = await private.reportContent(
          eventId: rumorId,
          authorPubkey: sender,
          reason: ContentFilterReason.harassment,
          details: '😀' * 10000,
          publishToRelays: false,
          unverifiedMessageExcerpt: 'a short message',
        );

        expect(result.delivery, ReportDelivery.detailsTooLong);
      });

      test('sizes the DM as the DM layer builds it, recipient and batch '
          'tags included', () async {
        // The rumor `DmRepository.enqueueSend` wraps for this report:
        // `buildRumor` adds the recipient's `p` tag, `enqueueSend` the batch
        // tag keyed by the report.
        final messages = NIP17MessageService(
          signer: _MockNostrSigner(),
          senderPublicKey: testPublicKey,
          nostrService: mockNostrService,
        );
        Future<(ReportResult, int?)> fileWithExcerptOf(int length) async {
          final result = await private.reportContent(
            eventId: rumorId,
            authorPubkey: sender,
            reason: ContentFilterReason.harassment,
            details: '',
            publishToRelays: false,
            unverifiedMessageExcerpt: 'x' * length,
          );
          final row = result.reportId == null
              ? null
              : await dao.getById(result.reportId!);
          if (row == null) return (result, null);
          final payload = moderationPayload(row);
          final rumor = messages.buildRumor(
            recipientPubkey: payload['recipientPubkey'] as String,
            content: payload['content'] as String,
            createdAt: row.createdAt.millisecondsSinceEpoch ~/ 1000,
            additionalTags: [
              ...(payload['tags'] as List).map(
                (tag) => (tag as List).cast<String>(),
              ),
              [dmSendBatchTagKey, row.reportId],
            ],
          );
          return (result, dmRumorBytes(rumor));
        }

        // An ASCII excerpt grows the rumor byte for byte.
        final (_, oneByteRumor) = await fileWithExcerptOf(1);
        final atLimit = 1 + maxDmRumorBytes - oneByteRumor!;

        final (fits, fitsBytes) = await fileWithExcerptOf(atLimit);
        expect(fits.delivery, ReportDelivery.queued);
        expect(fitsBytes, maxDmRumorBytes);

        final (over, _) = await fileWithExcerptOf(atLimit + 1);
        expect(over.delivery, ReportDelivery.tooLong);
      });

      // Only moderators read a private report, so the reporter's details are
      // evidence, as the excerpt is: an email naming the account behind the
      // abuse reaches them. A private key is still never forwarded.
      test("a private report's details reach moderators as typed, except "
          'for private keys', () async {
        final nsec = 'nsec1${'q' * 58}';
        final result = await private.reportContent(
          eventId: rumorId,
          authorPubkey: sender,
          reason: ContentFilterReason.harassment,
          details: 'they also write from someone@example.com $nsec',
          publishToRelays: false,
        );

        final content =
            moderationPayload((await dao.getById(result.reportId!))!)['content']
                as String;
        expect(
          content,
          contains(
            'Details: they also write from someone@example.com [REDACTED]',
          ),
        );
        expect(content, isNot(contains(nsec)));
      });

      test("a public report's moderation DM stays fully redacted", () async {
        // The cubit hands over the body it built, with the details as typed,
        // so the redaction has to happen on that body.
        const details = 'they also write from someone@example.com';
        final result = await private.reportContent(
          eventId: _validEventId('b'),
          authorPubkey: sender,
          reason: ContentFilterReason.harassment,
          details: details,
          moderationContent:
              'Content Report\nReason: Harassment\n'
              'Event: ${_validEventId('b')}\nDetails: $details',
        );

        final content =
            moderationPayload((await dao.getById(result.reportId!))!)['content']
                as String;
        expect(content, contains('Details: '));
        expect(content, isNot(contains('someone@example.com')));
      });
    });
  });

  // The outgoing account's service outlives an account switch. A report still
  // waiting on its delivery saves the history when it finishes, and must not
  // write the next account's keys.
  group('account switch (#8313)', () {
    late SharedPreferences prefs;
    late ContentReportingService outgoing;
    late Completer<PublishResult> delivery;
    late Event reportEvent;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      final nostr = _MockNostrClient();
      final auth = _MockAuthService();
      final pubkey = getPublicKey(generatePrivateKey());
      when(() => auth.isAuthenticated).thenReturn(true);
      when(() => auth.currentPublicKeyHex).thenReturn(pubkey);
      when(() => nostr.isInitialized).thenReturn(true);
      reportEvent = Event(pubkey, 1984, [
        ['e', _validEventId('b')],
      ], 'late report');
      when(
        () => auth.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => reportEvent);
      delivery = Completer<PublishResult>();
      when(
        () =>
            nostr.publishEvent(any(), targetRelays: any(named: 'targetRelays')),
      ).thenAnswer((_) => delivery.future);
      outgoing = ContentReportingService(
        nostrService: nostr,
        authService: auth,
        prefs: prefs,
        moderationRelayUrl: 'wss://relay.divine.video',
      );
      await outgoing.initialize();
    });

    Future<ReportResult> report() => outgoing.reportContent(
      eventId: _validEventId('b'),
      authorPubkey: 'reported_author',
      reason: ContentFilterReason.other,
      details: 'late report',
    );

    test(
      'a suspended service keeps a report that finishes later out of the '
      'device history',
      () async {
        final reporting = report();
        await pumpEventQueue();
        outgoing.suspend();
        delivery.complete(PublishSuccess(event: reportEvent));
        final result = await reporting;

        expect(result.success, isTrue);
        expect(outgoing.reportHistory, hasLength(1));
        expect(
          prefs.getString(ContentReportingService.reportsStorageKey),
          isNull,
        );
      },
    );

    test('a resumed service saves the report history again', () async {
      outgoing
        ..suspend()
        ..resume();
      final reporting = report();
      delivery.complete(PublishSuccess(event: reportEvent));
      await reporting;

      expect(
        prefs.getString(ContentReportingService.reportsStorageKey),
        contains(_validEventId('b')),
      );
    });
  });
}
