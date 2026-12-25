// ABOUTME: Widget tests for PendingVideoBubble: one per outgoing video phase,
// ABOUTME: the frame or placeholder, the failure actions and the semantics.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as models show AspectRatio;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/outgoing_video_dm.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_draft_badge.dart';
import 'package:openvine/screens/inbox/conversation/widgets/encrypted_video_card.dart';
import 'package:openvine/screens/inbox/conversation/widgets/pending_video_bubble.dart';
import 'package:openvine/widgets/blurhash_display.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;

OutgoingVideoDm _entry({
  OutgoingVideoDmPhase phase = OutgoingVideoDmPhase.queued,
  double? uploadProgress,
  OutgoingVideoDmFailure? failure,
  bool isDraft = false,
  String? draftTitle,
  String? draftBlurhash,
  DivineVideoClip? clip,
  Uint8List? frame,
  DateTime? stalledAt,
  String? sentFramePath,
}) => OutgoingVideoDm(
  id: 'entry',
  conversationId: 'conversation',
  recipientPubkeys: ['b' * 64],
  localPath: '/video.mp4',
  requestedAt: DateTime.utc(2026, 11, 13),
  phase: phase,
  uploadProgress: uploadProgress,
  failure: failure,
  frame: frame,
  isDraft: isDraft,
  draftTitle: draftTitle,
  draftBlurhash: draftBlurhash,
  clip: clip,
  stalledAt: stalledAt,
  sentFramePath: sentFramePath,
);

Widget _host(
  OutgoingVideoDm entry, {
  VoidCallback? onRetry,
  VoidCallback? onRemove,
  VoidCallback? onSendAnyway,
  Locale? locale,
  bool reduceMotion = false,
}) => MaterialApp(
  locale: locale,
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: child!,
  ),
  // A thread scrolls, so a tall bubble is not clipped by the test surface.
  home: Scaffold(
    body: SingleChildScrollView(
      child: PendingVideoBubble(
        entry: entry,
        onRetry: onRetry ?? () {},
        onRemove: onRemove ?? () {},
        onSendAnyway: onSendAnyway ?? () {},
      ),
    ),
  ),
);

Future<Uint8List> _pngBytes() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 4, 4),
    ui.Paint()..color = const Color(0xFF27C58B),
  );
  final image = await recorder.endRecording().toImage(4, 4);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

