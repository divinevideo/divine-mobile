import 'package:account_state/account_state.dart';
import 'package:test/test.dart';

void main() {
  group(AccountStateException, () {
    test('is not retryable unless the thrower says so', () {
      expect(const AccountStateException('refused').retryable, isFalse);
      expect(
        const AccountStateException('offline', retryable: true).retryable,
        isTrue,
      );
    });

    test('names itself and its message', () {
      expect(
        const AccountStateException('refused').toString(),
        equals('AccountStateException: refused'),
      );
    });
  });
}
