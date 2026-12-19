// ABOUTME: Tests for the desktop stage: the feed beside its panel, the
// ABOUTME: previous and next buttons, and the panel's tabs

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/comments/comments_panel_scope.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_panel.dart';
import 'package:openvine/widgets/video_feed_item/feed_stage_frame.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

const _window = Size(1440, 900);

VideoEvent _video() => VideoEvent(
  id: '1' * 64,
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1757385263,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(DesktopStage, () {
    Future<void> pumpStage(
      WidgetTester tester, {
      VoidCallback? onPrevious,
      VoidCallback? onNext,
      ThemeData? theme,
      Widget feed = const Center(child: Text('feed')),
    }) async {
      tester.view.physicalSize = _window;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testMaterialApp(
          theme: theme,
          home: Scaffold(
            body: DesktopStage(
              feed: feed,
              topBar: const SizedBox(height: 72, child: Text('top bar')),
              onPreviousVideo: onPrevious,
              onNextVideo: onNext,
            ),
          ),
        ),
      );
    }

    bool isSelected(WidgetTester tester, String identifier) => tester
        .getSemantics(find.bySemanticsIdentifier(identifier))
        .flagsCollection
        .isSelected
        .toBoolOrNull()!;

    group('renders', () {
      testWidgets("the feed beside a panel of the design's width", (
        tester,
      ) async {
        await pumpStage(tester);

        expect(find.text('feed'), findsOneWidget);
        expect(find.text('top bar'), findsOneWidget);
        expect(
          tester.getSize(find.byType(DesktopStagePanel)).width,
          equals(DesktopLayoutMetrics.panelWidth),
        );
        expect(
          tester.getSize(find.byKey(const ValueKey('desktop-stage'))).width,
          equals(_window.width - DesktopLayoutMetrics.panelWidth),
        );
        expect(
          tester.getTopLeft(find.byType(DesktopStagePanel)).dx,
          equals(_window.width - DesktopLayoutMetrics.panelWidth),
        );
      });

      testWidgets('the About, Comments and Creator tabs, About selected', (
        tester,
      ) async {
        await pumpStage(tester);

        double leftOf(String label) => tester.getTopLeft(find.text(label)).dx;
        expect(
          leftOf(l10n.videoActionAboutLabel),
          lessThan(leftOf(l10n.metadataCommentsLabel)),
        );
        expect(
          leftOf(l10n.metadataCommentsLabel),
          lessThan(leftOf(l10n.metadataCreatorLabel)),
        );
        expect(isSelected(tester, 'desktop_stage_tab_about'), isTrue);
        expect(isSelected(tester, 'desktop_stage_tab_comments'), isFalse);
        expect(isSelected(tester, 'desktop_stage_tab_creator'), isFalse);
      });

      testWidgets('no previous and next buttons while the feed has no '
          'videos to move between', (tester) async {
        await pumpStage(tester);

        expect(
          find.bySemanticsLabel(l10n.menuBarPreviousVideo),
          findsNothing,
        );
        expect(find.bySemanticsLabel(l10n.menuBarNextVideo), findsNothing);
      });

      testWidgets('compact previous and next buttons, previous on top', (
        tester,
      ) async {
        await pumpStage(tester, onPrevious: () {}, onNext: () {});

        final buttons = tester
            .widgetList<DivineIconButton>(find.byType(DivineIconButton))
            .toList();
        expect(buttons.map((b) => b.icon), [
          DivineIconName.caretUp,
          DivineIconName.caretDown,
        ]);
        expect(
          buttons.map((b) => b.size),
          everyElement(DivineIconButtonSize.compact),
        );
        final previous = tester.getRect(
          find.bySemanticsIdentifier('desktop_stage_previous'),
        );
        final next = tester.getRect(
          find.bySemanticsIdentifier('desktop_stage_next'),
        );
        expect(previous.size, equals(const Size.square(40)));
        expect(next.top - previous.bottom, equals(12));
        // 32 px in from the stage's trailing edge, as in the design.
        expect(
          previous.right,
          equals(_window.width - DesktopLayoutMetrics.panelWidth - 32),
        );
      });

      testWidgets("a video's actions, at their widest, clear of the previous "
          'and next buttons', (tester) async {
        await pumpStage(
          tester,
          onPrevious: () {},
          onNext: () {},
          // A square video: as wide as the stage lets any video be.
          feed: FeedStageActions(
            style: const FeedStageStyle(),
            video: VideoEvent(
              id: '6' * 64,
              pubkey: testPubkeyFromSeed(6),
              createdAt: 1757385263,
              content: '',
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                1757385263 * 1000,
              ),
              dimensions: '1080x1080',
            ),
            builder: (_, _) =>
                const SizedBox.expand(key: ValueKey('actions-layer')),
          ),
        );

        final stage = tester.getRect(
          find.byKey(const ValueKey('desktop-stage')),
        );
        final actions = tester.getRect(
          find.byKey(const ValueKey('actions-layer')),
        );
        final pager = tester.getRect(
          find.bySemanticsIdentifier('desktop_stage_next'),
        );
        expect(pager.left, greaterThan(actions.right));
        // The same room at the leading edge keeps the video centered.
        expect(actions.left - stage.left, equals(stage.right - actions.right));
      });

      testWidgets('the panel on the app surface in the light appearance', (
        tester,
      ) async {
        await pumpStage(tester, theme: VineTheme.lightTheme);

        final panel = tester.widget<Material>(
          find.descendant(
            of: find.byType(DesktopStagePanel),
            matching: find.byType(Material),
          ),
        );
        expect(panel.color, equals(VineTheme.lightColors.surface));
      });
    });

    group('interactions', () {
      testWidgets('the buttons call back for the previous and next video', (
        tester,
      ) async {
        final calls = <String>[];
        await pumpStage(
          tester,
          onPrevious: () => calls.add('previous'),
          onNext: () => calls.add('next'),
        );

        await tester.tap(find.bySemanticsIdentifier('desktop_stage_next'));
        await tester.tap(find.bySemanticsIdentifier('desktop_stage_previous'));

        expect(calls, equals(['next', 'previous']));
      });

      testWidgets('clicking a tab selects it', (tester) async {
        await pumpStage(tester);

        await tester.tap(find.text(l10n.metadataCommentsLabel));
        await tester.pump();
        expect(isSelected(tester, 'desktop_stage_tab_comments'), isTrue);
        expect(isSelected(tester, 'desktop_stage_tab_about'), isFalse);

        await tester.tap(find.text(l10n.metadataCreatorLabel));
        await tester.pump();
        expect(isSelected(tester, 'desktop_stage_tab_creator'), isTrue);
        expect(isSelected(tester, 'desktop_stage_tab_comments'), isFalse);

        await tester.tap(find.text(l10n.videoActionAboutLabel));
        await tester.pump();
        expect(isSelected(tester, 'desktop_stage_tab_about'), isTrue);
      });

      testWidgets('a tab is named for screen readers and answers the '
          'keyboard', (tester) async {
        await pumpStage(tester);
        expect(
          tester
              .getSemantics(
                find.bySemanticsIdentifier('desktop_stage_tab_comments'),
              )
              .label,
          equals(l10n.metadataCommentsLabel),
        );

        Focus.of(
          tester.element(find.text(l10n.metadataCommentsLabel)),
        ).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();

        expect(isSelected(tester, 'desktop_stage_tab_comments'), isTrue);
      });

      testWidgets('comments opened on the stage show in the Comments tab', (
        tester,
      ) async {
        await pumpStage(tester);
        final feedContext = tester.element(find.text('feed'));
        final panel = CommentsPanelScope.maybeOf(feedContext);
        expect(panel, isNotNull);

        unawaited(panel!.open(CommentsPanelRequest(video: _video())));
        await tester.pump();

        expect(isSelected(tester, 'desktop_stage_tab_comments'), isTrue);
        expect(
          feedContext.read<DesktopStageCubit>().state.tab,
          equals(DesktopStageTab.comments),
        );
      });
    });
  });
}
