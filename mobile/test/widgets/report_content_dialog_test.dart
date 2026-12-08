// ABOUTME: Unit tests for ReportContentDialog widget (bottom sheet)
// ABOUTME: Tests Apple compliance requirements, reason selection, and submission

import 'dart:async';
import 'dart:convert';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart' as nostr;
import 'package:openvine/config/bug_report_config.dart';
import 'package:openvine/l10n/content_filter_reason_localizations.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/og_viner_cache_provider.dart';
import 'package:openvine/services/content_moderation_types.dart';
import 'package:openvine/services/content_reporting_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/og_viner_cache_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/report_content_dialog.dart';

import '../helpers/keyboard_content_insertion.dart';
import '../helpers/scroll.dart';
import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockContentReportingService extends Mock
    implements ContentReportingService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockDmRepository extends Mock implements DmRepository {}

class _MockModerationLabelService extends Mock
    implements ModerationLabelService {}

class _RecordingCrashReporter implements CrashReporter {
  final recordedErrors = <Object>[];

  @override
  void log(String message) {}

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async {
    recordedErrors.add(error);
  }
}

/// A sheet controller that reports itself attached and fails every animation,
/// so the dialog's sheet-resize calls reject instead of needing a real sheet.
class _FailingSheetController extends DraggableScrollableController {
  @override
  bool get isAttached => true;

  @override
  Future<void> animateTo(
    double size, {
    required Duration duration,
    required Curve curve,
  }) => Future<void>.error(StateError('sheet animation failed'));
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  setUpAll(() {
    registerFallbackValue(ContentFilterReason.spam);
  });

  late VideoEvent testVideo;
  late _MockContentReportingService mockReportingService;
  late _MockContentBlocklistRepository mockBlocklistRepository;

