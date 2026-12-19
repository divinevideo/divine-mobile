// ABOUTME: Tests for the cubit that follows the video on the desktop stage
// ABOUTME: and the tab its panel shows

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';

import '../../helpers/test_pubkeys.dart';

class _MockVideoInteractionsBloc extends Mock
    implements VideoInteractionsBloc {}

VideoEvent _video(String id) => VideoEvent(
  id: id * 64,
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1757385263,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
);

void main() {
  group(DesktopStageCubit, () {
    late DesktopStageItem first;
    late DesktopStageItem second;

    setUp(() {
      first = DesktopStageItem(
        video: _video('1'),
        interactions: _MockVideoInteractionsBloc(),
      );
      second = DesktopStageItem(
        video: _video('2'),
        interactions: _MockVideoInteractionsBloc(),
      );
    });

    test('starts on About with no video', () {
      final cubit = DesktopStageCubit();
      addTearDown(cubit.close);

      expect(cubit.state, equals(const DesktopStageState()));
      expect(cubit.state.tab, equals(DesktopStageTab.about));
      expect(cubit.state.item, isNull);
    });

    group('showTab', () {
      blocTest<DesktopStageCubit, DesktopStageState>(
        'shows the tab it is given',
        build: DesktopStageCubit.new,
        act: (cubit) => cubit.showTab(DesktopStageTab.comments),
        expect: () => [
          const DesktopStageState(tab: DesktopStageTab.comments),
        ],
      );

      blocTest<DesktopStageCubit, DesktopStageState>(
        'emits nothing for the tab already showing',
        build: DesktopStageCubit.new,
        act: (cubit) => cubit.showTab(DesktopStageTab.about),
        expect: () => const <DesktopStageState>[],
      );

      blocTest<DesktopStageCubit, DesktopStageState>(
        'keeps the video on the stage',
        build: DesktopStageCubit.new,
        act: (cubit) => cubit
          ..itemActivated(first)
          ..showTab(DesktopStageTab.comments),
        expect: () => [
          DesktopStageState(item: first),
          DesktopStageState(tab: DesktopStageTab.comments, item: first),
        ],
      );
    });

    group('itemActivated', () {
      blocTest<DesktopStageCubit, DesktopStageState>(
        'puts the video on the stage and keeps the tab',
        build: DesktopStageCubit.new,
        act: (cubit) => cubit
          ..showTab(DesktopStageTab.comments)
          ..itemActivated(first),
        expect: () => [
          const DesktopStageState(tab: DesktopStageTab.comments),
          DesktopStageState(tab: DesktopStageTab.comments, item: first),
        ],
      );

      blocTest<DesktopStageCubit, DesktopStageState>(
        'replaces the video before it',
        build: DesktopStageCubit.new,
        act: (cubit) => cubit
          ..itemActivated(first)
          ..itemActivated(second),
        expect: () => [
          DesktopStageState(item: first),
          DesktopStageState(item: second),
        ],
      );

      blocTest<DesktopStageCubit, DesktopStageState>(
        'emits once for the same item reported twice',
        build: DesktopStageCubit.new,
        act: (cubit) => cubit
          ..itemActivated(first)
          ..itemActivated(first),
        expect: () => [DesktopStageState(item: first)],
      );

      test('shows newer data for the video on the stage, on the same '
          'stay', () {
        final cubit = DesktopStageCubit();
        addTearDown(cubit.close);
        final enriched = _video('1');
        final newer = first.withVideo(enriched);

        cubit
          ..itemActivated(first)
          ..itemActivated(newer);

        expect(cubit.state.item, same(newer));
        expect(cubit.state.item!.video, same(enriched));
        expect(cubit.state.item!.interactions, same(first.interactions));
        expect(newer.isSameStayAs(first), isTrue);
        expect(second.isSameStayAs(first), isFalse);
      });
    });

    group('itemDeactivated', () {
      blocTest<DesktopStageCubit, DesktopStageState>(
        'takes the video off the stage',
        build: DesktopStageCubit.new,
        act: (cubit) => cubit
          ..itemActivated(first)
          ..itemDeactivated(first),
        expect: () => [
          DesktopStageState(item: first),
          const DesktopStageState(),
        ],
      );

      blocTest<DesktopStageCubit, DesktopStageState>(
        'takes the video off when asked with other data of the same stay',
        build: DesktopStageCubit.new,
        act: (cubit) => cubit
          ..itemActivated(first)
          ..itemDeactivated(first.withVideo(_video('1'))),
        expect: () => [
          DesktopStageState(item: first),
          const DesktopStageState(),
        ],
      );

      blocTest<DesktopStageCubit, DesktopStageState>(
        'ignores a video another one already replaced',
        build: DesktopStageCubit.new,
        act: (cubit) => cubit
          ..itemActivated(first)
          ..itemActivated(second)
          ..itemDeactivated(first),
        expect: () => [
          DesktopStageState(item: first),
          DesktopStageState(item: second),
        ],
      );
    });

    test('ignores calls after it is closed', () async {
      final cubit = DesktopStageCubit();
      await cubit.close();

      expect(
        () => cubit
          ..showTab(DesktopStageTab.comments)
          ..itemActivated(first)
          ..itemDeactivated(first),
        returnsNormally,
      );
      expect(cubit.state, equals(const DesktopStageState()));
    });
  });
}
