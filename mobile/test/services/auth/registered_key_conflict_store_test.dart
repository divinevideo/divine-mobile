// ABOUTME: Tests session and identity boundaries for registered-key recovery context
// ABOUTME: Prevents stale Keycast conflicts from affecting another signed-in key

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/services/auth/registered_key_conflict_store.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/committed_list_account.dart';

class _MockAuthService extends Mock implements AuthService {}

void main() {
  group(RegisteredKeyConflictStore, () {
    const firstPubkey =
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
    const secondPubkey =
        'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';

    late _MockAuthService authService;
    late RegisteredKeyConflictStore store;

    setUp(() async {
      authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(firstPubkey);
      when(() => authService.isAuthenticated).thenReturn(true);
      SharedPreferences.setMockInitialValues({});
      await stubCommittedListAccount(
        auth: authService,
        preferences: await SharedPreferences.getInstance(),
      );
      store = RegisteredKeyConflictStore(authService);
    });

    tearDown(() async {
      await store.dispose();
    });

    test('records a conflict only for the active key', () {
      store.record(
        expectedPubkeyHex: secondPubkey,
        expectedActivation: authService.committedAccountActivationReceipt,
        email: 'late@example.com',
      );
      expect(store.current, isNull);

      store.record(
        expectedPubkeyHex: firstPubkey,
        expectedActivation: authService.committedAccountActivationReceipt,
        email: 'existing@example.com',
      );

      expect(store.current?.pubkeyHex, firstPubkey);
      expect(store.current?.email, 'existing@example.com');
    });

    test('clears recovery context when authentication ends', () async {
      store.record(
        expectedPubkeyHex: firstPubkey,
        expectedActivation: authService.committedAccountActivationReceipt,
        email: 'existing@example.com',
      );
      final cleared = store.stream.firstWhere((value) => value == null);

      store.syncAuthState(AuthState.unauthenticated);

      await expectLater(cleared, completion(isNull));
      expect(store.current, isNull);
    });

    test('clears recovery context when the active key changes', () async {
      store.record(
        expectedPubkeyHex: firstPubkey,
        expectedActivation: authService.committedAccountActivationReceipt,
        email: 'existing@example.com',
      );
      when(() => authService.currentPublicKeyHex).thenReturn(secondPubkey);
      final cleared = store.stream.firstWhere((value) => value == null);

      store.syncAuthState(AuthState.authenticated);

      await expectLater(cleared, completion(isNull));
      expect(store.current, isNull);
    });

    test('does not retain a conflict across a same-key activation', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      when(() => authService.isAuthenticated).thenReturn(true);
      final firstActivation = await stubCommittedListAccount(
        auth: authService,
        preferences: preferences,
      );
      store.record(
        expectedPubkeyHex: firstPubkey,
        expectedActivation: firstActivation,
        email: 'existing@example.com',
      );
      expect(store.current?.pubkeyHex, firstPubkey);

      when(() => authService.isAuthenticated).thenReturn(false);
      expect(firstActivation.isCurrent, isFalse);
      when(() => authService.isAuthenticated).thenReturn(true);
      final nextActivation = await stubCommittedListAccount(
        auth: authService,
        preferences: preferences,
        replaceLiveAccount: true,
      );
      expect(nextActivation.isCurrent, isTrue);
      expect(identical(firstActivation, nextActivation), isFalse);
      // No read-side provider or auth-state subscription has existed.
      expect(store.current, isNull);
    });

    test('keeps recovery context while auth re-checks the same key', () {
      store.record(
        expectedPubkeyHex: firstPubkey,
        expectedActivation: authService.committedAccountActivationReceipt,
        email: 'existing@example.com',
      );

      store.syncAuthState(AuthState.checking);
      store.syncAuthState(AuthState.authenticating);

      expect(store.current?.email, 'existing@example.com');
    });
  });
}
