import 'package:app_update_repository/app_update_repository.dart';
import 'package:app_version_client/app_version_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test/test.dart';

class _MockAppVersionClient extends Mock implements AppVersionClient {}

class _MockInAppUpdater extends Mock implements InAppUpdater {}

void main() {
  group(AppUpdateRepository, () {
    late _MockAppVersionClient client;
    late SharedPreferences prefs;
    late List<Uri> openedLinks;

    setUp(() async {
      client = _MockAppVersionClient();
      openedLinks = [];
      SharedPreferences.setMockInitialValues({
        UpdatePrefsKeys.lastChecked: DateTime.now()
            .subtract(const Duration(hours: 25))
            .toIso8601String(),
      });
      prefs = await SharedPreferences.getInstance();
    });

    AppUpdateRepository buildRepo({
      String currentVersion = '1.0.4',
      InstallSource installSource = InstallSource.sideload,
      InAppUpdater? inAppUpdater,
    }) {
      return AppUpdateRepository(
        appVersionClient: client,
        sharedPreferences: prefs,
        currentVersion: currentVersion,
        installSource: installSource,
        inAppUpdater: inAppUpdater,
        openStoreLink: (uri) async {
          openedLinks.add(uri);
          return true;
        },
      );
    }

    AppVersionInfo buildInfo({
      String version = '1.0.8',
      DateTime? publishedAt,
      String? minimumVersion,
      List<String> highlights = const ['New feature'],
    }) {
      return AppVersionInfo(
        latestVersion: version,
        publishedAt: publishedAt ?? DateTime.now(),
        releaseNotesUrl:
            'https://github.com/divinevideo/divine-mobile/releases/'
            'tag/$version',
        minimumVersion: minimumVersion,
        releaseHighlights: highlights,
      );
    }

    group('checkForUpdate', () {
      test('returns none when on latest version', () async {
        when(
          () => client.fetchLatestRelease(),
        ).thenAnswer((_) async => buildInfo());

        final repo = buildRepo(currentVersion: '1.0.8');
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.none));
      });

      test('returns none when ahead of latest', () async {
        when(
          () => client.fetchLatestRelease(),
        ).thenAnswer((_) async => buildInfo());

        final repo = buildRepo(currentVersion: '1.0.9');
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.none));
      });

      test('returns gentle when update is < 2 weeks old', () async {
        when(() => client.fetchLatestRelease()).thenAnswer(
          (_) async => buildInfo(
            publishedAt: DateTime.now().subtract(const Duration(days: 5)),
          ),
        );

        final repo = buildRepo();
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.gentle));
      });

      test('returns moderate when update is >= 2 weeks old', () async {
        when(() => client.fetchLatestRelease()).thenAnswer(
          (_) async => buildInfo(
            publishedAt: DateTime.now().subtract(const Duration(days: 15)),
          ),
        );

        final repo = buildRepo();
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.moderate));
      });

      test('returns urgent when below minimum_version', () async {
        when(
          () => client.fetchLatestRelease(),
        ).thenAnswer((_) async => buildInfo(minimumVersion: '1.0.6'));

        final repo = buildRepo();
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.urgent));
      });

      test('urgent overrides moderate when below minimum', () async {
        when(() => client.fetchLatestRelease()).thenAnswer(
          (_) async => buildInfo(
            publishedAt: DateTime.now().subtract(const Duration(days: 30)),
            minimumVersion: '1.0.6',
          ),
        );

        final repo = buildRepo();
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.urgent));
      });

      test('resolves correct download URL for install source', () async {
        when(() => client.fetchLatestRelease()).thenAnswer(
          (_) async => buildInfo(
            publishedAt: DateTime.now().subtract(const Duration(days: 1)),
          ),
        );

        final repo = buildRepo(installSource: InstallSource.playStore);
        final result = await repo.checkForUpdate();

        expect(result!.downloadUrl, equals(DownloadUrls.playStore));
      });

      test('resolves GitHub URL for sideload source', () async {
        when(() => client.fetchLatestRelease()).thenAnswer(
          (_) async => buildInfo(
            publishedAt: DateTime.now().subtract(const Duration(days: 1)),
          ),
        );

        final repo = buildRepo();
        final result = await repo.checkForUpdate();

        expect(result!.downloadUrl, equals(DownloadUrls.github));
      });

      test('includes release highlights in result', () async {
        when(() => client.fetchLatestRelease()).thenAnswer(
          (_) async => buildInfo(
            publishedAt: DateTime.now().subtract(const Duration(days: 1)),
            highlights: ['Feature A', 'Feature B'],
          ),
        );

        final repo = buildRepo();
        final result = await repo.checkForUpdate();

        expect(result!.releaseHighlights, equals(['Feature A', 'Feature B']));
      });

      test('returns none on fetch failure', () async {
        when(
          () => client.fetchLatestRelease(),
        ).thenThrow(const AppVersionFetchException('no network'));

        final repo = buildRepo();
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.none));
      });

      test('keeps a cached available update when the fetch fails', () async {
        SharedPreferences.setMockInitialValues({
          UpdatePrefsKeys.lastChecked: DateTime.now()
              .subtract(const Duration(hours: 25))
              .toIso8601String(),
          UpdatePrefsKeys.latestVersion: '1.0.8',
          UpdatePrefsKeys.downloadUrl: DownloadUrls.playStore,
        });
        prefs = await SharedPreferences.getInstance();
        when(
          () => client.fetchLatestRelease(),
        ).thenThrow(const AppVersionFetchException('no network'));

        final repo = buildRepo(installSource: InstallSource.playStore);
        final result = await repo.checkForUpdate();

        expect(
          result,
          const UpdateCheckResult(
            urgency: UpdateUrgency.none,
            downloadUrl: DownloadUrls.playStore,
            latestVersion: '1.0.8',
          ),
        );
      });

      test('returns null on first install', () async {
        SharedPreferences.setMockInitialValues({});
        prefs = await SharedPreferences.getInstance();

        final repo = buildRepo();
        final result = await repo.checkForUpdate();

        expect(result, isNull);
        expect(prefs.getString(UpdatePrefsKeys.lastChecked), isNotNull);
      });

      test('returns null when within 24h TTL', () async {
        SharedPreferences.setMockInitialValues({
          UpdatePrefsKeys.lastChecked: DateTime.now()
              .subtract(const Duration(hours: 1))
              .toIso8601String(),
        });
        prefs = await SharedPreferences.getInstance();

        final repo = buildRepo();
        final result = await repo.checkForUpdate();

        expect(result, isNull);
        verifyNever(() => client.fetchLatestRelease());
      });

      test('persists the resolved update for the next launch', () async {
        when(
          () => client.fetchLatestRelease(),
        ).thenAnswer((_) async => buildInfo());

        final repo = buildRepo(installSource: InstallSource.playStore);
        final result = await repo.checkForUpdate();

        expect(result!.latestVersion, equals('1.0.8'));
        expect(prefs.getString(UpdatePrefsKeys.latestVersion), equals('1.0.8'));
        expect(
          prefs.getString(UpdatePrefsKeys.downloadUrl),
          equals(DownloadUrls.playStore),
        );
      });

      test('restores cached updates with the current store URL', () async {
        SharedPreferences.setMockInitialValues({
          UpdatePrefsKeys.lastChecked: DateTime.now()
              .subtract(const Duration(hours: 1))
              .toIso8601String(),
          UpdatePrefsKeys.latestVersion: '1.0.8',
          UpdatePrefsKeys.downloadUrl: DownloadUrls.github,
        });
        prefs = await SharedPreferences.getInstance();

        final repo = buildRepo(installSource: InstallSource.zapstore);
        final result = await repo.checkForUpdate();

        expect(
          result,
          const UpdateCheckResult(
            urgency: UpdateUrgency.none,
            downloadUrl: DownloadUrls.zapstore,
            latestVersion: '1.0.8',
          ),
        );
        verifyNever(() => client.fetchLatestRelease());
      });

      test(
        'clears the cached update once the check reports no update',
        () async {
          SharedPreferences.setMockInitialValues({
            UpdatePrefsKeys.lastChecked: DateTime.now()
                .subtract(const Duration(hours: 25))
                .toIso8601String(),
            UpdatePrefsKeys.latestVersion: '1.0.8',
            UpdatePrefsKeys.downloadUrl: DownloadUrls.playStore,
          });
          prefs = await SharedPreferences.getInstance();
          when(
            () => client.fetchLatestRelease(),
          ).thenAnswer((_) async => buildInfo());

          final repo = buildRepo(
            currentVersion: '1.0.8',
            installSource: InstallSource.playStore,
          );
          final result = await repo.checkForUpdate();

          expect(result, equals(const UpdateCheckResult.none()));
          expect(prefs.getString(UpdatePrefsKeys.latestVersion), isNull);
          expect(prefs.getString(UpdatePrefsKeys.downloadUrl), isNull);
        },
      );

      test(
        'ignores a cached update after the app reaches that version',
        () async {
          SharedPreferences.setMockInitialValues({
            UpdatePrefsKeys.lastChecked: DateTime.now()
                .subtract(const Duration(hours: 1))
                .toIso8601String(),
            UpdatePrefsKeys.latestVersion: '1.0.8',
            UpdatePrefsKeys.downloadUrl: DownloadUrls.playStore,
          });
          prefs = await SharedPreferences.getInstance();

          final repo = buildRepo(
            currentVersion: '1.0.8',
            installSource: InstallSource.playStore,
          );
          final result = await repo.checkForUpdate();

          expect(result, isNull);
          expect(prefs.getString(UpdatePrefsKeys.latestVersion), isNull);
          expect(prefs.getString(UpdatePrefsKeys.downloadUrl), isNull);
          verifyNever(() => client.fetchLatestRelease());
        },
      );

      test('gentle dismissed hides until next version', () async {
        await prefs.setString(UpdatePrefsKeys.dismissedVersion, '1.0.8');
        await prefs.setString(
          UpdatePrefsKeys.dismissedAt,
          DateTime.now().toIso8601String(),
        );

        when(() => client.fetchLatestRelease()).thenAnswer(
          (_) async => buildInfo(
            publishedAt: DateTime.now().subtract(const Duration(days: 1)),
          ),
        );

        final repo = buildRepo();
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.none));
      });

      test('moderate reappears after 3-day cooldown', () async {
        await prefs.setString(UpdatePrefsKeys.dismissedVersion, '1.0.8');
        await prefs.setString(
          UpdatePrefsKeys.dismissedAt,
          DateTime.now().subtract(const Duration(days: 4)).toIso8601String(),
        );

        when(() => client.fetchLatestRelease()).thenAnswer(
          (_) async => buildInfo(
            publishedAt: DateTime.now().subtract(const Duration(days: 20)),
          ),
        );

        final repo = buildRepo();
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.moderate));
      });

      test('new version resets dismissal', () async {
        await prefs.setString(UpdatePrefsKeys.dismissedVersion, '1.0.7');
        await prefs.setString(
          UpdatePrefsKeys.dismissedAt,
          DateTime.now().toIso8601String(),
        );

        when(() => client.fetchLatestRelease()).thenAnswer(
          (_) async => buildInfo(
            publishedAt: DateTime.now().subtract(const Duration(days: 1)),
          ),
        );

        final repo = buildRepo();
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.gentle));
      });
    });

    group('checkForUpdate on a Google Play install', () {
      late _MockInAppUpdater updater;

      setUp(() {
        updater = _MockInAppUpdater();
        when(
          () => client.fetchLatestRelease(),
        ).thenAnswer((_) async => buildInfo());
      });

      test('hides a release Google Play does not offer yet', () async {
        when(() => updater.isUpdateAvailable()).thenAnswer((_) async => false);

        final repo = buildRepo(
          installSource: InstallSource.playStore,
          inAppUpdater: updater,
        );
        final result = await repo.checkForUpdate();

        expect(result, equals(const UpdateCheckResult.none()));
        expect(prefs.getString(UpdatePrefsKeys.latestVersion), isNull);
      });

      test('announces a release Google Play offers', () async {
        when(() => updater.isUpdateAvailable()).thenAnswer((_) async => true);

        final repo = buildRepo(
          installSource: InstallSource.playStore,
          inAppUpdater: updater,
        );
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.gentle));
        expect(result.latestVersion, equals('1.0.8'));
      });

      test('announces the release when Google Play cannot be asked', () async {
        when(
          () => updater.isUpdateAvailable(),
        ).thenThrow(const InAppUpdaterException('no Play Store'));

        final repo = buildRepo(
          installSource: InstallSource.playStore,
          inAppUpdater: updater,
        );
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.gentle));
      });

      group('with a cached release', () {
        setUp(() async {
          SharedPreferences.setMockInitialValues({
            UpdatePrefsKeys.lastChecked: DateTime.now()
                .subtract(const Duration(hours: 1))
                .toIso8601String(),
            UpdatePrefsKeys.latestVersion: '1.0.8',
            UpdatePrefsKeys.downloadUrl: DownloadUrls.playStore,
          });
          prefs = await SharedPreferences.getInstance();
        });

        test(
          'drops it once Google Play has nothing newer to install',
          () async {
            // Play rolled out 1.0.7 and just installed it; GitHub has 1.0.8.
            when(
              () => updater.isUpdateAvailable(),
            ).thenAnswer((_) async => false);

            final repo = buildRepo(
              currentVersion: '1.0.7',
              installSource: InstallSource.playStore,
              inAppUpdater: updater,
            );
            final result = await repo.checkForUpdate();

            expect(result, isNull);
            expect(prefs.getString(UpdatePrefsKeys.latestVersion), isNull);
            expect(prefs.getString(UpdatePrefsKeys.downloadUrl), isNull);
          },
        );

        test('keeps it while Google Play still has an update', () async {
          when(
            () => updater.isUpdateAvailable(),
          ).thenAnswer((_) async => true);

          final repo = buildRepo(
            currentVersion: '1.0.7',
            installSource: InstallSource.playStore,
            inAppUpdater: updater,
          );
          final result = await repo.checkForUpdate();

          expect(result!.urgency, equals(UpdateUrgency.none));
          expect(result.latestVersion, equals('1.0.8'));
        });
      });

      test('does not ask Google Play about other installs', () async {
        final repo = buildRepo(
          installSource: InstallSource.zapstore,
          inAppUpdater: updater,
        );
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.gentle));
        verifyNever(() => updater.isUpdateAvailable());
      });
    });

    group('startUpdate', () {
      late _MockInAppUpdater updater;

      setUp(() => updater = _MockInAppUpdater());

      for (final outcome in [
        InAppUpdateOutcome.accepted,
        InAppUpdateOutcome.canceled,
      ]) {
        test('stays in the app when Play reports ${outcome.name}', () async {
          when(
            () => updater.startImmediateUpdate(),
          ).thenAnswer((_) async => outcome);

          await buildRepo(
            installSource: InstallSource.playStore,
            inAppUpdater: updater,
          ).startUpdate();

          verify(() => updater.startImmediateUpdate()).called(1);
          expect(openedLinks, isEmpty);
        });
      }

      for (final outcome in [
        InAppUpdateOutcome.unavailable,
        InAppUpdateOutcome.failed,
      ]) {
        test(
          'opens the Play listing when Play reports ${outcome.name}',
          () async {
            when(
              () => updater.startImmediateUpdate(),
            ).thenAnswer((_) async => outcome);

            await buildRepo(
              installSource: InstallSource.playStore,
              inAppUpdater: updater,
            ).startUpdate();

            expect(openedLinks, equals([Uri.parse(DownloadUrls.playStore)]));
          },
        );
      }

      test('opens the store listing of every other install', () async {
        await buildRepo(
          installSource: InstallSource.appStore,
          inAppUpdater: updater,
        ).startUpdate();

        expect(openedLinks, equals([Uri.parse(DownloadUrls.appStore)]));
        verifyNever(() => updater.startImmediateUpdate());
      });
    });

    group('checkForUpdate on an App Store install', () {
      void stubVersions({
        required String gitHub,
        required String store,
        String? minimumVersion,
        int storeAgeInDays = 1,
      }) {
        when(client.fetchLatestRelease).thenAnswer(
          (_) async =>
              buildInfo(version: gitHub, minimumVersion: minimumVersion),
        );
        when(client.fetchAppStoreVersion).thenAnswer(
          (_) async => AppStoreVersion(
            version: store,
            releasedAt: DateTime.now().subtract(Duration(days: storeAgeInDays)),
          ),
        );
      }

      for (final source in [InstallSource.appStore, InstallSource.testFlight]) {
        test('offers nothing the store lacks to ${source.name}', () async {
          stubVersions(gitHub: '1.0.41', store: '1.0.38');

          final repo = buildRepo(
            currentVersion: '1.0.38',
            installSource: source,
          );

          expect(
            await repo.checkForUpdate(),
            equals(const UpdateCheckResult.none()),
          );
          expect(
            prefs.getString(UpdatePrefsKeys.appStoreLatestVersion),
            isNull,
          );
        });
      }

      test('offers the store version, without the notes of another', () async {
        stubVersions(gitHub: '1.0.41', store: '1.0.38');

        final repo = buildRepo(
          currentVersion: '1.0.37',
          installSource: InstallSource.appStore,
        );
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.gentle));
        expect(result.latestVersion, equals('1.0.38'));
        expect(result.downloadUrl, equals(DownloadUrls.appStore));
        expect(result.releaseHighlights, isEmpty);
        expect(result.releaseNotesUrl, isNull);
      });

      test('keeps the release notes when both versions match', () async {
        stubVersions(gitHub: '1.0.41', store: '1.0.41');

        final repo = buildRepo(installSource: InstallSource.appStore);
        final result = await repo.checkForUpdate();

        expect(result!.releaseHighlights, equals(['New feature']));
        expect(result.releaseNotesUrl, endsWith('/tag/1.0.41'));
      });

      test('ignores cached updates from before the App Store check', () async {
        await prefs.setString(
          UpdatePrefsKeys.lastChecked,
          DateTime.now().toIso8601String(),
        );
        await prefs.setString(UpdatePrefsKeys.latestVersion, '1.0.41');
        await prefs.setString(
          UpdatePrefsKeys.downloadUrl,
          DownloadUrls.appStore,
        );
        final repo = buildRepo(
          currentVersion: '1.0.38',
          installSource: InstallSource.appStore,
        );

        expect(await repo.checkForUpdate(), isNull);
      });

      test(
        'restores a store-verified update inside the check window',
        () async {
          stubVersions(gitHub: '1.0.41', store: '1.0.38');
          final repo = buildRepo(
            currentVersion: '1.0.37',
            installSource: InstallSource.appStore,
          );

          await repo.checkForUpdate();
          final cached = await repo.checkForUpdate();

          expect(cached!.latestVersion, '1.0.38');
          expect(cached.downloadUrl, DownloadUrls.appStore);
          expect(cached.urgency, UpdateUrgency.none);
          verify(client.fetchAppStoreVersion).called(1);
        },
      );

      test('measures the age from the store release', () async {
        stubVersions(gitHub: '1.0.41', store: '1.0.38', storeAgeInDays: 15);

        final repo = buildRepo(installSource: InstallSource.appStore);
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.moderate));
      });

      test('stays urgent below the minimum version', () async {
        stubVersions(
          gitHub: '1.0.41',
          store: '1.0.38',
          minimumVersion: '1.0.30',
        );

        final repo = buildRepo(installSource: InstallSource.appStore);
        final result = await repo.checkForUpdate();

        expect(result!.urgency, equals(UpdateUrgency.urgent));
      });

      test('offers nothing new when the store lookup fails', () async {
        when(
          client.fetchLatestRelease,
        ).thenAnswer((_) async => buildInfo(version: '1.0.41'));
        when(
          client.fetchAppStoreVersion,
        ).thenThrow(const AppVersionFetchException('no network'));

        final repo = buildRepo(installSource: InstallSource.appStore);

        expect(
          await repo.checkForUpdate(),
          equals(const UpdateCheckResult.none()),
        );
      });

      test('other installs never ask the App Store', () async {
        when(
          client.fetchLatestRelease,
        ).thenAnswer((_) async => buildInfo(version: '1.0.41'));

        final repo = buildRepo(installSource: InstallSource.playStore);
        final result = await repo.checkForUpdate();

        expect(result!.latestVersion, equals('1.0.41'));
        verifyNever(client.fetchAppStoreVersion);
      });
    });

    group('dismissUpdate', () {
      test('persists version and timestamp', () async {
        final repo = buildRepo();
        await repo.dismissUpdate('1.0.8');

        expect(
          prefs.getString(UpdatePrefsKeys.dismissedVersion),
          equals('1.0.8'),
        );
        expect(prefs.getString(UpdatePrefsKeys.dismissedAt), isNotNull);
      });
    });
  });
}
