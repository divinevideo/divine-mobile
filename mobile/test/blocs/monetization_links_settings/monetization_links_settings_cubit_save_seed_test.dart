// ABOUTME: Saves support links through a real ProfileRepository while the
// ABOUTME: relay copy of the profile changes behind the open screen.

import 'dart:convert';

import 'package:db_client/db_client.dart' hide Filter, ProfileStats;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/monetization_links_settings/monetization_links_settings_cubit.dart';
import 'package:openvine/blocs/monetization_links_settings/monetization_links_settings_state.dart';
import 'package:profile_repository/profile_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockHttpClient extends Mock implements Client {}

const List<MonetizationLinkProvider> _tips = [
  MonetizationLinkProvider.cashApp,
  MonetizationLinkProvider.paypal,
  MonetizationLinkProvider.venmo,
];

const _hiddenPatreon = MonetizationLink(
  provider: MonetizationLinkProvider.patreon,
  category: MonetizationLinkCategory.subscription,
  url: 'https://www.patreon.com/creator',
  enabled: true,
);

void main() {
  group('$MonetizationLinksSettingsCubit save seed', () {
    final pubkey = testPubkeyFromSeed(1);

    Event kind0(
      Map<String, dynamic> content, {
      required int createdAt,
    }) => Event(pubkey, 0, const [], jsonEncode(content), createdAt: createdAt);

    // What the screen reads when it opens.
    final openedCopy = kind0({
      'display_name': 'Opened name',
      'about': 'Opened bio',
      'website': 'https://example.com/opened',
      'picture': 'https://example.com/opened.png',
      'banner': 'https://example.com/opened-banner.png',
    }, createdAt: 1790000000);

    // What another device publishes while the screen is open.
    final newerCopy = kind0({
      'display_name': 'Newer name',
      'about': 'Newer bio',
      'website': 'https://example.com/newer',
      'picture': 'https://example.com/newer.png',
      'banner': 'https://example.com/newer-banner.png',
      divineMonetizationLinksKey: [_hiddenPatreon.toJson()],
    }, createdAt: 1790000100);

    late AppDatabase db;
    late _MockNostrClient client;
    late ProfileRepository repository;
    late Event relayCopy;

    setUpAll(() {
      registerFallbackValue(<Filter>[]);
    });

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      client = _MockNostrClient();
      repository = ProfileRepository(
        nostrClient: client,
        userProfilesDao: db.userProfilesDao,
        httpClient: _MockHttpClient(),
        pendingProfileSavesDao: db.pendingProfileSavesDao,
      );
      relayCopy = openedCopy;
      when(() => client.publicKey).thenReturn(pubkey);
      when(
        () => client.queryEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer((_) async => <Event>[]);
      when(
        () => client.readCurrentVersion(kind: 0, pubkey: pubkey),
      ).thenAnswer((_) async => CurrentVersionFound(relayCopy));
      when(
        () => client.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
          tags: any(named: 'tags'),
          requireDefaultRelay: any(named: 'requireDefaultRelay'),
        ),
      ).thenAnswer(
        (invocation) async => PublishSuccess(
          event: Event(
            pubkey,
            0,
            (invocation.namedArguments[#tags] as List<List<String>>?) ??
                const [],
            jsonEncode(invocation.namedArguments[#profileContent]),
          ),
        ),
      );
    });

    tearDown(() async => db.close());

    Map<String, dynamic> publishedContent() =>
        verify(
              () => client.sendProfileAwaitOk(
                profileContent: captureAny(named: 'profileContent'),
                tags: any(named: 'tags'),
                requireDefaultRelay: any(named: 'requireDefaultRelay'),
              ),
            ).captured.single
            as Map<String, dynamic>;

    Future<MonetizationLinksSettingsCubit> openAndEditCashApp({
      MonetizationAnalyticsSink? track,
    }) async {
      final cubit = MonetizationLinksSettingsCubit(
        repository: repository,
        pubkey: pubkey,
        visibleProviders: _tips,
        trackConfiguredLink: track ?? (_) {},
        onProfileSaved: (_) {},
      );
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.loadStatus, MonetizationLinksSettingsLoadStatus.ready);
      cubit
        ..setEnabled(MonetizationLinkProvider.cashApp, true)
        ..setValue(MonetizationLinkProvider.cashApp, r'$creator');
      return cubit;
    }

    test('keeps profile fields another device saved while the screen was '
        'open', () async {
      final cubit = await openAndEditCashApp();
      relayCopy = newerCopy;

      await cubit.save();

      expect(cubit.state.status, MonetizationLinksSettingsSaveStatus.success);
      final content = publishedContent();
      expect(content['display_name'], 'Newer name');
      expect(content['about'], 'Newer bio');
      expect(content['website'], 'https://example.com/newer');
      expect(content['picture'], 'https://example.com/newer.png');
      expect(content['banner'], 'https://example.com/newer-banner.png');
    });

    test(
      'keeps newer cached metadata when connected relays lag behind and '
      'their copy has no tags',
      () async {
        final cubit = await openAndEditCashApp();
        await repository.cacheProfile(UserProfile.fromNostrEvent(newerCopy));

        await cubit.save();

        expect(cubit.state.status, MonetizationLinksSettingsSaveStatus.success);
        final content = publishedContent();
        expect(content['display_name'], 'Newer name');
        expect(content['about'], 'Newer bio');
        final links = (content[divineMonetizationLinksKey] as List)
            .cast<Map<String, dynamic>>()
            .map(MonetizationLink.fromJson)
            .map((link) => link.provider);
        expect(
          links,
          containsAll([
            MonetizationLinkProvider.patreon,
            MonetizationLinkProvider.cashApp,
          ]),
        );
      },
    );

    test('keeps a hidden provider link another device added while the '
        'screen was open', () async {
      final cubit = await openAndEditCashApp();
      relayCopy = newerCopy;

      await cubit.save();

      final links = (publishedContent()[divineMonetizationLinksKey] as List)
          .cast<Map<String, dynamic>>()
          .map(MonetizationLink.fromJson)
          .map((link) => link.provider);
      expect(
        links,
        containsAll([
          MonetizationLinkProvider.patreon,
          MonetizationLinkProvider.cashApp,
        ]),
      );
    });

    test('keeps a shown provider the user did not touch when another device '
        'changed it while the screen was open', () async {
      const oldPaypal = MonetizationLink(
        provider: MonetizationLinkProvider.paypal,
        category: MonetizationLinkCategory.tip,
        url: 'https://paypal.me/old',
        enabled: true,
      );
      const newPaypal = MonetizationLink(
        provider: MonetizationLinkProvider.paypal,
        category: MonetizationLinkCategory.tip,
        url: 'https://paypal.me/new',
        enabled: true,
      );
      relayCopy = kind0({
        'display_name': 'Opened name',
        divineMonetizationLinksKey: [oldPaypal.toJson()],
      }, createdAt: 1790000000);
      final cubit = await openAndEditCashApp();
      relayCopy = kind0({
        'display_name': 'Newer name',
        divineMonetizationLinksKey: [newPaypal.toJson()],
      }, createdAt: 1790000100);

      await cubit.save();

      final links = (publishedContent()[divineMonetizationLinksKey] as List)
          .cast<Map<String, dynamic>>()
          .map(MonetizationLink.fromJson)
          .toList();
      expect(
        links.map((link) => (link.provider, link.url)),
        containsAll([
          (MonetizationLinkProvider.paypal, newPaypal.url),
          (MonetizationLinkProvider.cashApp, r'https://cash.app/$creator'),
        ]),
      );
    });

    test('removes a link the user turned off', () async {
      const paypal = MonetizationLink(
        provider: MonetizationLinkProvider.paypal,
        category: MonetizationLinkCategory.tip,
        url: 'https://paypal.me/creator',
        enabled: true,
      );
      relayCopy = kind0({
        'display_name': 'Opened name',
        divineMonetizationLinksKey: [paypal.toJson()],
      }, createdAt: 1790000000);
      final cubit = await openAndEditCashApp();
      cubit.setEnabled(MonetizationLinkProvider.paypal, false);

      await cubit.save();

      final providers = (publishedContent()[divineMonetizationLinksKey] as List)
          .cast<Map<String, dynamic>>()
          .map(MonetizationLink.fromJson)
          .map((link) => link.provider);
      expect(providers, [MonetizationLinkProvider.cashApp]);
    });

    test('keeps a link another device added for a provider the user typed into '
        'but left off', () async {
      const venmo = MonetizationLink(
        provider: MonetizationLinkProvider.venmo,
        category: MonetizationLinkCategory.tip,
        url: 'https://venmo.com/u/creator',
        enabled: true,
      );
      final cubit = await openAndEditCashApp();
      cubit.setValue(MonetizationLinkProvider.venmo, 'draft');
      relayCopy = kind0({
        'display_name': 'Newer name',
        divineMonetizationLinksKey: [venmo.toJson()],
      }, createdAt: 1790000100);

      await cubit.save();

      final links = (publishedContent()[divineMonetizationLinksKey] as List)
          .cast<Map<String, dynamic>>()
          .map(MonetizationLink.fromJson);
      expect(
        links.map((link) => (link.provider, link.url)),
        containsAll([(MonetizationLinkProvider.venmo, venmo.url)]),
      );
    });

    test('reports only the shown links the save published', () async {
      const paypal = MonetizationLink(
        provider: MonetizationLinkProvider.paypal,
        category: MonetizationLinkCategory.tip,
        url: 'https://paypal.me/creator',
        enabled: true,
      );
      relayCopy = kind0({
        'display_name': 'Opened name',
        divineMonetizationLinksKey: [paypal.toJson()],
      }, createdAt: 1790000000);
      final tracked = <MonetizationLinkProvider>[];
      final cubit = await openAndEditCashApp(
        track: (link) => tracked.add(link.provider),
      );
      // Another device removes PayPal while this screen still shows it.
      relayCopy = kind0({
        'display_name': 'Newer name',
      }, createdAt: 1790000100);

      await cubit.save();

      expect(tracked, [MonetizationLinkProvider.cashApp]);
    });

    test('does not report a published link of a provider this build '
        'hides', () async {
      relayCopy = newerCopy;
      final tracked = <MonetizationLinkProvider>[];
      final cubit = await openAndEditCashApp(
        track: (link) => tracked.add(link.provider),
      );

      await cubit.save();

      expect(
        cubit.state.currentProfile!.enabledMonetizationLinks.map(
          (link) => link.provider,
        ),
        contains(MonetizationLinkProvider.patreon),
      );
      expect(tracked, [MonetizationLinkProvider.cashApp]);
    });

    test('still publishes a save the user started when the screen closes '
        'before it goes out', () async {
      final cubit = await openAndEditCashApp();
      relayCopy = newerCopy;

      final save = cubit.save();
      await cubit.close();
      await save;

      expect(publishedContent()['display_name'], 'Newer name');
    });

    test('publishes nothing and names the relay when one does not answer '
        'the save-time read', () async {
      final cubit = await openAndEditCashApp();
      when(() => client.defaultRelayUrl).thenReturn('wss://default.example');
      when(
        () => client.readCurrentVersion(kind: 0, pubkey: pubkey),
      ).thenAnswer(
        (_) async => const CurrentVersionFailed(
          noRelay: false,
          answeredRelays: ['wss://answering.example'],
          unansweredRelays: ['wss://silent.example'],
        ),
      );

      await cubit.save();

      expect(
        cubit.state.failure,
        MonetizationLinksSettingsSaveFailure.relaysUnanswered,
      );
      expect(
        cubit.state.unansweredRelays,
        const UnansweredProfileRelays(['wss://silent.example']),
      );
      verifyNever(
        () => client.sendProfileAwaitOk(
          profileContent: any(named: 'profileContent'),
          tags: any(named: 'tags'),
          requireDefaultRelay: any(named: 'requireDefaultRelay'),
        ),
      );
    });
  });
}