  setUp(() {
    final testNostrEvent = nostr.Event(
      syntheticTestPubkey,
      34236,
      [
        ['d', 'test_video_id'],
        ['title', 'Test Video'],
        ['imeta', 'url https://example.com/test.mp4', 'm video/mp4'],
      ],
      'Test video content',
      createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
    testNostrEvent.id =
        'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2';
    testNostrEvent.sig = 'aa11bb22cc33dd44ee55ff66aa11bb22cc33dd44ee55ff66aa11bb22cc33dd44ee55ff66aa11bb22cc33dd44ee55ff66aa11bb22cc33dd44ee55ff66aa11bb22';

    testVideo = VideoEvent.fromNostrEvent(testNostrEvent);
    mockReportingService = _MockContentReportingService();
    mockBlocklistRepository = _MockContentBlocklistRepository();

    when(
      () => mockReportingService.reportContent(
        eventId: any(named: 'eventId'),
        authorPubkey: any(named: 'authorPubkey'),
        reason: any(named: 'reason'),
        details: any(named: 'details'),
        sourceRelay: any(named: 'sourceRelay'),
        additionalContext: any(named: 'additionalContext'),
        hashtags: any(named: 'hashtags'),
        moderationContent: any(named: 'moderationContent'),
        moderationTags: any(named: 'moderationTags'),
      ),
    ).thenAnswer(
      (_) async => ReportResult.createSuccess(
        'test_report_id',
        delivery: ReportDelivery.queued,
      ),
    );

    when(
      () => mockReportingService.reportUser(
        userPubkey: any(named: 'userPubkey'),
        reason: any(named: 'reason'),
        details: any(named: 'details'),
        relatedEventIds: any(named: 'relatedEventIds'),
        moderationContent: any(named: 'moderationContent'),
        moderationTags: any(named: 'moderationTags'),
      ),
    ).thenAnswer(
      (_) async => ReportResult.createSuccess(
        'test_user_report_id',
        delivery: ReportDelivery.queued,
      ),
    );
  });

  Future<void> setLargeSurface(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  group('$ReportContentDialog constructor', () {
    test(
      'throws when neither a video nor message identifiers are provided',
      () {
        expect(ReportContentDialog.new, throwsA(isA<ArgumentError>()));
      },
    );

    test('does not throw when only a userPubkey is provided', () {
      expect(
        () => ReportContentDialog(userPubkey: 'pubkey_hex'),
        returnsNormally,
      );
    });
  });

  group('$ReportContentDialog rendering', () {
    Widget buildSubject() => ProviderScope(
      overrides: [
        contentReportingServiceProvider.overrideWith(
          (ref) async => mockReportingService,
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ReportContentDialog(video: testVideo)),
      ),
    );

    testWidgets('renders form heading and policy notice', (tester) async {
      await setLargeSurface(tester);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.reportWhyReporting), findsOneWidget);
    });

    testWidgets('renders all report reason options', (tester) async {
      await setLargeSurface(tester);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      for (final reason in contentReportReasons) {
        expect(find.text(l10n.reportReasonTitle(reason)), findsOneWidget);
      }
    });

    testWidgets('does not offer impersonation on a video report', (
      tester,
    ) async {
      await setLargeSurface(tester);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.reportReasonSpam), findsOneWidget);
      expect(
        find.text(l10n.reportReasonImpersonation, skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('renders subtitle text for each reason', (tester) async {
      await setLargeSurface(tester);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.reportReasonHarassmentSubtitle), findsOneWidget);
      expect(find.text(l10n.reportReasonOtherSubtitle), findsOneWidget);
    });

    testWidgets('the note box opens under whichever reason is picked, '
        'optional except under Other', (tester) async {
      await setLargeSurface(tester);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(
        find.byType(TextField),
        findsNothing,
        reason: 'the note belongs to a reason, so none shows before one',
      );

      const reasons = contentReportReasons;
      for (final (index, reason) in reasons.indexed) {
        await scrollUntilTappable(
          tester,
          find.text(l10n.reportReasonTitle(reason)),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text(l10n.reportReasonTitle(reason)));
        await tester.pumpAndSettle();

        final isOther = reason == ContentFilterReason.other;
        expect(find.byType(TextField), findsOneWidget, reason: '$reason');

        // Directly under the chosen card, so a reporter who picks a reason
        // near the top of the list sees the note without scrolling for it.
        final field = tester.getRect(find.byType(TextField));
        final subtitle = l10n.reportReasonSubtitle(reason);
        expect(
          field.top,
          greaterThan(tester.getRect(find.text(subtitle)).bottom),
          reason: 'the note sits below the $reason card',
        );
        if (index + 1 < reasons.length) {
          final next = l10n.reportReasonTitle(reasons[index + 1]);
          expect(
            field.bottom,
            lessThan(tester.getRect(find.text(next)).top),
            reason: 'the note sits above the card after $reason',
          );
        }
        expect(
          find.text(l10n.reportDetailsRequired),
          isOther ? findsOneWidget : findsNothing,
          reason: '$reason',
        );
        expect(
          find.text(l10n.reportDetailsOptional),
          isOther ? findsNothing : findsOneWidget,
          reason: '$reason',
        );
      }

      expect(find.text(l10n.reportDetailsTextOnly), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(l10n.reportDetailsTextOnly)).dy,
        lessThan(tester.getTopLeft(find.byType(TextField)).dy),
        reason: 'The text-only disclosure must be read before the field',
      );

      final detailsField = tester.widget<TextField>(find.byType(TextField));
      expect(detailsField.keyboardType, TextInputType.multiline);
      expect(detailsField.textInputAction, TextInputAction.newline);
      expect(detailsField.textCapitalization, TextCapitalization.sentences);
    });

    for (final (reason, label) in [
      (ContentFilterReason.other, l10n.reportDetailsRequired),
      (ContentFilterReason.spam, l10n.reportDetailsOptional),
    ]) {
      testWidgets('under $reason the note field is announced as "$label"', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await setLargeSurface(tester);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.reportReasonTitle(reason)));
        await tester.pumpAndSettle();

        final field = tester.getSemantics(find.byType(TextField));
        expect(field.getSemanticsData().flagsCollection.isTextField, isTrue);
        expect(
          field.label,
          label,
          reason:
              'the visible label above the field must reach a screen reader '
              'as the field name, not as a stray line before an unnamed field',
        );
        // The visible copy is excluded so it is not read a second time.
        expect(
          find.bySemanticsLabel(label),
          findsOneWidget,
          reason: 'the label is announced once, on the field',
        );

        handle.dispose();
      });
    }

    testWidgets(
      'Submit button is visible before selecting a reason (Apple requirement) '
      'but stays disabled until one is picked',
      (tester) async {
        await setLargeSurface(tester);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        final submitButton = find.widgetWithText(
          DivineButton,
          l10n.reportSubmit,
        );
        expect(
          submitButton,
          findsOneWidget,
          reason:
              'Submit button must be visible before selecting a reason '
              '(Apple requirement)',
        );
        expect(
          tester.widget<DivineButton>(submitButton).onPressed,
          isNull,
          reason: 'Nothing to submit until a reason is picked',
        );

        await tester.tap(find.text(l10n.reportReasonSpam));
        await tester.pumpAndSettle();

        expect(
          tester.widget<DivineButton>(submitButton).onPressed,
          isNotNull,
          reason: 'Picking a reason enables submission',
        );
      },
    );

    testWidgets(
      'Submit button shows error when Other selected without details',
      (tester) async {
        await setLargeSurface(tester);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.reportReasonOther));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.reportOtherRequiresDetails),
          findsOneWidget,
          reason: 'Should require details when Other is selected',
        );
      },
    );
  });

  group('$ReportContentDialog submission', () {
    late MockNostrClient mockNostrClient;

    setUp(() {
      mockNostrClient = createMockNostrService();
      when(() => mockNostrClient.publicKey).thenReturn('test_pubkey_hex');
    });

    Widget buildSubject() {
      // GoRouter is needed so Navigator.of(context).pop() finds the right route.
      // Material wrapper is required because showDialog alone doesn't provide one
      // (unlike showModalBottomSheet which the production path uses).
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) =>
                        Material(child: ReportContentDialog(video: testVideo)),
                  ),
                  child: const Text('Open Report'),
                ),
              ),
            ),
          ),
        ],
      );

      return testProviderScope(
        mockNostrService: mockNostrClient,
        additionalOverrides: [
          contentReportingServiceProvider.overrideWith(
            (ref) async => mockReportingService,
          ),
          contentBlocklistRepositoryProvider.overrideWith(
            (ref) => mockBlocklistRepository,
          ),
        ],
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    Widget buildBottomSheetSubject() {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () =>
                      ReportContentDialog.show(context, video: testVideo),
                  child: const Text('Open Bottom Sheet Report'),
                ),
              ),
            ),
          ),
        ],
      );

      return testProviderScope(
        mockNostrService: mockNostrClient,
        additionalOverrides: [
          contentReportingServiceProvider.overrideWith(
            (ref) async => mockReportingService,
          ),
          contentBlocklistRepositoryProvider.overrideWith(
            (ref) => mockBlocklistRepository,
          ),
        ],
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    Future<void> openReportDialog(WidgetTester tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Report'));
      await tester.pumpAndSettle();
    }

    Future<void> openBottomSheetReport(WidgetTester tester) async {
      await tester.pumpWidget(buildBottomSheetSubject());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Bottom Sheet Report'));
      await tester.pumpAndSettle();
    }

    testWidgets('selecting reason and tapping Submit calls reportContent', (
      tester,
    ) async {
      await setLargeSurface(tester);
      await openReportDialog(tester);

      await tester.tap(find.text(l10n.reportReasonSpam));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();

      verify(
        () => mockReportingService.reportContent(
          eventId: any(named: 'eventId'),
          authorPubkey: any(named: 'authorPubkey'),
          reason: any(named: 'reason'),
          details: any(named: 'details'),
          sourceRelay: any(named: 'sourceRelay'),
          additionalContext: any(named: 'additionalContext'),
          hashtags: any(named: 'hashtags'),
          moderationContent: any(named: 'moderationContent'),
          moderationTags: any(named: 'moderationTags'),
        ),
      ).called(1);
    });

    testWidgets('video report forwards the source relay to reportContent', (
      tester,
    ) async {
      const sourceRelay = 'wss://relay.staging.dvines.org';
      testVideo = testVideo.copyWith(sourceRelay: sourceRelay);

      await setLargeSurface(tester);
      await openReportDialog(tester);

      await tester.tap(find.text(l10n.reportReasonSpam));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();

      verify(
        () => mockReportingService.reportContent(
          eventId: any(named: 'eventId'),
          authorPubkey: any(named: 'authorPubkey'),
          reason: any(named: 'reason'),
          details: any(named: 'details'),
          sourceRelay: sourceRelay,
          additionalContext: any(named: 'additionalContext'),
          hashtags: any(named: 'hashtags'),
          moderationContent: any(named: 'moderationContent'),
          moderationTags: any(named: 'moderationTags'),
        ),
      ).called(1);
    });

    testWidgets('successful report shows the confirmation view', (
      tester,
    ) async {
      await setLargeSurface(tester);
      await openReportDialog(tester);

      await tester.tap(find.text(l10n.reportReasonHarassment));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.reportReceivedTitle), findsOneWidget);
      expect(find.text(l10n.reportReceivedThankYou), findsOneWidget);
    });

    testWidgets(
      'Submit button enters loading state while submission is in progress '
      '(prevents double-tap duplicate Kind 1984)',
      (tester) async {
        final completer = Completer<ReportResult>();
        when(
          () => mockReportingService.reportContent(
            eventId: any(named: 'eventId'),
            authorPubkey: any(named: 'authorPubkey'),
            reason: any(named: 'reason'),
            details: any(named: 'details'),
            sourceRelay: any(named: 'sourceRelay'),
            additionalContext: any(named: 'additionalContext'),
            hashtags: any(named: 'hashtags'),
            moderationContent: any(named: 'moderationContent'),
            moderationTags: any(named: 'moderationTags'),
          ),
        ).thenAnswer((_) => completer.future);

        await setLargeSurface(tester);
        await openReportDialog(tester);

        await tester.tap(find.text(l10n.reportReasonSpam));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
        await tester.pump();

        final submitBtn = tester.widget<DivineButton>(
          find.widgetWithText(DivineButton, l10n.reportSubmit),
        );
        expect(
          submitBtn.isLoading,
          isTrue,
          reason: 'Button must show loading state during submission',
        );

        completer.complete(
          ReportResult.createSuccess(
            'test_report_id',
            delivery: ReportDelivery.queued,
          ),
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets('failed report shows inline error', (tester) async {
      when(
        () => mockReportingService.reportContent(
          eventId: any(named: 'eventId'),
          authorPubkey: any(named: 'authorPubkey'),
          reason: any(named: 'reason'),
          details: any(named: 'details'),
          sourceRelay: any(named: 'sourceRelay'),
          additionalContext: any(named: 'additionalContext'),
          hashtags: any(named: 'hashtags'),
          moderationContent: any(named: 'moderationContent'),
          moderationTags: any(named: 'moderationTags'),
        ),
      ).thenAnswer(
        (_) async =>
            ReportResult.failure('moderation-api says: quota exceeded'),
      );

      await setLargeSurface(tester);
      await openReportDialog(tester);

      await tester.tap(find.text(l10n.reportReasonSpam));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.reportFailed), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      // #3589: the moderation service's own prose is arbitrary
      // server-controlled text and must not reach Divine's error surface.
      expect(find.textContaining('moderation-api'), findsNothing);
      expect(find.textContaining('quota exceeded'), findsNothing);
    });

    testWidgets('exception during report shows inline error', (tester) async {
      when(
        () => mockReportingService.reportContent(
          eventId: any(named: 'eventId'),
          authorPubkey: any(named: 'authorPubkey'),
          reason: any(named: 'reason'),
          details: any(named: 'details'),
          sourceRelay: any(named: 'sourceRelay'),
          additionalContext: any(named: 'additionalContext'),
          hashtags: any(named: 'hashtags'),
          moderationContent: any(named: 'moderationContent'),
          moderationTags: any(named: 'moderationTags'),
        ),
      ).thenThrow(Exception('Network error'));

      await setLargeSurface(tester);
      await openReportDialog(tester);

      await tester.tap(find.text(l10n.reportReasonSpam));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.reportFailed), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.textContaining('Network error'), findsNothing);
      expect(find.textContaining('Exception'), findsNothing);
    });

    testWidgets(
      'bottom sheet path keeps report errors inline instead of using snackbars',
      (tester) async {
        when(
          () => mockReportingService.reportContent(
            eventId: any(named: 'eventId'),
            authorPubkey: any(named: 'authorPubkey'),
            reason: any(named: 'reason'),
            details: any(named: 'details'),
            sourceRelay: any(named: 'sourceRelay'),
            additionalContext: any(named: 'additionalContext'),
            hashtags: any(named: 'hashtags'),
            moderationContent: any(named: 'moderationContent'),
            moderationTags: any(named: 'moderationTags'),
          ),
        ).thenAnswer((_) async => ReportResult.failure('Server error'));

        await setLargeSurface(tester);
        await openBottomSheetReport(tester);

        await tester.tap(find.text(l10n.reportReasonSpam));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
        await tester.pumpAndSettle();

        expect(find.text(l10n.reportFailed), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets(
      'submit failure surfaces the error on screen without scrolling',
      (tester) async {
        when(
          () => mockReportingService.reportContent(
            eventId: any(named: 'eventId'),
            authorPubkey: any(named: 'authorPubkey'),
            reason: any(named: 'reason'),
            details: any(named: 'details'),
            sourceRelay: any(named: 'sourceRelay'),
            additionalContext: any(named: 'additionalContext'),
            hashtags: any(named: 'hashtags'),
            moderationContent: any(named: 'moderationContent'),
            moderationTags: any(named: 'moderationTags'),
          ),
        ).thenAnswer((_) async => ReportResult.failure('Server error'));

        // A real phone, not the roomy default surface: the eleven reason
        // cards overflow here the way they do on device.
        const screen = Size(412, 915);
        await tester.binding.setSurfaceSize(screen);
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await openBottomSheetReport(tester);

        // Pick the first reason so the user never has to scroll — the pinned
        // submit action is reachable from offset zero.
        await tester.tap(find.text(l10n.reportReasonSpam));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
        await tester.pumpAndSettle();

        final errorRect = tester.getRect(
          find.text(l10n.reportFailed),
        );
        expect(
          errorRect.bottom,
          lessThanOrEqualTo(screen.height),
          reason:
              'The error must be visible where the user tapped. Rendered at '
              'the end of the scroll content it lands far below the fold and '
              'the failed submit looks like it did nothing.',
        );
        expect(errorRect.top, greaterThanOrEqualTo(0));
      },
    );

    for (final keyboardAlreadyUp in [true, false]) {
      testWidgets(
        'Other with no note shows its error inside the note box, scrolled '
        'into view above the Report button '
        '(keyboard ${keyboardAlreadyUp ? 'already up' : 'opens after'})',
        (tester) async {
          // A real phone with the keyboard up: the note box under Other, the
          // last card, sits behind the footer unless something scrolls it.
          tester.view.physicalSize = const Size(412, 915);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await openBottomSheetReport(tester);
          await tester.ensureVisible(find.text(l10n.reportReasonOther));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.reportReasonOther));
          await tester.pumpAndSettle();
          const keyboard = FakeViewPadding(bottom: 336);
          if (keyboardAlreadyUp) {
            tester.view.viewInsets = keyboard;
            await tester.pumpAndSettle();
          }

          await tester.tap(
            find.widgetWithText(DivineButton, l10n.reportSubmit),
          );
          await tester.pumpAndSettle();
          if (!keyboardAlreadyUp) {
            // The reporter had dismissed it; the tap focuses the note again.
            tester.view.viewInsets = keyboard;
            await tester.pumpAndSettle();
          }

          final error = find.text(l10n.reportOtherRequiresDetails);
          expect(
            find.descendant(
              of: find.byType(SingleChildScrollView),
              matching: error,
            ),
            findsOneWidget,
            reason: 'the error is about the note, so it sits with the note',
          );
          final errorRect = tester.getRect(error);
          expect(
            errorRect.top,
            greaterThanOrEqualTo(tester.getRect(find.byType(TextField)).bottom),
            reason: 'under the field it asks the reporter to fill in',
          );
          expect(
            errorRect.bottom,
            lessThanOrEqualTo(
              tester
                  .getRect(find.widgetWithText(DivineButton, l10n.reportSubmit))
                  .top,
            ),
            reason:
                'visible above the pinned footer, or the Report tap looks like '
                'it did nothing',
          );
        },
      );
    }

    testWidgets(
      'once the reporter scrolls away from the missing-note error, closing '
      'the keyboard does not drag them back to it',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await openBottomSheetReport(tester);
        await tester.ensureVisible(find.text(l10n.reportReasonOther));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.reportReasonOther));
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 336);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
        await tester.pumpAndSettle();
        expect(find.text(l10n.reportOtherRequiresDetails), findsOneWidget);

        // Back up to re-read the reasons, then put the keyboard away.
        final position = tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(SingleChildScrollView),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position;
        position.jumpTo(0);
        await tester.pumpAndSettle();
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();

        expect(
          position.pixels,
          0,
          reason:
              'a bigger view gives the reporter room; it is no reason to '
              'move them',
        );
      },
    );

    testWidgets(
      "the note field's own scrolling does not move a reporter who scrolled "
      'away from the missing-note error',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await openBottomSheetReport(tester);
        await tester.ensureVisible(find.text(l10n.reportReasonOther));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.reportReasonOther));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
        await tester.pumpAndSettle();

        final position = tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(SingleChildScrollView),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position;
        position.jumpTo(0);
        await tester.pumpAndSettle();

        // What the multiline field's inner scrollable sends as it resizes:
        // a much smaller view, from below this form's own.
        final fieldContext = tester.element(
          find.descendant(
            of: find.byType(TextField),
            matching: find.byType(Scrollable),
          ),
        );
        ScrollMetricsNotification(
          metrics: FixedScrollMetrics(
            minScrollExtent: 0,
            maxScrollExtent: 0,
            pixels: 0,
            viewportDimension: 24,
            axisDirection: AxisDirection.down,
            devicePixelRatio: 1,
          ),
          context: fieldContext,
        ).dispatch(fieldContext);
        await tester.pumpAndSettle();

        expect(position.pixels, 0);
      },
    );

    testWidgets(
      'tapping Report again under Other with no note announces the error '
      'again',
      (tester) async {
        final announcements = <String>[];
        tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              (Object? message) async {
                if (message is Map && message['type'] == 'announce') {
                  final data = message['data'];
                  if (data is Map) announcements.add('${data['message']}');
                }
                return null;
              },
            );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger
              .setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility,
                null,
              ),
        );

        await setLargeSurface(tester);
        await openBottomSheetReport(tester);
        await tester.ensureVisible(find.text(l10n.reportReasonOther));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.reportReasonOther));
        await tester.pumpAndSettle();

        final report = find.widgetWithText(DivineButton, l10n.reportSubmit);
        await tester.tap(report);
        await tester.pumpAndSettle();
        expect(
          announcements,
          isNot(contains(l10n.reportOtherRequiresDetails)),
          reason:
              'the first time, the live region speaks; saying it twice '
              'would read the error double',
        );

        await tester.tap(report);
        await tester.pumpAndSettle();
        expect(
          announcements.where((m) => m == l10n.reportOtherRequiresDetails),
          hasLength(1),
          reason:
              'the error is already on screen, so the live region stays '
              'quiet; without this a repeat tap says nothing',
        );
      },
    );

    testWidgets('the inline error announces its message once', (tester) async {
      final handle = tester.ensureSemantics();

      await setLargeSurface(tester);
      await openBottomSheetReport(tester);

      await tester.ensureVisible(find.text(l10n.reportReasonOther));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.reportReasonOther));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();

      final error = tester.getSemantics(
        find.text(l10n.reportOtherRequiresDetails),
      );

      // `container: true` already absorbs the Text, so a `label:` on the
      // annotation would prepend a second copy and a screen reader would
      // read the whole error twice.
      expect(error.label, l10n.reportOtherRequiresDetails);
      expect(
        error.getSemanticsData().flagsCollection.isLiveRegion,
        isTrue,
        reason: 'The error appears without focus moving, so it must announce',
      );

      handle.dispose();
    });

    testWidgets(
      'bottom sheet path surfaces validation errors inline without snackbars',
      (tester) async {
        await setLargeSurface(tester);
        await openBottomSheetReport(tester);

        await tester.ensureVisible(find.text(l10n.reportReasonOther));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.reportReasonOther));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
        await tester.pumpAndSettle();

        expect(find.text(l10n.reportOtherRequiresDetails), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets('dragging the sheet content down dismisses the sheet', (
      tester,
    ) async {
      await setLargeSurface(tester);
      await openBottomSheetReport(tester);

      expect(find.text(l10n.reportWhyReporting), findsOneWidget);

      // The sheet's scroll view must run on the DraggableScrollableSheet's
      // own controller — with a private one the drag never reaches the sheet
      // and the report form traps the user.
      await tester.drag(
        find.text(l10n.reportWhyReporting),
        const Offset(0, 600),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.reportWhyReporting), findsNothing);
    });

    testWidgets('Other reason with details submits successfully', (
      tester,
    ) async {
      await setLargeSurface(tester);
      await openReportDialog(tester);

      await tester.tap(find.text(l10n.reportReasonOther));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Custom report details');
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();

      verify(
        () => mockReportingService.reportContent(
          eventId: any(named: 'eventId'),
          authorPubkey: any(named: 'authorPubkey'),
          reason: ContentFilterReason.other,
          details: 'Custom report details',
          sourceRelay: any(named: 'sourceRelay'),
          additionalContext: any(named: 'additionalContext'),
          hashtags: any(named: 'hashtags'),
          moderationContent: any(named: 'moderationContent'),
          moderationTags: any(named: 'moderationTags'),
        ),
      ).called(1);
    });
  });

  group('$ReportContentDialog note', () {
    Widget buildSubject() => testProviderScope(
      mockNostrService: createMockNostrService(),
      additionalOverrides: [
        contentReportingServiceProvider.overrideWith(
          (ref) async => mockReportingService,
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ReportContentDialog(video: testVideo)),
      ),
    );

    Future<void> pick(WidgetTester tester, ContentFilterReason reason) async {
      await scrollUntilTappable(
        tester,
        find.text(l10n.reportReasonTitle(reason)),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text(l10n.reportReasonTitle(reason)));
      await tester.pumpAndSettle();
    }

    Future<void> submit(WidgetTester tester) async {
      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();
    }

    /// The note handed to the reporting service by the one submit.
    String sentNote() =>
        verify(
              () => mockReportingService.reportContent(
                eventId: any(named: 'eventId'),
                authorPubkey: any(named: 'authorPubkey'),
                reason: any(named: 'reason'),
                details: captureAny(named: 'details'),
                sourceRelay: any(named: 'sourceRelay'),
                additionalContext: any(named: 'additionalContext'),
                hashtags: any(named: 'hashtags'),
                moderationContent: any(named: 'moderationContent'),
                moderationTags: any(named: 'moderationTags'),
              ),
            ).captured.single
            as String;

    void verifyNothingSent() => verifyNever(
      () => mockReportingService.reportContent(
        eventId: any(named: 'eventId'),
        authorPubkey: any(named: 'authorPubkey'),
        reason: any(named: 'reason'),
        details: any(named: 'details'),
        sourceRelay: any(named: 'sourceRelay'),
        additionalContext: any(named: 'additionalContext'),
        hashtags: any(named: 'hashtags'),
        moderationContent: any(named: 'moderationContent'),
        moderationTags: any(named: 'moderationTags'),
      ),
    );

    for (final reason in contentReportReasons.where(
      (reason) => reason != ContentFilterReason.other,
    )) {
      testWidgets('$reason with no note submits an empty note, not the '
          "reason's label", (tester) async {
        await setLargeSurface(tester);
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await pick(tester, reason);
        await submit(tester);

        expect(sentNote(), isEmpty);
        expect(find.text(l10n.reportOtherRequiresDetails), findsNothing);
      });
    }

    testWidgets('a note under a reason other than Other is sent', (
      tester,
    ) async {
      await setLargeSurface(tester);
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await pick(tester, ContentFilterReason.spam);
      await tester.enterText(find.byType(TextField), '  weird DM  ');
      await submit(tester);

      expect(sentNote(), 'weird DM');
    });

    for (final note in ['', '   \n  ']) {
      testWidgets('Other with the note ${jsonEncode(note)} is blocked', (
        tester,
      ) async {
        await setLargeSurface(tester);
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await pick(tester, ContentFilterReason.other);
        await tester.enterText(find.byType(TextField), note);
        await submit(tester);

        expect(find.text(l10n.reportOtherRequiresDetails), findsOneWidget);
        verifyNothingSent();
      });
    }

    testWidgets(
      'a note typed under Other is still on screen after switching reasons, '
      'and the sent note is exactly that visible text',
      (tester) async {
        await setLargeSurface(tester);
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await pick(tester, ContentFilterReason.other);
        await tester.enterText(find.byType(TextField), 'typed under Other');
        await pick(tester, ContentFilterReason.spam);

        final visible = tester
            .widget<TextField>(find.byType(TextField))
            .controller!
            .text;
        expect(find.text('typed under Other'), findsOneWidget);

        await submit(tester);

        expect(sentNote(), visible.trim());
      },
    );

    testWidgets(
      'picking a reason keeps the same cards, so the selection animates and '
      'a screen reader stays on the card it tapped',
      (tester) async {
        await setLargeSurface(tester);
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        State<StatefulWidget> cardState(ContentFilterReason reason) =>
            tester.state(
              find
                  .ancestor(
                    of: find.text(l10n.reportReasonTitle(reason)),
                    matching: find.byType(AnimatedContainer),
                  )
                  .first,
            );

        final spam = cardState(ContentFilterReason.spam);
        final harassment = cardState(ContentFilterReason.harassment);

        await pick(tester, ContentFilterReason.spam);
        expect(identical(cardState(ContentFilterReason.spam), spam), isTrue);

        await pick(tester, ContentFilterReason.harassment);
        expect(
          identical(cardState(ContentFilterReason.harassment), harassment),
          isTrue,
        );
        expect(
          identical(cardState(ContentFilterReason.spam), spam),
          isTrue,
          reason: 'the card that lost the selection is the same card too',
        );
      },
    );

    testWidgets('the missing-note error clears once the reporter types, '
        'and when they pick another reason', (tester) async {
      await setLargeSurface(tester);
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await pick(tester, ContentFilterReason.other);
      await submit(tester);
      expect(find.text(l10n.reportOtherRequiresDetails), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'w');
      await tester.pumpAndSettle();
      expect(find.text(l10n.reportOtherRequiresDetails), findsNothing);

      await tester.enterText(find.byType(TextField), '');
      await submit(tester);
      expect(find.text(l10n.reportOtherRequiresDetails), findsOneWidget);

      await pick(tester, ContentFilterReason.spam);
      expect(find.text(l10n.reportOtherRequiresDetails), findsNothing);
    });

    testWidgets(
      'switching reasons moves the note box itself, so its state comes '
      'along: the keyboard and the limit-reached notice stay',
      (tester) async {
        await setLargeSurface(tester);
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await pick(tester, ContentFilterReason.other);
        await tester.enterText(
          find.byType(TextField),
          'a' * (BugReportConfig.maxFreeTextFieldLength + 1),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.supportFieldLimitReached), findsOneWidget);

        await pick(tester, ContentFilterReason.spam);

        expect(
          find.text(l10n.supportFieldLimitReached),
          findsOneWidget,
          reason:
              'the text is still at the limit, so rebuilding the box fresh '
              'under the new reason must not drop the notice',
        );
        expect(
          tester.widget<EditableText>(find.byType(EditableText)).focusNode,
          isA<FocusNode>().having((n) => n.hasFocus, 'hasFocus', isTrue),
          reason: 'a reporter mid-sentence must not lose the keyboard',
        );
      },
    );
  });

  group('$ReportContentDialog note focus', () {
    Widget buildSheetSubject() {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () =>
                      ReportContentDialog.show(context, video: testVideo),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ],
      );
      return testProviderScope(
        mockNostrService: createMockNostrService(),
        additionalOverrides: [
          contentReportingServiceProvider.overrideWith(
            (ref) async => mockReportingService,
          ),
        ],
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    for (final reason in [
      ContentFilterReason.spam,
      ContentFilterReason.other,
    ]) {
      testWidgets('focusing the note under $reason grows the sheet so the '
          'field has room above the keyboard', (tester) async {
        // A phone-sized surface, so the reason list overflows as on device.
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(buildSheetSubject());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        final sheetTop = tester.getRect(find.byType(ReportContentDialog)).top;

        await tester.ensureVisible(find.text(l10n.reportReasonTitle(reason)));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.reportReasonTitle(reason)));
        await tester.pumpAndSettle();

        final focusNode = tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode;
        if (reason == ContentFilterReason.other) {
          expect(
            focusNode.hasFocus,
            isTrue,
            reason: 'Other requires a note, so it focuses the field itself',
          );
        } else {
          expect(
            focusNode.hasFocus,
            isFalse,
            reason: 'an optional note must not pop the keyboard on its own',
          );
          expect(
            tester.getRect(find.byType(ReportContentDialog)).top,
            sheetTop,
            reason: 'picking a reason alone leaves the sheet where it was',
          );
          // The reporter taps into the note.
          focusNode.requestFocus();
          await tester.pumpAndSettle();
        }

        expect(
          tester.getRect(find.byType(ReportContentDialog)).top,
          lessThan(sheetTop),
          reason: 'the sheet grows toward full height once the note has focus',
        );
      });
    }
  });

  group('list report (showForList path)', () {
    late MockNostrClient mockNostrClient;
    // Full-length hex, never truncated.
    final listEventId = 'e' * 64;
    final listAuthor = 'b' * 64;

    setUp(() {
      mockNostrClient = createMockNostrService();
      when(() => mockNostrClient.publicKey).thenReturn('test_pubkey_hex');
    });

    Future<void> openListReport(
      WidgetTester tester, {
      ReportedListKind kind = ReportedListKind.videos,
    }) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => ReportContentDialog.showForList(
                    context,
                    kind: kind,
                    eventId: listEventId,
                    authorPubkey: listAuthor,
                    dTag: 'faves',
                    title: 'Best skate clips',
                  ),
                  child: const Text('Open List Report'),
                ),
              ),
            ),
          ),
        ],
      );
      await tester.pumpWidget(
        testProviderScope(
          mockNostrService: mockNostrClient,
          additionalOverrides: [
            contentReportingServiceProvider.overrideWith(
              (ref) async => mockReportingService,
            ),
            contentBlocklistRepositoryProvider.overrideWith(
              (ref) => mockBlocklistRepository,
            ),
          ],
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open List Report'));
      await tester.pumpAndSettle();
    }

    testWidgets('offers only the reasons that fit a list', (tester) async {
      await setLargeSurface(tester);
      await openListReport(tester);

      for (final offered in [
        l10n.reportReasonSpam,
        l10n.reportReasonHarassment,
        l10n.reportReasonViolence,
        l10n.reportReasonSexualContent,
        l10n.reportReasonFalseInfo,
        l10n.reportReasonChildSafety,
        l10n.reportReasonCsam,
        l10n.reportReasonOther,
      ]) {
        expect(find.text(offered), findsOneWidget, reason: offered);
      }
      for (final withheld in [
        l10n.reportReasonImpersonation,
        l10n.reportReasonCopyright,
        l10n.reportReasonAiGenerated,
        l10n.reportReasonUnderageUser,
      ]) {
        expect(find.text(withheld), findsNothing, reason: withheld);
      }
    });

    for (final kind in ReportedListKind.values) {
      testWidgets(
        'files the ${kind.name} list report against its event, author and coordinate',
        (tester) async {
          await setLargeSurface(tester);
          await openListReport(tester, kind: kind);

          await tester.tap(find.text(l10n.reportReasonHarassment));
          await tester.pumpAndSettle();
          await tester.tap(
            find.widgetWithText(DivineButton, l10n.reportSubmit),
          );
          await tester.pumpAndSettle();

          final context = verify(
            () => mockReportingService.reportContent(
              eventId: listEventId,
              authorPubkey: listAuthor,
              reason: ContentFilterReason.harassment,
              details: any(named: 'details'),
              sourceRelay: any(named: 'sourceRelay'),
              moderationContent: any(named: 'moderationContent'),
              moderationTags: any(named: 'moderationTags'),
              additionalContext: captureAny(named: 'additionalContext'),
              addressableCoordinate: '${kind.nostrKind}:$listAuthor:faves',
            ),
          ).captured.single;
          expect(context, contains('Best skate clips'));
        },
      );
    }
  });

  group('moderation DM integration', () {
    late MockNostrClient mockNostrClient;
    late _MockDmRepository mockDmRepository;

    late _MockModerationLabelService mockModerationLabelService;

    /// When set, holds `contentReportingServiceProvider` unresolved so a test
    /// can act inside the await `_submitReport` performs before it publishes.
    Completer<ContentReportingService>? serviceGate;

    setUp(() {
      mockNostrClient = createMockNostrService();
      mockDmRepository = _MockDmRepository();
      mockModerationLabelService = _MockModerationLabelService();
      serviceGate = null;

      when(() => mockNostrClient.publicKey).thenReturn('test_pubkey_hex');
      when(
        () => mockModerationLabelService.divineModerationPubkeyHex,
      ).thenReturn(ModerationLabelService.fallbackModerationPubkeyHex);
      when(
        () => mockDmRepository.sendMessage(
          recipientPubkey: any(named: 'recipientPubkey'),
          content: any(named: 'content'),
          replyToId: any(named: 'replyToId'),
          skipNip04Fallback: any(named: 'skipNip04Fallback'),
          additionalTags: any(named: 'additionalTags'),
        ),
      ).thenAnswer(
        (_) async => NIP17SendResult.success(
          rumorEventId: 'dm_rumor_id',
          messageEventId: 'dm_event_id',
          recipientPubkey: ModerationLabelService.fallbackModerationPubkeyHex,
        ),
      );
    });

    Widget buildSubject() {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) =>
                        Material(child: ReportContentDialog(video: testVideo)),
                  ),
                  child: const Text('Open Report'),
                ),
              ),
            ),
          ),
        ],
      );

      return testProviderScope(
        mockNostrService: mockNostrClient,
        mockModerationLabelService: mockModerationLabelService,
        additionalOverrides: [
          contentReportingServiceProvider.overrideWith(
            (ref) => serviceGate?.future ?? Future.value(mockReportingService),
          ),
          contentBlocklistRepositoryProvider.overrideWith(
            (ref) => mockBlocklistRepository,
          ),
          dmRepositoryProvider.overrideWithValue(mockDmRepository),
        ],
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    /// Scrolls the reason list to [reasonLabel] and selects it.
    Future<void> selectReason(WidgetTester tester, String reasonLabel) async {
      await scrollUntilTappable(
        tester,
        find.text(reasonLabel),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text(reasonLabel));
      await tester.pumpAndSettle();
    }

    Future<void> openAndSubmitReport(
      WidgetTester tester, {
      String? reasonLabel,
    }) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Report'));
      await tester.pumpAndSettle();

      await selectReason(tester, reasonLabel ?? l10n.reportReasonSpam);

      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'confirms a queued report without starting screen-owned network work',
      (tester) async {
        await setLargeSurface(tester);
        await openAndSubmitReport(tester);
        expect(find.text(l10n.reportReceivedTitle), findsOneWidget);
        verifyNever(
          () => mockDmRepository.sendMessage(
            recipientPubkey: any(named: 'recipientPubkey'),
            content: any(named: 'content'),
            skipNip04Fallback: any(named: 'skipNip04Fallback'),
            additionalTags: any(named: 'additionalTags'),
          ),
        );
        await tester.tap(find.text(l10n.reportClose));
        await tester.pumpAndSettle();
        expect(find.text('Open Report'), findsOneWidget);
      },
    );

    Widget buildSubjectWithAuth(MockAuthService auth) {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) =>
                        Material(child: ReportContentDialog(video: testVideo)),
                  ),
                  child: const Text('Open Report'),
                ),
              ),
            ),
          ),
        ],
      );

      return testProviderScope(
        mockNostrService: mockNostrClient,
        mockAuthService: auth,
        mockModerationLabelService: mockModerationLabelService,
        additionalOverrides: [
          contentReportingServiceProvider.overrideWith(
            (ref) async => mockReportingService,
          ),
          dmRepositoryProvider.overrideWithValue(mockDmRepository),
        ],
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    Future<void> openSubmitWithAuth(
      WidgetTester tester,
      MockAuthService a,
    ) async {
      await tester.pumpWidget(buildSubjectWithAuth(a));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.reportReasonSpam));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'shows the "Message the moderation team" affordance when signed in',
      (tester) async {
        final mockAuth = createMockAuthService();
        when(
          () => mockAuth.currentPublicKeyHex,
        ).thenReturn(syntheticTestPubkey);

        await setLargeSurface(tester);
        await openSubmitWithAuth(tester, mockAuth);

        expect(find.text(l10n.reportContactModeration), findsOneWidget);
      },
    );

    testWidgets('hides the contact-moderation affordance when signed out', (
      tester,
    ) async {
      // createMockAuthService stubs currentPublicKeyHex -> null.
      await setLargeSurface(tester);
      await openSubmitWithAuth(tester, createMockAuthService());

      expect(find.text(l10n.reportReceivedTitle), findsOneWidget);
      expect(find.text(l10n.reportContactModeration), findsNothing);
    });

    testWidgets(
      'report succeeds when DM send throws (unauthenticated/no keys)',
      (tester) async {
        final noKeysDmRepo = _MockDmRepository();
        when(
          () => noKeysDmRepo.sendMessage(
            recipientPubkey: any(named: 'recipientPubkey'),
            content: any(named: 'content'),
            replyToId: any(named: 'replyToId'),
            skipNip04Fallback: any(named: 'skipNip04Fallback'),
            additionalTags: any(named: 'additionalTags'),
          ),
        ).thenThrow(Exception('No keys available'));

        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => Material(
                        child: ReportContentDialog(video: testVideo),
                      ),
                    ),
                    child: const Text('Open Report'),
                  ),
                ),
              ),
            ),
          ],
        );

        await setLargeSurface(tester);
        await tester.pumpWidget(
          testProviderScope(
            mockNostrService: mockNostrClient,
            additionalOverrides: [
              contentReportingServiceProvider.overrideWith(
                (ref) async => mockReportingService,
              ),
              dmRepositoryProvider.overrideWithValue(noKeysDmRepo),
            ],
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open Report'));
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.reportReasonSpam));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
        await tester.pumpAndSettle();

        expect(find.text(l10n.reportReceivedTitle), findsOneWidget);
        verifyNever(
          () => mockDmRepository.sendMessage(
            recipientPubkey: any(named: 'recipientPubkey'),
            content: any(named: 'content'),
            replyToId: any(named: 'replyToId'),
            skipNip04Fallback: any(named: 'skipNip04Fallback'),
            additionalTags: any(named: 'additionalTags'),
          ),
        );
      },
    );
  });

  group('moderation DM integration (showForMessage path)', () {
    late MockNostrClient mockNostrClient;
    late _MockDmRepository mockDmRepository;
    late _MockModerationLabelService mockModerationLabelService;

    const testMessageId =
        'aaaa1111bbbb2222cccc3333dddd4444eeee5555ffff6666aaaa1111bbbb2222';
    const testSenderPubkey = syntheticTestPubkey;

    setUp(() {
      mockNostrClient = createMockNostrService();
      mockDmRepository = _MockDmRepository();
      mockModerationLabelService = _MockModerationLabelService();

      when(() => mockNostrClient.publicKey).thenReturn('test_pubkey_hex');
      when(
        () => mockModerationLabelService.divineModerationPubkeyHex,
      ).thenReturn(ModerationLabelService.fallbackModerationPubkeyHex);
      when(
        () => mockDmRepository.sendMessage(
          recipientPubkey: any(named: 'recipientPubkey'),
          content: any(named: 'content'),
          replyToId: any(named: 'replyToId'),
          skipNip04Fallback: any(named: 'skipNip04Fallback'),
          additionalTags: any(named: 'additionalTags'),
        ),
      ).thenAnswer(
        (_) async => NIP17SendResult.success(
          rumorEventId: 'dm_rumor_id',
          messageEventId: 'dm_event_id',
          recipientPubkey: ModerationLabelService.fallbackModerationPubkeyHex,
        ),
      );
    });

    Widget buildMessageReportSubject() {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => Material(
                      child: ReportContentDialog(
                        eventId: testMessageId,
                        authorPubkey: testSenderPubkey,
                        moderationKindLabel: 'DM Message Report',
                        moderationEventLabel: 'Message ID',
                      ),
                    ),
                  ),
                  child: const Text('Open Report'),
                ),
              ),
            ),
          ),
        ],
      );

      return testProviderScope(
        mockNostrService: mockNostrClient,
        mockModerationLabelService: mockModerationLabelService,
        additionalOverrides: [
          contentReportingServiceProvider.overrideWith(
            (ref) async => mockReportingService,
          ),
          contentBlocklistRepositoryProvider.overrideWith(
            (ref) => mockBlocklistRepository,
          ),
          dmRepositoryProvider.overrideWithValue(mockDmRepository),
        ],
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    Future<void> openAndSubmitMessageReport(WidgetTester tester) async {
      await tester.pumpWidget(buildMessageReportSubject());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Report'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.reportReasonSpam));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();
    }

    testWidgets('does not offer impersonation for a single message', (
      tester,
    ) async {
      await setLargeSurface(tester);
      await tester.pumpWidget(buildMessageReportSubject());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Report'));
      await tester.pumpAndSettle();

      expect(find.text(l10n.reportReasonSpam), findsOneWidget);
      expect(
        find.text(l10n.reportReasonImpersonation, skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets(
      'moderation DM body uses DM Message Report header and Message ID label',
      (tester) async {
        await setLargeSurface(tester);
        await openAndSubmitMessageReport(tester);

        final captured = verify(
          () => mockReportingService.reportContent(
            eventId: any(named: 'eventId'),
            authorPubkey: any(named: 'authorPubkey'),
            sourceRelay: any(named: 'sourceRelay'),
            reason: any(named: 'reason'),
            details: any(named: 'details'),
            moderationContent: captureAny(named: 'moderationContent'),
            moderationTags: any(named: 'moderationTags'),
          ),
        ).captured;

        final dmContent = captured.single as String;
        expect(
          dmContent,
          contains('DM Message Report'),
          reason:
              'header should distinguish message reports from video reports',
        );
        expect(
          dmContent,
          contains('Message ID: $testMessageId'),
          reason: 'event-id line should be labeled "Message ID:" not "Event:"',
        );
        expect(
          dmContent,
          isNot(contains('Content Report')),
          reason: 'video-report header must not leak into message-report body',
        );
        expect(
          dmContent,
          isNot(contains('Event: $testMessageId')),
          reason: 'video-report event-id label must not leak into message body',
        );
      },
    );
  });

  group('user report (showForUser path)', () {
    late MockNostrClient mockNostrClient;
    late _MockDmRepository mockDmRepository;
    late _MockModerationLabelService mockModerationLabelService;

    const testUserPubkey = syntheticTestPubkey;

    setUp(() {
      mockNostrClient = createMockNostrService();
      mockDmRepository = _MockDmRepository();
      mockModerationLabelService = _MockModerationLabelService();

      when(() => mockNostrClient.publicKey).thenReturn('test_pubkey_hex');
      when(
        () => mockModerationLabelService.divineModerationPubkeyHex,
      ).thenReturn(ModerationLabelService.fallbackModerationPubkeyHex);
      when(
        () => mockDmRepository.sendMessage(
          recipientPubkey: any(named: 'recipientPubkey'),
          content: any(named: 'content'),
          replyToId: any(named: 'replyToId'),
          skipNip04Fallback: any(named: 'skipNip04Fallback'),
          additionalTags: any(named: 'additionalTags'),
        ),
      ).thenAnswer(
        (_) async => NIP17SendResult.success(
          rumorEventId: 'dm_rumor_id',
          messageEventId: 'dm_event_id',
          recipientPubkey: ModerationLabelService.fallbackModerationPubkeyHex,
        ),
      );
    });

    Widget buildUserReportSubject({VideoEvent? video}) {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => Material(
                      child: ReportContentDialog(
                        video: video,
                        userPubkey: testUserPubkey,
                        moderationKindLabel: 'User Report',
                        moderationEventLabel: 'User Pubkey',
                      ),
                    ),
                  ),
                  child: const Text('Open Report'),
                ),
              ),
            ),
          ),
        ],
      );

      return testProviderScope(
        mockNostrService: mockNostrClient,
        mockModerationLabelService: mockModerationLabelService,
        additionalOverrides: [
          contentReportingServiceProvider.overrideWith(
            (ref) async => mockReportingService,
          ),
          contentBlocklistRepositoryProvider.overrideWith(
            (ref) => mockBlocklistRepository,
          ),
          dmRepositoryProvider.overrideWithValue(mockDmRepository),
        ],
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    Future<void> openAndSubmitUserReport(
      WidgetTester tester, {
      VideoEvent? video,
    }) async {
      await tester.pumpWidget(buildUserReportSubject(video: video));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Report'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.reportReasonHarassment));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();
    }

    testWidgets('submits an impersonation report against the account', (
      tester,
    ) async {
      await setLargeSurface(tester);
      await tester.pumpWidget(buildUserReportSubject());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Report'));
      await tester.pumpAndSettle();

      expect(find.text(l10n.reportReasonImpersonation), findsOneWidget);
      expect(find.text(l10n.reportReasonImpersonationSubtitle), findsOneWidget);
      await tester.tap(find.text(l10n.reportReasonImpersonation));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        'This account is pretending to be me.',
      );
      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();

      final captured = verify(
        () => mockReportingService.reportUser(
          userPubkey: testUserPubkey,
          reason: captureAny(named: 'reason'),
          details: 'This account is pretending to be me.',
          moderationContent: any(named: 'moderationContent'),
          moderationTags: captureAny(named: 'moderationTags'),
        ),
      ).captured;
      expect(find.text(l10n.reportReceivedTitle), findsOneWidget);
      expect(captured[0], ContentFilterReason.impersonation);
      expect(captured[1], contains(equals(['report_type', 'impersonation'])));
      expect(
        captured[1],
        contains(equals(['l', 'NS-impersonation', 'social.nos.ontology'])),
      );
    });

    testWidgets('DM omits sha256 even when a video was also supplied', (
      tester,
    ) async {
      // The constructor permits `video` and `userPubkey` together, and
      // `userPubkey` is what decides the report targets the account. Attaching
      // the video's blob hash anyway would make the backend file a user report
      // against that specific video.
      await setLargeSurface(tester);
      await openAndSubmitUserReport(
        tester,
        video: testVideo.copyWith(sha256: 'a' * 64),
      );

      final tags =
          verify(
                () => mockReportingService.reportUser(
                  userPubkey: any(named: 'userPubkey'),
                  reason: any(named: 'reason'),
                  details: any(named: 'details'),
                  moderationContent: any(named: 'moderationContent'),
                  moderationTags: captureAny(named: 'moderationTags'),
                ),
              ).captured.single
              as List<List<String>>;

      expect(tags.where((tag) => tag.first == 'sha256'), isEmpty);
    });

    testWidgets(
      'submission calls reportUser with the user pubkey and skips reportContent',
      (tester) async {
        await setLargeSurface(tester);
        await openAndSubmitUserReport(tester);

        verify(
          () => mockReportingService.reportUser(
            userPubkey: testUserPubkey,
            reason: ContentFilterReason.harassment,
            details: any(named: 'details'),
            relatedEventIds: any(named: 'relatedEventIds'),
            moderationContent: any(named: 'moderationContent'),
            moderationTags: any(named: 'moderationTags'),
          ),
        ).called(1);

        verifyNever(
          () => mockReportingService.reportContent(
            eventId: any(named: 'eventId'),
            authorPubkey: any(named: 'authorPubkey'),
            reason: any(named: 'reason'),
            details: any(named: 'details'),
            sourceRelay: any(named: 'sourceRelay'),
            additionalContext: any(named: 'additionalContext'),
            hashtags: any(named: 'hashtags'),
            moderationContent: any(named: 'moderationContent'),
            moderationTags: any(named: 'moderationTags'),
          ),
        );
      },
    );

    testWidgets(
      'moderation DM body uses User Report header and names the account by its pubkey',
      (tester) async {
        await setLargeSurface(tester);
        await openAndSubmitUserReport(tester);

        final captured = verify(
          () => mockReportingService.reportUser(
            userPubkey: any(named: 'userPubkey'),
            reason: any(named: 'reason'),
            details: any(named: 'details'),
            moderationContent: captureAny(named: 'moderationContent'),
            moderationTags: any(named: 'moderationTags'),
          ),
        ).captured;

        final dmContent = captured.single as String;
        expect(
          dmContent,
          contains('User Report'),
          reason: 'header should distinguish user reports from content reports',
        );
        expect(
          dmContent,
          contains('User Pubkey: $testUserPubkey'),
          reason: 'moderators need the pubkey itself, not the history key',
        );
        expect(
          dmContent,
          isNot(contains('Content Report')),
          reason: 'content-report header must not leak into user-report body',
        );
      },
    );

    testWidgets('successful user report shows the in-sheet confirmation', (
      tester,
    ) async {
      await setLargeSurface(tester);
      await openAndSubmitUserReport(tester);

      expect(find.text(l10n.reportReceivedTitle), findsOneWidget);
    });
  });

  group('moderation constants', () {
    test('moderation pubkey is a valid 64-character hex string', () {
      expect(
        ModerationLabelService.fallbackModerationPubkeyHex.length,
        equals(64),
      );
      expect(
        RegExp(
          r'^[0-9a-f]{64}$',
        ).hasMatch(ModerationLabelService.fallbackModerationPubkeyHex),
        isTrue,
      );
    });
  });

  group('$ReportContentDialog image insertion (#8210)', () {
    Widget buildSubject({ThemeData? theme}) => ProviderScope(
      overrides: [
        contentReportingServiceProvider.overrideWith(
          (ref) async => mockReportingService,
        ),
      ],
      child: MaterialApp(
        theme: theme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ReportContentDialog(video: testVideo)),
      ),
    );

    Future<void> openDetailsField(
      WidgetTester tester, {
      ThemeData? theme,
    }) async {
      await setLargeSurface(tester);
      await tester.pumpWidget(buildSubject(theme: theme));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.reportReasonOther));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'drops a keyboard-inserted image and shows an honest notice '
      'instead of silently discarding it',
      (tester) async {
        await openDetailsField(tester);

        const reporterWords = 'see the clip I am reporting';
        await tester.enterText(find.byType(TextField), reporterWords);
        await tester.pumpAndSettle();

        await commitKeyboardImage(tester);
        await tester.pumpAndSettle();

        // The image never enters the field: the typed words are untouched and
        // nothing from the inserted content leaks into the report.
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          reporterWords,
        );
        // And the reporter is told, on-surface, that it was not attached.
        expect(find.text(l10n.reportDetailsImageNotAttached), findsOneWidget);
      },
    );

    testWidgets(
      'does not show the not-attached notice until an image is inserted',
      (tester) async {
        await openDetailsField(tester);

        expect(find.text(l10n.reportDetailsImageNotAttached), findsNothing);
      },
    );

    testWidgets(
      'announces to screen readers that the inserted image was not attached',
      (tester) async {
        final announcements = <Map<Object?, Object?>>[];
        tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              (Object? message) async {
                if (message is Map) announcements.add(message);
                return null;
              },
            );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger
              .setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility,
                null,
              ),
        );

        await openDetailsField(tester);
        await tester.enterText(find.byType(TextField), 'x');
        await tester.pumpAndSettle();

        await commitKeyboardImage(tester);
        await tester.pumpAndSettle();

        final announced = announcements
            .where((m) => m['type'] == 'announce')
            .map((m) => (m['data'] as Map?)?['message']);
        expect(
          announced,
          contains(l10n.reportDetailsImageNotAttached),
          reason:
              'a dropped image must be announced to screen readers, not only '
              'shown on screen',
        );
      },
    );

    testWidgets('clears the not-attached notice once the reporter types', (
      tester,
    ) async {
      await openDetailsField(tester);

      await tester.enterText(find.byType(TextField), 'x');
      await tester.pumpAndSettle();
      await commitKeyboardImage(tester);
      await tester.pumpAndSettle();
      expect(find.text(l10n.reportDetailsImageNotAttached), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'the reported clip shows harassment',
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.reportDetailsImageNotAttached), findsNothing);
    });

    testWidgets(
      'paints the not-attached notice in the light palette so a light-mode '
      'reporter can actually read it',
      (tester) async {
        await openDetailsField(tester, theme: VineTheme.lightTheme);

        await commitKeyboardImage(tester);
        await tester.pumpAndSettle();

        final notice = tester.widget<Text>(
          find.text(l10n.reportDetailsImageNotAttached),
        );
        expect(
          notice.style?.color,
          VineTheme.lightColors.onSurfaceVariant,
          reason:
              'The notice is the whole point of the fix. Painted with the '
              'static dark constant it composites to white-on-white on the '
              'light sheet, so a light-mode reporter sees the same silent '
              'drop #8210 set out to end.',
        );
      },
    );

    testWidgets(
      'keeps the not-attached notice across a change of reason, because the '
      'note box stays for every reason',
      (tester) async {
        await openDetailsField(tester);
        await commitKeyboardImage(tester);
        await tester.pumpAndSettle();
        expect(find.text(l10n.reportDetailsImageNotAttached), findsOneWidget);

        await tester.tap(find.text(l10n.reportReasonSpam));
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsOneWidget);

        expect(
          find.text(l10n.reportDetailsImageNotAttached),
          findsOneWidget,
          reason: 'the notice must survive a change of reason',
        );
      },
    );

    testWidgets(
      'renders the not-attached notice above the field, not below, so the '
      'keyboard cannot cover it the moment it fires',
      (tester) async {
        await openDetailsField(tester);
        await commitKeyboardImage(tester);
        await tester.pumpAndSettle();

        final noticeBottom = tester
            .getRect(find.text(l10n.reportDetailsImageNotAttached))
            .bottom;
        final fieldTop = tester.getRect(find.byType(TextField)).top;
        expect(
          noticeBottom,
          lessThanOrEqualTo(fieldTop),
          reason:
              'below the field the notice lands behind the keyboard media '
              'panel at the instant it fires (#8511 review)',
        );
      },
    );
  });

  group('$ReportContentDialog failed background work', () {
    late MockNostrClient mockNostrClient;
    late CrashReporter originalReporter;
    late _RecordingCrashReporter reporter;

    setUp(() {
      mockNostrClient = createMockNostrService();
      when(() => mockNostrClient.publicKey).thenReturn('test_pubkey_hex');
      originalReporter = detachedFailureReporter;
      reporter = _RecordingCrashReporter();
      detachedFailureReporter = reporter;
    });

    tearDown(() {
      detachedFailureReporter = originalReporter;
    });

    Future<void> pumpDialog(
      WidgetTester tester, {
      DraggableScrollableController? sheetController,
    }) async {
      await setLargeSurface(tester);
      await tester.pumpWidget(
        testProviderScope(
          mockNostrService: mockNostrClient,
          additionalOverrides: [
            contentReportingServiceProvider.overrideWith(
              (ref) async => mockReportingService,
            ),
            contentBlocklistRepositoryProvider.overrideWith(
              (ref) => mockBlocklistRepository,
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ReportContentDialog(
                video: testVideo,
                draggableController: sheetController,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    void failEveryAnnouncement(WidgetTester tester) {
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            (Object? message) async => throw StateError('announcement failed'),
          );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
      );
    }

    void expectOneReportedStateError() {
      expect(
        reporter.recordedErrors.single,
        isA<Reportable<Object>>().having(
          (r) => r.unwrap(),
          'unwrap',
          isA<StateError>(),
        ),
      );
    }

    testWidgets('reports a failed sheet expansion for the details field', (
      tester,
    ) async {
      final controller = _FailingSheetController();
      addTearDown(controller.dispose);
      await pumpDialog(tester, sheetController: controller);

      await tester.tap(find.text(l10n.reportReasonOther));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expectOneReportedStateError();
    });

    testWidgets('reports a failed sheet collapse after a submitted report', (
      tester,
    ) async {
      final controller = _FailingSheetController();
      addTearDown(controller.dispose);
      await pumpDialog(tester, sheetController: controller);

      await tester.tap(find.text(l10n.reportReasonSpam));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expectOneReportedStateError();
    });

    testWidgets('reports a failed announcement of a dropped attachment', (
      tester,
    ) async {
      failEveryAnnouncement(tester);
      await pumpDialog(tester);
      await tester.tap(find.text(l10n.reportReasonOther));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'x');
      await tester.pumpAndSettle();

      await commitKeyboardImage(tester);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expectOneReportedStateError();
    });

    testWidgets('reports a failed announcement of the details length limit', (
      tester,
    ) async {
      failEveryAnnouncement(tester);
      await pumpDialog(tester);
      await tester.tap(find.text(l10n.reportReasonOther));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'a' * (BugReportConfig.maxFreeTextFieldLength + 1),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expectOneReportedStateError();
    });
  });

  // A report made from a direct message never becomes a public kind-1984,
  // and the reporter may include the reported message privately (#7340).
  group('direct-message reports', () {
    late MockNostrClient mockNostrClient;
    final messageId = 'a' * 64;
    const messageText = 'the message they sent me';

    setUp(() {
      mockNostrClient = createMockNostrService();
      when(() => mockNostrClient.publicKey).thenReturn('test_pubkey_hex');
      when(
        () => mockReportingService.reportContent(
          eventId: any(named: 'eventId'),
          authorPubkey: any(named: 'authorPubkey'),
          reason: any(named: 'reason'),
          details: any(named: 'details'),
          sourceRelay: any(named: 'sourceRelay'),
          additionalContext: any(named: 'additionalContext'),
          hashtags: any(named: 'hashtags'),
          moderationContent: any(named: 'moderationContent'),
          moderationTags: any(named: 'moderationTags'),
          publishToRelays: any(named: 'publishToRelays'),
          unverifiedMessageExcerpt: any(named: 'unverifiedMessageExcerpt'),
        ),
      ).thenAnswer(
        (_) async => ReportResult.createSuccess(
          'test_report_id',
          delivery: ReportDelivery.queued,
        ),
      );
      when(
        () => mockReportingService.reportUser(
          userPubkey: any(named: 'userPubkey'),
          reason: any(named: 'reason'),
          details: any(named: 'details'),
          relatedEventIds: any(named: 'relatedEventIds'),
          moderationContent: any(named: 'moderationContent'),
          moderationTags: any(named: 'moderationTags'),
          publishToRelays: any(named: 'publishToRelays'),
        ),
      ).thenAnswer(
        (_) async => ReportResult.createSuccess(
          'test_user_report_id',
          delivery: ReportDelivery.queued,
        ),
      );
    });

    Future<void> open(
      WidgetTester tester,
      Future<void> Function(BuildContext context) show,
    ) async {
      await setLargeSurface(tester);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => show(context),
                  child: const Text('Open Report'),
                ),
              ),
            ),
          ),
        ],
      );
      await tester.pumpWidget(
        testProviderScope(
          mockNostrService: mockNostrClient,
          additionalOverrides: [
            contentReportingServiceProvider.overrideWith(
              (ref) async => mockReportingService,
            ),
            contentBlocklistRepositoryProvider.overrideWith(
              (ref) => mockBlocklistRepository,
            ),
          ],
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Report'));
      await tester.pumpAndSettle();
    }

    Future<void> openMessageReport(
      WidgetTester tester, {
      String text = messageText,
    }) => open(
      tester,
      (context) => ReportContentDialog.showForMessage(
        context,
        messageId: messageId,
        senderPubkey: syntheticTestPubkey,
        messageText: text,
      ),
    );

    Finder includeMessage() =>
        find.widgetWithText(DivineCheckboxTile, l10n.reportIncludeMessageTitle);

    Future<void> pickSpamAndSubmit(WidgetTester tester) async {
      await tester.tap(find.text(l10n.reportReasonSpam));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();
    }

    (bool, String?) messageReportSent() {
      final captured = verify(
        () => mockReportingService.reportContent(
          eventId: messageId,
          authorPubkey: syntheticTestPubkey,
          reason: any(named: 'reason'),
          details: any(named: 'details'),
          sourceRelay: any(named: 'sourceRelay'),
          additionalContext: any(named: 'additionalContext'),
          hashtags: any(named: 'hashtags'),
          moderationContent: any(named: 'moderationContent'),
          moderationTags: any(named: 'moderationTags'),
          publishToRelays: captureAny(named: 'publishToRelays'),
          unverifiedMessageExcerpt: captureAny(
            named: 'unverifiedMessageExcerpt',
          ),
        ),
      ).captured;
      return (captured[0] as bool, captured[1] as String?);
    }

    testWidgets('a message report says it stays private and offers the '
        'message, unticked', (tester) async {
      await openMessageReport(tester);

      expect(find.text(l10n.reportPrivateNotice), findsOneWidget);
      expect(
        tester.widget<DivineCheckboxTile>(includeMessage()).value,
        isFalse,
      );
    });

    testWidgets('submitting without ticking sends neither a public event nor '
        'the message', (tester) async {
      await openMessageReport(tester);

      await pickSpamAndSubmit(tester);

      expect(messageReportSent(), (false, null));
    });

    testWidgets('ticking the box sends the message as the unverified excerpt', (
      tester,
    ) async {
      await openMessageReport(tester);

      await tester.tap(find.text(l10n.reportReasonSpam));
      await tester.pumpAndSettle();
      // The sheet's own scroll view, not the note field's inner one.
      await scrollUntilTappable(
        tester,
        includeMessage(),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ReportContentDialog),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(includeMessage());
      await tester.pumpAndSettle();
      expect(tester.widget<DivineCheckboxTile>(includeMessage()).value, isTrue);
      await tester.tap(find.widgetWithText(DivineButton, l10n.reportSubmit));
      await tester.pumpAndSettle();

      expect(messageReportSent(), (false, messageText));
    });

    testWidgets('a message without text offers nothing to include', (
      tester,
    ) async {
      await openMessageReport(tester, text: '   ');

      expect(find.text(l10n.reportPrivateNotice), findsOneWidget);
      expect(includeMessage(), findsNothing);
    });

    testWidgets('a report too large to send says so and stays open', (
      tester,
    ) async {
      when(
        () => mockReportingService.reportContent(
          eventId: any(named: 'eventId'),
          authorPubkey: any(named: 'authorPubkey'),
          reason: any(named: 'reason'),
          details: any(named: 'details'),
          sourceRelay: any(named: 'sourceRelay'),
          additionalContext: any(named: 'additionalContext'),
          hashtags: any(named: 'hashtags'),
          moderationContent: any(named: 'moderationContent'),
          moderationTags: any(named: 'moderationTags'),
          publishToRelays: any(named: 'publishToRelays'),
          unverifiedMessageExcerpt: any(named: 'unverifiedMessageExcerpt'),
        ),
      ).thenAnswer((_) async => ReportResult.tooLong('too large'));
      await openMessageReport(tester);

      await pickSpamAndSubmit(tester);

      expect(
        find.text(l10n.reportMessageTooLong(l10n.reportIncludeMessageTitle)),
        findsOneWidget,
      );
      expect(find.text(l10n.reportFailed), findsNothing);
      expect(
        find.widgetWithText(DivineButton, l10n.reportSubmit),
        findsOneWidget,
      );
    });

    testWidgets('details too large to send ask for shorter details and the '
        'sheet stays open', (tester) async {
      when(
        () => mockReportingService.reportContent(
          eventId: any(named: 'eventId'),
          authorPubkey: any(named: 'authorPubkey'),
          reason: any(named: 'reason'),
          details: any(named: 'details'),
          sourceRelay: any(named: 'sourceRelay'),
          additionalContext: any(named: 'additionalContext'),
          hashtags: any(named: 'hashtags'),
          moderationContent: any(named: 'moderationContent'),
          moderationTags: any(named: 'moderationTags'),
          publishToRelays: any(named: 'publishToRelays'),
          unverifiedMessageExcerpt: any(named: 'unverifiedMessageExcerpt'),
        ),
      ).thenAnswer((_) async => ReportResult.detailsTooLong('too large'));
      await openMessageReport(tester);

      await pickSpamAndSubmit(tester);

      expect(find.text(l10n.reportDetailsTooLong), findsOneWidget);
      expect(
        find.text(l10n.reportMessageTooLong(l10n.reportIncludeMessageTitle)),
        findsNothing,
      );
      expect(find.text(l10n.reportFailed), findsNothing);
      expect(
        find.widgetWithText(DivineButton, l10n.reportSubmit),
        findsOneWidget,
      );
    });

    testWidgets('a user report from a DM screen says it stays private and is '
        'filed without a public event', (tester) async {
      await open(
        tester,
        (context) => ReportContentDialog.showForUser(
          context,
          userPubkey: syntheticTestPubkey,
          fromDirectMessages: true,
        ),
      );

      expect(find.text(l10n.reportPrivateNotice), findsOneWidget);
      expect(includeMessage(), findsNothing);
      expect(
        find.text(l10n.reportReasonImpersonation, skipOffstage: false),
        findsOneWidget,
      );
      await pickSpamAndSubmit(tester);

      expect(
        verify(
          () => mockReportingService.reportUser(
            userPubkey: syntheticTestPubkey,
            reason: any(named: 'reason'),
            details: any(named: 'details'),
            relatedEventIds: any(named: 'relatedEventIds'),
            moderationContent: any(named: 'moderationContent'),
            moderationTags: any(named: 'moderationTags'),
            publishToRelays: captureAny(named: 'publishToRelays'),
          ),
        ).captured.single,
        isFalse,
      );
    });

    testWidgets('a user report from a profile says nothing about privacy', (
      tester,
    ) async {
      await open(
        tester,
        (context) => ReportContentDialog.showForUser(
          context,
          userPubkey: syntheticTestPubkey,
        ),
      );

      expect(find.text(l10n.reportPrivateNotice), findsNothing);
      await pickSpamAndSubmit(tester);

      expect(
        verify(
          () => mockReportingService.reportUser(
            userPubkey: syntheticTestPubkey,
            reason: any(named: 'reason'),
            details: any(named: 'details'),
            relatedEventIds: any(named: 'relatedEventIds'),
            moderationContent: any(named: 'moderationContent'),
            moderationTags: any(named: 'moderationTags'),
            publishToRelays: captureAny(named: 'publishToRelays'),
          ),
        ).captured.single,
        isTrue,
      );
    });
  });

  group('classic Vine restored accounts', () {
    const classicPubkey =
        'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

    VideoEvent buildVideo({
      String pubkey = classicPubkey,
      bool isVerifiedArchive = false,
      Map<String, String> rawTags = const {},
    }) => VideoEvent(
      id: 'c1d2e3f4a5b6c1d2e3f4a5b6c1d2e3f4a5b6c1d2e3f4a5b6c1d2e3f4a5b6c1d2',
      pubkey: pubkey,
      createdAt: 1700000000,
      content: 'Classic clip',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
      videoUrl: 'https://example.com/classic.mp4',
      isVerifiedArchive: isVerifiedArchive,
      rawTags: rawTags,
    );

    Widget wrapDialog(
      Widget dialog, {
      OgVinerCacheService? ogVinerCache,
    }) => ProviderScope(
      overrides: [
        contentReportingServiceProvider.overrideWith(
          (ref) async => mockReportingService,
        ),
        if (ogVinerCache != null)
          ogVinerCacheServiceProvider.overrideWith((ref) => ogVinerCache),
      ],
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: dialog),
      ),
    );

    testWidgets(
      'hides underageUser when reporting a server-verified classic Vine video',
      (tester) async {
        await setLargeSurface(tester);

        await tester.pumpWidget(
          wrapDialog(
            ReportContentDialog(
              video: buildVideo(isVerifiedArchive: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.reportReasonUnderageUser), findsNothing);
        expect(find.text(l10n.reportReasonChildSafety), findsOneWidget);
        expect(find.text(l10n.reportReasonCsam), findsOneWidget);
        expect(find.text(l10n.reportReasonSpam), findsOneWidget);
      },
    );

    testWidgets(
      'still offers underageUser when a video only carries an unverified '
      'platform=vine tag',
      (tester) async {
        await setLargeSurface(tester);

        await tester.pumpWidget(
          wrapDialog(
            ReportContentDialog(
              video: buildVideo(rawTags: const {'platform': 'vine'}),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.reportReasonUnderageUser), findsOneWidget);
      },
    );

    testWidgets(
      'hides underageUser when reporting a user known to OgVinerCacheService',
      (tester) async {
        await setLargeSurface(tester);
        final cache = OgVinerCacheService();
        await cache.learnFromVideos([buildVideo(isVerifiedArchive: true)]);

        await tester.pumpWidget(
          wrapDialog(
            ReportContentDialog(userPubkey: classicPubkey.toUpperCase()),
            ogVinerCache: cache,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.reportReasonUnderageUser), findsNothing);
        expect(find.text(l10n.reportReasonChildSafety), findsOneWidget);
        expect(find.text(l10n.reportReasonHarassment), findsOneWidget);
        expect(find.text(l10n.reportReasonImpersonation), findsOneWidget);
      },
    );

    testWidgets(
      'hides underageUser on a non-archive video or comment by a classic Vine '
      'account',
      (tester) async {
        await setLargeSurface(tester);
        final cache = OgVinerCacheService();
        await cache.learnFromVideos([buildVideo(isVerifiedArchive: true)]);

        await tester.pumpWidget(
          wrapDialog(
            ReportContentDialog(
              eventId: 'd1e2f3a4b5c6d1e2f3a4b5c6d1e2f3a4b5c6d1e2f3a4b5c6d1e2f3a4b5c6d1e2',
              authorPubkey: classicPubkey,
              subject: ReportedSubject.comment,
            ),
            ogVinerCache: cache,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.reportReasonUnderageUser), findsNothing);
        expect(find.text(l10n.reportReasonSpam), findsOneWidget);
      },
    );

    testWidgets(
      'still offers underageUser when reporting a regular user account',
      (tester) async {
        await setLargeSurface(tester);
        final cache = OgVinerCacheService();

        await tester.pumpWidget(
          wrapDialog(
            ReportContentDialog(userPubkey: syntheticTestPubkey),
            ogVinerCache: cache,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.reportReasonUnderageUser), findsOneWidget);
      },
    );

    testWidgets(
      'clears underageUser selection if OgVinerCacheService learns the account '
      'while the report sheet is open',
      (tester) async {
        await setLargeSurface(tester);
        final cache = OgVinerCacheService();

        await tester.pumpWidget(
          wrapDialog(
            ReportContentDialog(userPubkey: classicPubkey),
            ogVinerCache: cache,
          ),
        );
        await tester.pumpAndSettle();

        await scrollUntilTappable(
          tester,
          find.text(l10n.reportReasonUnderageUser),
          200,
        );
        await tester.tap(find.text(l10n.reportReasonUnderageUser));
        await tester.pumpAndSettle();

        final submitButtonBefore = tester.widget<DivineButton>(
          find.widgetWithText(DivineButton, l10n.reportSubmit),
        );
        expect(submitButtonBefore.onPressed, isNotNull);

        await cache.learnFromVideos([buildVideo(isVerifiedArchive: true)]);
        await tester.pumpAndSettle();

        expect(find.text(l10n.reportReasonUnderageUser), findsNothing);
        final submitButtonAfter = tester.widget<DivineButton>(
          find.widgetWithText(DivineButton, l10n.reportSubmit),
        );
        expect(submitButtonAfter.onPressed, isNull);
      },
    );
  });
}
