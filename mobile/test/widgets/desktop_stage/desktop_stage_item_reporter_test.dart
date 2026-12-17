// ABOUTME: Tests that the feed's current item reports itself to the desktop
// ABOUTME: stage with its own blocs, and withdraws when it stops being current

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_item_reporter.dart';

import '../../helpers/test_pubkeys.dart';

class _MockVideoInteractionsBloc extends Mock
    implements VideoInteractionsBloc {}

class _MockVideoLoopsCubit extends Mock implements VideoLoopsCubit {}

VideoEvent _video(String id) => VideoEvent(
  id: id * 64,
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1757385263,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
);

void main() {
  group(DesktopStageItemReporter, () {
    late DesktopStageCubit stage;
    late _MockVideoInteractionsBloc interactions;
    late _MockVideoLoopsCubit loops;

    setUp(() {
      stage = DesktopStageCubit();
      interactions = _MockVideoInteractionsBloc();
      loops = _MockVideoLoopsCubit();
      when(
        () => interactions.stream,
      ).thenAnswer((_) => const Stream<VideoInteractionsState>.empty());
      when(
        () => loops.stream,
      ).thenAnswer((_) => const Stream<VideoLoopsState>.empty());
    });

    tearDown(() => stage.close());

    Widget item({
      required VideoEvent video,
      required bool isActive,
      bool onStage = true,
      bool withLoops = true,
    }) {
      Widget child = BlocProvider<VideoInteractionsBloc>.value(
        value: interactions,
        child: DesktopStageItemReporter(
          video: video,
          isActive: isActive,
          child: const SizedBox(),
        ),
      );
      if (withLoops) {
        child = BlocProvider<VideoLoopsCubit>.value(value: loops, child: child);
      }
      return onStage
          ? BlocProvider<DesktopStageCubit>.value(value: stage, child: child)
          : child;
    }

    testWidgets('puts the current item on the stage with its blocs', (
      tester,
    ) async {
      final video = _video('1');

      await tester.pumpWidget(item(video: video, isActive: true));
      await tester.pump();

      final reported = stage.state.item;
      expect(reported, isNotNull);
      expect(reported!.video, same(video));
      expect(reported.interactions, same(interactions));
      expect(reported.loopCounts, same(loops));
    });

    testWidgets('reports no loop counts where the item keeps none', (
      tester,
    ) async {
      await tester.pumpWidget(
        item(video: _video('1'), isActive: true, withLoops: false),
      );
      await tester.pump();

      expect(stage.state.item, isNotNull);
      expect(stage.state.item!.loopCounts, isNull);
    });

    testWidgets('leaves the stage alone while it is not current', (
      tester,
    ) async {
      await tester.pumpWidget(item(video: _video('1'), isActive: false));
      await tester.pump();

      expect(stage.state.item, isNull);
    });

    testWidgets('reports itself when it becomes current', (tester) async {
      final video = _video('1');
      await tester.pumpWidget(item(video: video, isActive: false));
      await tester.pump();
      expect(stage.state.item, isNull);

      await tester.pumpWidget(item(video: video, isActive: true));
      await tester.pump();

      expect(stage.state.item?.video, same(video));
    });

    testWidgets('withdraws when it stops being current', (tester) async {
      final video = _video('1');
      await tester.pumpWidget(item(video: video, isActive: true));
      await tester.pump();
      expect(stage.state.item, isNotNull);

      await tester.pumpWidget(item(video: video, isActive: false));
      await tester.pump();

      expect(stage.state.item, isNull);
    });

    testWidgets('withdraws when it is disposed', (tester) async {
      await tester.pumpWidget(item(video: _video('1'), isActive: true));
      await tester.pump();
      expect(stage.state.item, isNotNull);

      await tester.pumpWidget(
        BlocProvider<DesktopStageCubit>.value(
          value: stage,
          child: const SizedBox(),
        ),
      );
      await tester.pump();

      expect(stage.state.item, isNull);
    });

    testWidgets('reports the new video when its video changes', (
      tester,
    ) async {
      final next = _video('2');
      await tester.pumpWidget(item(video: _video('1'), isActive: true));
      await tester.pump();
      final first = stage.state.item;
      expect(first, isNotNull);

      await tester.pumpWidget(item(video: next, isActive: true));
      await tester.pump();

      expect(stage.state.item, isNot(same(first)));
      expect(stage.state.item?.video, same(next));
    });

    testWidgets('does nothing in a feed that is not on a stage', (
      tester,
    ) async {
      await tester.pumpWidget(
        item(video: _video('1'), isActive: true, onStage: false),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(stage.state.item, isNull);
    });
  });
}
