// ABOUTME: Widget tests for MessageBubble.
// ABOUTME: Tests rendering of message text, timestamp visibility,
// ABOUTME: alignment for sent vs received messages, URL linkification,
// ABOUTME: and long-press callback.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nip19/nip19_tlv.dart';
import 'package:openvine/blocs/dm/conversation/conversation_bloc.dart';
import 'package:openvine/l10n/generated/app_localizations_en.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/hashtag_screen_router.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_sticker_image.dart';
import 'package:openvine/screens/inbox/conversation/widgets/encrypted_video_card.dart';
import 'package:openvine/screens/inbox/conversation/widgets/message_bubble.dart';
import 'package:openvine/screens/inbox/dm_display_text.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/search_results/view/search_results_page.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/stats_visibility_preferences.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/blurhash_display.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../../../helpers/contrast.dart';
import '../../../../helpers/decoded_images.dart';
import '../../../../helpers/go_router.dart';
import '../../../../helpers/stub_video_visibility.dart';
import '../../../../helpers/test_provider_overrides.dart';
import '../../../../helpers/test_pubkeys.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

/// Emits a live deletion signal for videos marked deleted after mount.
class _DeletingVideoEventService extends MockVideoEventService {
  final _removedIds = StreamController<String>.broadcast();
  final _tombstonesChanged = StreamController<void>.broadcast();
  final _deletedIds = <String>{};

  @override
  Stream<String> get removedVideoIds => _removedIds.stream;

  @override
  Stream<void> get deletionTombstonesChanged => _tombstonesChanged.stream;

  @override
  bool isVideoEventKnownDeleted(VideoEvent video) =>
      _deletedIds.contains(video.id);

  void markDeleted(String videoId) {
    _deletedIds.add(videoId);
    _removedIds.add(videoId);
  }

  void markDeletedByTombstone(String videoId) {
    _deletedIds.add(videoId);
    _tombstonesChanged.add(null);
  }

  Future<void> close() async {
    await _removedIds.close();
    await _tombstonesChanged.close();
  }
}

Finder _divineIcon(DivineIconName icon) => find.byWidgetPredicate(
  (widget) => widget is DivineIcon && widget.icon == icon,
);

String _longestRenderedText(WidgetTester tester) {
  final values = tester
      .widgetList<RichText>(find.byType(RichText))
      .map((widget) => widget.text.toPlainText())
      .toList();
  values.sort((first, second) => second.length.compareTo(first.length));
  return values.first;
}

const String _testHexPubkey = syntheticTestPubkey;

/// The route an author-named share of `abc123` resolves by (#10384).
const _testCoordinate = '34236:$_testHexPubkey:abc123';
const _testEventId =
    'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';

GoRouter _messageRouter(String message) {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: MessageBubble(
            message: message,
            timestamp: '2:30 PM',
            isSent: true,
          ),
        ),
      ),
      GoRoute(
        path: '/profile/:npub',
        builder: (context, state) =>
            Scaffold(body: Text('profile:${state.pathParameters['npub']}')),
      ),
      GoRoute(
        path: OtherProfileScreen.pathWithNpub,
        builder: (context, state) => Scaffold(
          body: Text('other-profile:${state.pathParameters['npub']}'),
        ),
      ),
      GoRoute(
        path: '/video/:id',
        builder: (context, state) => Scaffold(
          body: Column(
            children: [
              Text('video:${state.pathParameters['id']}'),
              if ((state.extra as VideoDetailRouteExtra?)?.fromMessage ?? false)
                const Text('Opened from a message'),
            ],
          ),
        ),
      ),
    ],
  );
}

Widget _routerTestApp(
  GoRouter router, {
  List<Override>? additionalOverrides,
  MockNostrClient? mockNostrService,
}) {
  return testProviderScope(
    additionalOverrides: additionalOverrides,
    mockNostrService: mockNostrService,
    child: MaterialApp.router(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: guardPagePushes(router),
    ),
  );
}

/// Where to tap the link that follows [prefix] in a message.
Offset _linkPosition(WidgetTester tester, {required String prefix}) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.textContaining(prefix, findRichText: true),
  );
  final glyph = paragraph
      .getBoxesForSelection(
        TextSelection(
          baseOffset: prefix.length + 1,
          extentOffset: prefix.length + 2,
        ),
      )
      .first;
  return paragraph.localToGlobal(glyph.toRect().center);
}

TapGestureRecognizer _linkRecognizer(WidgetTester tester, String linkText) {
  final richText = tester.widget<RichText>(
    find.byWidgetPredicate(
      (widget) =>
          widget is RichText && widget.text.toPlainText().contains(linkText),
    ),
  );
  final recognizer = _findRecognizer(richText.text, linkText);
  expect(recognizer, isNotNull);
  return recognizer!;
}

TapGestureRecognizer? _findRecognizer(InlineSpan span, String linkText) {
  if (span is TextSpan) {
    final recognizer = span.recognizer;
    if (span.text == linkText && recognizer is TapGestureRecognizer) {
      return recognizer;
    }
    for (final child in span.children ?? const <InlineSpan>[]) {
      final match = _findRecognizer(child, linkText);
      if (match != null) return match;
    }
  }
  return null;
}

