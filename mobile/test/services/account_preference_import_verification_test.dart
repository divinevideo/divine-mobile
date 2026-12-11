// ABOUTME: The one-time import of older device settings leaves the 18+
// ABOUTME: confirmation to the account, and still brings over the rest.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/services/account_preference_store.dart';

import '../helpers/account_status_viewer.dart';

const String _pubkey = AccountStatusViewer.pubkey;

Future<http.Response> _confirmed(http.Request _) async =>
    notProtectedMinorResponse();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the import of older device settings', () {
    final snapshotKey = AccountPreferenceStore.legacyImportStorageKey(_pubkey);

    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      for (final serviceFirst in [false, true]) {
        for (final (name, preferences) in [
          (
            'first import',
            {
              'current_user_pubkey_hex': _pubkey,
              'adult_content_verified': true,
              'app_locale': 'fr',
            },
          ),
          (
            'saved import',
            {
              'current_user_pubkey_hex': _pubkey,
              snapshotKey: jsonEncode({
                'version': 1,
                'values': {
                  'adult_content_verified': true,
                  'app_locale': 'fr',
                },
                'categorySource': null,
              }),
            },
          ),
        ]) {
          final order = serviceFirst ? 'service' : 'settings';
          test(
            'leaves 18+ confirmation to the account: $name, '
            '${platform.name}, $order first',
            () async {
              final viewer = await openAccountStatusViewer(
                platform: platform,
                keycast: _confirmed,
                synced: const {},
                preferences: preferences,
              );
              if (serviceFirst) {
                expect(viewer.age.isAdultContentVerified, isFalse);
              }
              await viewer.loadAccountSettings();
              expect(viewer.age, isNotNull);
              await viewer.settle();

              final account = viewer.container.read(
                accountPreferenceSyncProvider,
              )!;
              // The rest of the import still runs.
              expect(account.value('app_locale'), 'fr');
              expect(account.contains('adult_content_verified'), isFalse);
              expect(
                viewer.container.read(protectedMinorClearanceProvider),
                isTrue,
              );
              expect(viewer.age.isAdultContentVerified, isFalse);
              expect(viewer.preferences.containsKey(snapshotKey), isFalse);
            },
          );
        }
      }
    }

    test(
      'finishes when it has nothing else to bring over',
      () async {
        final viewer = await openAccountStatusViewer(
          platform: TargetPlatform.iOS,
          keycast: _confirmed,
          synced: const {},
          preferences: {
            snapshotKey: jsonEncode({
              'version': 1,
              'values': {'adult_content_verified': true},
              'categorySource': null,
            }),
          },
        );
        await viewer.loadAccountSettings();

        final account = viewer.container.read(accountPreferenceSyncProvider)!;
        expect(account.contains('adult_content_verified'), isFalse);
        expect(viewer.preferences.containsKey(snapshotKey), isFalse);
        expect(
          viewer.container
              .read(accountPreferenceStoreProvider)
              .hasLoadedPreferences,
          isTrue,
        );
      },
    );
  });
}
