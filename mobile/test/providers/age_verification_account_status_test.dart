// ABOUTME: When a synced 18+ confirmation is honored, given what is known about
// ABOUTME: the account, and what refreshes when that answer arrives or changes.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:openvine/blocs/content_filters/content_filters_cubit.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/utils/open_vine_image_cache.dart';

import '../helpers/account_status_viewer.dart';

const String _pubkey = AccountStatusViewer.pubkey;
const _otherPubkey =
    '2222222222222222222222222222222222222222222222222222222222222222';

Future<http.Response> _unavailable(http.Request _) async =>
    http.Response('unavailable', 503);

Future<http.Response> _throws(http.Request _) async =>
    throw http.ClientException('offline');

Future<http.Response> _neverAnswers(http.Request _) =>
    Completer<http.Response>().future;

Future<http.Response> _minor(http.Request _) async => protectedMinorResponse();

Future<http.Response> _notMinor(http.Request _) async =>
    notProtectedMinorResponse();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group('synced verification on ${platform.name}', () {
      Future<void> expectVerified(
        AccountStatusViewer viewer, {
        required bool verified,
      }) async {
        await viewer.loadAccountSettings();
        // Starting the service asks Keycast; let that answer land.
        viewer.startAgeVerification();
        await viewer.settle();
        // The settings did load, so an unverified result is the gate's.
        expect(
          viewer.container
              .read(accountPreferenceStoreProvider)
              .read('adult_content_verified'),
          isTrue,
        );
        expect(viewer.age.isAdultContentVerified, verified);
        expect(
          viewer.nudity,
          verified
              ? ContentFilterPreference.show
              : ContentFilterPreference.hide,
        );
      }

      test('is honored once Keycast confirms the account', () async {
        final viewer = await openAccountStatusViewer(
          platform: platform,
          keycast: _notMinor,
        );
        await expectVerified(viewer, verified: true);
      });

      test('is not honored for a protected minor', () async {
        final viewer = await openAccountStatusViewer(
          platform: platform,
          keycast: _minor,
        );
        await expectVerified(viewer, verified: false);
        expect(viewer.age.isProtectedMinor, isTrue);
      });

      for (final (name, keycast, token) in [
        ('returns 503', _unavailable, 'token'),
        ('cannot be reached', _throws, 'token'),
        ('has not answered', _neverAnswers, 'token'),
        ('has no token to check', _minor, null),
      ]) {
        test('waits when Keycast $name', () async {
          final viewer = await openAccountStatusViewer(
            platform: platform,
            keycast: keycast,
            token: token,
          );
          await expectVerified(viewer, verified: false);
          // Unknown is not the same as a known protected minor.
          expect(viewer.age.isProtectedMinor, isFalse);
        });

        for (final lastKnownMinor in [false, true]) {
          test('follows a last known answer of '
              '${lastKnownMinor ? 'minor' : 'not a minor'} when Keycast '
              '$name', () async {
            final viewer = await openAccountStatusViewer(
              platform: platform,
              keycast: keycast,
              token: token,
              preferences: {'protected_minor_sticky_$_pubkey': lastKnownMinor},
            );
            await expectVerified(viewer, verified: !lastKnownMinor);
            expect(viewer.age.isProtectedMinor, lastKnownMinor);
          });
        }
      }

      for (final source in [
        AuthenticationSource.importedKeys,
        AuthenticationSource.automatic,
        AuthenticationSource.bunker,
        AuthenticationSource.amber,
        AuthenticationSource.nip07,
      ]) {
        test('is honored for a ${source.name} account', () async {
          final viewer = await openAccountStatusViewer(
            platform: platform,
            keycast: _unavailable,
            token: null,
            source: source,
          );
          await expectVerified(viewer, verified: true);
        });
      }

      test('waits for an imported key that was a Divine login here', () async {
        final viewer = await openAccountStatusViewer(
          platform: platform,
          keycast: _unavailable,
          token: null,
          source: AuthenticationSource.importedKeys,
          preferences: {'protected_minor_keycast_account_$_pubkey': true},
        );
        await expectVerified(viewer, verified: false);
      });

      test('is not honored before the sign-in type is known', () async {
        final viewer = await openAccountStatusViewer(
          platform: platform,
          keycast: _unavailable,
          token: null,
          source: AuthenticationSource.none,
        );
        await expectVerified(viewer, verified: false);
      });

      test('does not carry over to the next account', () async {
        final viewer = await openAccountStatusViewer(
          platform: platform,
          keycast: _notMinor,
        );
        await expectVerified(viewer, verified: true);

        // The next account signs in while the first account's settings are
        // still the ones loaded.
        await viewer.switchTo(_otherPubkey);

        expect(
          viewer.container.read(accountPreferenceStoreProvider).boundPubkey,
          _pubkey,
        );
        expect(viewer.age.isAdultContentVerified, isFalse);
        expect(viewer.nudity, ContentFilterPreference.hide);
      });
    });

    group('a late answer on ${platform.name}', () {
      for (final settingsFirst in [false, true]) {
        final order = settingsFirst
            ? 'after the account settings'
            : 'before the account settings';

        test('that confirms the account restores access $order', () async {
          final answer = Completer<http.Response>();
          final viewer = await openAccountStatusViewer(
            platform: platform,
            keycast: (_) => answer.future,
          );
          if (settingsFirst) {
            await viewer.loadAccountSettings();
          }
          expect(viewer.age.isAdultContentVerified, isFalse);
          viewer.countRefreshes();
          await viewer.settle();
          viewer
            ..filterRefreshes = 0
            ..verificationRefreshes = 0;

          answer.complete(notProtectedMinorResponse());
          await viewer.settle();
          if (!settingsFirst) await viewer.loadAccountSettings();

          expect(viewer.filterRefreshes, greaterThan(0));
          expect(viewer.verificationRefreshes, greaterThan(0));
          expect(viewer.age.isAdultContentVerified, isTrue);
          expect(viewer.nudity, ContentFilterPreference.show);
        });
      }

      test('that finds a protected minor locks and clears media', () async {
        final answer = Completer<http.Response>();
        final viewer = await openAccountStatusViewer(
          platform: platform,
          keycast: (_) => answer.future,
          preferences: {'protected_minor_sticky_$_pubkey': false},
        );
        await viewer.loadAccountSettings();
        expect(viewer.age.isAdultContentVerified, isTrue);
        expect(viewer.nudity, ContentFilterPreference.show);
        viewer.countRefreshes();
        await viewer.settle();
        viewer
          ..filterRefreshes = 0
          ..verificationRefreshes = 0
          ..mediaClears = 0;

        answer.complete(protectedMinorResponse());
        await viewer.settle();

        expect(viewer.filterRefreshes, greaterThan(0));
        expect(viewer.verificationRefreshes, greaterThan(0));
        expect(viewer.mediaClears, greaterThan(0));
        expect(viewer.age.isAdultContentVerified, isFalse);
        expect(viewer.nudity, ContentFilterPreference.hide);
      });

      test('clears media before any filters are in use', () async {
        final answer = Completer<http.Response>();
        final cacheCleared = Completer<void>();
        var clearRequested = false;
        final viewer = await openAccountStatusViewer(
          platform: platform,
          keycast: (_) => answer.future,
          preferences: {'protected_minor_sticky_$_pubkey': false},
          clearImageCache: () {
            clearRequested = true;
            return cacheCleared.future;
          },
        );
        await viewer.loadAccountSettings();
        expect(viewer.age.isAdultContentVerified, isTrue);

        answer.complete(protectedMinorResponse());
        await viewer.settle();

        expect(viewer.container.exists(contentFilterServiceProvider), isFalse);
        expect(clearRequested, isTrue);
        expect(
          viewer.container.read(adultMediaAccessRevocationVersionProvider),
          0,
        );

        cacheCleared.complete();
        await viewer.settle();
        expect(
          viewer.container.read(adultMediaAccessRevocationVersionProvider),
          greaterThan(0),
        );
      });

      test('reaches services that nothing is watching', () async {
        final answer = Completer<http.Response>();
        final viewer = await openAccountStatusViewer(
          platform: platform,
          keycast: (_) => answer.future,
          preferences: {'protected_minor_sticky_$_pubkey': false},
        );
        await viewer.loadAccountSettings();
        expect(viewer.nudity, ContentFilterPreference.show);
        var filterChanges = 0;
        viewer.filters.addListener(() => filterChanges++);

        answer.complete(protectedMinorResponse());
        await viewer.settle();

        expect(filterChanges, greaterThan(0));
        expect(
          viewer.container.read(adultMediaAccessRevocationVersionProvider),
          greaterThan(0),
        );
      });
    });
  }

  group('a changed answer', () {
    test('refreshes the creator rules even when never verified', () async {
      final answer = Completer<http.Response>();
      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.android,
        keycast: (_) => answer.future,
        synced: const {},
      );
      await viewer.loadAccountSettings();
      expect(
        viewer.filters.getCreatorSelfLabelPreference(
          ContentLabel.alcohol,
          isOwner: true,
        ),
        ContentFilterPreference.warn,
      );
      viewer.countRefreshes();
      await viewer.settle();
      viewer.filterRefreshes = 0;

      answer.complete(protectedMinorResponse());
      await viewer.settle();

      expect(viewer.filterRefreshes, greaterThan(0));
      expect(
        viewer.filters.getCreatorSelfLabelPreference(
          ContentLabel.alcohol,
          isOwner: true,
        ),
        ContentFilterPreference.hide,
      );
    });

    test('follows a later check in both directions', () async {
      var minor = false;
      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.iOS,
        keycast: (_) async =>
            minor ? protectedMinorResponse() : notProtectedMinorResponse(),
      );
      await viewer.loadAccountSettings();
      viewer.countRefreshes();
      await viewer.settle();
      expect(viewer.nudity, ContentFilterPreference.show);
      viewer.filterRefreshes = 0;

      minor = true;
      viewer.container.invalidate(protectedMinorStatusProvider);
      await viewer.settle();
      expect(viewer.filterRefreshes, 1);
      expect(viewer.mediaClears, greaterThan(0));
      expect(viewer.nudity, ContentFilterPreference.hide);

      minor = false;
      viewer.container.invalidate(protectedMinorStatusProvider);
      await viewer.settle();
      expect(viewer.filterRefreshes, 2);
      expect(viewer.nudity, ContentFilterPreference.show);
    });

    test('is the only thing that refreshes the feeds', () async {
      var checks = 0;
      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.iOS,
        keycast: (request) {
          checks++;
          return _notMinor(request);
        },
      );
      await viewer.loadAccountSettings();
      viewer.countRefreshes();
      await viewer.settle();
      expect(viewer.age.isAdultContentVerified, isTrue);
      expect(checks, 1);
      viewer
        ..filterRefreshes = 0
        ..verificationRefreshes = 0
        ..mediaClears = 0;

      // A routine re-check that gives the same answer must not disturb a
      // verified adult's feed.
      viewer.container.invalidate(protectedMinorStatusProvider);
      await viewer.settle();

      expect(checks, 2);
      expect(viewer.age.isAdultContentVerified, isTrue);
      expect(viewer.filterRefreshes, 0);
      expect(viewer.verificationRefreshes, 0);
      expect(viewer.mediaClears, 0);
    });
  });

  group('an open Content Filters screen', () {
    test('unlocks when every age-restricted category is hidden', () async {
      final answer = Completer<http.Response>();
      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.android,
        keycast: (_) => answer.future,
        synced: {
          'adult_content_verified': true,
          for (final label in ContentFilterService.ageRestrictedCategories)
            'content_filter/${label.value}': 'hide',
        },
      );
      await viewer.loadAccountSettings();
      final screen = ContentFiltersCubit(
        contentFilterService: viewer.filters,
        ageVerificationService: viewer.age,
      );
      addTearDown(screen.close);
      await screen.load();
      expect(screen.state.isLabelLocked(ContentLabel.gambling), isTrue);

      answer.complete(notProtectedMinorResponse());
      await viewer.settle();

      expect(screen.state.isLabelLocked(ContentLabel.gambling), isFalse);
      expect(
        screen.state.preferenceFor(ContentLabel.gambling),
        ContentFilterPreference.hide,
      );
    });
  });

  group('openVineImageCacheClearProvider', () {
    test('defaults to the production image cache clear callback', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        container.read(openVineImageCacheClearProvider),
        same(clearOpenVineImageCache),
      );
    });
  });

  group('services that are replaced', () {
    test('stop following the account status', () async {
      var listeners = 0;
      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.iOS,
        keycast: _notMinor,
        overrides: [
          protectedMinorClearanceProvider.overrideWith((ref) {
            ref
              ..onAddListener(() => listeners++)
              ..onRemoveListener(() => listeners--);
            return true;
          }),
        ],
      );
      viewer.startContentFilters();
      await viewer.settle();
      final following = listeners;
      expect(following, greaterThan(0));

      for (var i = 0; i < 3; i++) {
        viewer.container
          ..invalidate(ageVerificationServiceProvider)
          ..invalidate(contentFilterServiceProvider);
        viewer.startContentFilters();
        await viewer.settle();
      }

      expect(listeners, following);
    });
  });

  group('account status timing', () {
    test(
      'a change first seen while a feed builds still refreshes it',
      () async {
        final viewer = await openAccountStatusViewer(
          platform: TargetPlatform.iOS,
          keycast: _unavailable,
          token: null,
          source: AuthenticationSource.importedKeys,
          authState: AuthState.checking,
        );
        await viewer.loadAccountSettings();
        expect(viewer.age.isAdultContentVerified, isFalse);
        viewer.countRefreshes();
        await viewer.settle();
        viewer.filterRefreshes = 0;
        var feedBuilds = 0;
        final feed = Provider<bool>((ref) {
          feedBuilds++;
          ref.watch(contentFilterVersionProvider);
          return ref
              .read(ageVerificationServiceProvider)
              .isAdultContentVerified;
        });

        // The feed reads before anything else has seen the sign-in complete.
        viewer.setAuthState(AuthState.authenticated);
        expect(viewer.container.listen(feed, (_, _) {}).read(), isTrue);
        await viewer.settle();

        expect(viewer.filterRefreshes, 1);
        expect(feedBuilds, 2);
      },
    );

    test('a returning adult keeps access from a cold start', () async {
      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.iOS,
        keycast: _neverAnswers,
        authState: AuthState.checking,
        source: AuthenticationSource.none,
        preferences: {'protected_minor_sticky_$_pubkey': false},
      );
      // Feeds create the services before sign-in has been restored.
      expect(viewer.filters.isInitialized, isFalse);
      viewer.countRefreshes();
      await viewer.loadAccountSettings();
      await viewer.switchTo(_pubkey);

      expect(viewer.age.isAdultContentVerified, isTrue);
      expect(viewer.nudity, ContentFilterPreference.show);
      expect(viewer.filterRefreshes, greaterThan(0));
    });

    test(
      'a new device unlocks after sign-in is restored and answered',
      () async {
        final answer = Completer<http.Response>();
        final viewer = await openAccountStatusViewer(
          platform: TargetPlatform.iOS,
          keycast: (_) => answer.future,
          authState: AuthState.checking,
          source: AuthenticationSource.none,
        );
        viewer.countRefreshes();
        await viewer.loadAccountSettings();
        await viewer.switchTo(_pubkey);
        expect(viewer.age.isAdultContentVerified, isFalse);
        viewer.filterRefreshes = 0;

        answer.complete(notProtectedMinorResponse());
        await viewer.settle();

        expect(viewer.age.isAdultContentVerified, isTrue);
        expect(viewer.filterRefreshes, greaterThan(0));
      },
    );

    test("the previous account's answer does not clear the next", () async {
      var checks = 0;
      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.iOS,
        keycast: (_) async {
          if (checks++ == 0) return notProtectedMinorResponse();
          return Completer<http.Response>().future;
        },
      );
      await viewer.loadAccountSettings();
      viewer.startAgeVerification();
      await viewer.settle();
      expect(viewer.container.read(protectedMinorClearanceProvider), isTrue);

      await viewer.switchTo(_otherPubkey);

      expect(checks, 2);
      expect(viewer.container.read(protectedMinorClearanceProvider), isFalse);
      expect(viewer.age.isAwaitingAccountStatus, isTrue);
    });
  });

  group('confirming 18+ in the app', () {
    test('is not saved while the account status is unknown', () async {
      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.android,
        keycast: _unavailable,
        synced: const {},
      );
      await viewer.loadAccountSettings();

      expect(await viewer.age.setAdultContentVerified(true), isFalse);
      expect(
        viewer.container
            .read(accountPreferenceStoreProvider)
            .read('adult_content_verified'),
        isNull,
      );
      expect(
        viewer.preferences.getBool('adult_content_verified_$_pubkey'),
        isNull,
      );
      expect(viewer.age.isProtectedMinor, isFalse);
    });

    test('works for a Divine login that Keycast has confirmed', () async {
      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.android,
        keycast: _notMinor,
        synced: const {},
      );
      await viewer.loadAccountSettings();
      expect(viewer.age.isAdultContentVerified, isFalse);
      await viewer.settle();

      expect(await viewer.age.setAdultContentVerified(true), isTrue);
      expect(viewer.age.isAdultContentVerified, isTrue);
    });

    test('is never written to another account', () async {
      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.android,
        keycast: _notMinor,
        synced: const {},
      );
      await viewer.loadAccountSettings();
      viewer.startAgeVerification();
      await viewer.settle();
      await viewer.switchTo(_otherPubkey);

      expect(await viewer.age.setAdultContentVerified(true), isFalse);
      expect(
        viewer.container
            .read(accountPreferenceStoreProvider)
            .read('adult_content_verified'),
        isNull,
      );
      expect(viewer.age.isAdultContentVerified, isFalse);
    });

    test(
      'can still be withdrawn while the account status is unknown',
      () async {
        var imageCacheClears = 0;
        final viewer = await openAccountStatusViewer(
          platform: TargetPlatform.android,
          keycast: _unavailable,
          clearImageCache: () async => imageCacheClears++,
        );
        await viewer.loadAccountSettings();

        expect(await viewer.age.setAdultContentVerified(false), isTrue);
        expect(imageCacheClears, 1);
        expect(
          viewer.container
              .read(accountPreferenceStoreProvider)
              .read('adult_content_verified'),
          isFalse,
        );
      },
    );
  });
}