void main() {
  group('retraction status', () {
    testWidgets('shows a warning affordance for a failed retraction', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MessageBubble(
              message: 'Still recognizable',
              timestamp: '2:30 PM',
              isSent: true,
              retractionStatus: DmRetractionStatus.failed,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      // The bubble is NOT dimmed: `Opacity` composites the text and its own
      // fill toward the page together, taking the sent ink on its fill far
      // below 4.5:1 on the light message list. The warning icon carries the
      // state instead.
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Opacity && widget.opacity < 1,
        ),
        findsNothing,
      );
      final warning = _divineIcon(DivineIconName.warningCircle);
      expect(warning, findsOneWidget);

      await tester.tap(warning);
      expect(tapped, isTrue);
    });

    testWidgets('names the retry action rather than the resend one', (
      tester,
    ) async {
      // One onTap serves two sheets. A failed retraction opens "Couldn't
      // delete for everyone / Try again", so announcing the resend hint here
      // tells a screen-reader user the wrong thing about what will happen.
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MessageBubble(
              message: 'Still recognizable',
              timestamp: '2:30 PM',
              isSent: true,
              retractionStatus: DmRetractionStatus.failed,
              onTap: () {},
            ),
          ),
        ),
      );

      final l10n = AppLocalizationsEn();
      final tapHints = tester
          .widgetList<Semantics>(find.byType(Semantics))
          .map((s) => s.properties.hintOverrides?.onTapHint)
          .whereType<String>()
          .toList();
      expect(tapHints, contains(l10n.authTryAgain));
      expect(tapHints, isNot(contains(l10n.dmMessageBubbleFailedTapHint)));
    });

    testWidgets('shows neither progress nor a warning while deletion is '
        'pending', (tester) async {
      // The conversation folds the message away while its delete is
      // pending, so the bubble carries no state of its own for it.
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MessageBubble(
              message: 'Being deleted',
              timestamp: '2:30 PM',
              isSent: true,
              retractionStatus: DmRetractionStatus.pending,
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(_divineIcon(DivineIconName.warningCircle), findsNothing);
    });
  });

  final strings = AppLocalizationsEn();

  setUpAll(() {
    registerFallbackValue(<String>[]);
  });

  group(MessageBubble, () {
    group('renders', () {
      testWidgets('renders message text', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Hello there',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        expect(find.text('Hello there'), findsOneWidget);
      });

      testWidgets('renders only the bounded prefix of an oversized message', (
        tester,
      ) async {
        final prefix = 'a' * dmInitialDisplayCodeUnits;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MessageBubble(
                  message: '${prefix}hidden suffix',
                  timestamp: '2:30 PM',
                  isSent: true,
                ),
              ),
            ),
          ),
        );

        expect(_longestRenderedText(tester), prefix);
        expect(find.textContaining('hidden suffix'), findsNothing);
        expect(find.text(strings.profileShowMore), findsOneWidget);
        expect(find.text(strings.profileShowLess), findsNothing);
      });

      testWidgets('gives Show more a 48 px minimum tap target on both axes', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MessageBubble(
                  message: 'a' * (dmInitialDisplayCodeUnits + 1),
                  timestamp: '2:30 PM',
                  isSent: true,
                ),
              ),
            ),
          ),
        );

        expect(
          find.ancestor(
            of: find.text(strings.profileShowMore),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is ConstrainedBox &&
                  widget.constraints.minWidth == 48 &&
                  widget.constraints.minHeight == 48,
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('reveals one bounded increment and can collapse again', (
        tester,
      ) async {
        final first = 'a' * dmInitialDisplayCodeUnits;
        final second = 'b' * dmDisplayIncrementCodeUnits;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MessageBubble(
                  message: '$first${second}tail',
                  timestamp: '2:30 PM',
                  isSent: true,
                ),
              ),
            ),
          ),
        );

        await tester.ensureVisible(find.text(strings.profileShowMore));
        await tester.tap(find.text(strings.profileShowMore));
        await tester.pump();

        expect(_longestRenderedText(tester), '$first$second');
        expect(find.textContaining('tail'), findsNothing);
        expect(find.text(strings.profileShowMore), findsNothing);
        expect(find.text(strings.profileShowLess), findsOneWidget);
        expect(
          find.text(strings.dmMessageDisplayLimitReached),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text(strings.profileShowLess));
        await tester.tap(find.text(strings.profileShowLess));
        await tester.pump();

        expect(_longestRenderedText(tester), first);
        expect(find.text(strings.profileShowLess), findsNothing);
      });

      testWidgets('stops expansion at the hard display ceiling', (
        tester,
      ) async {
        final visible = 'a' * dmMaxDisplayCodeUnits;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MessageBubble(
                  message: '${visible}hidden suffix',
                  timestamp: '2:30 PM',
                  isSent: true,
                ),
              ),
            ),
          ),
        );

        await tester.ensureVisible(find.text(strings.profileShowMore));
        await tester.tap(find.text(strings.profileShowMore));
        await tester.pump();

        expect(_longestRenderedText(tester), visible);
        expect(find.textContaining('hidden suffix'), findsNothing);
        expect(
          find.text(strings.dmMessageDisplayLimitReached),
          findsOneWidget,
        );
        expect(find.text(strings.profileShowLess), findsOneWidget);
      });

      testWidgets('uses the accent color for expansion controls on a received '
          'bubble', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MessageBubble(
                  message: 'a' * (dmInitialDisplayCodeUnits + 1),
                  timestamp: '2:30 PM',
                  isSent: false,
                ),
              ),
            ),
          ),
        );

        final showMore = tester.widget<Text>(
          find.text(strings.profileShowMore),
        );
        expect(showMore.style?.color, VineTheme.vineGreen);
        expect(showMore.style?.color, isNot(VineTheme.whiteText));
      });

      testWidgets('bounds painted hearts across markdown leaves', (
        tester,
      ) async {
        // Each plain markdown leaf builds its own linkifier, so a per-leaf
        // heart cap would reset at every emphasis boundary. The budget is
        // shared across the whole message instead.
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message:
                    '**x**$divineGreenHeart' * (kDivineHeartMaxPainted + 2),
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        expect(
          _divineIcon(DivineIconName.heartFill),
          findsNWidgets(kDivineHeartMaxPainted),
        );
      });

      testWidgets('renders timestamp when isFirstInGroup is true', (
        tester,
      ) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Hello there',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        expect(find.text('2:30 PM'), findsOneWidget);
      });

      testWidgets('does not render timestamp when isFirstInGroup is false', (
        tester,
      ) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Hello there',
                timestamp: '2:30 PM',
                isSent: true,
                isFirstInGroup: false,
              ),
            ),
          ),
        );

        expect(find.text('2:30 PM'), findsNothing);
      });

      testWidgets('aligns right for sent messages', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Sent message',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        final align = tester.widget<Align>(find.byType(Align));

        expect(align.alignment, equals(AlignmentDirectional.centerEnd));
      });

      testWidgets('aligns left for received messages', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Received message',
                timestamp: '2:30 PM',
                isSent: false,
              ),
            ),
          ),
        );

        final align = tester.widget<Align>(find.byType(Align));

        expect(align.alignment, equals(AlignmentDirectional.centerStart));
      });

      testWidgets(
        'renders without crashing when message contains an unpaired '
        'UTF-16 surrogate',
        (tester) async {
          // Sender-controlled NIP-17 rumor bodies can deliver malformed
          // UTF-16 via JSON \uXXXX escapes; the renderer asserts on
          // well-formed UTF-16, so MessageBubble must sanitize before
          // painting. See https://github.com/divinevideo/divine-mobile/issues/4463.
          final malformed = 'before${String.fromCharCode(0xD83D)}after';
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MessageBubble(
                  message: malformed,
                  timestamp: '2:30 PM',
                  isSent: true,
                ),
              ),
            ),
          );

          expect(tester.takeException(), isNull);
          expect(find.text('before\uFFFDafter'), findsOneWidget);
        },
      );
    });

    group('delivery status indicator', () {
      // Per-status icon mapping for sent bubbles. The bubble omits the
      // indicator entirely when `deliveryStatus == delivered`, so a
      // fully-delivered sent message renders identically to a received
      // message in this respect.

      testWidgets('renders no indicator for delivered status', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Done',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.access_time), findsNothing);
        expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
        expect(_divineIcon(DivineIconName.warningCircle), findsNothing);
      });

      testWidgets('shows no indicator while pending (optimistic send)', (
        tester,
      ) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'In flight',
                timestamp: '2:30 PM',
                isSent: true,
                deliveryStatus: DmDeliveryStatus.pending,
              ),
            ),
          ),
        );

        // Optimistic: a pending send just looks sent — no clock, no caption.
        expect(find.byIcon(Icons.access_time), findsNothing);
        expect(_divineIcon(DivineIconName.warningCircle), findsNothing);
        expect(find.text(strings.dmStatusFailed), findsNothing);
      });

      testWidgets(
        'shows no indicator for deliveredSelfFailed (background self-heal)',
        (tester) async {
          await tester.pumpWidget(
            const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MessageBubble(
                  message: 'Half-delivered',
                  timestamp: '2:30 PM',
                  isSent: true,
                  deliveryStatus: DmDeliveryStatus.deliveredSelfFailed,
                ),
              ),
            ),
          );

          expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
          expect(_divineIcon(DivineIconName.warningCircle), findsNothing);
          expect(find.text(strings.dmStatusFailed), findsNothing);
        },
      );

      testWidgets('renders the Not-delivered caption for failed status', (
        tester,
      ) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Failed send',
                timestamp: '2:30 PM',
                isSent: true,
                deliveryStatus: DmDeliveryStatus.failed,
              ),
            ),
          ),
        );

        // The only surfaced state: an in-bubble error icon + caption.
        expect(_divineIcon(DivineIconName.warningCircle), findsOneWidget);
        expect(find.text(strings.dmStatusFailed), findsOneWidget);
      });

      testWidgets('renders the not-sent-to-everyone caption for a group '
          'message that some members were not reached with', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Reached some',
                timestamp: '2:30 PM',
                isSent: true,
                deliveryStatus: DmDeliveryStatus.notSentToEveryone,
              ),
            ),
          ),
        );

        expect(find.text(strings.dmStatusNotSentToEveryone), findsOneWidget);
        // Not the failed caption: nothing on this bubble can be resent.
        expect(find.text(strings.dmStatusFailed), findsNothing);
      });

      testWidgets('renders the not-sent caption for a 1:1 message withheld '
          'from a hidden recipient (#8353)', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Queued before the block',
                timestamp: '2:30 PM',
                isSent: true,
                deliveryStatus: DmDeliveryStatus.notSent,
              ),
            ),
          ),
        );

        expect(find.text(strings.dmStatusNotSent), findsOneWidget);
        // Nothing can be resent, and it is not a group message.
        expect(find.text(strings.dmStatusFailed), findsNothing);
        expect(find.text(strings.dmStatusNotSentToEveryone), findsNothing);
      });

      testWidgets('renders closed-thread copy for blocked status', (
        tester,
      ) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Retained appeal',
                timestamp: '2:30 PM',
                isSent: true,
                deliveryStatus: DmDeliveryStatus.blocked,
              ),
            ),
          ),
        );

        expect(_divineIcon(DivineIconName.warningCircle), findsOneWidget);
        expect(
          find.text(strings.dmSendBlockedRetiredMessage),
          findsOneWidget,
        );
        expect(find.text(strings.dmStatusFailed), findsNothing);
      });

      testWidgets(
        'draws the failed-status caption under the bubble, not on its '
        'green fill',
        (tester) async {
          await tester.pumpWidget(
            const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MessageBubble(
                  message: 'Failed send',
                  timestamp: '2:30 PM',
                  isSent: true,
                  deliveryStatus: DmDeliveryStatus.failed,
                ),
              ),
            ),
          );

          // The sent bubble's fixed green fill is only readable by the
          // Container carrying it — the status caption must sit outside
          // that Container, not merely outside its own visual bounds.
          expect(
            find.ancestor(
              of: find.text(strings.dmStatusFailed),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Container &&
                    widget.decoration is BoxDecoration &&
                    (widget.decoration! as BoxDecoration).color ==
                        VineTheme.primaryBubble,
              ),
            ),
            findsNothing,
          );
        },
      );

      testWidgets(
        'draws the blocked-status caption under the bubble, not on its '
        'green fill',
        (tester) async {
          await tester.pumpWidget(
            const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MessageBubble(
                  message: 'Retained appeal',
                  timestamp: '2:30 PM',
                  isSent: true,
                  deliveryStatus: DmDeliveryStatus.blocked,
                ),
              ),
            ),
          );

          expect(
            find.ancestor(
              of: find.text(strings.dmSendBlockedRetiredMessage),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Container &&
                    widget.decoration is BoxDecoration &&
                    (widget.decoration! as BoxDecoration).color ==
                        VineTheme.primaryBubble,
              ),
            ),
            findsNothing,
          );
        },
      );

      testWidgets('failed-status caption clears 4.5:1 against the thread '
          'background in dark mode', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: MessageBubble(
                message: 'Failed send',
                timestamp: '2:30 PM',
                isSent: true,
                deliveryStatus: DmDeliveryStatus.failed,
              ),
            ),
          ),
        );

        final colors = Theme.of(
          tester.element(find.byType(MessageBubble)),
        ).extension<VineThemeColors>()!;
        final textColor = tester
            .widget<Text>(find.text(strings.dmStatusFailed))
            .style!
            .color!;
        final ratio = contrastRatio(textColor, colors.surfaceContainerHigh);

        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: 'dark measured ${ratio.toStringAsFixed(2)}:1',
        );
      });

      testWidgets('failed-status caption clears 4.5:1 against the thread '
          'background in light mode', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.lightTheme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: MessageBubble(
                message: 'Failed send',
                timestamp: '2:30 PM',
                isSent: true,
                deliveryStatus: DmDeliveryStatus.failed,
              ),
            ),
          ),
        );

        final colors = Theme.of(
          tester.element(find.byType(MessageBubble)),
        ).extension<VineThemeColors>()!;
        final textColor = tester
            .widget<Text>(find.text(strings.dmStatusFailed))
            .style!
            .color!;
        final ratio = contrastRatio(textColor, colors.surfaceContainerHigh);

        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: 'light measured ${ratio.toStringAsFixed(2)}:1',
        );
      });

      testWidgets(
        'keeps the blocked-status icon out of the merged bubble semantics',
        (tester) async {
          final handle = tester.ensureSemantics();

          await tester.pumpWidget(
            const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MessageBubble(
                  message: 'Retained appeal',
                  timestamp: '2:30 PM',
                  isSent: true,
                  deliveryStatus: DmDeliveryStatus.blocked,
                ),
              ),
            ),
          );

          final node = tester.getSemantics(
            find.bySemanticsLabel(RegExp('Retained appeal')),
          );
          expect(node.flagsCollection.isImage, isFalse);

          handle.dispose();
        },
      );

      testWidgets(
        'does not render indicator for received messages even when '
        'a non-delivered status is passed',
        (tester) async {
          // Received bubbles never read the outgoing queue; the parameter
          // defaults to delivered for them, and the caller in
          // `_MessageList` short-circuits the BlocSelector. Defensively
          // ignore the parameter when isSent is false.
          await tester.pumpWidget(
            const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MessageBubble(
                  message: 'From them',
                  timestamp: '2:30 PM',
                  isSent: false,
                  deliveryStatus: DmDeliveryStatus.failed,
                ),
              ),
            ),
          );

          expect(_divineIcon(DivineIconName.warningCircle), findsNothing);
          expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
          expect(find.byIcon(Icons.access_time), findsNothing);
        },
      );

      testWidgets(
        'reads the failed-status caption once in the merged bubble '
        'semantics, not twice',
        (tester) async {
          // Regression: the indicator wrapped its Row in `Semantics(label:)`
          // while leaving the child Text un-excluded, so the merged bubble
          // label carried "Failed to send" twice — VoiceOver read it back
          // to back.
          final handle = tester.ensureSemantics();

          await tester.pumpWidget(
            const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MessageBubble(
                  message: 'Verify me 7851',
                  timestamp: '2:30 PM',
                  isSent: true,
                  deliveryStatus: DmDeliveryStatus.failed,
                ),
              ),
            ),
          );

          // Anchor on the message text (unique, unaffected by the fix) so
          // the finder resolves to exactly one element regardless of
          // whether the status label is currently duplicated.
          final node = tester.getSemantics(
            find.bySemanticsLabel(RegExp('Verify me 7851')),
          );
          final occurrences = strings.dmStatusFailed
              .allMatches(node.label)
              .length;
          expect(occurrences, equals(1));

          handle.dispose();
        },
      );

      testWidgets(
        'reads the blocked-status caption once in the merged bubble '
        'semantics, not twice',
        (tester) async {
          final handle = tester.ensureSemantics();

          await tester.pumpWidget(
            const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MessageBubble(
                  message: 'Verify me 7851',
                  timestamp: '2:30 PM',
                  isSent: true,
                  deliveryStatus: DmDeliveryStatus.blocked,
                ),
              ),
            ),
          );

          final node = tester.getSemantics(
            find.bySemanticsLabel(RegExp('Verify me 7851')),
          );
          final occurrences = strings.dmSendBlockedRetiredMessage
              .allMatches(node.label)
              .length;
          expect(occurrences, equals(1));

          handle.dispose();
        },
      );
    });

    group('status line layout', () {
      testWidgets(
        'wraps a long blocked-status caption within the bubble max width',
        (tester) async {
          // Regression: the status Row had no width cap, so a long message
          // wrapped across nearly the full message row — far wider than
          // the bubble it explains.
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MessageBubble(
                  message: 'Retained appeal',
                  timestamp: '2:30 PM',
                  isSent: true,
                  deliveryStatus: DmDeliveryStatus.blocked,
                ),
              ),
            ),
          );
          await tester.pump();

          const bubbleMaxWidth = 360 * 0.75;
          final statusTextRect = tester.getRect(
            find.text(strings.dmSendBlockedRetiredMessage),
          );

          expect(
            statusTextRect.width,
            lessThanOrEqualTo(bubbleMaxWidth + 1),
            reason: 'measured ${statusTextRect.width}',
          );
        },
      );

      testWidgets(
        "ends the blocked-status caption flush with the bubble's end "
        'edge in LTR',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MessageBubble(
                  message: 'Retained appeal',
                  timestamp: '2:30 PM',
                  isSent: true,
                  deliveryStatus: DmDeliveryStatus.blocked,
                ),
              ),
            ),
          );
          await tester.pump();

          final bubbleContainerRect = tester.getRect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Container &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration! as BoxDecoration).color ==
                      VineTheme.primaryBubble,
            ),
          );
          final statusTextRect = tester.getRect(
            find.text(strings.dmSendBlockedRetiredMessage),
          );

          expect(
            (statusTextRect.right - bubbleContainerRect.right).abs(),
            lessThanOrEqualTo(1),
            reason:
                'status right ${statusTextRect.right}, bubble right '
                '${bubbleContainerRect.right}',
          );
        },
      );

      testWidgets(
        "keeps the blocked-status caption flush with the bubble's end edge "
        'under RTL',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(
                  body: MessageBubble(
                    message: 'Retained appeal',
                    timestamp: '2:30 PM',
                    isSent: true,
                    deliveryStatus: DmDeliveryStatus.blocked,
                  ),
                ),
              ),
            ),
          );
          await tester.pump();

          final bubbleContainerRect = tester.getRect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Container &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration! as BoxDecoration).color ==
                      VineTheme.primaryBubble,
            ),
          );
          final statusTextRect = tester.getRect(
            find.text(strings.dmSendBlockedRetiredMessage),
          );

          expect(
            (statusTextRect.left - bubbleContainerRect.left).abs(),
            lessThanOrEqualTo(1),
            reason:
                'status left ${statusTextRect.left}, bubble left '
                '${bubbleContainerRect.left}',
          );
        },
      );

      group('icon beside the first line', () {
        /// Gap between the status icon and the first glyph of [caption].
        ///
        /// The Row lays them out 4 apart. A wrapped caption that fills the
        /// full width right-aligns its first line away from the icon, so the
        /// gap grows by whatever that line is shorter than the width.
        double iconToFirstLineGap(WidgetTester tester, String caption) {
          final row = find
              .ancestor(of: find.text(caption), matching: find.byType(Row))
              .first;
          final icon = tester.getRect(
            find.descendant(of: row, matching: find.byType(DivineIcon)),
          );
          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(caption),
          );
          final firstGlyph = paragraph
              .getBoxesForSelection(
                const TextSelection(baseOffset: 0, extentOffset: 1),
              )
              .first;
          final firstGlyphLeft = paragraph
              .localToGlobal(Offset(firstGlyph.left, firstGlyph.top))
              .dx;
          return firstGlyphLeft - icon.right;
        }

        /// Guards the premise: an unwrapped caption has no gap to grow.
        void expectWraps(WidgetTester tester, String caption) {
          final lineHeight = tester
              .renderObject<RenderParagraph>(find.text(caption))
              .getFullHeightForCaret(const TextPosition(offset: 0));
          expect(
            tester.getSize(find.text(caption)).height,
            greaterThan(lineHeight * 1.5),
            reason: 'the caption must wrap for this test to mean anything',
          );
        }

        Future<void> pumpOwnBubble(
          WidgetTester tester, {
          required double width,
          required DmDeliveryStatus status,
        }) async {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MessageBubble(
                  message: 'Retained appeal',
                  timestamp: '2:30 PM',
                  isSent: true,
                  deliveryStatus: status,
                ),
              ),
            ),
          );
          await tester.pump();
        }

        testWidgets('for a wrapped blocked-status caption', (tester) async {
          await pumpOwnBubble(
            tester,
            width: 360,
            status: DmDeliveryStatus.blocked,
          );
          final caption = strings.dmSendBlockedRetiredMessage;
          expectWraps(tester, caption);

          expect(iconToFirstLineGap(tester, caption), closeTo(4, 1));
        });

        testWidgets('for a wrapped failed-status caption', (tester) async {
          // A bubble this narrow wraps "Failed to send" as a long
          // translation or a large text scale would.
          await pumpOwnBubble(
            tester,
            width: 110,
            status: DmDeliveryStatus.failed,
          );
          final caption = strings.dmStatusFailed;
          expectWraps(tester, caption);

          expect(iconToFirstLineGap(tester, caption), closeTo(4, 1));
        });
      });
    });

    // #8428. In a group the thread's title names the room, so the bubble has
    // to carry its author itself.
    group('sender attribution', () {
      Widget attributed({
        String message = 'Hello from the group',
        String? senderName,
        bool isSenderNameResolving = false,
        bool isFirstInGroup = true,
        ThemeData? theme,
      }) => MaterialApp(
        theme: theme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MessageBubble(
            message: message,
            timestamp: '2:30 PM',
            isSent: false,
            isFirstInGroup: isFirstInGroup,
            senderName: senderName,
            isSenderNameResolving: isSenderNameResolving,
          ),
        ),
      );

      testWidgets('names the sender above the bubble that opens a run', (
        tester,
      ) async {
        await tester.pumpWidget(attributed(senderName: 'Alice'));

        expect(find.text('Alice'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Alice')).dy,
          lessThan(tester.getTopLeft(find.text('Hello from the group')).dy),
        );
        // Above the pill, not inside it: the timestamp stays the pill's
        // first line.
        expect(
          tester.getTopLeft(find.text('Alice')).dy,
          lessThan(tester.getTopLeft(find.text('2:30 PM')).dy),
        );
      });

      testWidgets('keeps a short bubble on the left under a longer name', (
        tester,
      ) async {
        await tester.pumpWidget(
          attributed(
            message: 'Hi',
            senderName: 'Alexandria Montgomery-Smith the Third',
          ),
        );

        final pill = find
            .ancestor(
              of: find.text('2:30 PM'),
              matching: find.byType(Container),
            )
            .first;
        final nameFinder = find.text('Alexandria Montgomery-Smith the Third');
        // A received bubble hangs from the start edge. A column that
        // right-aligned its children would shove the narrower pill under the
        // end of the name.
        expect(
          tester.getTopLeft(pill).dx,
          lessThanOrEqualTo(tester.getTopLeft(nameFinder).dx),
        );
        expect(
          tester.getSize(nameFinder).width,
          greaterThan(tester.getSize(pill).width),
        );
      });

      testWidgets('does not repeat the name on the rest of a run', (
        tester,
      ) async {
        await tester.pumpWidget(
          attributed(senderName: 'Alice', isFirstInGroup: false),
        );

        expect(find.text('Alice'), findsNothing);
        expect(find.text('Hello from the group'), findsOneWidget);
      });

      testWidgets('shows no name for a bubble without a sender', (
        tester,
      ) async {
        await tester.pumpWidget(attributed());

        expect(find.text('Alice'), findsNothing);
      });

      testWidgets('reads the sender once, first, in the bubble label', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(attributed(senderName: 'Alice'));

        final node = tester.getSemantics(
          find.bySemanticsLabel(RegExp('Hello from the group')),
        );
        expect('Alice'.allMatches(node.label), hasLength(1));
        expect(node.label, startsWith('Alice'));

        handle.dispose();
      });

      testWidgets('still reads the sender when the name is not drawn', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          attributed(senderName: 'Alice', isFirstInGroup: false),
        );

        final node = tester.getSemantics(
          find.bySemanticsLabel(RegExp('Hello from the group')),
        );
        expect(node.label, startsWith('Alice'));

        handle.dispose();
      });

      testWidgets('shimmers while the sender resolves and reads no name', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          attributed(
            senderName: 'Adjective Animal 7',
            isSenderNameResolving: true,
          ),
        );

        final skeleton = tester.widget<IdentitySkeletonizer>(
          find.byType(IdentitySkeletonizer),
        );
        expect(skeleton.isLoading, isTrue);
        final node = tester.getSemantics(
          find.bySemanticsLabel(RegExp('Hello from the group')),
        );
        expect(node.label, isNot(contains('Adjective Animal 7')));

        handle.dispose();
        // Let the skeleton's fallthrough timer finish before the test ends.
        await tester.pump(const Duration(seconds: 8));
      });

      testWidgets('truncates a long name instead of widening the bubble', (
        tester,
      ) async {
        await tester.pumpWidget(
          attributed(senderName: 'A very long display name ' * 12),
        );

        expect(tester.takeException(), isNull);
        final width = tester
            .getSize(find.text('A very long display name ' * 12))
            .width;
        final screen =
            tester.view.physicalSize.width / tester.view.devicePixelRatio;
        expect(width, lessThanOrEqualTo(screen * 0.75));
      });

      for (final (label, theme) in [
        ('dark', VineTheme.theme),
        ('light', VineTheme.lightTheme),
      ]) {
        testWidgets('clears 4.5:1 against the thread background in $label '
            'mode', (tester) async {
          await tester.pumpWidget(
            attributed(senderName: 'Alice', theme: theme),
          );

          final colors = Theme.of(
            tester.element(find.byType(MessageBubble)),
          ).extension<VineThemeColors>()!;
          final textColor = tester
              .widget<Text>(find.text('Alice'))
              .style!
              .color!;
          final ratio = contrastRatio(textColor, colors.surfaceContainerHigh);

          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '$label measured ${ratio.toStringAsFixed(2)}:1',
          );
        });
      }
    });

    group('URL linkification', () {
      testWidgets('renders plain text without $RichText', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'No links here',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        expect(find.text('No links here'), findsOneWidget);
      });

      testWidgets('renders URL as tappable rich text', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Check https://divine.video/terms',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        final richTextFinder = find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText().contains('https://divine.video'),
        );
        expect(richTextFinder, findsOneWidget);
      });

      testWidgets('renders npub references as profile display names', (
        tester,
      ) async {
        final npub = NostrKeyUtils.encodePubKey(_testHexPubkey);
        final profile = UserProfile(
          pubkey: _testHexPubkey,
          displayName: 'Alice Divine',
          rawData: const {},
          createdAt: DateTime.utc(2026, 5, 7),
          eventId: _testEventId,
        );

        await tester.pumpWidget(
          _routerTestApp(
            _messageRouter('Reported profile $npub'),
            additionalOverrides: [
              userProfileReactiveProvider(
                _testHexPubkey,
              ).overrideWith((ref) => Stream.value(profile)),
            ],
          ),
        );
        await tester.pump();

        final richText = tester.widget<RichText>(
          find.byWidgetPredicate(
            (widget) =>
                widget is RichText &&
                widget.text.toPlainText().contains('@Alice Divine'),
          ),
        );

        expect(richText.text.toPlainText(), isNot(contains(npub)));
        expect(_findRecognizer(richText.text, '@Alice Divine'), isNotNull);
      });

      testWidgets('routes nevent references to decoded event ids', (
        tester,
      ) async {
        final nevent = NIP19Tlv.encodeNevent(Nevent(id: _testEventId));

        await tester.pumpWidget(
          _routerTestApp(_messageRouter('Watch $nevent')),
        );
        await tester.pump();

        final recognizer = _linkRecognizer(
          tester,
          strings.clickableTextViewVideoLink,
        );
        recognizer.onTap!();
        await tester.pumpAndSettle();

        expect(find.text('video:$_testEventId'), findsOneWidget);
      });

      testWidgets('routes naddr references as stable video links', (
        tester,
      ) async {
        final naddr = NIP19Tlv.encodeNaddr(
          Naddr(id: 'stable-video', author: _testHexPubkey, kind: 34236),
        );

        await tester.pumpWidget(_routerTestApp(_messageRouter('Watch $naddr')));
        await tester.pump();

        final recognizer = _linkRecognizer(
          tester,
          strings.clickableTextViewVideoLink,
        );
        recognizer.onTap!();
        await tester.pumpAndSettle();

        expect(find.text('video:$naddr'), findsOneWidget);
      });

      testWidgets('pushes search route on @mention tap so back returns', (
        tester,
      ) async {
        // Regression: tapping a `@username` mention used to call `context.go`
        // and replace the stack, which broke back navigation from the
        // resulting search page in a DM conversation. Pushing preserves the
        // DM under the search so the user can pop back.
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const Scaffold(
                body: MessageBubble(
                  message: 'Hey @hm21',
                  timestamp: '2:30 PM',
                  isSent: true,
                ),
              ),
            ),
            GoRoute(
              path: '/search-results/:query',
              builder: (context, state) => Scaffold(
                body: Text('search:${state.pathParameters['query']}'),
              ),
            ),
          ],
        );

        await tester.pumpWidget(_routerTestApp(router));
        await tester.pump();

        _linkRecognizer(tester, '@hm21').onTap!();
        await tester.pumpAndSettle();

        expect(find.text('search:hm21'), findsOneWidget);
        expect(router.canPop(), isTrue);
      });

      testWidgets(
        'opens one hashtag feed when a hashtag is tapped twice before the '
        'next frame',
        (tester) async {
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const Scaffold(
                  body: MessageBubble(
                    message: 'Look #funny',
                    timestamp: '2:30 PM',
                    isSent: true,
                  ),
                ),
              ),
              GoRoute(
                path: HashtagScreenRouter.path,
                builder: (context, state) => Scaffold(
                  body: Text('feed:${state.pathParameters['tag']}'),
                ),
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(_routerTestApp(router));
          await tester.pump();

          final link = _linkPosition(tester, prefix: 'Look ');
          await tester.tapAt(link);
          await tester.tapAt(link);
          await tester.pumpAndSettle();

          expect(find.text('feed:funny', skipOffstage: false), findsOneWidget);
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
        }),
      );

      for (final MapEntry(key: kind, value: link) in {
        'profile': syntheticOtherTestNpub,
        'video': _testEventId,
        'search': '@hm21',
        'Divine profile URL':
            'https://divine.video/profile/$syntheticOtherTestNpub',
      }.entries) {
        testWidgets(
          'opens one page when a $kind link is tapped twice before the next '
          'frame',
          (tester) async {
            final router = GoRouter(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (context, state) => Scaffold(
                    body: MessageBubble(
                      message: 'Look $link',
                      timestamp: '2:30 PM',
                      isSent: true,
                    ),
                  ),
                ),
                for (final path in [
                  OtherProfileScreen.pathWithNpub,
                  VideoDetailScreen.path,
                  SearchResultsPage.path,
                ])
                  GoRoute(
                    path: path,
                    builder: (context, state) =>
                        const Scaffold(body: Text('opened')),
                  ),
              ],
            );
            addTearDown(router.dispose);
            await tester.pumpWidget(_routerTestApp(router));
            await tester.pump();

            final position = _linkPosition(tester, prefix: 'Look ');
            await tester.tapAt(position);
            await tester.tapAt(position);
            await tester.pumpAndSettle();

            expect(find.text('opened', skipOffstage: false), findsOneWidget);
          },
          variant: const TargetPlatformVariant({
            TargetPlatform.android,
            TargetPlatform.iOS,
          }),
        );
      }

      testWidgets('URL span has $TapGestureRecognizer', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Visit https://example.com today',
                timestamp: '2:30 PM',
                isSent: false,
              ),
            ),
          ),
        );

        final richText = tester.widget<RichText>(
          find.byWidgetPredicate(
            (widget) =>
                widget is RichText &&
                widget.text.toPlainText().contains('https://example.com'),
          ),
        );

        final textSpan = richText.text as TextSpan;
        // Text.rich wraps our TextSpan in a parent; unwrap to reach
        // the actual URL spans built by _MessageText.
        final innerSpan = textSpan.children!.first as TextSpan;
        final urlSpan = innerSpan.children!.firstWhere(
          (span) =>
              span is TextSpan &&
              (span.text?.contains('https://example.com') ?? false),
        ) as TextSpan;

        expect(urlSpan.recognizer, isA<TapGestureRecognizer>());
      });

      testWidgets('renders multiple URLs in one message', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message:
                    'See https://divine.video/terms and '
                    'https://divine.video/support',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        final richText = tester.widget<RichText>(
          find.byWidgetPredicate(
            (widget) =>
                widget is RichText &&
                widget.text.toPlainText().contains('divine.video'),
          ),
        );

        final textSpan = richText.text as TextSpan;
        final innerSpan = textSpan.children!.first as TextSpan;
        final urlSpans = innerSpan.children!
            .whereType<TextSpan>()
            .where((s) => s.recognizer is TapGestureRecognizer)
            .toList();

        expect(urlSpans, hasLength(2));
      });

      testWidgets('renders bare domain as tappable link', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Visit google.com for info',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        final richText = tester.widget<RichText>(
          find.byWidgetPredicate(
            (widget) =>
                widget is RichText &&
                widget.text.toPlainText().contains('google.com'),
          ),
        );

        final textSpan = richText.text as TextSpan;
        final innerSpan = textSpan.children!.first as TextSpan;
        final urlSpan = innerSpan.children!.firstWhere(
          (span) =>
              span is TextSpan && (span.text?.contains('google.com') ?? false),
        ) as TextSpan;

        expect(urlSpan.recognizer, isA<TapGestureRecognizer>());
      });

      testWidgets('renders bare domain with path as tappable link', (
        tester,
      ) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Check example.com/page today',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        final richText = tester.widget<RichText>(
          find.byWidgetPredicate(
            (widget) =>
                widget is RichText &&
                widget.text.toPlainText().contains('example.com/page'),
          ),
        );

        final textSpan = richText.text as TextSpan;
        final innerSpan = textSpan.children!.first as TextSpan;
        final urlSpan = innerSpan.children!.firstWhere(
          (span) =>
              span is TextSpan &&
              (span.text?.contains('example.com/page') ?? false),
        ) as TextSpan;

        expect(urlSpan.recognizer, isA<TapGestureRecognizer>());
      });

      testWidgets('renders email address as tappable link', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Email me at user@example.com please',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        final richText = tester.widget<RichText>(
          find.byWidgetPredicate(
            (widget) =>
                widget is RichText &&
                widget.text.toPlainText().contains('user@example.com'),
          ),
        );

        final textSpan = richText.text as TextSpan;
        final innerSpan = textSpan.children!.first as TextSpan;
        final emailSpan = innerSpan.children!.firstWhere(
          (span) =>
              span is TextSpan &&
              (span.text?.contains('user@example.com') ?? false),
        ) as TextSpan;

        expect(emailSpan.recognizer, isA<TapGestureRecognizer>());
      });

      testWidgets('URL-only message renders as link', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'https://example.com/some-page',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        final richTextFinder = find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText().contains('https://example.com'),
        );
        expect(richTextFinder, findsOneWidget);
      });

      testWidgets('tapping Divine profile link navigates in-app', (
        tester,
      ) async {
        const npub =
            'npub1sn0wdenkukak0d9dfczzeacvhkrgz92ak56egt7vdgzn8pv2wfqqhrjdv9';
        final router = _messageRouter('https://divine.video/profile/$npub');
        addTearDown(router.dispose);

        await tester.pumpWidget(_routerTestApp(router));

        _linkRecognizer(tester, 'https://divine.video/profile/$npub').onTap!();
        await tester.pumpAndSettle();

        expect(find.text('other-profile:$npub'), findsOneWidget);
      });
    });

    group('video preview card', () {
      late _MockVideosRepository mockVideosRepository;
      late MockNostrClient mockNostrClient;

      final testVideo = VideoEvent(
        id:
            '0123456789abcdef0123456789abcdef'
            '0123456789abcdef0123456789abcdef',
        pubkey:
            'abcdef0123456789abcdef0123456789'
            'abcdef0123456789abcdef0123456789',
        createdAt: 1757385263,
        content: 'Test',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
        title: 'My Cool Video',
      );

      setUp(() {
        mockVideosRepository = _MockVideosRepository();
        stubVideoVisibility(mockVideosRepository);
        mockNostrClient = createMockNostrService();

        // Default: the repository resolves nothing (unavailable card).
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => null);
      });

      Widget buildWithVideoMessage({
        required String message,
        DmSharedVideoRef? sharedVideoRef,
        VoidCallback? onDoubleTap,
        SharedPreferences? mockSharedPreferences,
        MockVideoEventService? videoEventService,
      }) => testMaterialApp(
        mockVideoEventService: videoEventService,
        home: Scaffold(
          body: MessageBubble(
            message: message,
            timestamp: '2:30 PM',
            isSent: true,
            sharedVideoRef: sharedVideoRef,
            onDoubleTap: onDoubleTap,
          ),
        ),
        mockSharedPreferences: mockSharedPreferences,
        mockNostrService: mockNostrClient,
        additionalOverrides: [
          videosRepositoryProvider.overrideWithValue(mockVideosRepository),
        ],
      );

      testWidgets(
        'suppresses double-tap-to-like on a shared-video bubble '
        '(gesture-arena guard)',
        (tester) async {
          var doubleTapped = false;

          // Default stubs resolve the preview to "unavailable" — a static card
          // with no inner tap target and no pending timer.
          await tester.pumpWidget(
            buildWithVideoMessage(
              message: 'https://divine.video/video/abc123',
              onDoubleTap: () => doubleTapped = true,
            ),
          );
          await tester.pumpAndSettle();

          final center = tester.getCenter(find.byType(MessageBubble));
          await tester.tapAt(center);
          await tester.pump(kDoubleTapMinTime);
          await tester.tapAt(center);
          await tester.pumpAndSettle();

          // Double-tap is not wired on video bubbles: an ancestor onDoubleTap
          // would hold the gesture arena for ~kDoubleTapTimeout and delay
          // tap-to-open the reel. The text-bubble 'calls onDoubleTap' test is
          // the positive control.
          expect(doubleTapped, isFalse);
          expect(find.byType(MessageBubble), findsOneWidget);
        },
      );

      testWidgets('offers Play on the first frame before video resolves', (
        tester,
      ) async {
        // Use a Completer that never completes so the cubit stays in
        // the loading state without leaving a pending Timer.
        final neverCompletes = Completer<VideoEvent?>();
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) => neverCompletes.future);

        await tester.pumpWidget(
          buildWithVideoMessage(message: 'https://divine.video/video/abc123'),
        );
        // Single pump to build the widget tree (don't settle).
        await tester.pump();

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label ==
                    AppLocalizationsEn().videoPlayerPlayVideo &&
                widget.properties.button == true,
          ),
          findsOneWidget,
        );
        expect(find.byType(VideoThumbnailWidget), findsNothing);
      });

      testWidgets('renders $VideoThumbnailWidget when video is in cache', (
        tester,
      ) async {
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            'abc123',
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => testVideo);

        await tester.pumpWidget(
          buildWithVideoMessage(message: 'https://divine.video/video/abc123'),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
        expect(find.text('My Cool Video'), findsOneWidget);
      });

      testWidgets('keeps shared loop counts visible when the setting is off', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({
          StatsVisibilityPreferences.showVideoLoopsKey: false,
        });
        final prefs = await SharedPreferences.getInstance();
        final videoWithLoops = testVideo.copyWith(
          rawTags: const {'views': '1200'},
        );
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            'abc123',
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => videoWithLoops);

        await tester.pumpWidget(
          buildWithVideoMessage(
            message: 'https://divine.video/video/abc123',
            mockSharedPreferences: prefs,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('1.2K'), findsOneWidget);
      });

      testWidgets('shows live loops when they are ahead of the views', (
        tester,
      ) async {
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            'abc123',
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer(
          (_) async => testVideo.copyWith(
            rawTags: const {'views': '359'},
            liveLoops: 400,
          ),
        );

        await tester.pumpWidget(
          buildWithVideoMessage(message: 'https://divine.video/video/abc123'),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('400'), findsOneWidget);
        expect(find.textContaining('359'), findsNothing);
      });

      testWidgets('resolves an naddr link by that naddr, not its d tag', (
        tester,
      ) async {
        final reference = NIP19Tlv.encodeNaddr(
          Naddr(id: 'abc123', author: _testHexPubkey, kind: 34235),
        );
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            reference,
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => testVideo);

        await tester.pumpWidget(
          buildWithVideoMessage(
            message: 'https://divine.video/video/$reference',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('My Cool Video'), findsOneWidget);
      });

      testWidgets('renders from structured q-tag ref without a legacy URL', (
        tester,
      ) async {
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            _testCoordinate,
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => testVideo);

        await tester.pumpWidget(
          buildWithVideoMessage(
            message:
                'watch this\n'
                'nostr:naddr1qqxnzd3cxqmrzv3exgmr2wfeqy',
            sharedVideoRef: const DmSharedVideoRef(
              coordinateOrId: '34236:$_testHexPubkey:abc123',
              videoKind: DmSharedVideoKind.addressableShortVideo,
              relayHint: 'wss://relay.example',
              authorPubkey: _testHexPubkey,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
        expect(find.text('My Cool Video'), findsOneWidget);
        expect(find.text('watch this'), findsOneWidget);
        expect(find.textContaining('nostr:'), findsNothing);
        verify(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            _testCoordinate,
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).called(greaterThanOrEqualTo(1));
      });

      testWidgets(
        'keeps a legacy URL beyond the initial display limit hidden until '
        'Show more',
        (tester) async {
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              'abc123',
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);
          final note = 'a' * dmInitialDisplayCodeUnits;

          await tester.pumpWidget(
            testMaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: MessageBubble(
                    message: '$note\nhttps://divine.video/video/abc123',
                    timestamp: '2:30 PM',
                    isSent: true,
                  ),
                ),
              ),
              mockNostrService: mockNostrClient,
              additionalOverrides: [
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VideoThumbnailWidget), findsNothing);
          await tester.ensureVisible(find.text(strings.profileShowMore));
          await tester.tap(find.text(strings.profileShowMore));
          await tester.pumpAndSettle();
          expect(find.byType(VideoThumbnailWidget), findsOneWidget);
        },
      );

      // `divineVideoUrlRegex` has no right anchor, so a display bound that
      // lands inside the id would otherwise match a shortened id, resolve the
      // wrong video, and keep that cubit after Show more.
      testWidgets(
        'does not resolve a legacy URL that the initial display limit cuts',
        (tester) async {
          final fetchedIds = <String>[];
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              any(),
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((invocation) async {
            final id = invocation.positionalArguments.first as String;
            fetchedIds.add(id);
            return id == 'abc123' ? testVideo : null;
          });
          const urlPrefix = 'https://divine.video/video/';
          // One character of the id sits inside the bound; the rest is cut.
          final note = 'a' * (dmInitialDisplayCodeUnits - urlPrefix.length - 2);

          await tester.pumpWidget(
            testMaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: MessageBubble(
                    message: '$note\n${urlPrefix}abc123',
                    timestamp: '2:30 PM',
                    isSent: true,
                  ),
                ),
              ),
              mockNostrService: mockNostrClient,
              additionalOverrides: [
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();

          expect(fetchedIds, isEmpty);
          expect(find.byType(VideoThumbnailWidget), findsNothing);
          expect(
            find.text(strings.notificationsVideoUnavailable),
            findsNothing,
          );

          await tester.ensureVisible(find.text(strings.profileShowMore));
          await tester.tap(find.text(strings.profileShowMore));
          await tester.pumpAndSettle();

          expect(fetchedIds, ['abc123']);
          expect(find.byType(VideoThumbnailWidget), findsOneWidget);
        },
      );

      // divine-web put the share only in tags and allowed an empty draft, so
      // before #6224 this bubble rendered with no card — and mid-group, with
      // no text and no timestamp either, i.e. completely blank.
      testWidgets(
        'renders a legacy divine-web share that carries no content at all',
        (tester) async {
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              _testCoordinate,
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            buildWithVideoMessage(
              message: '',
              sharedVideoRef: const DmSharedVideoRef(
                coordinateOrId: '34236:$_testHexPubkey:abc123',
                videoKind: DmSharedVideoKind.addressableShortVideo,
                authorPubkey: _testHexPubkey,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VideoThumbnailWidget), findsOneWidget);
          expect(find.text('My Cool Video'), findsOneWidget);
        },
      );

      // A legacy share's body is not the share template — it is only what the
      // sender typed. Stripping the template's quoted-title line here would
      // swallow a comment the sender happened to wrap in quotes.
      testWidgets('keeps a quoted comment on a citation-only share', (
        tester,
      ) async {
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            _testCoordinate,
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => testVideo);

        await tester.pumpWidget(
          buildWithVideoMessage(
            message: '"nice one"',
            sharedVideoRef: const DmSharedVideoRef(
              coordinateOrId: '34236:$_testHexPubkey:abc123',
              videoKind: DmSharedVideoKind.addressableShortVideo,
              authorPubkey: _testHexPubkey,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
        expect(find.text('"nice one"'), findsOneWidget);
      });

      testWidgets("puts a sent shared video on the sent bubble's green", (
        tester,
      ) async {
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            'abc123',
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => testVideo);

        await tester.pumpWidget(
          buildWithVideoMessage(message: 'https://divine.video/video/abc123'),
        );
        await tester.pumpAndSettle();

        // Figma `sent video`: what was sent sits on the same green as sent
        // text, media included (isSent is true here).
        final bubble = tester.widget<Container>(
          find.ancestor(
            of: find.byType(VideoThumbnailWidget),
            matching: find.byWidgetPredicate(
              (w) => w is Container && w.decoration is BoxDecoration,
            ),
          ),
        );
        final decoration = bubble.decoration! as BoxDecoration;
        expect(decoration.color, VineTheme.primaryBubble);
      });

      testWidgets(
        'two taps on first-frame Play open only one video and Back returns to the thread',
        (tester) async {
          final stats = Completer<VideoEvent?>();
          final playable = Completer<VideoEvent?>();
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              'abc123',
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) => stats.future);
          when(() => mockVideosRepository.pendingPlayableRoute('abc123'))
              .thenAnswer((_) => playable.future);
          final router = _messageRouter('https://divine.video/video/abc123');
          addTearDown(router.dispose);
          await tester.pumpWidget(
            _routerTestApp(
              router,
              mockNostrService: mockNostrClient,
              additionalOverrides: [
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
              ],
            ),
          );
          await tester.pump();
          final fullPlayIcon = find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.play &&
                widget.size == 24,
          );
          expect(fullPlayIcon, findsOneWidget);
          final play = find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label ==
                    AppLocalizationsEn().videoPlayerPlayVideo &&
                widget.properties.button == true,
          );
          expect(tester.getSize(play), const Size(248, 350));
          await tester.tap(play);
          await tester.tap(play);
          playable.complete(testVideo);
          await tester.pumpAndSettle();
          expect(find.text('video:${testVideo.id}'), findsOneWidget);
          expect(find.text('Opened from a message'), findsOneWidget);
          expect(stats.isCompleted, isFalse);
          router.pop();
          stats.complete(testVideo);
          await tester.pumpAndSettle();
          expect(find.byType(VideoThumbnailWidget), findsOneWidget);
          expect(fullPlayIcon, findsOneWidget);
          expect(tester.getSize(play), const Size(248, 350));
          verify(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              'abc123',
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).called(1);
        },
      );

      testWidgets('shared-video card matches Figma geometry', (tester) async {
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            'abc123',
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => testVideo);

        await tester.pumpWidget(
          buildWithVideoMessage(message: 'https://divine.video/video/abc123'),
        );
        await tester.pumpAndSettle();

        // Thumbnail clips at 16 px corners (Figma `part/video thumbnail`
        // radius/16), not the previous 8 px.
        final clip = tester.widget<ClipRRect>(
          find.ancestor(
            of: find.byType(VideoThumbnailWidget),
            matching: find.byType(ClipRRect),
          ),
        );
        expect(clip.borderRadius, BorderRadius.circular(16));

        // Figma `sent video`: 16 px at the sides and below the video, 12 px
        // above the time.
        final bubble = tester.widget<Container>(
          find.ancestor(
            of: find.byType(VideoThumbnailWidget),
            matching: find.byWidgetPredicate(
              (w) => w is Container && w.decoration is BoxDecoration,
            ),
          ),
        );
        expect(bubble.padding, const EdgeInsets.fromLTRB(16, 12, 16, 16));
      });

      testWidgets('drops the nostr: citation line beneath the card', (
        tester,
      ) async {
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            'abc123',
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => testVideo);

        await tester.pumpWidget(
          buildWithVideoMessage(
            // The q-tag share appends a NIP-21 citation after the URL; it must
            // not render as a redundant "View video" link beside the card.
            message:
                'https://divine.video/video/abc123\n'
                'nostr:naddr1qqxnzd3cxqmrzv3exgmr2wfeqy',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
        final redundantLink = find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              (w.text.toPlainText().contains('nostr:') ||
                  w.text.toPlainText().contains(
                    AppLocalizationsEn().clickableTextViewVideoLink,
                  )),
        );
        expect(redundantLink, findsNothing);
      });

      // #10929: share links name the author. The bubble splits its text at
      // the end of the URL, so the query must not surface as text.
      testWidgets('reads a link that names its author as one share', (
        tester,
      ) async {
        const author =
            'e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3';
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            'abc123',
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
            expectedAuthor: author,
          ),
        ).thenAnswer((_) async => testVideo);

        await tester.pumpWidget(
          buildWithVideoMessage(
            message: 'https://divine.video/video/abc123?author=$author',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
        expect(find.textContaining('author='), findsNothing);
        verify(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            'abc123',
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
            expectedAuthor: author,
          ),
        ).called(1);
      });

      testWidgets('shows the unavailable card for a video moderation hides', (
        tester,
      ) async {
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            'abc123',
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => testVideo);
        stubVideoVisibility(
          mockVideosRepository,
          visibilityPolicy: VideoVisibilityPolicy(isAuthorBlocked: (_) => true),
        );
        await tester.pumpWidget(
          buildWithVideoMessage(message: 'https://divine.video/video/abc123'),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(AppLocalizationsEn().notificationsVideoUnavailable),
          findsOneWidget,
        );
        expect(find.byType(VideoThumbnailWidget), findsNothing);
      });

      testWidgets(
        'switches to the unavailable card when the video is deleted while '
        'mounted',
        (tester) async {
          final videoEventService = _DeletingVideoEventService();
          addTearDown(videoEventService.close);
          stubVideoVisibility(
            mockVideosRepository,
            deletedFilter: videoEventService.isVideoEventKnownDeleted,
          );

          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              'abc123',
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            buildWithVideoMessage(
              message: 'https://divine.video/video/abc123',
              videoEventService: videoEventService,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VideoThumbnailWidget), findsOneWidget);

          videoEventService.markDeleted(testVideo.id);
          await tester.pump();
          await tester.pumpAndSettle();

          expect(
            find.text(AppLocalizationsEn().notificationsVideoUnavailable),
            findsOneWidget,
          );
          expect(find.byType(VideoThumbnailWidget), findsNothing);
        },
      );

      testWidgets(
        'switches to the unavailable card when a remote tombstone-only '
        'deletion arrives while mounted',
        (tester) async {
          final videoEventService = _DeletingVideoEventService();
          addTearDown(videoEventService.close);
          stubVideoVisibility(
            mockVideosRepository,
            deletedFilter: videoEventService.isVideoEventKnownDeleted,
          );

          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              'abc123',
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            buildWithVideoMessage(
              message: 'https://divine.video/video/abc123',
              videoEventService: videoEventService,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VideoThumbnailWidget), findsOneWidget);

          videoEventService.markDeletedByTombstone(testVideo.id);
          await tester.pump();
          await tester.pumpAndSettle();

          expect(
            find.text(AppLocalizationsEn().notificationsVideoUnavailable),
            findsOneWidget,
          );
          expect(find.byType(VideoThumbnailWidget), findsNothing);
        },
      );

      testWidgets('shows the unavailable card when video not found', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWithVideoMessage(
            message: 'https://divine.video/video/unknown-id',
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(AppLocalizationsEn().notificationsVideoUnavailable),
          findsOneWidget,
        );
        expect(find.byType(VideoThumbnailWidget), findsNothing);
        // The URL is no longer rendered as a tappable link.
        final richTextFinder = find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText().contains(
                'https://divine.video/video/unknown-id',
              ),
        );
        expect(richTextFinder, findsNothing);
      });

      testWidgets('unresolved video card is not a tappable link', (
        tester,
      ) async {
        final router = _messageRouter('https://divine.video/video/unknown-id');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          _routerTestApp(
            router,
            mockNostrService: mockNostrClient,
            additionalOverrides: [
              videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            ],
          ),
        );
        await tester.pumpAndSettle();

        // The unavailable card replaces the old tappable link — nothing to
        // tap, so navigation never happens.
        expect(
          find.text(AppLocalizationsEn().notificationsVideoUnavailable),
          findsOneWidget,
        );
        expect(find.text('video:unknown-id'), findsNothing);
      });

      testWidgets('preserves surrounding text alongside video preview', (
        tester,
      ) async {
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            'abc123',
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => testVideo);

        await tester.pumpWidget(
          buildWithVideoMessage(
            message:
                'hey check this out '
                'https://divine.video/video/abc123 what do you think?',
          ),
        );
        await tester.pumpAndSettle();

        // Preview card is rendered.
        expect(find.byType(VideoThumbnailWidget), findsOneWidget);

        // Surrounding text is preserved.
        expect(find.text('hey check this out'), findsOneWidget);
        expect(find.text('what do you think?'), findsOneWidget);
      });

      testWidgets('preserves text before video URL only', (tester) async {
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            'abc123',
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => testVideo);

        await tester.pumpWidget(
          buildWithVideoMessage(
            message: 'check this https://divine.video/video/abc123',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
        expect(find.text('check this'), findsOneWidget);
      });

      testWidgets(
        'drops the share-template quoted title line ahead of the URL',
        (tester) async {
          // VideoSharingService composes the share body as
          //   [personal message?]
          //   "<title>"
          //   <blank>
          //   <URL>
          // The "<title>" line duplicates what the card's overlay
          // footer renders, so the bubble must NOT also show it as
          // bubble text. Pin that contract — without this, the title
          // can silently leak back above the thumbnail.
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              'abc123',
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            buildWithVideoMessage(
              message:
                  '"Test Vine Title"\n\n'
                  'https://divine.video/video/abc123',
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VideoThumbnailWidget), findsOneWidget);
          expect(find.text('"Test Vine Title"'), findsNothing);
        },
      );

      testWidgets(
        'preserves the personal note when share body also carries a '
        'quoted title',
        (tester) async {
          // Real share format with a user-typed personal note. The note
          // must render under the thumbnail; the "<title>" line above
          // it (also part of the template) must NOT render.
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              'abc123',
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            buildWithVideoMessage(
              message:
                  'You have to watch this 😂\n\n'
                  '"Test Vine Title"\n\n'
                  'https://divine.video/video/abc123',
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VideoThumbnailWidget), findsOneWidget);
          expect(find.text('You have to watch this 😂'), findsOneWidget);
          expect(find.text('"Test Vine Title"'), findsNothing);
        },
      );

      testWidgets(
        'drops a quoted title line even when the title itself contains '
        'embedded quotes',
        (tester) async {
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              'abc123',
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            buildWithVideoMessage(
              message:
                  '"Watch "Inception" trailer"\n\n'
                  'https://divine.video/video/abc123',
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VideoThumbnailWidget), findsOneWidget);
          expect(find.text('"Watch "Inception" trailer"'), findsNothing);
        },
      );

      group('failed send routes card taps to resend', () {
        // A hard-failed own video share must route taps on the dominant
        // 248x350 card surface to the outer resend/delete affordance — tap is
        // the sole resend path (long-press deliberately offers none). Without
        // the guard the card's own tap-to-open recognizer wins the arena and
        // swallows the resend affordance.
        GoRouter buildShareRouter({
          required DmDeliveryStatus deliveryStatus,
          VoidCallback? onTap,
        }) {
          return GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => Scaffold(
                  body: MessageBubble(
                    message: 'https://divine.video/video/abc123',
                    timestamp: '2:30 PM',
                    isSent: true,
                    deliveryStatus: deliveryStatus,
                    onTap: onTap,
                  ),
                ),
              ),
              GoRoute(
                path: '/video/:id',
                builder: (context, state) => Scaffold(
                  body: Text('video:${state.pathParameters['id']}'),
                ),
              ),
            ],
          );
        }

        Future<void> pumpResolvedCard(
          WidgetTester tester,
          GoRouter router,
        ) async {
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              'abc123',
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);
          await tester.pumpWidget(
            _routerTestApp(
              router,
              mockNostrService: mockNostrClient,
              additionalOverrides: [
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
        }

        testWidgets(
          'failed share routes a card tap to the resend affordance, not '
          'the reel',
          (tester) async {
            var tapped = 0;
            final router = buildShareRouter(
              deliveryStatus: DmDeliveryStatus.failed,
              onTap: () => tapped++,
            );
            addTearDown(router.dispose);

            await pumpResolvedCard(tester, router);

            expect(find.byType(VideoThumbnailWidget), findsOneWidget);
            await tester.tap(find.byType(VideoThumbnailWidget));
            await tester.pumpAndSettle();

            // The bubble's resend tap fired once and the reel never opened.
            expect(tapped, 1);
            expect(find.text('video:${testVideo.id}'), findsNothing);
          },
        );

        testWidgets('delivered share opens the reel on a card tap', (
          tester,
        ) async {
          final router = buildShareRouter(
            deliveryStatus: DmDeliveryStatus.delivered,
          );
          addTearDown(router.dispose);

          await pumpResolvedCard(tester, router);

          expect(find.byType(VideoThumbnailWidget), findsOneWidget);
          await tester.tap(find.byType(VideoThumbnailWidget));
          await tester.pumpAndSettle();

          // A non-failed bubble keeps the inner tap-to-open recognizer.
          expect(find.text('video:${testVideo.id}'), findsOneWidget);
        });
      });

      group('screen reader', () {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final playVideo = RegExp(RegExp.escape(l10n.videoPlayerPlayVideo));
        // A thumbnail only reaches assistive tech once it decodes, so these
        // tests serve a real image for it.
        final sharedVideo = testVideo.copyWith(
          thumbnailUrl: 'https://example.com/thumb.png',
        );

        Future<void> pumpShare(
          WidgetTester tester, {
          required DmDeliveryStatus deliveryStatus,
          VoidCallback? onTap,
        }) async {
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              'abc123',
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => sharedVideo);
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => Scaffold(
                  body: MessageBubble(
                    message: 'https://divine.video/video/abc123',
                    timestamp: '2:30 PM',
                    isSent: true,
                    deliveryStatus: deliveryStatus,
                    onTap: onTap,
                  ),
                ),
              ),
              GoRoute(
                path: '/video/:id',
                builder: (context, state) => Scaffold(
                  body: Text('video:${state.pathParameters['id']}'),
                ),
              ),
            ],
          );
          addTearDown(router.dispose);
          await pumpWithDecodedImages(
            tester,
            _routerTestApp(
              router,
              mockNostrService: mockNostrClient,
              additionalOverrides: [
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
              ],
            ),
            images: find.descendant(
              of: find.byType(VideoThumbnailWidget),
              matching: find.byType(Image),
            ),
          );
        }

        testWidgets(
          'announces a shared video as a button that plays it, not an image',
          (tester) async {
            final semantics = tester.ensureSemantics();
            try {
              await pumpShare(
                tester,
                deliveryStatus: DmDeliveryStatus.delivered,
              );

              final card = tester
                  .getSemantics(find.bySemanticsLabel(playVideo))
                  .getSemanticsData();
              expect(card.flagsCollection.isButton, isTrue);
              expect(card.flagsCollection.isImage, isFalse);
              expect(card.label, contains(sharedVideo.title));

              tester.semantics.tap(find.semantics.byLabel(playVideo));
              await tester.pumpAndSettle();

              expect(find.text('video:${sharedVideo.id}'), findsOneWidget);
            } finally {
              semantics.dispose();
            }
          },
        );

        testWidgets(
          'leaves a failed share with the resend action, not a play button',
          (tester) async {
            var resendTaps = 0;
            final semantics = tester.ensureSemantics();
            try {
              await pumpShare(
                tester,
                deliveryStatus: DmDeliveryStatus.failed,
                onTap: () => resendTaps++,
              );

              expect(find.bySemanticsLabel(playVideo), findsNothing);
              // No second button that does nothing when activated.
              expect(
                find.semantics.byPredicate(
                  (node) =>
                      node.getSemanticsData().flagsCollection.isButton &&
                      !node.getSemanticsData().hasAction(SemanticsAction.tap),
                ),
                findsNothing,
              );

              tester.semantics.tap(
                find.semantics.byLabel(
                  RegExp(RegExp.escape(sharedVideo.title!)),
                ),
              );
              await tester.pumpAndSettle();

              expect(resendTaps, equals(1));
              expect(find.text('video:${sharedVideo.id}'), findsNothing);
            } finally {
              semantics.dispose();
            }
          },
        );
      });
    });

    group('sticker message', () {
      Widget bubble({bool isSent = false, bool animated = false}) =>
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: ':balloon_dog:',
                timestamp: '2:30 PM',
                isSent: isSent,
                sticker: (
                  name: DivineStickerName.balloonDog,
                  animated: animated,
                ),
              ),
            ),
          );

      testWidgets('draws a moving sticker as the moving one', (tester) async {
        await tester.pumpWidget(bubble(animated: true));

        expect(
          tester.widget<DmStickerImage>(find.byType(DmStickerImage)).sticker,
          equals((name: DivineStickerName.balloonDog, animated: true)),
        );
      });

      testWidgets('draws the sticker instead of its shortcode', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(bubble());

        final sticker = tester.widget<DivineSticker>(
          find.byType(DivineSticker),
        );
        expect(sticker.sticker, equals(DivineStickerName.balloonDog));
        expect(find.text(':balloon_dog:'), findsNothing);
        // Read with the time, as a text bubble's words are.
        expect(
          find.bySemanticsLabel(RegExp('\n${strings.dmSticker}\$')),
          findsOneWidget,
        );
        handle.dispose();
      });

      for (final isSent in [true, false]) {
        testWidgets('stands on the page without a bubble fill '
            '(isSent: $isSent)', (tester) async {
          await tester.pumpWidget(bubble(isSent: isSent));

          final framed = find.ancestor(
            of: find.byType(DivineSticker),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Container && widget.decoration is BoxDecoration,
            ),
          );
          expect(framed, findsNothing);
          expect(find.text('2:30 PM'), findsOneWidget);
        });
      }
    });

    group('encrypted video message', () {
      const blurhash = 'L6Pj0^jE.AyE_3t7t7R**0o#DgR4';

      DmFileMetadata videoMetadata({String? hash = blurhash}) => DmFileMetadata(
        fileType: 'video/mp4',
        encryptionAlgorithm: 'aes-gcm',
        decryptionKey: '00' * 32,
        decryptionNonce: '00' * 12,
        fileHash: 'ab' * 32,
        dimensions: '1080x1920',
        blurhash: hash,
      );

      Widget bubble({
        String? hash = blurhash,
        bool isSent = false,
        DmDeliveryStatus deliveryStatus = DmDeliveryStatus.delivered,
      }) => MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MessageBubble(
            // Whatever the bubble is given as text, a video card stands alone.
            message: 'https://blossom.example/encrypted',
            timestamp: '2:30 PM',
            isSent: isSent,
            deliveryStatus: deliveryStatus,
            fileMetadata: videoMetadata(hash: hash),
          ),
        ),
      );

      testWidgets('renders the card, never a network image', (tester) async {
        await tester.pumpWidget(bubble());
        await tester.pump();

        expect(find.byType(EncryptedVideoCard), findsOneWidget);
        expect(find.byType(Image), findsNothing);
        expect(find.textContaining('blossom.example'), findsNothing);
      });

      for (final (side, isSent, fill) in [
        ('sent', true, VineTheme.primaryBubble),
        ('received', false, VineTheme.neutral10),
      ]) {
        testWidgets('frames a $side video on its fill, at card width', (
          tester,
        ) async {
          await tester.pumpWidget(bubble(isSent: isSent));
          await tester.pump();

          final frame = tester.widget<Container>(
            find.ancestor(
              of: find.byType(EncryptedVideoCard),
              matching: find.byWidgetPredicate(
                (w) => w is Container && w.decoration is BoxDecoration,
              ),
            ),
          );
          expect((frame.decoration! as BoxDecoration).color, fill);
          expect(frame.constraints?.maxWidth, 248 + 32);
        });
      }

      testWidgets('shows a play placeholder without a blurhash', (
        tester,
      ) async {
        await tester.pumpWidget(bubble(hash: null));
        await tester.pump();

        expect(find.byType(BlurhashDisplay), findsNothing);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.playCircleFill,
          ),
          findsOneWidget,
        );
        expect(
          find.text(AppLocalizationsEn().notificationsVideoUnavailable),
          findsNothing,
        );
      });
    });

    group('quoted video reply preview', () {
      late _MockVideosRepository mockVideosRepository;
      late MockNostrClient mockNostrClient;

      final testVideo = VideoEvent(
        id:
            '0123456789abcdef0123456789abcdef'
            '0123456789abcdef0123456789abcdef',
        pubkey:
            'abcdef0123456789abcdef0123456789'
            'abcdef0123456789abcdef0123456789',
        createdAt: 1757385263,
        content: 'Test',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
        title: 'My Cool Video',
      );

      const quotedRef = DmSharedVideoRef(
        coordinateOrId: '34236:$_testHexPubkey:abc123',
        videoKind: DmSharedVideoKind.addressableShortVideo,
        relayHint: 'wss://relay.example',
        authorPubkey: _testHexPubkey,
      );

      setUp(() {
        mockVideosRepository = _MockVideosRepository();
        stubVideoVisibility(mockVideosRepository);
        mockNostrClient = createMockNostrService();

        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => null);
      });

      Widget buildWithQuotedReply({
        required String message,
        DmSharedVideoRef? quotedVideoRef,
        VoidCallback? onDoubleTap,
        MockVideoEventService? videoEventService,
      }) => testMaterialApp(
        mockVideoEventService: videoEventService,
        home: Scaffold(
          body: MessageBubble(
            message: message,
            timestamp: '2:30 PM',
            isSent: true,
            quotedVideoRef: quotedVideoRef,
            onDoubleTap: onDoubleTap,
          ),
        ),
        mockNostrService: mockNostrClient,
        additionalOverrides: [
          videosRepositoryProvider.overrideWithValue(mockVideosRepository),
        ],
      );

      testWidgets(
        'switches the quoted preview to unavailable when the video is '
        'deleted while mounted',
        (tester) async {
          final videoEventService = _DeletingVideoEventService();
          addTearDown(videoEventService.close);
          stubVideoVisibility(
            mockVideosRepository,
            deletedFilter: videoEventService.isVideoEventKnownDeleted,
          );

          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              _testCoordinate,
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            buildWithQuotedReply(
              message: 'love this one',
              quotedVideoRef: quotedRef,
              videoEventService: videoEventService,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VideoThumbnailWidget), findsOneWidget);

          videoEventService.markDeleted(testVideo.id);
          await tester.pump();
          await tester.pumpAndSettle();

          expect(
            find.text(AppLocalizationsEn().notificationsVideoUnavailable),
            findsOneWidget,
          );
          expect(find.byType(VideoThumbnailWidget), findsNothing);
        },
      );

      testWidgets(
        'switches the quoted preview to unavailable when a remote '
        'tombstone-only deletion arrives while mounted',
        (tester) async {
          final videoEventService = _DeletingVideoEventService();
          addTearDown(videoEventService.close);
          stubVideoVisibility(
            mockVideosRepository,
            deletedFilter: videoEventService.isVideoEventKnownDeleted,
          );

          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              _testCoordinate,
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            buildWithQuotedReply(
              message: 'love this one',
              quotedVideoRef: quotedRef,
              videoEventService: videoEventService,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VideoThumbnailWidget), findsOneWidget);

          videoEventService.markDeletedByTombstone(testVideo.id);
          await tester.pump();
          await tester.pumpAndSettle();

          expect(
            find.text(AppLocalizationsEn().notificationsVideoUnavailable),
            findsOneWidget,
          );
          expect(find.byType(VideoThumbnailWidget), findsNothing);
        },
      );

      testWidgets(
        'suppresses double-tap-to-like on a quoted-video reply bubble '
        '(gesture-arena guard)',
        (tester) async {
          var doubleTapped = false;

          // Default stubs resolve the quoted preview to "unavailable" — a
          // static frame with no pending timer.
          await tester.pumpWidget(
            buildWithQuotedReply(
              message: 'love this one',
              quotedVideoRef: quotedRef,
              onDoubleTap: () => doubleTapped = true,
            ),
          );
          await tester.pumpAndSettle();

          final center = tester.getCenter(find.byType(MessageBubble));
          await tester.tapAt(center);
          await tester.pump(kDoubleTapMinTime);
          await tester.tapAt(center);
          await tester.pumpAndSettle();

          // The quoted preview is itself a tap target (opens the cited reel),
          // so double-tap-to-like is suppressed to keep tap-to-open instant.
          expect(doubleTapped, isFalse);
          expect(find.byType(MessageBubble), findsOneWidget);
        },
      );

      testWidgets(
        'renders compact quoted thumbnail above the reply text and not the '
        'full share card',
        (tester) async {
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              _testCoordinate,
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            buildWithQuotedReply(
              message: 'love this one',
              quotedVideoRef: quotedRef,
            ),
          );
          await tester.pumpAndSettle();

          // The compact quoted preview renders the resolved video as a small
          // thumbnail bounded to 40x56, not the full 248x350 share card.
          expect(find.byType(VideoThumbnailWidget), findsOneWidget);
          final compactThumb = find.byWidgetPredicate(
            (w) => w is SizedBox && w.width == 40 && w.height == 56,
          );
          expect(compactThumb, findsOneWidget);

          // No full 248x350 share-card SizedBox is present.
          final fullCard = find.byWidgetPredicate(
            (w) => w is SizedBox && w.width == 248 && w.height == 350,
          );
          expect(fullCard, findsNothing);

          // The reply text renders below the quoted preview.
          expect(find.text('love this one'), findsOneWidget);
          final thumbCenter = tester
              .getCenter(find.byType(VideoThumbnailWidget))
              .dy;
          final textCenter = tester.getCenter(find.text('love this one')).dy;
          expect(thumbCenter, lessThan(textCenter));

          // The compact thumbnail carries its own small play badge (an 11px
          // glyph) overlaid on the thumbnail, not the full-size 32px badge —
          // so it reads as a neat chip with margin on the 40-wide thumb.
          final playIcon = tester.widget<DivineIcon>(
            find.byWidgetPredicate(
              (w) => w is DivineIcon && w.icon == DivineIconName.play,
            ),
          );
          expect(playIcon.size, 11);

          // The preview is pinned to a fixed width so the bubble doesn't
          // reflow when the cited reel resolves out of its loading skeleton.
          expect(
            find.byWidgetPredicate((w) => w is SizedBox && w.width == 200),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'exposes the resolved quoted preview as a button with the reply hint',
        (tester) async {
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              _testCoordinate,
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            buildWithQuotedReply(
              message: 'love this one',
              quotedVideoRef: quotedRef,
            ),
          );
          await tester.pumpAndSettle();

          // The tappable preview carries button semantics + the reply hint,
          // co-located on the frame so the tap target is always announced.
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is Semantics &&
                  (w.properties.button ?? false) &&
                  w.properties.label ==
                      AppLocalizationsEn().dmMessageBubbleVideoReplyHint,
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'renders the full share card for a non-reply share '
        '(sharedVideoRef set, quotedVideoRef null)',
        (tester) async {
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              _testCoordinate,
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            testMaterialApp(
              home: const Scaffold(
                body: MessageBubble(
                  message: 'watch this',
                  timestamp: '2:30 PM',
                  isSent: true,
                  sharedVideoRef: quotedRef,
                ),
              ),
              mockNostrService: mockNostrClient,
              additionalOverrides: [
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();

          // The full share card renders a 248x350 thumbnail (default size),
          // not the compact 40x56 quoted thumbnail.
          final fullCard = find.byWidgetPredicate(
            (w) => w is SizedBox && w.width == 248 && w.height == 350,
          );
          expect(fullCard, findsOneWidget);
          final thumbnail = tester.widget<VideoThumbnailWidget>(
            find.byType(VideoThumbnailWidget),
          );
          expect(thumbnail.width, isNull);
          expect(thumbnail.height, isNull);
        },
      );

      testWidgets(
        'shows the unavailable chip when the quoted video is by a blocked '
        'account',
        (tester) async {
          stubVideoVisibility(
            mockVideosRepository,
            visibilityPolicy: VideoVisibilityPolicy(
              isAuthorBlocked: (pubkey) => pubkey == testVideo.pubkey,
            ),
          );
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              _testCoordinate,
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            buildWithQuotedReply(
              message: 'love this one',
              quotedVideoRef: quotedRef,
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(AppLocalizationsEn().notificationsVideoUnavailable),
            findsOneWidget,
          );
          expect(find.byType(VideoThumbnailWidget), findsNothing);
        },
      );

      testWidgets(
        'renders the compact unavailable chip when the quoted video is '
        'not found',
        (tester) async {
          // No cache hit, no relay event → VideoLinkPreviewNotFound.
          await tester.pumpWidget(
            buildWithQuotedReply(
              message: 'still good though',
              quotedVideoRef: quotedRef,
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(AppLocalizationsEn().notificationsVideoUnavailable),
            findsOneWidget,
          );
          expect(find.byType(VideoThumbnailWidget), findsNothing);
          // The reply comment still renders alongside the unavailable chip.
          expect(find.text('still good though'), findsOneWidget);

          // The unavailable chip is pinned to the same fixed width as the
          // resolved card, so swapping states never reflows the bubble.
          expect(
            find.byWidgetPredicate((w) => w is SizedBox && w.width == 200),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'strips the trailing nostr: citation line from the displayed reply '
        'text when quotedVideoRef is set',
        (tester) async {
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              _testCoordinate,
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);

          await tester.pumpWidget(
            buildWithQuotedReply(
              // The reply self-carries a NIP-21 citation of the quoted video on
              // the wire; it must not render in the bubble text.
              message:
                  'this is hilarious\n'
                  'nostr:naddr1qqxnzd3cxqmrzv3exgmr2wfeqy',
              quotedVideoRef: quotedRef,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('this is hilarious'), findsOneWidget);
          expect(find.textContaining('nostr:'), findsNothing);
        },
      );

      group('failed send routes quoted-frame taps to resend', () {
        // Same gesture-arena guard as the full share card, applied to the
        // compact quoted-reply frame that opens the cited reel on tap.
        GoRouter buildQuotedRouter({
          required DmDeliveryStatus deliveryStatus,
          VoidCallback? onTap,
        }) {
          return GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => Scaffold(
                  body: MessageBubble(
                    message: 'love this one',
                    timestamp: '2:30 PM',
                    isSent: true,
                    quotedVideoRef: quotedRef,
                    deliveryStatus: deliveryStatus,
                    onTap: onTap,
                  ),
                ),
              ),
              GoRoute(
                path: '/video/:id',
                builder: (context, state) => Scaffold(
                  body: Text('video:${state.pathParameters['id']}'),
                ),
              ),
            ],
          );
        }

        Future<void> pumpResolvedQuote(
          WidgetTester tester,
          GoRouter router,
        ) async {
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              _testCoordinate,
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) async => testVideo);
          await tester.pumpWidget(
            _routerTestApp(
              router,
              mockNostrService: mockNostrClient,
              additionalOverrides: [
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
        }

        testWidgets(
          'failed reply routes a quoted-frame tap to the resend affordance, '
          'not the reel',
          (tester) async {
            var tapped = 0;
            final router = buildQuotedRouter(
              deliveryStatus: DmDeliveryStatus.failed,
              onTap: () => tapped++,
            );
            addTearDown(router.dispose);

            await pumpResolvedQuote(tester, router);

            // The compact thumb's centered play badge overlaps its exact
            // center, so tapAt the card surface rather than tap(finder).
            expect(find.byType(VideoThumbnailWidget), findsOneWidget);
            await tester.tapAt(
              tester.getCenter(find.byType(VideoThumbnailWidget)),
            );
            await tester.pumpAndSettle();

            expect(tapped, 1);
            expect(find.text('video:${testVideo.id}'), findsNothing);
          },
        );

        testWidgets('delivered reply opens the reel on a quoted-frame tap', (
          tester,
        ) async {
          final router = buildQuotedRouter(
            deliveryStatus: DmDeliveryStatus.delivered,
          );
          addTearDown(router.dispose);

          await pumpResolvedQuote(tester, router);

          // The compact thumb's centered play badge overlaps its exact
          // center, so tapAt the card surface rather than tap(finder).
          expect(find.byType(VideoThumbnailWidget), findsOneWidget);
          await tester.tapAt(
            tester.getCenter(find.byType(VideoThumbnailWidget)),
          );
          await tester.pumpAndSettle();

          expect(find.text('video:${testVideo.id}'), findsOneWidget);
        });
      });
    });

    group('long-press', () {
      testWidgets('calls onLongPress callback', (tester) async {
        var longPressed = false;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Long press me',
                timestamp: '2:30 PM',
                isSent: true,
                onLongPress: () => longPressed = true,
              ),
            ),
          ),
        );

        await tester.longPress(find.text('Long press me'));
        await tester.pumpAndSettle();

        expect(longPressed, isTrue);
      });

      testWidgets('does not crash when onLongPress is null', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'No callback',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        await tester.longPress(find.text('No callback'));
        await tester.pumpAndSettle();

        expect(find.text('No callback'), findsOneWidget);
      });
    });

    group('double-tap', () {
      testWidgets('calls onDoubleTap', (tester) async {
        var doubleTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'Double tap me',
                timestamp: '2:30 PM',
                isSent: true,
                onDoubleTap: () => doubleTapped = true,
              ),
            ),
          ),
        );

        final target = tester.getCenter(find.text('Double tap me'));
        await tester.tapAt(target);
        // Second tap within the double-tap window (>= min gap, < timeout).
        await tester.pump(kDoubleTapMinTime);
        await tester.tapAt(target);
        await tester.pumpAndSettle();

        expect(doubleTapped, isTrue);
      });

      testWidgets('does not crash when onDoubleTap is null', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'No double tap',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        final target = tester.getCenter(find.text('No double tap'));
        await tester.tapAt(target);
        await tester.pump(kDoubleTapMinTime);
        await tester.tapAt(target);
        await tester.pumpAndSettle();

        expect(find.text('No double tap'), findsOneWidget);
      });

      testWidgets('suppresses double-tap-to-like on a truncated bubble', (
        tester,
      ) async {
        // An ancestor onDoubleTap would hold the gesture arena for
        // ~kDoubleTapTimeout, delaying the Show more link's first tap.
        var doubleTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MessageBubble(
                  message: 'a' * (dmInitialDisplayCodeUnits + 1),
                  timestamp: '2:30 PM',
                  isSent: true,
                  onDoubleTap: () => doubleTapped = true,
                ),
              ),
            ),
          ),
        );

        final target = tester.getCenter(find.text('2:30 PM'));
        await tester.tapAt(target);
        await tester.pump(kDoubleTapMinTime);
        await tester.tapAt(target);
        await tester.pumpAndSettle();

        expect(doubleTapped, isFalse);
        expect(find.text(strings.profileShowMore), findsOneWidget);
      });
    });

    group('message updates', () {
      testWidgets('renders the new content when the message changes in '
          'place', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'first body',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MessageBubble(
                message: 'second body',
                timestamp: '2:30 PM',
                isSent: true,
              ),
            ),
          ),
        );

        expect(find.text('second body'), findsOneWidget);
        expect(find.text('first body'), findsNothing);
      });

      testWidgets('collapses an expanded bubble when the message changes in '
          'place', (tester) async {
        final first = 'a' * dmMaxDisplayCodeUnits;
        final second = 'b' * dmInitialDisplayCodeUnits;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MessageBubble(
                  message: '${first}x',
                  timestamp: '2:30 PM',
                  isSent: true,
                ),
              ),
            ),
          ),
        );
        await tester.ensureVisible(find.text(strings.profileShowMore));
        await tester.tap(find.text(strings.profileShowMore));
        await tester.pump();
        expect(find.text(strings.profileShowLess), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MessageBubble(
                  message: '${second}y',
                  timestamp: '2:30 PM',
                  isSent: true,
                ),
              ),
            ),
          ),
        );

        expect(_longestRenderedText(tester), second);
        expect(find.text(strings.profileShowLess), findsNothing);
        expect(find.text(strings.profileShowMore), findsOneWidget);
      });
    });

    group('markdown rendering', () {
      /// Walks the rendered span tree and collects every TextSpan that
      /// satisfies [predicate]. Used to assert on the inline-style
      /// flags applied to the rendered content.
      List<TextSpan> spansMatching(
        WidgetTester tester,
        bool Function(TextSpan span) predicate,
      ) {
        final hits = <TextSpan>[];
        final richTexts = tester
            .widgetList<RichText>(find.byType(RichText))
            .toList();
        for (final richText in richTexts) {
          void visit(InlineSpan span) {
            if (span is TextSpan) {
              if (predicate(span)) hits.add(span);
              (span.children ?? const <InlineSpan>[]).forEach(visit);
            }
          }

          visit(richText.text);
        }
        return hits;
      }

      Widget bubble(String message, {bool isSent = true}) {
        return MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: testProviderScope(
              child: MessageBubble(
                message: message,
                timestamp: '2:30 PM',
                isSent: isSent,
              ),
            ),
          ),
        );
      }

      testWidgets('bold span renders with FontWeight.w700', (tester) async {
        await tester.pumpWidget(bubble('say **hi** please'));

        final boldSpans = spansMatching(
          tester,
          (span) =>
              span.text == 'hi' && span.style?.fontWeight == FontWeight.w700,
        );
        expect(boldSpans, hasLength(1));
      });

      testWidgets('italic span renders with FontStyle.italic', (tester) async {
        await tester.pumpWidget(bubble('be _kind_ today'));

        final italicSpans = spansMatching(
          tester,
          (span) =>
              span.text == 'kind' && span.style?.fontStyle == FontStyle.italic,
        );
        expect(italicSpans, hasLength(1));
      });

      testWidgets('strikethrough span renders with lineThrough decoration', (
        tester,
      ) async {
        await tester.pumpWidget(bubble('that is ~~wrong~~ now'));

        final strikeSpans = spansMatching(
          tester,
          (span) =>
              span.text == 'wrong' &&
              span.style?.decoration == TextDecoration.lineThrough,
        );
        expect(strikeSpans, hasLength(1));
      });

      testWidgets('inline code renders with monospace + translucent bg', (
        tester,
      ) async {
        await tester.pumpWidget(bubble('run `flutter test` first'));

        final codeSpans = spansMatching(
          tester,
          (span) => span.text == 'flutter test',
        );
        expect(codeSpans, hasLength(1));
        final style = codeSpans.single.style!;
        // Chivo Mono comes through google_fonts so the fontFamily
        // string includes a hash suffix — match by prefix.
        expect(style.fontFamily, startsWith('ChivoMono'));
        expect(style.background, isNotNull);
      });

      testWidgets('received bubble uses a lighter code background', (
        tester,
      ) async {
        await tester.pumpWidget(bubble('try `x()`', isSent: false));

        final codeSpan = spansMatching(
          tester,
          (span) => span.text == 'x()',
        ).single;
        final bgAlpha = codeSpan.style!.background!.color.a;
        // Received variant uses 0.10 alpha; sent uses 0.18. Match the
        // received bucket here.
        expect(bgAlpha, closeTo(0.10, 0.02));
      });

      testWidgets('snake_case identifiers do not italicize', (tester) async {
        await tester.pumpWidget(bubble('try foo_bar_baz today'));

        final italicSpans = spansMatching(
          tester,
          (span) =>
              (span.text?.contains('bar') ?? false) &&
              span.style?.fontStyle == FontStyle.italic,
        );
        expect(italicSpans, isEmpty);
      });

      testWidgets('unmatched ** does not crash and renders as literal', (
        tester,
      ) async {
        await tester.pumpWidget(bubble('half **incomplete'));

        // No bold span emitted.
        final boldSpans = spansMatching(
          tester,
          (span) => span.style?.fontWeight == FontWeight.w700,
        );
        expect(boldSpans, isEmpty);
        // The literal markers reach the rendered text.
        expect(find.textContaining('**incomplete'), findsOneWidget);
      });

      testWidgets('plain message without markdown markers renders unchanged', (
        tester,
      ) async {
        await tester.pumpWidget(bubble('just regular text here'));

        // No span carries any of the markdown style overrides.
        expect(
          spansMatching(
            tester,
            (span) => span.style?.fontWeight == FontWeight.w700,
          ),
          isEmpty,
        );
        expect(
          spansMatching(
            tester,
            (span) => span.style?.fontStyle == FontStyle.italic,
          ),
          isEmpty,
        );
        expect(
          spansMatching(
            tester,
            (span) => span.style?.decoration == TextDecoration.lineThrough,
          ),
          isEmpty,
        );
        expect(find.textContaining('just regular text here'), findsOneWidget);
      });
    });
  });
}
