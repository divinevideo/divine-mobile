// ABOUTME: Tests that the feed's current item reports itself to the desktop
// ABOUTME: stage with its own blocs, and withdraws when it stops being current

import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_item_reporter.dart';

import '../../helpers/test_pubkeys.dart';

class _MockVideoInteractionsBloc extends Mock
    implements VideoInteractionsBloc {}

class _MockVideoLoopsCubit extends Mock implements VideoLoopsCubit {}

class _MockBookmarksRepository extends Mock implements BookmarksRepository {}

_MockBookmarksRepository _emptyBookmarks() {
  final repository = _MockBookmarksRepository();
  when(() => repository.hasUnreadablePrivateItems).thenReturn(false);
  when(
    () => repository.isVideoBookmarkedGlobally(
      any(),
      addressableId: any(named: 'addressableId'),
    ),
  ).thenReturn(false);
  when(
    repository.watchGlobalBookmarks,
  ).thenAnswer((_) => const Stream.empty());
  return repository;
}

/// The bookmarks repository in use, which an account switch replaces.
final _bookmarks = StateProvider<BookmarksRepository>(
  (ref) => _emptyBookmarks(),
);

VideoEvent _video(String id, {String? title}) => VideoEvent(
  id: id * 64,
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1757385263,
  content: '',
  title: title,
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
      if (onStage) {
        child = BlocProvider<DesktopStageCubit>.value(
          value: stage,
          child: child,
        );
      }
      return ProviderScope(
        overrides: [
          bookmarksRepositoryProvider.overrideWith(
            (ref) => ref.watch(_bookmarks),
          ),
        ],
        child: child,
      );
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

      await tester.pumpWidget(const SizedBox());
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

    testWidgets('hands the stage what the feed fills in for the video it '
        'shows, without starting over', (tester) async {
      await tester.pumpWidget(item(video: _video('1'), isActive: true));
      await tester.pump();
      final first = stage.state.item!;
      expect(first.video.title, isNull);
      final enriched = _video('1', title: 'Filled in');

      await tester.pumpWidget(item(video: enriched, isActive: true));
      await tester.pump();

      final current = stage.state.item!;
      expect(current.video, same(enriched));
      expect(current.video.title, equals('Filled in'));
      expect(current.isSameStayAs(first), isTrue);
      expect(current.interactions, same(first.interactions));
      expect(current.saves, same(first.saves));
      expect(current.saves!.isClosed, isFalse);
    });

    testWidgets('withdraws after newer data as it does without', (
      tester,
    ) async {
      await tester.pumpWidget(item(video: _video('1'), isActive: true));
      await tester.pump();
      final enriched = _video('1', title: 'Filled in');
      await tester.pumpWidget(item(video: enriched, isActive: true));
      await tester.pump();
      final saves = stage.state.item!.saves!;

      await tester.pumpWidget(item(video: enriched, isActive: false));
      await tester.runAsync(pumpEventQueue);
      await tester.pump();

      expect(stage.state.item, isNull);
      expect(saves.isClosed, isTrue);
    });

    testWidgets('keeps the saved state of the video while it is on the '
        'stage', (tester) async {
      final video = _video('1');
      await tester.pumpWidget(item(video: video, isActive: true));
      await tester.pump();
      final saves = stage.state.item?.saves;
      expect(saves, isNotNull);
      expect(saves!.isClosed, isFalse);

      await tester.pumpWidget(item(video: video, isActive: false));
      // Closing cancels a subscription, which takes the real event loop.
      await tester.runAsync(pumpEventQueue);
      await tester.pump();

      expect(saves.isClosed, isTrue);
    });

    testWidgets('saves through the new repository after an account switch', (
      tester,
    ) async {
      await tester.pumpWidget(item(video: _video('1'), isActive: true));
      await tester.pump();
      final before = stage.state.item?.saves;
      expect(before, isNotNull);

      ProviderScope.containerOf(
        tester.element(find.byType(DesktopStageItemReporter)),
      ).read(_bookmarks.notifier).state = _emptyBookmarks();
      await tester.pump();
      await tester.runAsync(pumpEventQueue);
      await tester.pump();

      expect(stage.state.item?.saves, isNotNull);
      expect(stage.state.item?.saves, isNot(same(before)));
      expect(before!.isClosed, isTrue);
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
