// ABOUTME: Tests for CreateSeriesCubit: creating a series, a failed try and
// ABOUTME: the retry after it, and taps while one is on its way.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/features/series_discovery/cubit/create_series_cubit.dart';
import 'package:openvine/models/video_series_selection.dart';

import '../../../helpers/test_pubkeys.dart';

void main() {
  group(CreateSeriesCubit, () {
    const request = NewVideoSeries(
      name: 'Night markets',
      description: 'Six nights',
    );
    final created = ExistingVideoSeries(
      '30005:${testPubkeyFromSeed(1)}:night-markets',
      name: 'Night markets',
    );
    late List<NewVideoSeries> requests;
    late List<ExistingVideoSeries?> answers;

    setUp(() {
      requests = [];
      answers = [];
    });

    Future<ExistingVideoSeries?> createSeries(NewVideoSeries request) async {
      requests.add(request);
      return answers.removeAt(0);
    }

    test('starts editing, with no series', () {
      final cubit = CreateSeriesCubit(createSeries: createSeries);
      addTearDown(cubit.close);

      expect(cubit.state, const CreateSeriesState());
    });

    group('create', () {
      blocTest<CreateSeriesCubit, CreateSeriesState>(
        'creates the series the form names',
        setUp: () => answers.add(created),
        build: () => CreateSeriesCubit(createSeries: createSeries),
        act: (cubit) => cubit.create(request),
        expect: () => [
          const CreateSeriesState(status: CreateSeriesStatus.creating),
          CreateSeriesState(
            status: CreateSeriesStatus.created,
            series: created,
          ),
        ],
        verify: (_) => expect(requests, [request]),
      );

      blocTest<CreateSeriesCubit, CreateSeriesState>(
        'says it failed, and creates it on the next try',
        setUp: () => answers.addAll([null, created]),
        build: () => CreateSeriesCubit(createSeries: createSeries),
        act: (cubit) async {
          await cubit.create(request);
          await cubit.create(request);
        },
        expect: () => [
          const CreateSeriesState(status: CreateSeriesStatus.creating),
          const CreateSeriesState(status: CreateSeriesStatus.failed),
          const CreateSeriesState(status: CreateSeriesStatus.creating),
          CreateSeriesState(
            status: CreateSeriesStatus.created,
            series: created,
          ),
        ],
      );

      test('sends one series however often the check is tapped', () async {
        final answer = Completer<ExistingVideoSeries?>();
        var calls = 0;
        final cubit = CreateSeriesCubit(
          createSeries: (_) {
            calls++;
            return answer.future;
          },
        );
        addTearDown(cubit.close);

        final first = cubit.create(request);
        await cubit.create(request);
        answer.complete(created);
        await first;
        await cubit.create(request);

        expect(calls, 1);
        expect(cubit.state.series, created);
      });

      test('drops the answer that arrives after the sheet closed', () async {
        final answer = Completer<ExistingVideoSeries?>();
        final cubit = CreateSeriesCubit(createSeries: (_) => answer.future);

        final creating = cubit.create(request);
        await cubit.close();
        answer.complete(created);

        await expectLater(creating, completes);
        expect(cubit.state.status, CreateSeriesStatus.creating);
      });
    });

    group('episodesAdding', () {
      blocTest<CreateSeriesCubit, CreateSeriesState>(
        'follows the episodes being added to the created series',
        build: () => CreateSeriesCubit(createSeries: (_) async => created),
        act: (cubit) async {
          await cubit.create(request);
          cubit
            ..episodesAdding(adding: true)
            ..episodesAdding(adding: false);
        },
        expect: () => [
          const CreateSeriesState(status: CreateSeriesStatus.creating),
          CreateSeriesState(
            status: CreateSeriesStatus.created,
            series: created,
          ),
          CreateSeriesState(
            status: CreateSeriesStatus.created,
            series: created,
            addingEpisodes: true,
          ),
          CreateSeriesState(
            status: CreateSeriesStatus.created,
            series: created,
          ),
        ],
      );

      test('ignores episodes that settle after the sheet closed', () async {
        // The sheet's content outlives the cubit while the sheet animates
        // away, and an add can settle then.
        final cubit = CreateSeriesCubit(createSeries: (_) async => created);
        await cubit.create(request);
        await cubit.close();

        expect(() => cubit.episodesAdding(adding: false), returnsNormally);
      });

      blocTest<CreateSeriesCubit, CreateSeriesState>(
        'ignores episodes before the series exists',
        build: () => CreateSeriesCubit(createSeries: (_) async => created),
        act: (cubit) => cubit.episodesAdding(adding: true),
        expect: () => <CreateSeriesState>[],
      );
    });

    group('episodesAdded', () {
      blocTest<CreateSeriesCubit, CreateSeriesState>(
        'marks the created series as holding episodes, and keeps it',
        build: () => CreateSeriesCubit(createSeries: (_) async => created),
        act: (cubit) async {
          await cubit.create(request);
          cubit
            ..episodesAdding(adding: true)
            ..episodesAdded()
            ..episodesAdding(adding: false)
            ..episodesAdded();
        },
        skip: 2,
        expect: () => [
          CreateSeriesState(
            status: CreateSeriesStatus.created,
            series: created,
            addingEpisodes: true,
          ),
          CreateSeriesState(
            status: CreateSeriesStatus.created,
            series: created,
            addingEpisodes: true,
            hasEpisodes: true,
          ),
          CreateSeriesState(
            status: CreateSeriesStatus.created,
            series: created,
            hasEpisodes: true,
          ),
        ],
      );

      blocTest<CreateSeriesCubit, CreateSeriesState>(
        'ignores episodes before the series exists',
        build: () => CreateSeriesCubit(createSeries: (_) async => created),
        act: (cubit) => cubit.episodesAdded(),
        expect: () => <CreateSeriesState>[],
      );
    });
  });
}
