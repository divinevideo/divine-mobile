import 'package:app_update_repository/app_update_repository.dart';
import 'package:app_version_client/app_version_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockAppVersionClient extends Mock implements AppVersionClient {}

class _MockInAppUpdater extends Mock implements InAppUpdater {}

void main() {
  group(StoreOfferChecker, () {
    const androidRequirement = RequiredAppVersion(
      minimumVersion: '1.0.45',
      googlePlayVersionCode: 1030,
      minimumAndroidSdk: 28,
    );
    const androidDevice = UpdateDevice(
      androidSdk: 34,
      androidAbis: ['arm64-v8a', 'armeabi-v7a'],
      signingCertificateSha256: StoreOfferChecker.downloadCertificateSha256,
    );

    late _MockAppVersionClient client;
    late _MockInAppUpdater updater;

    setUp(() {
      client = _MockAppVersionClient();
      updater = _MockInAppUpdater();
    });

    StoreOfferChecker checker(InstallSource source, UpdateDevice device) =>
        StoreOfferChecker(
          appVersionClient: client,
          installSource: source,
          readDevice: () async => device,
          inAppUpdater: updater,
        );

    group('on iOS', () {
      const requirement = RequiredAppVersion(minimumVersion: '1.0.45');

      Future<bool> offers({
        InstallSource source = InstallSource.appStore,
        String? iosVersion = '18.1',
      }) => checker(
        source,
        UpdateDevice(iosVersion: iosVersion),
      ).offers(requirement, platform: RequiredVersionPlatform.ios);

      void appStoreHas(String version, {String? minimumOsVersion = '16.0'}) =>
          when(() => client.fetchAppStoreVersion()).thenAnswer(
            (_) async => AppStoreVersion(
              version: version,
              releasedAt: DateTime.utc(2027),
              minimumOsVersion: minimumOsVersion,
            ),
          );

      for (final source in [InstallSource.appStore, InstallSource.testFlight]) {
        test('${source.name} follows the App Store version', () async {
          appStoreHas('1.0.44');
          expect(await offers(source: source), isFalse);

          appStoreHas('1.0.45');
          expect(await offers(source: source), isTrue);
        });
      }

      test('does not offer an update that needs a newer iOS', () async {
        appStoreHas('1.0.45', minimumOsVersion: '19.0');

        expect(await offers(), isFalse);
      });

      test('cannot tell when the iOS version is unknown', () async {
        appStoreHas('1.0.45');

        await expectLater(
          offers(iosVersion: null),
          throwsA(isA<StoreOfferUnknownException>()),
        );
      });

      test('has nothing to offer outside the App Store', () async {
        expect(await offers(source: InstallSource.sideload), isFalse);
      });
    });

    group('on Google Play', () {
      Future<bool> offers() => checker(
        InstallSource.playStore,
        androidDevice,
      ).offers(androidRequirement, platform: RequiredVersionPlatform.android);

      void playHas(int? versionCode) => when(
        () => updater.availableVersionCode(),
      ).thenAnswer((_) async => versionCode);

      test('follows the version code Play has for this device', () async {
        playHas(null);
        expect(await offers(), isFalse);

        playHas(1029);
        expect(await offers(), isFalse);

        playHas(1030);
        expect(await offers(), isTrue);
      });

      test('cannot tell when Play does not answer', () async {
        when(
          () => updater.availableVersionCode(),
        ).thenThrow(const InAppUpdaterException('no Play Store'));

        await expectLater(offers(), throwsA(isA<InAppUpdaterException>()));
      });
    });

    group('with a downloaded APK', () {
      void zapstoreHas(String version) =>
          when(() => client.fetchZapstoreReleases()).thenAnswer(
            (_) async => [
              ZapstoreRelease(
                version: version,
                platforms: const ['android-arm64-v8a'],
              ),
            ],
          );

      void gitHubHas(String version) =>
          when(() => client.fetchLatestRelease()).thenAnswer(
            (_) async => AppVersionInfo(
              latestVersion: version,
              publishedAt: DateTime.utc(2027),
              releaseNotesUrl: null,
              releaseHighlights: const [],
              assetNames: const ['app-arm64-v8a-release.apk'],
            ),
          );

      for (final (source, storeHas) in [
        (InstallSource.zapstore, zapstoreHas),
        (InstallSource.sideload, gitHubHas),
      ]) {
        Future<bool> offers([UpdateDevice device = androidDevice]) =>
            checker(source, device).offers(
              androidRequirement,
              platform: RequiredVersionPlatform.android,
            );

        test('${source.name} follows the version it lists', () async {
          storeHas('1.0.44');
          expect(await offers(), isFalse);

          storeHas('1.0.45');
          expect(await offers(), isTrue);
        });

        test('${source.name} has no build for another processor', () async {
          storeHas('1.0.45');

          expect(
            await offers(
              const UpdateDevice(
                androidSdk: 34,
                androidAbis: ['x86_64'],
                signingCertificateSha256:
                    StoreOfferChecker.downloadCertificateSha256,
              ),
            ),
            isFalse,
          );
        });

        test('${source.name} cannot update an app signed by Play', () async {
          storeHas('1.0.45');

          expect(
            await offers(
              UpdateDevice(
                androidSdk: 34,
                androidAbis: const ['arm64-v8a'],
                signingCertificateSha256: '0' * 64,
              ),
            ),
            isFalse,
          );
        });

        test('${source.name} cannot update a too old Android', () async {
          storeHas('1.0.45');

          expect(
            await offers(
              const UpdateDevice(
                androidSdk: 27,
                androidAbis: ['arm64-v8a'],
                signingCertificateSha256:
                    StoreOfferChecker.downloadCertificateSha256,
              ),
            ),
            isFalse,
          );
        });

        test('${source.name} cannot tell without the signature', () async {
          storeHas('1.0.45');

          await expectLater(
            offers(
              const UpdateDevice(androidSdk: 34, androidAbis: ['arm64-v8a']),
            ),
            throwsA(isA<StoreOfferUnknownException>()),
          );
        });
      }
    });
  });
}
