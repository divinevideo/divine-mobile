import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/private_videos/private_videos_cubit.dart';
import 'package:openvine/repositories/private_videos_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockRepository extends Mock implements PrivateVideosRepository {}

PrivateVideo _entry(String id) => PrivateVideo(
  video: VideoEvent(
    id: id,
    pubkey: testPubkeyFromSeed(1),
    createdAt: 1798000000,
    content: '',
    timestamp: DateTime(2026, 12, 29),
  ),
  hiddenAt: DateTime(2026, 12, 29),
);

void main() {
  group(PrivateVideosCubit, () {
    const unavailable = PrivateVideoException(PrivateVideoFailure.unavailable);
    late _MockRepository repository;
    late StreamController<void> changes;
    late PrivateVideosCubit cubit;

    List<String> shownIds() => [
      for (final entry in cubit.state.videos) entry.video.id,
    ];

    void answer(List<String> ids) => when(
      () => repository.fetchAll(
        allowUserInteraction: any(named: 'allowUserInteraction'),
      ),
    ).thenAnswer((_) async => [for (final id in ids) _entry(id)]);

    void fail() => when(
      () => repository.fetchAll(
        allowUserInteraction: any(named: 'allowUserInteraction'),
      ),
    ).thenThrow(unavailable);

    setUp(() {
      repository = _MockRepository();
      changes = StreamController<void>.broadcast();
      when(() => repository.changes).thenAnswer((_) => changes.stream);
      cubit = PrivateVideosCubit(repository: repository);
    });

    tearDown(() async {
      await cubit.close();
      await changes.close();
    });

    group('load', () {
      test('reads the hidden videos', () async {
        answer(['a', 'b']);
        await cubit.load();
        expect(shownIds(), equals(['a', 'b']));
      });

      test('leaves a signer app alone when it is told to', () async {
        answer(['a']);
        await cubit.load(allowUserInteraction: false);
        verify(
          () => repository.fetchAll(allowUserInteraction: false),
        ).called(1);
      });

      test('keeps the videos on screen when reading again fails', () async {
        answer(['a']);
        await cubit.load();
        fail();
        await cubit.load();
        expect(shownIds(), equals(['a']));
      });

      test('drops an answer a newer read overtook', () async {
        final slow = Completer<List<PrivateVideo>>();
        when(
          () => repository.fetchAll(
            allowUserInteraction: any(named: 'allowUserInteraction'),
          ),
        ).thenAnswer((_) => slow.future);
        final first = cubit.load();
        answer(['new']);
        await cubit.load();
        slow.complete([_entry('old')]);
        await first;
        expect(shownIds(), equals(['new']));
      });
    });

    group('changes', () {
      test('read the list again once it was opened', () async {
        answer(['a']);
        await cubit.load();
        answer(['b', 'a']);
        changes.add(null);
        await pumpEventQueue();
        expect(shownIds(), equals(['b', 'a']));
      });

      test('read nothing before the list was opened', () async {
        changes.add(null);
        await pumpEventQueue();
        verifyNever(
          () => repository.fetchAll(
            allowUserInteraction: any(named: 'allowUserInteraction'),
          ),
        );
      });
    });
  });
}
