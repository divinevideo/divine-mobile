// ABOUTME: Tests that the cubit remembers each account the viewer followed or
// ABOUTME: unfollowed on this device, and stops listening once it is closed

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/local_follow_edits/local_follow_edits_cubit.dart';

import '../../helpers/test_pubkeys.dart';

class _MockFollowRepository extends Mock implements FollowRepository {}

void main() {
  group(LocalFollowEditsCubit, () {
    final creator = testPubkeyFromSeed(2);
    final someoneElse = testPubkeyFromSeed(3);

    late _MockFollowRepository followRepository;
    late StreamController<String> edits;

    setUp(() {
      followRepository = _MockFollowRepository();
      edits = StreamController<String>.broadcast(sync: true);
      addTearDown(edits.close);
      when(
        () => followRepository.localFollowEditStream,
      ).thenAnswer((_) => edits.stream);
    });

    LocalFollowEditsCubit createCubit() =>
        LocalFollowEditsCubit(followRepository: followRepository);

    group('an edit made on this device', () {
      test('is known as soon as the repository names it', () async {
        final cubit = createCubit();
        addTearDown(cubit.close);

        edits.add(creator);

        // Before anything else runs: the list shows the edit right after.
        expect(cubit.state, equals({creator}));
      });

      blocTest<LocalFollowEditsCubit, Set<String>>(
        'keeps every account edited, once each',
        build: createCubit,
        act: (_) {
          edits
            ..add(creator)
            ..add(someoneElse)
            ..add(creator);
        },
        expect: () => [
          {creator},
          {creator, someoneElse},
        ],
      );
    });

    group('close', () {
      test('stops listening to the repository', () async {
        final cubit = createCubit();
        expect(edits.hasListener, isTrue);

        await cubit.close();

        expect(edits.hasListener, isFalse);
      });
    });
  });
}
