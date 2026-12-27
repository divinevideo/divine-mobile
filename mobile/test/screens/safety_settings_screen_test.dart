// ABOUTME: Widget tests for SafetySettingsScreen UI and functionality.
// ABOUTME: Covers the content-safety shell, moderation toggles, and blocked users list.

import 'package:badge_repository/badge_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/repositories/badge_claimant_rules.dart';
import 'package:openvine/screens/safety_settings_screen.dart';
import 'package:openvine/services/account_label_service.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/content_reporting_service.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/dm_video_blur_preference_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/scroll.dart';
import '../helpers/test_pubkeys.dart';

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {
  final Set<String> _runtimeBlocklist = {};
  bool publishUnblockConfirmed = true;

  @override
  Set<String> get runtimeBlockedUsers => Set.unmodifiable(_runtimeBlocklist);

  /// The `SafetySettingsCubit` subscribes to this stream to refresh the
  /// blocked-users list reactively. Tests don't need to emit on it; an empty
  /// broadcast stream keeps the subscription happy without firing events.
  @override
  Stream<ContentPolicyState> get stateStream =>
      const Stream<ContentPolicyState>.empty();

  @override
  Future<bool> blockUser(String pubkey, {String? ourPubkey}) async {
    _runtimeBlocklist.add(pubkey);
    return true;
  }

  @override
  Future<bool> unblockUser(String pubkey) async {
    _runtimeBlocklist.remove(pubkey);
    return publishUnblockConfirmed;
  }

  @override
  bool isBlocked(String pubkey) => _runtimeBlocklist.contains(pubkey);
}

class _MockVideoEventService extends Mock implements VideoEventService {
  @override
  int filterAdultContentFromExistingVideos() => 0;
}

class _MockContentReportingService extends Mock
    implements ContentReportingService {}

class _MockAccountLabelService extends Mock implements AccountLabelService {
  @override
  Set<ContentLabel> get accountLabels => const {};

  @override
  bool get hasAccountLabels => false;

  @override
  Future<void> initialize() async {}
}

class _MockModerationLabelService extends Mock
    implements ModerationLabelService {}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockAgeVerificationService extends Mock
    implements AgeVerificationService {
  bool adultVerified = false;
  bool matureVerified = false;

  @override
  bool get isAdultContentVerified => adultVerified;

  @override
  bool get isMatureContentVerified => matureVerified;

  @override
  bool get isAwaitingAccountStatus => false;

  @override
  Future<void> initialize() async {}
}

class _MockContentFilterService extends Mock implements ContentFilterService {
  @override
  bool get isInitialized => true;

  @override
  Future<void> initialize() async {}

  @override
  Map<ContentLabel, ContentFilterPreference> get allPreferences => {};
}

