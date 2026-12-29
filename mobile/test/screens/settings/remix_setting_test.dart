// ABOUTME: Widget tests for the account-wide "Let people remix my videos"
// ABOUTME: switch: the kind 0 write it triggers and the revert on failure.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/settings/remix_setting.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:profile_repository/profile_repository.dart';

import '../../helpers/test_provider_overrides.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

const _pubkey =
    'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2';

const _silentRelays = UnansweredProfileRelays(['wss://silent.example']);

UserProfile _profile({bool? allowVideoReuse}) => UserProfile(
  pubkey: _pubkey,
  displayName: 'Creator',
  rawData: {
    'display_name': 'Creator',
    divineAllowVideoReuseKey: ?allowVideoReuse,
  },
  createdAt: DateTime(2026),
  eventId: 'a' * 64,
);

void main() {
  group(RemixSetting, () {
    late _MockProfileRepository repository;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUpAll(() {
      registerFallbackValue(_profile());
    });

    setUp(() {
      repository = _MockProfileRepository();
      when(
        () => repository.readProfileForSettingsSave(
          pubkey: _pubkey,
          includeDefaultRelay: true,
          retryDelays: any(named: 'retryDelays'),
        ),
      ).thenAnswer((_) async => (profile: _profile(), conclusive: true));
      when(
        () => repository.readFreshProfile(
          pubkey: _pubkey,
          requireRawKind0: true,
          rawKind0RetryDelays: any(named: 'rawKind0RetryDelays'),
        ),
      ).thenAnswer((_) async => (profile: _profile(), conclusive: true));
    });

    void stubSave(Future<UserProfile> Function() answer) {
      when(
        () => repository.saveProfileEvent(
          useLatestProfileFields: true,
          shouldPublish: any(named: 'shouldPublish'),
          displayName: any(named: 'displayName'),
          about: any(named: 'about'),
          website: any(named: 'website'),
          picture: any(named: 'picture'),
          banner: any(named: 'banner'),
          allowVideoReuse: any(named: 'allowVideoReuse'),
          currentProfile: any(named: 'currentProfile'),
        ),
      ).thenAnswer((_) => answer());
    }

    /// Answers the load's read and each save's seed read from [answer].
    void stubRead(Future<FreshProfileRead> Function() answer) {
      when(
        () => repository.readProfileForSettingsSave(
          pubkey: _pubkey,
          includeDefaultRelay: true,
          retryDelays: any(named: 'retryDelays'),
        ),
      ).thenAnswer((_) => answer());
      when(
        () => repository.readFreshProfile(
          pubkey: _pubkey,
          requireRawKind0: true,
          rawKind0RetryDelays: any(named: 'rawKind0RetryDelays'),
        ),
      ).thenAnswer((_) => answer());
    }

    /// [settle] is false while a read is pending: the spinner animates
    /// forever, so `pumpAndSettle` would never return.
    Future<void> pumpSetting(WidgetTester tester, {bool settle = true}) async {
      await tester.pumpWidget(
        testMaterialApp(
          home: const Scaffold(body: RemixSetting()),
          mockAuthService: createMockAuthService(
            authState: AuthState.authenticated,
            currentPublicKeyHex: _pubkey,
          ),
          mockProfileRepository: repository,
          additionalOverrides: [
            currentAuthStateProvider.overrideWithValue(
              AuthState.authenticated,
            ),
          ],
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
      }
    }

    DivineSwitch remixSwitch(WidgetTester tester) =>
        tester.widget<DivineSwitch>(find.byType(DivineSwitch));

    group('renders', () {
      testWidgets('shows the title and subtitle', (tester) async {
        await pumpSetting(tester);

        expect(find.text(l10n.remixSettingAllowTitle), findsOneWidget);
        expect(find.text(l10n.remixSettingAllowSubtitle), findsOneWidget);
      });

      testWidgets('reflects a blocked account', (tester) async {
        when(
          () => repository.readProfileForSettingsSave(
            pubkey: _pubkey,
            includeDefaultRelay: true,
          ),
        ).thenAnswer(
          (_) async =>
              (profile: _profile(allowVideoReuse: false), conclusive: true),
        );

        await pumpSetting(tester);

        expect(remixSwitch(tester).value, isFalse);
        expect(remixSwitch(tester).onChanged, isNotNull);
      });

      testWidgets('is on and editable for an account with no kind 0', (
        tester,
      ) async {
        when(
          () => repository.readProfileForSettingsSave(
            pubkey: _pubkey,
            includeDefaultRelay: true,
          ),
        ).thenAnswer((_) async => (profile: null, conclusive: true));

        await pumpSetting(tester);

        expect(remixSwitch(tester).value, isTrue);
        expect(remixSwitch(tester).onChanged, isNotNull);
      });

      testWidgets('shows a spinner, not the switch, until the profile is '
          'read', (tester) async {
        final read = Completer<FreshProfileRead>();
        stubRead(() => read.future);

        await pumpSetting(tester, settle: false);

        expect(find.byType(DivineSwitch), findsNothing);
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        read.complete(
          (profile: _profile(allowVideoReuse: false), conclusive: true),
        );
        await tester.pumpAndSettle();
        expect(remixSwitch(tester).value, isFalse);
        expect(remixSwitch(tester).onChanged, isNotNull);
      });

      testWidgets('shows nothing that animates when no account can be read', (
        tester,
      ) async {
        await tester.pumpWidget(
          testMaterialApp(
            home: const Scaffold(body: RemixSetting()),
            mockAuthService: createMockAuthService(
              authState: AuthState.authenticated,
            ),
            mockProfileRepository: repository,
            additionalOverrides: [
              currentAuthStateProvider.overrideWithValue(
                AuthState.authenticated,
              ),
            ],
          ),
        );
        // A pending row must not spin forever: with no account to read,
        // the load never starts.
        await tester.pumpAndSettle();

        expect(find.byType(DivineCircularProgressIndicator), findsNothing);
        expect(find.byType(DivineSwitch), findsNothing);
        verifyNever(
          () => repository.readProfileForSettingsSave(
            pubkey: any(named: 'pubkey'),
            includeDefaultRelay: any(named: 'includeDefaultRelay'),
          ),
        );
      });

      testWidgets('a failed read hides the switch and offers a retry', (
        tester,
      ) async {
        stubRead(() async => (profile: null, conclusive: false));

        await pumpSetting(tester);

        expect(find.byType(DivineSwitch), findsNothing);
        expect(find.text(l10n.commonSomethingWentWrong), findsOneWidget);
        expect(
          find.widgetWithText(DivineButton, l10n.commonRetry),
          findsOneWidget,
        );
      });

      testWidgets('a relay that does not answer the load is named, with a '
          'retry and the relay list', (tester) async {
        stubRead(
          () async =>
              throw const ProfileRelaysUnansweredException(_silentRelays),
        );

        await pumpSetting(tester);

        expect(find.byType(DivineSwitch), findsNothing);
        expect(find.text(l10n.remixSettingAllowTitle), findsOneWidget);
        expect(
          find.text(l10n.profileRelaysUnanswered(1, 'silent.example')),
          findsOneWidget,
        );
        expect(find.text(l10n.commonSomethingWentWrong), findsNothing);
        expect(
          tester.takeAnnouncements().map((a) => a.message),
          [l10n.profileRelaysUnanswered(1, 'silent.example')],
        );
        expect(
          find.widgetWithText(DivineButton, l10n.commonRetry),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(DivineButton, l10n.relaysManageAction),
          findsOneWidget,
        );
      });
    });

    group('search', () {
      testWidgets('is one search target from loading to loaded', (
        tester,
      ) async {
        final read = Completer<FreshProfileRead>();
        stubRead(() => read.future);
        final target = find.byWidgetPredicate(
          (widget) =>
              widget is SettingsSearchTarget &&
              widget.id == SettingsSearchItem.remixSettingAllowTitle.name,
        );

        await pumpSetting(tester, settle: false);
        expect(target, findsOneWidget);
        final loading = tester.state(target);

        read.complete((profile: _profile(), conclusive: true));
        await tester.pumpAndSettle();
        expect(find.byType(DivineSwitch), findsOneWidget);
        expect(tester.state(target), same(loading));
      });
    });

    group('interactions', () {
      testWidgets('retry reads the profile again and shows the switch', (
        tester,
      ) async {
        final reads = <FreshProfileRead>[
          (profile: null, conclusive: false),
          (profile: _profile(allowVideoReuse: false), conclusive: true),
        ];
        stubRead(() async => reads.removeAt(0));
        await pumpSetting(tester);
        expect(find.byType(DivineSwitch), findsNothing);

        await tester.tap(find.widgetWithText(DivineButton, l10n.commonRetry));
        await tester.pumpAndSettle();

        verify(
          () => repository.readProfileForSettingsSave(
            pubkey: _pubkey,
            includeDefaultRelay: true,
          ),
        ).called(2);
        expect(remixSwitch(tester).value, isFalse);
        expect(find.text(l10n.commonSomethingWentWrong), findsNothing);
      });

      testWidgets('turning it off publishes the block', (tester) async {
        stubSave(() async => _profile(allowVideoReuse: false));
        await pumpSetting(tester);
        expect(remixSwitch(tester).value, isTrue);

        await tester.tap(find.byType(DivineSwitch));
        await tester.pumpAndSettle();

        verify(
          () => repository.saveProfileEvent(
            useLatestProfileFields: true,
            shouldPublish: any(named: 'shouldPublish'),
            displayName: 'Creator',
            about: any(named: 'about'),
            website: any(named: 'website'),
            picture: any(named: 'picture'),
            banner: any(named: 'banner'),
            allowVideoReuse: false,
            currentProfile: _profile(),
          ),
        ).called(1);
        expect(remixSwitch(tester).value, isFalse);
      });

      testWidgets('a failed save reverts the switch and says so', (
        tester,
      ) async {
        stubSave(
          () async => throw const ProfilePublishFailedException('rejected'),
        );
        await pumpSetting(tester);

        await tester.tap(find.byType(DivineSwitch));
        await tester.pumpAndSettle();

        expect(remixSwitch(tester).value, isTrue);
        expect(find.text(l10n.remixSettingSaveFailed), findsOneWidget);
      });

      testWidgets('an inconclusive save read reverts and shows setting copy', (
        tester,
      ) async {
        await pumpSetting(tester);
        stubRead(() async => (profile: null, conclusive: false));

        await tester.tap(find.byType(DivineSwitch));
        await tester.pumpAndSettle();

        expect(remixSwitch(tester).value, isTrue);
        expect(find.text(l10n.remixSettingSaveFailed), findsOneWidget);
        expect(find.text(l10n.profileSetupPublishFailed), findsNothing);
        verifyNever(
          () => repository.saveProfileEvent(
            useLatestProfileFields: true,
            shouldPublish: any(named: 'shouldPublish'),
            displayName: any(named: 'displayName'),
            about: any(named: 'about'),
            website: any(named: 'website'),
            picture: any(named: 'picture'),
            banner: any(named: 'banner'),
            allowVideoReuse: any(named: 'allowVideoReuse'),
            currentProfile: any(named: 'currentProfile'),
          ),
        );
      });

      testWidgets('a relay that does not answer the save is named under the '
          'reverted switch until the next try', (tester) async {
        await pumpSetting(tester);
        stubRead(
          () async =>
              throw const ProfileRelaysUnansweredException(_silentRelays),
        );
        stubSave(() async => _profile(allowVideoReuse: false));
        final notice = find.text(
          l10n.profileRelaysUnanswered(1, 'silent.example'),
        );

        await tester.tap(find.byType(DivineSwitch));
        await tester.pumpAndSettle();

        expect(remixSwitch(tester).value, isTrue);
        expect(notice, findsOneWidget);
        expect(
          find.widgetWithText(DivineButton, l10n.relaysManageAction),
          findsOneWidget,
        );
        expect(find.byType(SnackBar), findsNothing);
        expect(
          tester.takeAnnouncements().map((a) => a.message),
          [l10n.profileRelaysUnanswered(1, 'silent.example')],
        );

        stubRead(() async => (profile: _profile(), conclusive: true));
        await tester.tap(find.byType(DivineSwitch));
        await tester.pumpAndSettle();

        expect(remixSwitch(tester).value, isFalse);
        expect(notice, findsNothing);
      });

      testWidgets('a silent Divine relay is not offered for removal', (
        tester,
      ) async {
        await pumpSetting(tester);
        stubRead(
          () async => throw const ProfileRelaysUnansweredException(
            UnansweredProfileRelays(
              ['wss://relay.divine.test'],
              includesDefaultRelay: true,
            ),
          ),
        );

        await tester.tap(find.byType(DivineSwitch));
        await tester.pumpAndSettle();

        expect(find.text(l10n.profileDivineRelayUnanswered), findsOneWidget);
        expect(find.text(l10n.relaysManageAction), findsNothing);
      });

      testWidgets('an offline save names the network', (tester) async {
        stubSave(
          () async => throw const NoRelaysConnectedException('offline'),
        );
        await pumpSetting(tester);

        await tester.tap(find.byType(DivineSwitch));
        await tester.pumpAndSettle();

        expect(remixSwitch(tester).value, isTrue);
        expect(find.text(l10n.profileSetupNoRelaysConnected), findsOneWidget);
      });
    });
  });
}
