// ABOUTME: Tests the people a crew sticker lists: everyone it names, in its
// ABOUTME: order, less whoever the content policy hides from the viewer.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/crew_sticker_people/crew_sticker_people_cubit.dart';

import '../../helpers/test_pubkeys.dart';

void main() {
  group(CrewStickerPeopleCubit, () {
    final anna = testPubkeyFromSeed(1);
    final tom = testPubkeyFromSeed(2);
    final lia = testPubkeyFromSeed(3);

    test('lists everyone it names, in its order, but whoever is hidden', () {
      final cubit = CrewStickerPeopleCubit(
        pubkeys: [lia, tom, anna],
        isHidden: (pubkey) => pubkey == tom,
      );
      addTearDown(cubit.close);

      expect(cubit.state, equals([lia, anna]));
    });
  });
}
