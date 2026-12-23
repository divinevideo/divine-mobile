import 'package:app_update_repository/app_update_repository.dart';
import 'package:app_version_client/app_version_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test/test.dart';

class _MockAppVersionClient extends Mock implements AppVersionClient {}

class _MockStoreOfferChecker extends Mock implements StoreOfferChecker {}

void main() {
  group(RequiredUpdateRepository, () {
    const platform = RequiredVersionPlatform.ios;
    const requirement = RequiredAppVersion(minimumVersion: '1.0.45');
    const hardRequirement = RequiredAppVersion(
      minimumVersion: '1.0.45',
      enforcement: RequiredVersionEnforcement.hard,
    );
    final url = Uri.parse('https://example.com/required_app_version.json');

    late _MockAppVersionClient client;
    late _MockStoreOfferChecker store;
    late SharedPreferences prefs;
    late DateTime now;

    setUpAll(() {
      registerFallbackValue(url);
      registerFallbackValue(platform);
      registerFallbackValue(requirement);
    });

    setUp(() async {
      client = _MockAppVersionClient();
      store = _MockStoreOfferChecker();
      now = DateTime.utc(2027, 1, 10, 12);
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    /// A repository as a freshly started app creates it.
    RequiredUpdateRepository launch({
      String currentVersion = '1.0.44',
      bool hasSource = true,
    }) => RequiredUpdateRepository(
      appVersionClient: client,
      sharedPreferences: prefs,
      storeOfferChecker: store,
      currentVersion: currentVersion,
      url: hasSource ? url : null,
      platform: platform,
      now: () => now,
    );

    void requires(RequiredAppVersion? version) => when(
      () =>
          client.fetchRequiredVersion(any(), platform: any(named: 'platform')),
    ).thenAnswer((_) async => version);

    void requirementUnreadable() => when(
      () =>
          client.fetchRequiredVersion(any(), platform: any(named: 'platform')),
    ).thenThrow(const AppVersionFetchException('offline'));

    void storeOffers({required bool offers}) => when(
      () => store.offers(any(), platform: any(named: 'platform')),
    ).thenAnswer((_) async => offers);

    void storeUnreadable() => when(
      () => store.offers(any(), platform: any(named: 'platform')),
    ).thenThrow(const StoreOfferUnknownException('offline'));

    int requestCount() => verify(
      () =>
          client.fetchRequiredVersion(any(), platform: any(named: 'platform')),
    ).callCount;

    /// Leaves behind what an app that was just told to update stored.
    Future<void> confirmRequired() async {
      requires(requirement);
      storeOffers(offers: true);
      expect(await launch().check(), equals(RequiredUpdateCheck.required));
    }

    group('check', () {
      test('requires the update on the first start after an install', () async {
        requires(requirement);
        storeOffers(offers: true);
        final repository = launch();

        expect(repository.isUpdateRequired, isFalse);
        expect(await repository.check(), equals(RequiredUpdateCheck.required));
        expect(repository.isUpdateRequired, isTrue);
      });

      test('requires nothing without a requirement', () async {
        requires(null);
        final repository = launch();

        expect(
          await repository.check(),
          equals(RequiredUpdateCheck.notRequired),
        );
        expect(repository.isUpdateRequired, isFalse);
      });

      test('lets the required version itself run', () async {
        requires(requirement);
        final repository = launch(currentVersion: '1.0.45');

        expect(
          await repository.check(),
          equals(RequiredUpdateCheck.notRequired),
        );
        expect(repository.isUpdateRequired, isFalse);
      });

      test('lets the app run while its store has no update yet', () async {
        requires(requirement);
        storeOffers(offers: false);
        final repository = launch();

        expect(
          await repository.check(),
          equals(RequiredUpdateCheck.notOffered),
        );
        expect(repository.isUpdateRequired, isFalse);
      });

      test(
        'never newly requires an update from an unreadable answer',
        () async {
          requirementUnreadable();
          final repository = launch();
          expect(await repository.check(), equals(RequiredUpdateCheck.failed));
          expect(repository.isUpdateRequired, isFalse);

          requires(requirement);
          storeUnreadable();
          final restarted = launch();
          expect(await restarted.check(), equals(RequiredUpdateCheck.failed));
          expect(restarted.isUpdateRequired, isFalse);
        },
      );

      test('never requires an update of an unreadable version', () async {
        requires(requirement);
        storeOffers(offers: true);
        final repository = launch(currentVersion: 'unknown');

        await repository.check();

        expect(repository.isUpdateRequired, isFalse);
      });

      test('lifts a required update once the requirement is gone', () async {
        await confirmRequired();
        final repository = launch();
        expect(repository.isUpdateRequired, isTrue);

        requires(null);
        await repository.check();

        expect(repository.isUpdateRequired, isFalse);
        expect(launch().isUpdateRequired, isFalse);
      });

      test('lifts a required update once the store withdraws it', () async {
        await confirmRequired();
        final repository = launch();

        storeOffers(offers: false);
        await repository.check();

        expect(repository.isUpdateRequired, isFalse);
      });

      test('does nothing without a source', () async {
        await confirmRequired();
        clearInteractions(client);
        final repository = launch(hasSource: false);

        expect(repository.isUpdateRequired, isFalse);
        expect(await repository.check(), equals(RequiredUpdateCheck.skipped));
        verifyNever(
          () => client.fetchRequiredVersion(
            any(),
            platform: any(named: 'platform'),
          ),
        );
      });
    });

    group('check with a hard requirement', () {
      test('requires the update even when the store has none', () async {
        requires(hardRequirement);
        storeOffers(offers: false);
        final repository = launch();

        expect(await repository.check(), equals(RequiredUpdateCheck.required));
        expect(repository.isUpdateRequired, isTrue);
        expect(repository.hasUpdate, isFalse);
        expect(launch().hasUpdate, isFalse);
      });

      test('requires the update when the store cannot be asked', () async {
        requires(hardRequirement);
        storeUnreadable();
        final repository = launch();

        expect(await repository.check(), equals(RequiredUpdateCheck.required));
        expect(repository.isUpdateRequired, isTrue);
        expect(repository.hasUpdate, isTrue);
      });

      test('notices when the store gets the update', () async {
        requires(hardRequirement);
        storeOffers(offers: false);
        await launch().check();

        storeOffers(offers: true);
        final repository = launch();
        await repository.check();

        expect(repository.isUpdateRequired, isTrue);
        expect(repository.hasUpdate, isTrue);
      });

      test('lets the required version itself run', () async {
        requires(hardRequirement);
        storeOffers(offers: false);
        final repository = launch(currentVersion: '1.0.45');

        await repository.check();

        expect(repository.isUpdateRequired, isFalse);
      });

      test('gives the app back once it is softened', () async {
        requires(hardRequirement);
        storeOffers(offers: false);
        await launch().check();
        final repository = launch();
        expect(repository.isUpdateRequired, isTrue);

        requires(requirement);
        await repository.check();

        expect(repository.isUpdateRequired, isFalse);
      });
    });

    group('check interval', () {
      Future<void> expectNextCheckAfter(
        RequiredUpdateRepository repository,
        Duration interval,
      ) async {
        await repository.check();
        expect(requestCount(), equals(1));

        now = now.add(interval - const Duration(seconds: 1));
        expect(await repository.check(), equals(RequiredUpdateCheck.skipped));

        now = now.add(const Duration(seconds: 1));
        await repository.check();
        expect(requestCount(), equals(1));
      }

      test('asks again after 15 minutes while the app may run', () async {
        requires(null);
        await expectNextCheckAfter(launch(), const Duration(minutes: 15));
      });

      test('asks again after 5 minutes while an update is required', () async {
        requires(requirement);
        storeOffers(offers: true);
        await expectNextCheckAfter(launch(), const Duration(minutes: 5));
      });

      test('asks again after 5 minutes when a check failed', () async {
        requirementUnreadable();
        await expectNextCheckAfter(launch(), const Duration(minutes: 5));
      });
    });

    group('isUpdateRequired', () {
      test('survives a restart without a connection', () async {
        await confirmRequired();
        requirementUnreadable();
        now = now.add(const Duration(hours: 23));
        final repository = launch();

        expect(repository.isUpdateRequired, isTrue);
        await repository.check();
        expect(repository.isUpdateRequired, isTrue);
      });

      test('expires a day after it was last confirmed', () async {
        await confirmRequired();
        requirementUnreadable();
        now = now.add(const Duration(hours: 24));
        final repository = launch();

        expect(repository.isUpdateRequired, isFalse);
        await repository.check();
        expect(repository.isUpdateRequired, isFalse);
      });

      test('does not outlast a clock that was set back', () async {
        await confirmRequired();
        now = now.subtract(const Duration(days: 30));

        expect(launch().isUpdateRequired, isFalse);
      });

      test('is over once the update is installed', () async {
        await confirmRequired();

        expect(launch(currentVersion: '1.0.45').isUpdateRequired, isFalse);
      });
    });
  });
}