void main() {
  group('SafetySettingsScreen Widget Tests', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _MockContentBlocklistRepository mockBlocklistRepository;
    late _MockContentReportingService mockReportingService;
    late _MockAccountLabelService mockAccountLabelService;
    late _MockModerationLabelService mockModerationLabelService;
    late _MockFollowRepository mockFollowRepository;
    late _MockAgeVerificationService mockAgeVerificationService;
    late _MockContentFilterService mockContentFilterService;
    late _MockVideoEventService mockVideoEventService;
    late DivineHostFilterService divineHostFilterService;
    late VideoProvenanceFilterService provenanceFilterService;
    late DmVideoBlurPreferenceService blurService;
    const blockedPubkey =
        'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
    const labelerPubkey =
        'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      mockBlocklistRepository = _MockContentBlocklistRepository();
      mockReportingService = _MockContentReportingService();
      mockAccountLabelService = _MockAccountLabelService();
      mockModerationLabelService = _MockModerationLabelService();
      mockFollowRepository = _MockFollowRepository();
      mockAgeVerificationService = _MockAgeVerificationService();
      mockContentFilterService = _MockContentFilterService();
      mockVideoEventService = _MockVideoEventService();
      divineHostFilterService = DivineHostFilterService(prefs);
      provenanceFilterService = VideoProvenanceFilterService(prefs);
      blurService = DmVideoBlurPreferenceService(prefs, account: 'a' * 64);

      when(
        () => mockModerationLabelService.ensureLoaded(),
      ).thenAnswer((_) async {});
      when(
        () => mockModerationLabelService.divineModerationPubkeyHex,
      ).thenReturn(ModerationLabelService.fallbackModerationPubkeyHex);
      when(
        () => mockModerationLabelService.isDivineLabelerSubscribed,
      ).thenReturn(true);
      when(() => mockModerationLabelService.customLabelers).thenReturn({});
      when(
        () => mockModerationLabelService.subscribedLabelers,
      ).thenReturn({ModerationLabelService.fallbackModerationPubkeyHex});
      when(
        () => mockModerationLabelService.isFollowingModerationEnabled,
      ).thenReturn(false);
      when(
        () => mockModerationLabelService.addLabeler(any()),
      ).thenAnswer((_) async {});
      when(
        () => mockModerationLabelService.removeLabeler(any()),
      ).thenAnswer((_) async {});
      when(
        () => mockModerationLabelService.setFollowingModerationEnabled(
          any(),
          followedPubkeys: any(named: 'followedPubkeys'),
        ),
      ).thenAnswer((_) async {});

      when(
        () => mockFollowRepository.followingPubkeys,
      ).thenReturn(['followed_pubkey_1', 'followed_pubkey_2']);
      when(
        () => mockFollowRepository.followingStream,
      ).thenAnswer((_) => const Stream<List<String>>.empty());
    });

    Widget createTestWidget({
      BadgeClaimantRules? badgeRules,
      bool isProtectedMinor = false,
      Map<String, UserProfile?> profiles = const {},
    }) {
      final container = ProviderContainer(
        overrides: [
          badgeClaimantRulesProvider.overrideWithValue(badgeRules),
          contentBlocklistRepositoryProvider.overrideWithValue(
            mockBlocklistRepository,
          ),
          // contentReportingServiceProvider is async, so wrap in AsyncValue
          contentReportingServiceProvider.overrideWith(
            (ref) async => mockReportingService,
          ),
          accountLabelServiceProvider.overrideWithValue(
            mockAccountLabelService,
          ),
          moderationLabelServiceProvider.overrideWithValue(
            mockModerationLabelService,
          ),
          followRepositoryProvider.overrideWithValue(mockFollowRepository),
          ageVerificationServiceProvider.overrideWithValue(
            mockAgeVerificationService,
          ),
          contentFilterServiceProvider.overrideWithValue(
            mockContentFilterService,
          ),
          videoEventServiceProvider.overrideWithValue(mockVideoEventService),
          divineHostFilterServiceProvider.overrideWithValue(
            divineHostFilterService,
          ),
          videoProvenanceFilterServiceProvider.overrideWithValue(
            provenanceFilterService,
          ),
          dmVideoBlurPreferenceServiceProvider.overrideWithValue(blurService),
          isProtectedMinorProvider.overrideWithValue(isProtectedMinor),
          userProfileReactiveProvider.overrideWith(
            (ref, pubkey) => Stream.value(profiles[pubkey]),
          ),
          blockedUserProfileProvider.overrideWith(
            (ref, pubkey) => Stream.value(profiles[pubkey]),
          ),
          blockedUserProfilesProvider.overrideWith(
            (ref, pubkeys) async => {
              for (final pubkey in pubkeys) pubkey: ?profiles[pubkey],
            },
          ),
        ],
      );

      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          home: const SafetySettingsScreen(),
        ),
      );
    }

    testWidgets('should display the content safety title in app bar', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsContentSafetyTitle), findsOneWidget);
    });

    testWidgets(
      'stopping automatic blocking keeps previous individual blocks',
      (tester) async {
        final badge = BadgeCoordinate(pubkey: 'd' * 64, identifier: 'badge');
        await mockBlocklistRepository.blockUser(blockedPubkey);
        final rules = BadgeClaimantRules(
          owner: 'a' * 64,
          preferences: await SharedPreferences.getInstance(),
          blocks: mockBlocklistRepository,
          isCurrent: () => true,
          loadClaimants: (_) async => <String>{},
        );
        await rules.enable(badge, alreadyHandled: {blockedPubkey});
        await tester.pumpWidget(createTestWidget(badgeRules: rules));
        await tester.pumpAndSettle();
        final remove = find.text(l10n.badgesActionRemove);
        await scrollUntilTappable(tester, remove, 180);
        expect(find.text(badge.identifier), findsOneWidget);
        expect(
          find.text(NostrKeyUtils.npubOrHex(badge.pubkey)),
          findsOneWidget,
        );
        await tester.tap(remove);
        await tester.pumpAndSettle();
        expect(rules.enabled, isEmpty);
        expect(find.text(badge.identifier), findsNothing);
        await rules.close();
        expect(
          mockBlocklistRepository.runtimeBlockedUsers,
          contains(blockedPubkey),
        );
      },
    );

    Future<BadgeClaimantRules> enableRules(List<String> identifiers) async {
      final rules = BadgeClaimantRules(
        owner: testPubkeyFromSeed(1),
        preferences: await SharedPreferences.getInstance(),
        blocks: mockBlocklistRepository,
        isCurrent: () => true,
        loadClaimants: (_) async => <String>{},
      );
      for (final identifier in identifiers) {
        await rules.enable(
          BadgeCoordinate(
            pubkey: testPubkeyFromSeed(2),
            identifier: identifier,
          ),
          alreadyHandled: const {},
        );
      }
      return rules;
    }

    testWidgets('leaves the badge section out when no rule is on', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(badgeRules: await enableRules([])),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(l10n.safetySettingsNoBlockedUsers),
        200,
      );

      expect(find.text(l10n.badgeAutoBlockTitle), findsNothing);
      expect(find.text(l10n.badgeAutoBlockHelp), findsNothing);
    });

    testWidgets('keeps the text of a single badge rule out of its button', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final rules = await enableRules(['night-owl']);
      await tester.pumpWidget(createTestWidget(badgeRules: rules));
      await tester.pumpAndSettle();
      final help = find.text(l10n.badgeAutoBlockHelp);
      await scrollUntilTappable(tester, help, 180);

      expect(
        tester.getSemantics(help),
        isSemantics(isButton: false, hasTapAction: false),
      );
      semantics.dispose();
    });

    testWidgets('names the badge on each remove button for screen readers', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final rules = await enableRules(['night-owl', 'early-bird']);
      await tester.pumpWidget(createTestWidget(badgeRules: rules));
      await tester.pumpAndSettle();
      final remove = find.bySemanticsLabel(
        '${l10n.badgesActionRemove}, early-bird',
      );
      await scrollUntilTappable(tester, remove, 180);

      expect(
        tester.getSemantics(remove),
        isSemantics(isButton: true, hasTapAction: true),
      );
      tester.semantics.tap(
        find.semantics.byLabel('${l10n.badgesActionRemove}, early-bird'),
      );
      await tester.pumpAndSettle();
      expect(rules.enabled.map((badge) => badge.identifier), ['night-owl']);
      semantics.dispose();
    });

    testWidgets('says so when a badge rule could not be removed', (
      tester,
    ) async {
      final rules = await enableRules(['night-owl']);
      await tester.pumpWidget(createTestWidget(badgeRules: rules));
      await tester.pumpAndSettle();
      final remove = find.text(l10n.badgesActionRemove);
      await scrollUntilTappable(tester, remove, 180);
      await rules.close();

      await tester.tap(remove);
      await tester.pumpAndSettle();

      expect(find.text(l10n.commonSomethingWentWrong), findsOneWidget);
      expect(find.text('night-owl'), findsOneWidget);
    });

    testWidgets('lines badge rules up with the rest of the list', (
      tester,
    ) async {
      final rules = await enableRules(['night-owl']);
      await tester.pumpWidget(createTestWidget(badgeRules: rules));
      await tester.pumpAndSettle();
      final name = find.text('night-owl');
      await scrollUntilTappable(tester, name, 180);

      final header = tester.getTopLeft(
        find.descendant(
          of: _sectionHeader(l10n.safetySettingsBlockedUsers),
          matching: find.byType(Text),
        ),
      );
      for (final text in [
        find.text(l10n.badgeAutoBlockTitle),
        find.text(l10n.badgeAutoBlockHelp),
        name,
      ]) {
        expect(tester.getTopLeft(text).dx, header.dx);
      }
    });

    testWidgets('should display the blocked users section header', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        _sectionHeader(l10n.safetySettingsBlockedUsers),
        200,
      );

      expect(_sectionHeader(l10n.safetySettingsBlockedUsers), findsOneWidget);
    });

    testWidgets('blocked users without profiles keep a full npub identifier', (
      tester,
    ) async {
      await mockBlocklistRepository.blockUser(blockedPubkey);

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final npub = NostrKeyUtils.encodePubKey(blockedPubkey);
      await tester.scrollUntilVisible(find.text(npub), 200);

      expect(
        find.text(UserProfile.defaultDisplayNameFor(blockedPubkey)),
        findsOneWidget,
      );
      expect(find.text(npub), findsOneWidget);
    });

    testWidgets('confirms an unblock once the mute list is sent', (
      tester,
    ) async {
      await mockBlocklistRepository.blockUser(blockedPubkey);
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final unblock = find.text(l10n.safetySettingsUnblock);
      await scrollUntilTappable(tester, unblock, 200);
      await tester.tap(unblock);
      await tester.pumpAndSettle();

      expect(unblock, findsNothing);
      expect(find.text(l10n.safetySettingsUserUnblocked), findsOneWidget);
      expect(
        find.text(l10n.relaySettingsSavedLocallyPublishPending),
        findsNothing,
      );
    });

    testWidgets('shows a pending notice when an unblock only saves locally', (
      tester,
    ) async {
      await mockBlocklistRepository.blockUser(blockedPubkey);
      mockBlocklistRepository.publishUnblockConfirmed = false;
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final unblock = find.text(l10n.safetySettingsUnblock);
      await scrollUntilTappable(tester, unblock, 200);
      await tester.tap(unblock);
      await tester.pumpAndSettle();

      expect(unblock, findsNothing);
      expect(find.text(l10n.safetySettingsUserUnblocked), findsNothing);
      expect(
        find.text(l10n.relaySettingsSavedLocallyPublishPending),
        findsOneWidget,
      );
    });

    testWidgets('blocked users show their real name and nip05', (
      tester,
    ) async {
      await mockBlocklistRepository.blockUser(blockedPubkey);

      await tester.pumpWidget(
        createTestWidget(
          profiles: {
            blockedPubkey: UserProfile(
              pubkey: blockedPubkey,
              displayName: 'Loud Neighbour',
              nip05: '_@loud.divine.video',
              rawData: const {},
              createdAt: DateTime.utc(2026),
              eventId: 'blocked-profile-event',
            ),
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Loud Neighbour'), 200);

      expect(find.text('Loud Neighbour'), findsOneWidget);
      expect(find.text('@loud'), findsOneWidget);
      expect(
        find.text(UserProfile.defaultDisplayNameFor(blockedPubkey)),
        findsNothing,
      );
    });

    testWidgets(
      'custom labelers without profiles keep a full npub identifier',
      (tester) async {
        when(
          () => mockModerationLabelService.customLabelers,
        ).thenReturn({labelerPubkey});
        when(() => mockModerationLabelService.subscribedLabelers).thenReturn({
          ModerationLabelService.fallbackModerationPubkeyHex,
          labelerPubkey,
        });

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final npub = NostrKeyUtils.encodePubKey(labelerPubkey);
        await tester.scrollUntilVisible(find.text(npub), 200);

        expect(
          find.text(UserProfile.defaultDisplayNameFor(labelerPubkey)),
          findsOneWidget,
        );
        expect(find.text(npub), findsOneWidget);
      },
    );

    testWidgets('should use the nav color behind the content panel', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget());

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(VineTheme.darkColors.nav));
    });

    testWidgets('should use VineTheme.vineGreen for app bar background', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget());

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.backgroundColor, isNotNull);
    });

    testWidgets('constrains menu content width on wide screens', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final listViewWidth = tester.getSize(find.byType(ListView).first).width;
      expect(listViewWidth, moreOrLessEquals(600));
    });

    testWidgets('shows Divine moderation as enabled and non-interactive', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final tile = find.widgetWithText(
        DivineSwitchTile,
        l10n.safetySettingsDivine,
      );
      expect(tile, findsOneWidget);

      final switchTile = tester.widget<DivineSwitchTile>(tile);
      expect(switchTile.value, isTrue);
      expect(switchTile.onChanged, isNull);

      verifyNever(() => mockModerationLabelService.removeLabeler(any()));
      verifyNever(() => mockModerationLabelService.addLabeler(any()));
    });

    testWidgets(
      'shows Divine-hosted-only toggle enabled by default and persists '
      'opt-out',
      (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.safetySettingsShowDivineHostedOnly),
          findsOneWidget,
        );
        expect(divineHostFilterService.showDivineHostedOnly, isTrue);

        await tester.tap(
          find.widgetWithText(
            DivineSwitchTile,
            l10n.safetySettingsShowDivineHostedOnly,
          ),
        );
        await tester.pumpAndSettle();

        expect(divineHostFilterService.showDivineHostedOnly, isFalse);
      },
    );

    testWidgets(
      'checking the 18+ box calls unlockAdultCategories on the service',
      (tester) async {
        // Arrange - stub the methods the screen will call
        when(
          () => mockAgeVerificationService.setMatureContentVerified(true),
        ).thenAnswer((_) async => true);
        when(
          mockContentFilterService.unlockAdultCategories,
        ).thenAnswer((_) async {});

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        // Act - tap the age-verification checkbox
        final checkbox = find.byType(DivineCheckboxTile);
        expect(checkbox, findsOneWidget);
        await tester.tap(checkbox);
        await tester.pumpAndSettle();

        // Assert - wiring: age flag set and unlock delegated to service
        verify(
          () => mockAgeVerificationService.setMatureContentVerified(true),
        ).called(1);
        verify(mockContentFilterService.unlockAdultCategories).called(1);
        verifyNever(() => mockContentFilterService.lockAdultCategories());
      },
    );

    testWidgets(
      'offers the 18+ confirmation on an Apple storefront and says NSFW is '
      'on the website',
      (tester) async {
        debugUsesWebOnlyNsfwControlsOverride = true;
        addTearDown(() => debugUsesWebOnlyNsfwControlsOverride = null);

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final tile = tester.widget<DivineCheckboxTile>(
          find.byType(DivineCheckboxTile),
        );
        expect(tile.onChanged, isNotNull);
        expect(
          find.text(l10n.safetySettingsAgeRequiredWebNsfw),
          findsOneWidget,
        );
        expect(find.text(l10n.safetySettingsAgeRequired), findsNothing);
      },
    );

    testWidgets(
      'adult-content toggle is disabled and locked for a protected minor',
      (tester) async {
        await tester.pumpWidget(createTestWidget(isProtectedMinor: true));
        await tester.pumpAndSettle();

        final tile = tester.widget<DivineCheckboxTile>(
          find.byType(DivineCheckboxTile),
        );
        expect(tile.onChanged, isNull); // disabled: cannot be toggled
        expect(tile.value, isFalse);
        expect(find.text(l10n.safetySettingsAgeLockedForMinor), findsOneWidget);
      },
    );

    testWidgets(
      'enables People I follow moderation with current following list',
      (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final tile = find.widgetWithText(
          DivineSwitchTile,
          l10n.safetySettingsPeopleIFollow,
        );
        expect(tile, findsOneWidget);
        expect(tester.widget<DivineSwitchTile>(tile).value, isFalse);

        await tester.scrollUntilVisible(tile, 120);
        final switchTile = tester.widget<DivineSwitchTile>(tile);
        switchTile.onChanged!(true);
        await tester.pumpAndSettle();

        verify(
          () => mockModerationLabelService.setFollowingModerationEnabled(
            true,
            followedPubkeys: ['followed_pubkey_1', 'followed_pubkey_2'],
          ),
        ).called(1);
        expect(tester.widget<DivineSwitchTile>(tile).value, isTrue);
      },
    );

    testWidgets(
      'turns on blurring video previews in messages for the signed-in account',
      (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final tile = find.widgetWithText(
          DivineSwitchTile,
          l10n.safetySettingsBlurDmVideoPreviews,
        );
        await scrollUntilTappable(tester, tile, 120);
        expect(tile, findsOneWidget);
        expect(tester.widget<DivineSwitchTile>(tile).value, isFalse);

        tester.widget<DivineSwitchTile>(tile).onChanged!(true);
        await tester.pumpAndSettle();

        expect(blurService.blurVideoPreviews, isTrue);
        expect(tester.widget<DivineSwitchTile>(tile).value, isTrue);
      },
    );

    testWidgets(
      'lists the video preview switch after the labelers, not among them',
      (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final blurTile = find.widgetWithText(
          DivineSwitchTile,
          l10n.safetySettingsBlurDmVideoPreviews,
        );
        final addLabeler = find.text(
          l10n.safetySettingsAddCustomLabelerListTitle,
        );
        await scrollUntilTappable(tester, blurTile, 120);

        expect(
          tester.getTopLeft(blurTile).dy,
          greaterThan(tester.getTopLeft(addLabeler).dy),
        );
      },
    );

    testWidgets(
      'locks the 18+ checkbox checked when confirmed on divine.video on an '
      'Apple storefront',
      (tester) async {
        debugUsesWebOnlyNsfwControlsOverride = true;
        addTearDown(() => debugUsesWebOnlyNsfwControlsOverride = null);
        mockAgeVerificationService
          ..adultVerified = true
          ..matureVerified = true;

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final tile = tester.widget<DivineCheckboxTile>(
          find.byType(DivineCheckboxTile),
        );
        expect(tile.value, isTrue);
        expect(tile.onChanged, isNull);
      },
    );
  });

  group('SafetySettingsScreen Blocked Users Section - Unit Tests', () {
    test('runtimeBlockedUsers returns blocked users set', () async {
      final service = _MockContentBlocklistRepository();

      // Initially empty
      expect(service.runtimeBlockedUsers, isEmpty);

      // Block a user
      await service.blockUser('blocked_pubkey_1');
      expect(service.runtimeBlockedUsers.contains('blocked_pubkey_1'), isTrue);

      // Block another
      await service.blockUser('blocked_pubkey_2');
      expect(service.runtimeBlockedUsers.length, equals(2));
    });

    test('unblockUser removes user from blocked list', () async {
      final service = _MockContentBlocklistRepository();

      await service.blockUser('user_to_unblock');
      expect(service.runtimeBlockedUsers.contains('user_to_unblock'), isTrue);

      await service.unblockUser('user_to_unblock');
      expect(service.runtimeBlockedUsers.contains('user_to_unblock'), isFalse);
    });

    test('isBlocked returns correct status', () async {
      final service = _MockContentBlocklistRepository();

      expect(service.isBlocked('some_user'), isFalse);

      await service.blockUser('some_user');
      expect(service.isBlocked('some_user'), isTrue);

      await service.unblockUser('some_user');
      expect(service.isBlocked('some_user'), isFalse);
    });
  });
}

Finder _sectionHeader(String title) =>
    find.widgetWithText(DivineSectionHeader, title);
