// ABOUTME: Exercises the update source used by the banner and Settings.
// ABOUTME: Checks both the offered version and the link opened on tap.

import 'package:app_update_repository/app_update_repository.dart';
import 'package:app_version_client/app_version_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/app_update/app_update.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/services/install_source_service.dart';
import 'package:openvine/startup/app_update_setup.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockClient extends Mock implements AppVersionClient {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('createAppUpdateRepository', () {
    late _MockClient client;
    late SharedPreferences prefs;
    late List<Uri> opened;

    setUp(() async {
      client = _MockClient();
      opened = [];
      SharedPreferences.setMockInitialValues({
        UpdatePrefsKeys.lastChecked: DateTime.utc(2020).toIso8601String(),
      });
      prefs = await SharedPreferences.getInstance();
    });

    tearDown(() => debugDefaultTargetPlatformOverride = null);

    AppUpdateRepository create(InstallSource source, {bool isWeb = false}) =>
        createAppUpdateRepository(
          sharedPreferences: prefs,
          currentVersion: '1.0.52',
          installSource: source,
          appVersionClient: client,
          isWeb: isWeb,
          openStoreLink: (uri) async {
            opened.add(uri);
            return true;
          },
        );

    testWidgets(
      'Mac banner offers and opens the store version when GitHub is ahead',
      (tester) async {
        final source = await const InstallSourceService().resolve();
        when(client.fetchLatestRelease).thenAnswer(
          (_) async => AppVersionInfo(
            latestVersion: '1.0.54',
            publishedAt: DateTime.now(),
            releaseNotesUrl: null,
            releaseHighlights: const [],
          ),
        );
        when(client.fetchAppStoreVersion).thenAnswer(
          (_) async => AppStoreVersion(
            version: '1.0.53',
            releasedAt: DateTime.now(),
          ),
        );

        final bloc = AppUpdateBloc(repository: create(source));
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: BlocProvider(
              create: (_) => bloc..add(const AppUpdateCheckRequested()),
              child: const Scaffold(body: UpdateBanner()),
            ),
          ),
        );
        await tester.pump();
        final en = lookupAppLocalizations(const Locale('en'));
        expect(find.text(en.updateGentleTitle), findsOneWidget);
        expect(bloc.state.latestVersion, '1.0.53');
        expect(bloc.state.downloadUrl, DownloadUrls.appStore);
        await tester.tap(find.text(en.updateAction));
        await tester.pump();
        expect(opened, [Uri.parse(DownloadUrls.appStore)]);

        final cached = await create(source).checkForUpdate();
        expect(cached!.downloadUrl, DownloadUrls.appStore);
        expect(cached.latestVersion, '1.0.53');
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );

    test('macOS ignores a GitHub offer cached by an older build', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      await prefs.setString(
        UpdatePrefsKeys.lastChecked,
        DateTime.now().toIso8601String(),
      );
      await prefs.setString(UpdatePrefsKeys.latestVersion, '1.0.54');
      await prefs.setString(UpdatePrefsKeys.downloadUrl, DownloadUrls.github);
      expect(await create(InstallSource.sideload).checkForUpdate(), isNull);
    });

    for (final (platform, source, url) in [
      (TargetPlatform.iOS, InstallSource.appStore, DownloadUrls.appStore),
      (TargetPlatform.iOS, InstallSource.testFlight, DownloadUrls.testFlight),
      (TargetPlatform.iOS, InstallSource.sideload, DownloadUrls.appStore),
      (TargetPlatform.android, InstallSource.playStore, DownloadUrls.playStore),
      (TargetPlatform.android, InstallSource.zapstore, DownloadUrls.zapstore),
      (TargetPlatform.android, InstallSource.sideload, DownloadUrls.github),
      (TargetPlatform.linux, InstallSource.sideload, DownloadUrls.github),
    ]) {
      test('$platform opens the update for $source', () async {
        debugDefaultTargetPlatformOverride = platform;
        await create(source).startUpdate();
        expect(opened, [Uri.parse(url)]);
      });
    }

    test('a browser on a Mac keeps its existing update source', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      await create(InstallSource.sideload, isWeb: true).startUpdate();
      expect(opened, [Uri.parse(DownloadUrls.github)]);
    });
  });
}
