import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/chat/public_room_notice_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group(PublicRoomNoticeCubit, () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    PublicRoomNoticeCubit build({required bool isTest}) {
      final cubit = PublicRoomNoticeCubit(
        sharedPreferences: prefs,
        isTest: isTest,
      );
      addTearDown(cubit.close);
      return cubit;
    }

    group('dismiss', () {
      for (final isTest in [true, false]) {
        test('is remembered the next time (isTest: $isTest)', () async {
          final cubit = build(isTest: isTest);
          expect(cubit.state, isFalse);

          await cubit.dismiss();

          expect(cubit.state, isTrue);
          expect(build(isTest: isTest).state, isTrue);
        });

        test('leaves the other notice showing (isTest: $isTest)', () async {
          await build(isTest: isTest).dismiss();

          expect(build(isTest: !isTest).state, isFalse);
        });
      }
    });
  });
}
