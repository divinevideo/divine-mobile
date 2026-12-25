// ABOUTME: A viewer whose age verification and content preferences come from
// ABOUTME: the account's synced settings, as they do on Apple platforms.

import 'package:account_state_repository/account_state_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class SyncedViewer {
  SyncedViewer._(this._account, this.age, this.filters);

  final AccountStateRepository _account;
  final AgeVerificationService age;
  final ContentFilterService filters;

  /// Applies [values] as settings that arrived from the website.
  Future<void> receive(Map<String, Object?> values) async {
    await _account.setValues(values);
    await pumpEventQueue();
  }
}

/// Builds the real services over an empty synced account and disposes them
/// when the test ends. Inside `testWidgets`, call it through
/// `tester.runAsync`.
Future<SyncedViewer> createSyncedViewer({
  required String pubkey,
  bool protectedMinor = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final account = AccountStateRepository(
    nostrClient: _MockNostrClient(),
    sharedPreferences: preferences,
    pubkey: pubkey,
    signer: () => LocalNostrSigner('1'.padLeft(64, '0')),
    namespace: 'divine/preferences/v1',
  );
  final store = AccountPreferenceStore(preferences);
  await store.bind(account);
  final age = AgeVerificationService(
    hasProtectedMinorClearance: () => true,
    preferences: preferences,
    accountPreferences: store,
    currentPubkeyHex: () => pubkey,
    isProtectedMinor: () => protectedMinor,
  );
  final filters = ContentFilterService(
    ageVerificationService: age,
    accountPreferences: store,
  );
  addTearDown(() async {
    filters.dispose();
    age.dispose();
    store.dispose();
    await account.close();
  });
  await age.initialize();
  await filters.initialize();
  return SyncedViewer._(account, age, filters);
}
