// ABOUTME: Tests the append the publish flow is handed: it waits for the
// ABOUTME: account's lists, then adds the episode through the list service.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/services/curated_list_service.dart';

import '../helpers/test_pubkeys.dart';

class _MockCuratedListService extends Mock implements CuratedListService {}

class _ListsState extends CuratedListsState {
  _ListsState(this.currentService, {this.buildGate});

  final CuratedListService? currentService;
  final Completer<void>? buildGate;

  @override
  CuratedListService? get service => currentService;

  @override
  Future<List<CuratedList>> build() async {
    await buildGate?.future;
    return const [];
  }
}

void main() {
  final creator = testPubkeyFromSeed(1);
  final seriesId = '$creator:9c1d4e2a-series';
  final episode = '34236:$creator:episode-d-tag';

  late _MockCuratedListService service;

  setUp(() {
    service = _MockCuratedListService();
    when(
      () => service.appendToSeries(any(), any()),
    ).thenAnswer((_) async => const SeriesAppendFailed());
  });

  ProviderContainer containerWith(_ListsState lists) {
    final container = ProviderContainer(
      overrides: [curatedListsStateProvider.overrideWith(() => lists)],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('appendSeriesEpisodeProvider', () {
    test('adds the episode through the signed-in list service', () async {
      final container = containerWith(_ListsState(service));

      await container.read(appendSeriesEpisodeProvider)(seriesId, episode);

      verify(() => service.appendToSeries(seriesId, episode)).called(1);
    });

    test('waits for the lists to load before appending', () async {
      final gate = Completer<void>();
      final container = containerWith(_ListsState(service, buildGate: gate));

      final appending = container.read(appendSeriesEpisodeProvider)(
        seriesId,
        episode,
      );
      await pumpEventQueue();

      verifyNever(() => service.appendToSeries(any(), any()));

      gate.complete();
      await appending;

      verify(() => service.appendToSeries(seriesId, episode)).called(1);
    });

    test('completes without a list service to append through', () async {
      final container = containerWith(_ListsState(null));

      await expectLater(
        container.read(appendSeriesEpisodeProvider)(seriesId, episode),
        completes,
      );
    });
  });
}