DivineCircularProgressIndicator _ring(WidgetTester tester) =>
    tester.widget<DivineCircularProgressIndicator>(
      find.byType(DivineCircularProgressIndicator),
    );

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(PendingVideoBubble, () {
    group('in flight', () {
      // The ring shows the send on its way, so the phase is only read out.
      testWidgets('queued shows an indeterminate ring and reads Waiting', (
        tester,
      ) async {
        await tester.pumpWidget(_host(_entry()));

        expect(find.bySemanticsLabel(l10n.dmPendingVideoWaiting), findsOne);
        expect(find.text(l10n.dmPendingVideoWaiting), findsNothing);
        expect(_ring(tester).value, isNull);
      });

      for (final phase in [
        OutgoingVideoDmPhase.checking,
        OutgoingVideoDmPhase.encrypting,
      ]) {
        testWidgets('$phase reads Preparing', (tester) async {
          await tester.pumpWidget(_host(_entry(phase: phase)));

          expect(
            find.bySemanticsLabel(l10n.dmPendingVideoPreparing),
            findsOneWidget,
          );
          expect(find.text(l10n.dmPendingVideoPreparing), findsNothing);
          expect(_ring(tester).value, isNull);
        });
      }

      testWidgets('uploading shows the progress on the ring alone', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.uploading,
              uploadProgress: 0.42,
            ),
          ),
        );

        expect(_ring(tester).value, equals(0.42));
        expect(find.text(l10n.dmPendingVideoUploading('42%')), findsNothing);
        expect(
          find.bySemanticsLabel(l10n.dmPendingVideoSemantics('42%')),
          findsOneWidget,
        );
      });

      testWidgets('uploading without progress yet reads 0 percent', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(_entry(phase: OutgoingVideoDmPhase.uploading)),
        );

        expect(
          find.bySemanticsLabel(l10n.dmPendingVideoSemantics('0%')),
          findsOneWidget,
        );
      });

      testWidgets('uploading formats the percent for the locale', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.uploading,
              uploadProgress: 0.42,
            ),
            locale: const Locale('fr'),
          ),
        );

        // French puts a (narrow) no-break space before the percent sign.
        expect(
          find.bySemanticsLabel(RegExp('42[\u00A0\u202F ]%')),
          findsOneWidget,
        );
      });

      testWidgets('uploading clamps progress past the end to 100 percent', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            _entry(phase: OutgoingVideoDmPhase.uploading, uploadProgress: 1.5),
          ),
        );

        expect(
          find.bySemanticsLabel(l10n.dmPendingVideoSemantics('100%')),
          findsOneWidget,
        );
      });

      for (final locale in AppLocalizations.supportedLocales) {
        testWidgets('uploading renders a percent in $locale', (tester) async {
          await tester.pumpWidget(
            _host(
              _entry(
                phase: OutgoingVideoDmPhase.uploading,
                uploadProgress: 0.42,
              ),
              locale: locale,
            ),
          );

          expect(tester.takeException(), isNull);
          expect(find.byType(PendingVideoBubble), findsOneWidget);
        });
      }

      testWidgets('publishing reads Sending', (tester) async {
        await tester.pumpWidget(
          _host(_entry(phase: OutgoingVideoDmPhase.publishing)),
        );

        expect(find.bySemanticsLabel(l10n.dmPendingVideoSending), findsOne);
        expect(find.text(l10n.dmPendingVideoSending), findsNothing);
      });

      testWidgets('says under the card that a held send waits', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(_entry(stalledAt: DateTime.utc(2026, 11, 13))),
        );

        expect(find.text(l10n.dmPendingVideoWaiting), findsOneWidget);
      });

      testWidgets('says under a draft without a cover how far it is', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.uploading,
              uploadProgress: 0.42,
              isDraft: true,
            ),
          ),
        );

        expect(find.text(l10n.dmPendingVideoUploading('42%')), findsOneWidget);
      });
    });

    group('preview', () {
      testWidgets('shows the frame when there is one', (tester) async {
        final bytes = await tester.runAsync(_pngBytes);
        await tester.pumpWidget(_host(_entry(frame: bytes)));

        expect(find.byType(Image), findsOneWidget);
        expect(find.byType(DivineIcon), findsNothing);
      });

      testWidgets('shows the placeholder without a frame', (tester) async {
        await tester.pumpWidget(_host(_entry()));

        expect(find.byType(Image), findsNothing);
        expect(find.byType(DivineIcon), findsOneWidget);
      });

      testWidgets("shows a clip's thumbnail, as the field did", (tester) async {
        await tester.pumpWidget(
          _host(
            _entry(
              clip: DivineVideoClip(
                id: 'clip',
                video: EditorVideo.file('/clip.mp4'),
                duration: const Duration(seconds: 2),
                recordedAt: DateTime.utc(2026, 11, 13),
                targetAspectRatio: models.AspectRatio.square,
                originalAspectRatio: 9 / 16,
                thumbnailPath: '/clip.jpg',
              ),
            ),
          ),
        );

        expect(
          tester.widget<ClipThumbnailImage>(find.byType(ClipThumbnailImage)),
          isA<ClipThumbnailImage>().having((t) => t.path, 'path', '/clip.jpg'),
        );
      });

      testWidgets("shows a draft's cover, as its chat card will", (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            _entry(
              isDraft: true,
              draftBlurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
            ),
          ),
        );

        expect(
          tester.widget<BlurhashDisplay>(find.byType(BlurhashDisplay)).blurhash,
          equals('LEHV6nWB2yk8pyo0adR*.7kCMdnj'),
        );
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
      });

      testWidgets(
        "puts the draft badge in the bottom start corner of a draft's "
        'cover, as the field did',
        (tester) async {
          await tester.pumpWidget(
            _host(
              _entry(
                phase: OutgoingVideoDmPhase.uploading,
                uploadProgress: 0.42,
                isDraft: true,
                draftBlurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
              ),
            ),
          );

          final cover = tester.getRect(find.byType(BlurhashDisplay));
          final badge = tester.getRect(find.byType(DmDraftBadge));
          expect(badge.left, cover.left + DmDraftBadge.inset);
          expect(badge.bottom, cover.bottom - DmDraftBadge.inset);
        },
      );

      testWidgets('shows no draft badge on a video', (tester) async {
        await tester.pumpWidget(_host(_entry()));

        expect(find.byType(DmDraftBadge), findsNothing);
      });

      testWidgets('shows no card for a draft without a cover', (tester) async {
        await tester.pumpWidget(_host(_entry(isDraft: true)));

        expect(find.byType(BlurhashDisplay), findsNothing);
        expect(find.byType(DivineCircularProgressIndicator), findsNothing);
      });
    });

    group('overlay', () {
      Finder warning() => find.byWidgetPredicate(
        (w) => w is DivineIcon && w.icon == DivineIconName.warningCircle,
      );

      testWidgets('failed shows the warning icon instead of the ring', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.failed,
              failure: OutgoingVideoDmFailure.failed,
            ),
          ),
        );

        expect(warning(), findsOneWidget);
        expect(find.byType(DivineCircularProgressIndicator), findsNothing);
      });

      testWidgets('an in-flight video shows no warning icon', (tester) async {
        await tester.pumpWidget(_host(_entry()));

        expect(warning(), findsNothing);
      });

      testWidgets('sent renders without the overlay', (tester) async {
        await tester.pumpWidget(
          _host(_entry(phase: OutgoingVideoDmPhase.sent)),
        );

        expect(warning(), findsNothing);
        expect(find.byType(DivineCircularProgressIndicator), findsNothing);
        expect(find.byType(Text), findsNothing);
      });
    });

    group('large text', () {
      Widget scaled(OutgoingVideoDm entry) => Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: _host(entry),
        ),
      );

      testWidgets('an unverified clip with Send anyway and Remove does not '
          'overflow', (
        tester,
      ) async {
        await tester.pumpWidget(
          scaled(
            _entry(
              phase: OutgoingVideoDmPhase.failed,
              failure: OutgoingVideoDmFailure.clipNotVerified,
            ),
          ),
        );

        expect(tester.takeException(), isNull);
      });

      testWidgets('a retryable failure at 2x does not overflow', (
        tester,
      ) async {
        await tester.pumpWidget(
          scaled(
            _entry(
              phase: OutgoingVideoDmPhase.failed,
              failure: OutgoingVideoDmFailure.failed,
            ),
          ),
        );

        expect(tester.takeException(), isNull);
      });

      testWidgets('uploading does not overflow', (tester) async {
        await tester.pumpWidget(
          scaled(
            _entry(
              phase: OutgoingVideoDmPhase.uploading,
              uploadProgress: 0.42,
            ),
          ),
        );

        expect(tester.takeException(), isNull);
      });
    });

    group('failed', () {
      testWidgets('a retryable failure offers Retry and Remove', (
        tester,
      ) async {
        var retried = 0;
        var removed = 0;
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.failed,
              failure: OutgoingVideoDmFailure.failed,
            ),
            onRetry: () => retried++,
            onRemove: () => removed++,
          ),
        );

        expect(find.text(l10n.dmVideoSendFailed), findsOneWidget);
        expect(find.byType(DivineCircularProgressIndicator), findsNothing);

        await tester.tap(find.text(l10n.commonRetry));
        expect(retried, equals(1));
        expect(removed, equals(0));

        await tester.tap(find.text(l10n.dmPendingVideoRemove));
        await tester.pumpAndSettle();
        expect(removed, equals(1));
      });

      testWidgets('Retry and Remove meet the 48dp minimum tap target', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.failed,
              failure: OutgoingVideoDmFailure.failed,
            ),
          ),
        );

        for (final label in [l10n.commonRetry, l10n.dmPendingVideoRemove]) {
          final size = tester.getSize(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(DivineButton),
            ),
          );
          expect(size.width, greaterThanOrEqualTo(kMinInteractiveDimension));
          expect(size.height, greaterThanOrEqualTo(kMinInteractiveDimension));
        }
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantics.dispose();
      });

      testWidgets('too large offers Remove only, with the size limit', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.failed,
              failure: OutgoingVideoDmFailure.tooLarge,
            ),
          ),
        );

        expect(
          find.text(l10n.dmVideoTooLarge('$videoDmMaxMegabytes')),
          findsOneWidget,
        );
        expect(find.text(l10n.commonRetry), findsNothing);
        expect(find.text(l10n.dmPendingVideoRemove), findsOneWidget);
      });

      testWidgets('an unverified clip warns and offers Send anyway and '
          'Remove', (tester) async {
        var sentAnyway = 0;
        var removed = 0;
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.failed,
              failure: OutgoingVideoDmFailure.clipNotVerified,
            ),
            onSendAnyway: () => sentAnyway++,
            onRemove: () => removed++,
          ),
        );

        expect(find.text(l10n.dmClipNotVerifiedWarning), findsOneWidget);
        expect(find.text(l10n.commonRetry), findsNothing);

        await tester.tap(find.text(l10n.dmClipSendAnyway));
        expect(sentAnyway, equals(1));
        expect(removed, equals(0));

        await tester.tap(find.text(l10n.dmPendingVideoRemove));
        await tester.pumpAndSettle();
        expect(removed, equals(1));
      });

      for (final (failure, notice, action) in [
        (
          OutgoingVideoDmFailure.failed,
          l10n.dmVideoSendFailed,
          l10n.commonRetry,
        ),
        (
          OutgoingVideoDmFailure.clipNotVerified,
          l10n.dmClipNotVerifiedWarning,
          l10n.dmClipSendAnyway,
        ),
      ]) {
        testWidgets('a ${failure.name} send sits on the sent green, with a '
            'white notice and $action as a tertiary button', (tester) async {
          await tester.pumpWidget(
            _host(_entry(phase: OutgoingVideoDmPhase.failed, failure: failure)),
          );

          final card = tester.widget<Container>(
            find
                .ancestor(
                  of: find.text(notice),
                  matching: find.byWidgetPredicate(
                    (w) => w is Container && w.decoration is BoxDecoration,
                  ),
                )
                .first,
          );
          expect(
            (card.decoration! as BoxDecoration).color,
            VineTheme.primaryBubble,
          );
          expect(
            tester.widget<Text>(find.text(notice)).style!.color,
            VineTheme.whiteText,
          );
          expect(
            tester
                .widget<DivineButton>(
                  find.ancestor(
                    of: find.text(action),
                    matching: find.byType(DivineButton),
                  ),
                )
                .type,
            DivineButtonType.tertiary,
          );
        });
      }

      testWidgets('a retryable failure does not offer Send anyway', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.failed,
              failure: OutgoingVideoDmFailure.failed,
            ),
          ),
        );

        expect(find.text(l10n.dmClipSendAnyway), findsNothing);
      });
    });

    group('stopping', () {
      final unverified = _entry(
        phase: OutgoingVideoDmPhase.failed,
        failure: OutgoingVideoDmFailure.clipNotVerified,
        stalledAt: DateTime.utc(2026, 11, 13),
      );

      double heightOf(WidgetTester tester, Finder finder) =>
          tester.getSize(finder).height;

      testWidgets('opens the reason and the choices in when a send stops', (
        tester,
      ) async {
        await tester.pumpWidget(_host(_entry()));
        final onItsWay = heightOf(tester, find.byType(PendingVideoBubble));

        await tester.pumpWidget(_host(unverified));
        await tester.pump(const Duration(milliseconds: 100));
        final opening = heightOf(tester, find.byType(PendingVideoBubble));

        await tester.pumpAndSettle();
        final open = heightOf(tester, find.byType(PendingVideoBubble));
        expect(opening, greaterThan(onItsWay));
        expect(opening, lessThan(open));
        expect(find.text(l10n.dmClipSendAnyway), findsOneWidget);
        expect(find.text(l10n.dmClipNotVerifiedWarning), findsOneWidget);
      });

      testWidgets('folds them away when the send goes on', (tester) async {
        var sentAnyway = 0;
        await tester.pumpWidget(_host(unverified));
        final open = heightOf(tester, find.byType(PendingVideoBubble));

        // Uploading, so the ring stands still and the thread can settle.
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.uploading,
              uploadProgress: 0.5,
            ),
            onSendAnyway: () => sentAnyway++,
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          heightOf(tester, find.byType(PendingVideoBubble)),
          inExclusiveRange(0, open),
        );
        // On their way out, the choices take no taps.
        await tester.tap(find.text(l10n.dmClipSendAnyway), warnIfMissed: false);
        expect(sentAnyway, equals(0));

        await tester.pumpAndSettle();
        expect(find.text(l10n.dmClipSendAnyway), findsNothing);
      });

      testWidgets('stacks the choices, each as wide as the card', (
        tester,
      ) async {
        await tester.pumpWidget(_host(unverified));

        Rect buttonOf(String label) => tester.getRect(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(DivineButton),
          ),
        );
        final sendAnyway = buttonOf(l10n.dmClipSendAnyway);
        final remove = buttonOf(l10n.dmPendingVideoRemove);
        final card = tester.getRect(
          find
              .byWidgetPredicate(
                (widget) =>
                    widget is SizedBox &&
                    widget.width == encryptedVideoCardWidth,
              )
              .first,
        );

        expect(sendAnyway.bottom, lessThan(remove.top));
        for (final button in [sendAnyway, remove]) {
          expect(button.left, moreOrLessEquals(card.left));
          expect(button.right, moreOrLessEquals(card.right));
        }
      });

      testWidgets('shows them at once when motion is reduced', (tester) async {
        await tester.pumpWidget(_host(_entry(), reduceMotion: true));

        await tester.pumpWidget(_host(unverified, reduceMotion: true));
        await tester.pump();
        final shown = heightOf(tester, find.byType(PendingVideoBubble));
        await tester.pumpAndSettle();

        expect(heightOf(tester, find.byType(PendingVideoBubble)), shown);
        expect(find.text(l10n.dmClipSendAnyway), findsOneWidget);
      });
    });

    group('removing', () {
      final failed = _entry(
        phase: OutgoingVideoDmPhase.failed,
        failure: OutgoingVideoDmFailure.failed,
      );

      testWidgets('shrinks away before it is removed', (tester) async {
        var removed = 0;
        await tester.pumpWidget(_host(failed, onRemove: () => removed++));
        final before = tester.getSize(find.byType(PendingVideoBubble));

        await tester.tap(find.text(l10n.dmPendingVideoRemove));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 130));

        expect(removed, equals(0));
        expect(
          tester.getSize(find.byType(PendingVideoBubble)).height,
          lessThan(before.height),
        );

        await tester.pumpAndSettle();
        expect(removed, equals(1));
      });

      testWidgets('ignores taps while it shrinks away', (tester) async {
        var retried = 0;
        var removed = 0;
        await tester.pumpWidget(
          _host(failed, onRetry: () => retried++, onRemove: () => removed++),
        );

        await tester.tap(find.text(l10n.dmPendingVideoRemove));
        await tester.pump();
        await tester.tap(
          find.text(l10n.commonRetry),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();

        expect(retried, equals(0));
        expect(removed, equals(1));
      });

      testWidgets('is removed at once under reduced motion', (tester) async {
        var removed = 0;
        await tester.pumpWidget(
          _host(failed, onRemove: () => removed++, reduceMotion: true),
        );

        await tester.tap(find.text(l10n.dmPendingVideoRemove));

        expect(removed, equals(1));
      });

      testWidgets('is still removed when taken away as it shrinks', (
        tester,
      ) async {
        var removed = 0;
        await tester.pumpWidget(_host(failed, onRemove: () => removed++));

        await tester.tap(find.text(l10n.dmPendingVideoRemove));
        await tester.pump();
        await tester.pumpWidget(const SizedBox.shrink());

        expect(removed, equals(1));
      });
    });

    group('semantics', () {
      testWidgets('uploading merges into one label with the percent', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.uploading,
              uploadProgress: 0.42,
            ),
          ),
        );

        expect(
          find.bySemanticsLabel(l10n.dmPendingVideoSemantics('42%')),
          findsOneWidget,
        );
        handle.dispose();
      });

      testWidgets('a non-uploading phase is labelled by its status line', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(_entry(phase: OutgoingVideoDmPhase.encrypting)),
        );

        expect(
          find.bySemanticsLabel(l10n.dmPendingVideoPreparing),
          findsOneWidget,
        );
        handle.dispose();
      });

      Finder bySemanticsLabelContaining(String text) =>
          find.bySemanticsLabel(RegExp(RegExp.escape(text)));

      testWidgets('a draft upload announces the draft and its progress', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.uploading,
              uploadProgress: 0.42,
              isDraft: true,
            ),
          ),
        );
        expect(bySemanticsLabelContaining(l10n.dmSharedDraft), findsOneWidget);
        expect(
          bySemanticsLabelContaining(l10n.dmPendingVideoUploading('42%')),
          findsOneWidget,
        );
        expect(
          bySemanticsLabelContaining(l10n.dmPendingVideoSemantics('42%')),
          findsNothing,
        );
        handle.dispose();
      });

      testWidgets('a draft with a cover reads its progress, with no line '
          'under the ring', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.uploading,
              uploadProgress: 0.42,
              isDraft: true,
              draftBlurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
            ),
          ),
        );

        expect(find.text(l10n.dmPendingVideoUploading('42%')), findsNothing);
        expect(bySemanticsLabelContaining(l10n.dmSharedDraft), findsOneWidget);
        expect(
          bySemanticsLabelContaining(l10n.dmPendingVideoUploading('42%')),
          findsOneWidget,
        );
        handle.dispose();
      });

      testWidgets("a draft's badge adds nothing to what is read", (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.uploading,
              uploadProgress: 0.42,
              isDraft: true,
              draftBlurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
            ),
          ),
        );

        expect(
          tester.getSemantics(find.byType(DmDraftBadge)).label,
          [l10n.dmSharedDraft, l10n.dmPendingVideoUploading('42%')].join('\n'),
        );
        handle.dispose();
      });

      testWidgets("a draft upload shows the draft's title and no line saying "
          'it is a draft', (tester) async {
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.uploading,
              uploadProgress: 0.42,
              isDraft: true,
              draftTitle: ' Beach cut ',
            ),
          ),
        );

        expect(find.text(l10n.dmSharedDraft), findsNothing);
        expect(find.text('Beach cut'), findsOneWidget);
      });

      for (final (failure, reason) in [
        (OutgoingVideoDmFailure.failed, l10n.dmVideoSendFailed),
        (OutgoingVideoDmFailure.connectionLost, l10n.dmVideoSendConnectionLost),
        (OutgoingVideoDmFailure.serverError, l10n.dmVideoSendServerError),
        (
          OutgoingVideoDmFailure.tooLarge,
          l10n.dmVideoTooLarge('$videoDmMaxMegabytes'),
        ),
      ]) {
        testWidgets('a ${failure.name} video is labelled as failed, with why', (
          tester,
        ) async {
          final handle = tester.ensureSemantics();
          await tester.pumpWidget(
            _host(_entry(phase: OutgoingVideoDmPhase.failed, failure: failure)),
          );

          // Without the reason, a screen reader cannot tell why Retry is
          // missing once the snackbar is gone.
          expect(
            bySemanticsLabelContaining(l10n.dmPendingVideoFailedSemantics),
            findsOneWidget,
          );
          expect(bySemanticsLabelContaining(reason), findsOneWidget);
          handle.dispose();
        });
      }

      for (final (failure, text) in [
        (
          OutgoingVideoDmFailure.connectionLost,
          l10n.dmDraftSendConnectionLost,
        ),
        (OutgoingVideoDmFailure.serverError, l10n.dmDraftSendServerError),
      ]) {
        testWidgets('a draft failed by ${failure.name} says so, with Retry', (
          tester,
        ) async {
          await tester.pumpWidget(
            _host(
              _entry(
                phase: OutgoingVideoDmPhase.failed,
                failure: failure,
                isDraft: true,
              ),
            ),
          );

          expect(find.text(text), findsOneWidget);
          expect(find.text(l10n.libraryDraftShareFailed), findsNothing);
          expect(find.text(l10n.commonRetry), findsOneWidget);
        });
      }

      testWidgets('an unverified clip is labelled as not sent yet, with why', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            _entry(
              phase: OutgoingVideoDmPhase.failed,
              failure: OutgoingVideoDmFailure.clipNotVerified,
            ),
          ),
        );

        expect(
          bySemanticsLabelContaining(l10n.dmPendingClipNotVerifiedSemantics),
          findsOneWidget,
        );
        expect(
          bySemanticsLabelContaining(l10n.dmClipNotVerifiedWarning),
          findsOneWidget,
        );
        expect(
          bySemanticsLabelContaining(l10n.dmPendingVideoFailedSemantics),
          findsNothing,
        );
        handle.dispose();
      });
    });
    group('once its message is built', () {
      tearDown(
        () => PaintingBinding.instance.imageCache
          ..clear()
          ..clearLiveImages(),
      );

      testWidgets("decodes the frame of its message's card ahead of it", (
        tester,
      ) async {
        const path = '/kept/message.preview.jpg';
        await tester.pumpWidget(_host(_entry(sentFramePath: path)));

        final context = tester.element(find.byType(PendingVideoBubble));
        final key = await encryptedVideoFrameImage(
          context,
          path,
        ).obtainKey(createLocalImageConfiguration(context));

        expect(
          PaintingBinding.instance.imageCache.statusForKey(key).untracked,
          isFalse,
        );
      });
    });
  });
}
