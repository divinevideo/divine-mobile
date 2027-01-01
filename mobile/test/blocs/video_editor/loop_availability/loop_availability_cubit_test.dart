import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loop_alignment_repository/loop_alignment_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/loop_availability/loop_availability_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/loop_unavailable_reason.dart';

import '../../../helpers/video_editor/loop_repair.dart';

LoopRepairInput _input({
  String revision = 'one',
  Duration end = const Duration(seconds: 2),
}) => LoopRepairInput(
  clips: [
    LoopClipInput(
      clipId: 'clip',
      path: '/documents/clip.mp4',
      sourceStart: Duration.zero,
      sourceEnd: end,
      speed: 1,
      width: 180,
      height: 320,
    ),
  ],
  revision: revision,
);

void main() {
  group(LoopAvailabilityCubit, () {
    late MockLoopAlignmentRepository repository;

    setUpAll(() => registerFallbackValue(_input()));

    setUp(() {
      repository = MockLoopAlignmentRepository();
      when(() => repository.cancel(any())).thenAnswer((_) async {});
    });

    LoopAvailabilityCubit buildCubit() {
      final cubit = LoopAvailabilityCubit(repository: repository);
      addTearDown(cubit.close);
      return cubit;
    }

    void answer(Future<LoopRepairOutlook> Function() outlook) => when(
      () => repository.outlook(any(), taskId: any(named: 'taskId')),
    ).thenAnswer((_) => outlook());

    void verifyLooks(int count) => verify(
      () => repository.outlook(any(), taskId: any(named: 'taskId')),
    ).called(count);

    group('check', () {
      for (final (outlook, reason) in const [
        (LoopRepairOutlook.possible, null),
        (LoopRepairOutlook.noMatch, LoopUnavailableReason.noMatch),
        (LoopRepairOutlook.alreadySmooth, LoopUnavailableReason.alreadySmooth),
        (LoopRepairOutlook.unsupported, LoopUnavailableReason.unsupported),
      ]) {
        test(
          'answers ${reason?.name ?? 'nothing'} for ${outlook.name}',
          () async {
            answer(() async => outlook);
            final cubit = buildCubit();

            expect(await cubit.check(_input()), equals(reason));
            expect(cubit.state.unavailableReason, equals(reason));
            expect(cubit.state.isChecking, isFalse);
          },
        );
      }

      test('looks once for an edit that leaves the clips alone', () async {
        answer(() async => LoopRepairOutlook.noMatch);
        final cubit = buildCubit();

        await cubit.check(_input());
        final reason = await cubit.check(_input(revision: 'new sticker'));

        expect(reason, equals(LoopUnavailableReason.noMatch));
        verifyLooks(1);
      });

      test('shares a running look', () async {
        final gate = Completer<LoopRepairOutlook>();
        answer(() => gate.future);
        final cubit = buildCubit();

        final first = cubit.check(_input());
        final second = cubit.check(_input());
        expect(cubit.state.isChecking, isTrue);
        gate.complete(LoopRepairOutlook.noMatch);

        expect(await first, equals(LoopUnavailableReason.noMatch));
        expect(await second, equals(LoopUnavailableReason.noMatch));
        verifyLooks(1);
      });

      test('a look at other clips replaces the running one', () async {
        final gates = [
          Completer<LoopRepairOutlook>(),
          Completer<LoopRepairOutlook>(),
        ];
        var looks = 0;
        answer(() => gates[looks++].future);
        final cubit = buildCubit();

        final old = cubit.check(_input());
        final oldTask = cubit.state.taskId!;
        final current = cubit.check(_input(end: const Duration(seconds: 1)));
        gates[1].complete(LoopRepairOutlook.possible);
        await current;
        gates[0].complete(LoopRepairOutlook.noMatch);

        expect(await old, isNull);
        expect(cubit.state.outlook, equals(LoopRepairOutlook.possible));
        verify(() => repository.cancel(oldTask)).called(1);
      });

      test('keeps the tool on offer when the video cannot be read', () async {
        answer(() async => throw StateError('no decoder'));
        final cubit = buildCubit();

        expect(await cubit.check(_input()), isNull);
        expect(cubit.state.unavailableReason, isNull);
        expect(cubit.state.isChecking, isFalse);

        answer(() async => LoopRepairOutlook.noMatch);
        expect(
          await cubit.check(_input()),
          equals(LoopUnavailableReason.noMatch),
        );
      });

      test('gives up on a look that never ends', () {
        fakeAsync((clock) {
          answer(() => Completer<LoopRepairOutlook>().future);
          final cubit = LoopAvailabilityCubit(repository: repository);
          var isDone = false;
          unawaited(cubit.check(_input()).then((_) => isDone = true));
          final taskId = cubit.state.taskId!;

          clock.elapse(VideoEditorConstants.loopOutlookTimeout);

          expect(isDone, isTrue);
          expect(cubit.state.isChecking, isFalse);
          verify(() => repository.cancel(taskId)).called(1);
          unawaited(cubit.close());
          clock.flushMicrotasks();
        });
      });
    });

    group('repairEnded', () {
      test('replaces what the quick look found', () async {
        answer(() async => LoopRepairOutlook.possible);
        final cubit = buildCubit();
        await cubit.check(_input());

        cubit.repairEnded(_input(), LoopRepairOutlook.noMatch);

        expect(
          await cubit.check(_input()),
          equals(LoopUnavailableReason.noMatch),
        );
        verifyLooks(1);
      });
    });

    group('clipsChanged', () {
      test('forgets the outlook', () async {
        answer(() async => LoopRepairOutlook.noMatch);
        final cubit = buildCubit();
        await cubit.check(_input());
        expect(cubit.state.unavailableReason, isNotNull);

        cubit.clipsChanged();

        expect(cubit.state, equals(const LoopAvailabilityState()));
      });

      test('drops a running look', () async {
        final gate = Completer<LoopRepairOutlook>();
        answer(() => gate.future);
        final cubit = buildCubit();
        final running = cubit.check(_input());

        cubit.clipsChanged();
        gate.complete(LoopRepairOutlook.noMatch);

        expect(await running, isNull);
        expect(cubit.state, equals(const LoopAvailabilityState()));
      });
    });

    group('close', () {
      test('cancels a running look and ignores its answer', () async {
        final gate = Completer<LoopRepairOutlook>();
        answer(() => gate.future);
        final cubit = LoopAvailabilityCubit(repository: repository);
        final running = cubit.check(_input());
        final taskId = cubit.state.taskId!;

        await cubit.close();
        gate.complete(LoopRepairOutlook.noMatch);

        expect(await running, isNull);
        verify(() => repository.cancel(taskId)).called(1);
      });
    });
  });
}
