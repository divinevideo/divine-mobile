// ABOUTME: Widget tests for the new-message picker.
// ABOUTME: Pins it to the shared DM peer naming chain (#8421) and covers the
// ABOUTME: "New group" mode that hands back several people (#8269).

import 'dart:async';
import 'dart:ui' show SemanticsFlags, Tristate;

import 'package:clock/clock.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/user_ranking_providers.dart';
import 'package:openvine/screens/inbox/bloc/bloc.dart';
import 'package:openvine/screens/inbox/new_message_sheet.dart';
import 'package:openvine/screens/inbox/widgets/moderation_identity.dart';
import 'package:openvine/services/user_ranking/user_ranking_signals_loader.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:user_ranking/user_ranking.dart';

import '../../helpers/retired_key_custody.dart';
import '../../helpers/test_provider_overrides.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockRankingSignalsLoader extends Mock
    implements UserRankingSignalsLoader {}

class _TestNostrSession extends NostrSession {
  _TestNostrSession(this.pubkey);
  final String pubkey;
  @override
  NostrSessionReadiness build() =>
      NostrSessionReadiness.identityKnown(pubkey: pubkey);
}

/// What `NewMessageSheet.show` handed back to the code that opened it.
class _SheetOutcome {
  bool didClose = false;
  List<UserProfile>? selected;
}

void main() {
  group(NewMessageSheet, () {
    const currentUserPubkey =
        'facade00facade00facade00facade00facade00facade00facade00facade00';
    const vanishedPubkey =
        'b75b9a3131f4263add94ba20beb352a11032684f2dac07a7e1af827c6f3c1505';
    const alicePubkey =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const bobPubkey =
        'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
    const carolPubkey =
        'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

    late _MockProfileRepository profileRepository;
    late _MockFollowRepository followRepository;
    late AppLocalizations l10n;
    late _MockRankingSignalsLoader rankingSignalsLoader;
    late _TestNostrSession session;

    setUp(() {
      profileRepository = _MockProfileRepository();
      session = _TestNostrSession(currentUserPubkey);
      rankingSignalsLoader = _MockRankingSignalsLoader();
      when(() => rankingSignalsLoader.isEligible(any())).thenAnswer(
        (invocation) =>
            invocation.positionalArguments.first != currentUserPubkey,
      );
      when(() => rankingSignalsLoader.load(any())).thenAnswer(
        (invocation) async => {
          for (final pubkey
              in invocation.positionalArguments.first as Iterable<String>)
            pubkey: UserRankingSignals(pubkey: pubkey, youFollow: true),
        },
      );
      followRepository = _MockFollowRepository();
      l10n = lookupAppLocalizations(const Locale('en'));
      when(
        profileRepository.watchVanishedPubkeys,
      ).thenAnswer((_) => const Stream<Set<String>>.empty());
    });

    UserProfile profileFor(
      String pubkey,
      String displayName, {
      String? name,
    }) => UserProfile(
      pubkey: pubkey,
      displayName: displayName,
      name: name,
      picture: 'https://example.invalid/$pubkey.png',
      rawData: const {},
      createdAt: DateTime(2026),
      eventId:
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
    );

    /// A candidate with no picture, so a test that is not about artwork does
    /// not start an image request for every row.
    UserProfile candidate(String pubkey, String displayName) => UserProfile(
      pubkey: pubkey,
      displayName: displayName,
      rawData: const {},
      createdAt: DateTime(2026),
      eventId:
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
    );

    void stubContacts(List<UserProfile> contacts) {
      when(
        () => followRepository.followingPubkeys,
      ).thenReturn([for (final contact in contacts) contact.pubkey]);
      for (final contact in contacts) {
        when(
          () => profileRepository.getCachedProfile(pubkey: contact.pubkey),
        ).thenAnswer((_) async => contact);
      }
    }

    Future<void> pumpPickerWith(
      WidgetTester tester, {
      required UserProfile contact,
      bool isVanished = false,
      Override? rankingOverride,
      ProfileRepository? activeProfileRepository,
      FollowRepository? activeFollowRepository,
      List<Override> extraOverrides = const [],
      bool settle = true,
    }) async {
      stubContacts([contact]);

      await tester.pumpWidget(
        testMaterialApp(
          mockProfileRepository: activeProfileRepository ?? profileRepository,
          mockFollowRepository: activeFollowRepository ?? followRepository,
          additionalOverrides: [
            nostrSessionProvider.overrideWith(() => session),
            rankingOverride ??
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingSignalsLoader,
                ),
            profileVanishedProvider(
              contact.pubkey,
            ).overrideWith((ref) => isVanished),
            ...extraOverrides,
          ],
          home: const NewMessageSheet(
            currentUserPubkey: currentUserPubkey,
            allowGroups: false,
          ),
        ),
      );
      // A spinner never settles, so a test holding the load open pumps once.
      settle ? await tester.pumpAndSettle() : await tester.pump();
    }

    /// Opens the sheet through `NewMessageSheet.show`, the way the inbox does,
    /// so a test can read what the sheet hands back when it closes.
    Future<_SheetOutcome> openSheet(
      WidgetTester tester, {
      required bool allowGroups,
      required List<UserProfile> contacts,
      Set<String> vanishedPubkeys = const {},
      List<Override> extraOverrides = const [],
      Override? profileOverride,
    }) async {
      stubContacts(contacts);
      final outcome = _SheetOutcome();

      await tester.pumpWidget(
        testMaterialApp(
          mockProfileRepository: profileOverride == null
              ? profileRepository
              : null,
          mockFollowRepository: followRepository,
          additionalOverrides: [
            ?profileOverride,
            if (profileOverride != null)
              profileReadRepositoryProvider.overrideWithValue(
                profileRepository,
              ),
            nostrSessionProvider.overrideWith(() => session),
            userRankingSignalsLoaderProvider.overrideWithValue(
              rankingSignalsLoader,
            ),
            for (final pubkey in vanishedPubkeys)
              profileVanishedProvider(pubkey).overrideWith((ref) => true),
            ...extraOverrides,
          ],
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () async {
                    outcome.selected = await NewMessageSheet.show(
                      context,
                      currentUserPubkey: currentUserPubkey,
                      allowGroups: allowGroups,
                    );
                    outcome.didClose = true;
                  },
                  child: const SizedBox.square(dimension: 48),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      return outcome;
    }

    testWidgets(
      'an account switch withdraws the old picker and closes its bloc',
      (tester) async {
        await pumpPickerWith(tester, contact: candidate(alicePubkey, 'Alice'));
        final bloc = tester
            .element(find.byType(TextField))
            .read<NewMessageSearchBloc>();
        expect(bloc.state.contacts.map((p) => p.pubkey), [alicePubkey]);
        session.update(
          const NostrSessionReadiness.identityKnown(pubkey: bobPubkey),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
        expect(find.text('Alice'), findsNothing);
        expect(bloc.isClosed, isTrue);
        verify(() => rankingSignalsLoader.load(any())).called(1);
      },
    );

    for (final replaceProfile in [true, false]) {
      testWidgets(
        'switching away and back cannot resurrect stale ${replaceProfile ? "profile" : "follow"} repositories',
        (tester) async {
          final alice = candidate(alicePubkey, 'Alice');
          await pumpPickerWith(tester, contact: alice);
          final oldBloc = tester
              .element(find.byType(TextField))
              .read<NewMessageSearchBloc>();
          expect(oldBloc.state.contacts.map((profile) => profile.pubkey), [
            alicePubkey,
          ]);
          session.update(
            const NostrSessionReadiness.identityKnown(pubkey: bobPubkey),
          );
          await tester.pumpAndSettle();
          expect(oldBloc.isClosed, isTrue);
          await pumpPickerWith(
            tester,
            contact: alice,
            activeProfileRepository: replaceProfile
                ? _MockProfileRepository()
                : null,
            activeFollowRepository: replaceProfile
                ? null
                : _MockFollowRepository(),
          );
          session.update(
            const NostrSessionReadiness.identityKnown(
              pubkey: currentUserPubkey,
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(TextField), findsNothing);
          expect(find.text('Alice'), findsNothing);
        },
      );
    }

    testWidgets(
      'a replacement loader recreates the picker bloc for the same account',
      (tester) async {
        final replacement = _MockRankingSignalsLoader();
        when(() => replacement.load(any())).thenAnswer((_) async => {});
        when(() => replacement.isEligible(any())).thenReturn(true);
        var activeLoader = rankingSignalsLoader;
        await pumpPickerWith(
          tester,
          contact: candidate(alicePubkey, 'Alice'),
          rankingOverride: userRankingSignalsLoaderProvider.overrideWith(
            (ref) => activeLoader,
          ),
        );
        final oldBloc = tester
            .element(find.byType(TextField))
            .read<NewMessageSearchBloc>();
        expect(oldBloc.state.contacts.map((p) => p.pubkey), [alicePubkey]);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(NewMessageSheet)),
        );
        activeLoader = replacement;
        container.invalidate(userRankingSignalsLoaderProvider);
        await tester.pumpAndSettle();
        final newBloc = tester
            .element(find.byType(TextField))
            .read<NewMessageSearchBloc>();
        expect(oldBloc.isClosed, isTrue);
        expect(newBloc, isNot(same(oldBloc)));
        expect(newBloc.state.contacts, isEmpty);
        verify(() => replacement.load(any())).called(1);
      },
    );

    testWidgets(
      'same-owner original null fresh profile retains group query and selection',
      (tester) async {
        final alice = candidate(alicePubkey, 'Alice');
        final phase = StateProvider<int>((ref) => 0);
        final replacement = _MockProfileRepository();
        when(replacement.watchVanishedPubkeys)
            .thenAnswer((_) => const Stream<Set<String>>.empty());
        when(() => replacement.getCachedProfile(pubkey: alicePubkey))
            .thenAnswer((_) async => alice);
        when(
          () => replacement.searchUsers(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            sortBy: any(named: 'sortBy'),
          ),
        ).thenAnswer((_) async => [alice]);
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [alice],
          profileOverride: profileRepositoryProvider.overrideWith(
            (ref) => switch (ref.watch(phase)) {
              0 => profileRepository,
              1 => null,
              _ => replacement,
            },
          ),
        );
        final old = tester
            .element(find.byType(TextField))
            .read<NewMessageSearchBloc>();
        old.add(const NewMessageSearchGroupModeChanged(enabled: true));
        old.add(NewMessageSearchRecipientToggled(alice));
        await tester.pump();
        await tester.enterText(find.byType(TextField), 'Ali');
        await tester.pump();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(NewMessageSheet)),
        );
        container.read(phase.notifier).state = 1;
        await tester.pump();
        container.read(phase.notifier).state = 2;
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsOneWidget);
        final next = tester
            .element(find.byType(TextField))
            .read<NewMessageSearchBloc>();
        expect(old.isClosed, isTrue);
        expect(next.state.isGroupMode, isTrue);
        expect(next.state.selectedRecipients, [alice]);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'Ali',
        );
        await tester.pump(searchDebounceDuration);
        await tester.pumpAndSettle();
        expect(next.state.query, 'Ali');
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(searchDebounceDuration);
      },
    );

    /// Makes room for a list long enough to fill a group without scrolling.
    void useTallSurface(WidgetTester tester) {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    /// The row for [name] in the people list. Scoped to the list because a
    /// picked person's name is also on their chip.
    Finder personRow(String name) =>
        find.descendant(of: find.byType(ListView), matching: find.text(name));

    Finder chipFor(String name) =>
        find.bySemanticsLabel(l10n.userPickerRemoveSelectionSemantics(name));

    // Functions rather than values: a semantics finder cannot be built before
    // a test is running.
    Finder newGroupRow() =>
        find.bySemanticsIdentifier(SemanticIds.newMessageNewGroupRow);

    Finder startButton() =>
        find.bySemanticsIdentifier(SemanticIds.newMessageStartGroupButton);

    Future<void> enterGroupMode(WidgetTester tester) async {
      await tester.tap(newGroupRow());
      await tester.pumpAndSettle();
    }

    /// Taps [name]'s row and lets the picks strip finish easing open.
    Future<void> tapPerson(WidgetTester tester, String name) async {
      await tester.tap(personRow(name));
      await tester.pumpAndSettle();
    }

    /// The avatar drawn on [name]'s chip.
    UserAvatar chipAvatar(WidgetTester tester, String name) =>
        tester.widget<UserAvatar>(
          find.descendant(
            of: chipFor(name),
            matching: find.byType(UserAvatar),
          ),
        );

    /// The people list's own scroll position, apart from the picks strip.
    ScrollPosition peopleScrollPosition(WidgetTester tester) => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ),
        )
        .position;

    /// Enough contacts that the list has to scroll.
    List<UserProfile> manyContacts() => [
      for (var index = 1; index <= 30; index++)
        candidate(
          index.toRadixString(16).padLeft(2, '0') * 32,
          'Person $index',
        ),
    ];

    SemanticsFlags flagsOf(WidgetTester tester, Finder finder) =>
        tester.getSemantics(finder).getSemanticsData().flagsCollection;

    group('renders', () {
      testWidgets('shows cached activity on the recipient row', (tester) async {
        when(() => rankingSignalsLoader.load(any())).thenAnswer(
          (_) async => {
            vanishedPubkey: UserRankingSignals(
              pubkey: vanishedPubkey,
              videoCount: 18,
              lastPostedAt: clock.now().subtract(const Duration(hours: 2)),
            ),
          },
        );
        await pumpPickerWith(
          tester,
          contact: profileFor(vanishedPubkey, 'Ada'),
        );
        expect(
          find.textContaining(l10n.searchUserVideoCount(18, '18')),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            l10n.userRowPosted(l10n.timeAgo(l10n.timeShortHours(2))),
          ),
          findsOneWidget,
        );
      });

      testWidgets('suppresses cached activity on a vanished recipient', (
        tester,
      ) async {
        when(() => rankingSignalsLoader.load(any())).thenAnswer(
          (_) async => {
            vanishedPubkey: UserRankingSignals(
              pubkey: vanishedPubkey,
              videoCount: 18,
              lastPostedAt: clock.now(),
            ),
          },
        );
        await pumpPickerWith(
          tester,
          contact: profileFor(vanishedPubkey, 'Ada'),
          isVanished: true,
        );
        expect(
          find.textContaining(l10n.searchUserVideoCount(18, '18')),
          findsNothing,
        );
      });

      testWidgets('names a vanished peer "Deleted account", not their kind-0 '
          'name', (tester) async {
        await pumpPickerWith(
          tester,
          contact: profileFor(vanishedPubkey, 'Aeontropy'),
          isVanished: true,
        );

        expect(find.text(l10n.profileDeletedAccountName), findsOneWidget);
        // The whole point: the picker's search reaches third-party NIP-50
        // relays a vanish addressed elsewhere never obliged to forget, so the
        // real name is genuinely available here and must not be rendered.
        expect(find.text('Aeontropy'), findsNothing);
      });

      testWidgets("loads a live peer's photo", (tester) async {
        // The control for the vanish case below: without it, a green
        // `findsNothing` there could just mean the finder is dead.
        await pumpPickerWith(
          tester,
          contact: profileFor(vanishedPubkey, 'Aeontropy'),
        );

        expect(find.byType(VineCachedImage), findsOneWidget);
      });

      testWidgets("drops a vanished peer's photo, not just their name", (
        tester,
      ) async {
        await pumpPickerWith(
          tester,
          contact: profileFor(vanishedPubkey, 'Aeontropy'),
          isVanished: true,
        );

        expect(find.byType(VineCachedImage), findsNothing);
      });

      testWidgets('gives the moderation account its bundled brand mark', (
        tester,
      ) async {
        await pumpPickerWith(
          tester,
          contact: profileFor(kModerationPubkeyHex, 'Divine Moderation'),
        );

        expect(find.byType(ModerationAvatar), findsOneWidget);
      });

      testWidgets('names the moderation account from the shared label, not '
          'its kind-0 name', (tester) async {
        // The current key's kind 0 happens to match the label, so a raw render
        // is indistinguishable today. Give it a different one: the row must
        // still read "Divine Moderation".
        await pumpPickerWith(
          tester,
          contact: profileFor(kModerationPubkeyHex, 'moderation-bot-v2'),
        );

        expect(find.text(l10n.inboxSupportRowTitle), findsOneWidget);
        expect(find.text('moderation-bot-v2'), findsNothing);
      });

      // Every send to a retired moderation key is refused, so the picker
      // never lists one, whatever its custody would name it (#9711).
      for (final custody in RetiredKeyCustody.values) {
        testWidgets('${custody.name}: does not list a followed retired '
            'moderation account', (tester) async {
          await openSheet(
            tester,
            allowGroups: false,
            contacts: [
              profileFor(kModerationPubkeyHex, 'moderation-bot-v2'),
              profileFor(shippedRetiredKey, 'Looks Official'),
            ],
            extraOverrides: [retiredKeyCustody(custody)],
          );

          // The current account is still listed, so the contacts did load.
          expect(find.text(l10n.inboxSupportRowTitle), findsOneWidget);
          expect(find.byType(ModerationAvatar), findsOneWidget);
          expect(find.text(l10n.dmFormerModerationAccountName), findsNothing);
          expect(find.text('Looks Official'), findsNothing);
        });
      }

      // With no NIP-05 the handle line falls back to the kind-0 `name`.
      testWidgets('shows the handle a peer published', (tester) async {
        await pumpPickerWith(
          tester,
          contact: profileFor(alicePubkey, 'Alice', name: 'alice'),
        );

        expect(
          find.text('${l10n.socialProofYouFollow} · @alice'),
          findsOneWidget,
        );
      });

      testWidgets('renders an ordinary peer under their own name', (
        tester,
      ) async {
        await pumpPickerWith(tester, contact: profileFor(alicePubkey, 'Alice'));

        expect(find.text('Alice'), findsOneWidget);
      });

      testWidgets('announces a person as one button named for them', (
        tester,
      ) async {
        await openSheet(
          tester,
          allowGroups: false,
          contacts: [candidate(alicePubkey, 'Alice')],
        );

        expect(
          tester.getSemantics(personRow('Alice')),
          isSemantics(
            label: 'Alice\n${l10n.socialProofYouFollow}',
            isButton: true,
            hasTapAction: true,
          ),
        );
        // Outside group mode a row has no selection to report.
        expect(flagsOf(tester, personRow('Alice')).isSelected, Tristate.none);
      });

      testWidgets('offers no group row when groups are not allowed', (
        tester,
      ) async {
        await openSheet(
          tester,
          allowGroups: false,
          contacts: [candidate(alicePubkey, 'Alice')],
        );

        // The control: the sheet is up and listing people.
        expect(personRow('Alice'), findsOneWidget);
        expect(newGroupRow(), findsNothing);
        expect(find.text(l10n.newMessageNewGroup), findsNothing);
      });

      testWidgets('offers the group row above the people when groups are '
          'allowed', (tester) async {
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [candidate(alicePubkey, 'Alice')],
        );

        expect(newGroupRow(), findsOneWidget);
        expect(
          tester.getRect(find.text(l10n.newMessageNewGroup)).bottom,
          lessThanOrEqualTo(tester.getRect(personRow('Alice')).top),
        );
      });

      testWidgets('keeps the group row while searching', (tester) async {
        when(
          () => profileRepository.searchUsers(
            query: 'bo',
            limit: any(named: 'limit'),
            sortBy: any(named: 'sortBy'),
          ),
        ).thenAnswer((_) async => [candidate(bobPubkey, 'Bob')]);
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [candidate(alicePubkey, 'Alice')],
        );

        await tester.enterText(find.byType(TextField), 'bo');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();

        // Bob only exists in the network result, so finding him proves the
        // list really is showing search results.
        expect(personRow('Bob'), findsOneWidget);
        expect(newGroupRow(), findsOneWidget);
      });

      testWidgets(
        'warns instead of searching when the text holds a private key',
        (tester) async {
          when(
            () => profileRepository.searchUsers(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          ).thenAnswer((_) async => const []);
          await openSheet(
            tester,
            allowGroups: false,
            contacts: [candidate(alicePubkey, 'Alice')],
          );

          await tester.enterText(
            find.byType(TextField),
            'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5',
          );
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();

          expect(find.text(l10n.searchPrivateKeyWarning), findsOneWidget);
          verifyNever(
            () => profileRepository.searchUsers(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
            ),
          );
        },
      );

      testWidgets('shows no selection mark before group mode', (tester) async {
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [candidate(alicePubkey, 'Alice')],
        );

        expect(personRow('Alice'), findsOneWidget);
        expect(find.byType(DivineSpriteCheckbox), findsNothing);
      });

      testWidgets('titles the sheet for the group and offers a way back and a '
          'way forward', (tester) async {
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [candidate(alicePubkey, 'Alice')],
        );

        await enterGroupMode(tester);

        expect(find.text(l10n.newMessageTitle), findsNothing);
        // Once, as the title: the row that was tapped steps aside for it.
        expect(find.text(l10n.newMessageNewGroup), findsOneWidget);
        expect(newGroupRow(), findsNothing);
        expect(find.bySemanticsLabel(l10n.commonBack), findsOneWidget);
        expect(find.text(l10n.newMessageStartChat), findsOneWidget);
      });

      testWidgets('marks a picked person, for the eye and for a screen '
          'reader', (tester) async {
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [
            candidate(alicePubkey, 'Alice'),
            candidate(bobPubkey, 'Bob'),
          ],
        );
        await enterGroupMode(tester);
        expect(
          flagsOf(tester, personRow('Alice')).isSelected,
          Tristate.isFalse,
        );

        await tapPerson(tester, 'Alice');

        expect(flagsOf(tester, personRow('Alice')).isSelected, Tristate.isTrue);
        expect(flagsOf(tester, personRow('Bob')).isSelected, Tristate.isFalse);
        expect(
          tester
              .widgetList<DivineSpriteCheckbox>(
                find.byType(DivineSpriteCheckbox),
              )
              .map((checkbox) => checkbox.state),
          equals([
            DivineCheckboxState.selected,
            DivineCheckboxState.unselected,
          ]),
        );
      });

      testWidgets('lists picked people as chips between the search field and '
          'the people', (tester) async {
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [
            candidate(alicePubkey, 'Alice'),
            candidate(bobPubkey, 'Bob'),
          ],
        );
        await enterGroupMode(tester);

        await tapPerson(tester, 'Alice');

        final chip = tester.getRect(chipFor('Alice'));
        expect(
          chip.top,
          greaterThanOrEqualTo(tester.getRect(find.byType(TextField)).bottom),
        );
        expect(
          chip.bottom,
          lessThanOrEqualTo(tester.getRect(find.byType(ListView)).top),
        );
        // From the sheet's leading edge, not centred: a centred strip moves
        // every chip each time someone is picked.
        final leadingEdge =
            tester.getRect(find.byType(NewMessageSheet)).left + 16;
        expect(chip.left, equals(leadingEdge));

        await tapPerson(tester, 'Bob');

        for (final (index, name) in ['Alice', 'Bob'].indexed) {
          expect(
            tester
                .getSemantics(
                  find.bySemanticsIdentifier(
                    SemanticIds.newMessageRecipientChip(index),
                  ),
                )
                .label,
            equals(l10n.userPickerRemoveSelectionSemantics(name)),
          );
        }
        expect(tester.getRect(chipFor('Alice')).left, equals(leadingEdge));
      });

      testWidgets('names a vanished pick "Deleted account" on its chip too', (
        tester,
      ) async {
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [candidate(vanishedPubkey, 'Aeontropy')],
          vanishedPubkeys: {vanishedPubkey},
        );
        await enterGroupMode(tester);

        await tapPerson(tester, l10n.profileDeletedAccountName);

        expect(chipFor(l10n.profileDeletedAccountName), findsOneWidget);
        expect(find.text('Aeontropy'), findsNothing);
      });

      testWidgets("drops a vanished pick's photo from its chip, not just "
          'their name', (tester) async {
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [
            profileFor(vanishedPubkey, 'Aeontropy'),
            profileFor(alicePubkey, 'Alice'),
          ],
          vanishedPubkeys: {vanishedPubkey},
        );
        await enterGroupMode(tester);

        await tapPerson(tester, l10n.profileDeletedAccountName);
        await tapPerson(tester, 'Alice');

        // The control: a live pick's chip does get their photo.
        expect(chipAvatar(tester, 'Alice').imageUrl, isNotNull);
        expect(
          chipAvatar(tester, l10n.profileDeletedAccountName).imageUrl,
          isNull,
        );
      });

      testWidgets("keeps Divine's name and brand mark on the moderation "
          "account's chip", (tester) async {
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [profileFor(kModerationPubkeyHex, 'moderation-bot-v2')],
        );
        await enterGroupMode(tester);

        await tapPerson(tester, l10n.inboxSupportRowTitle);

        expect(
          chipAvatar(tester, l10n.inboxSupportRowTitle).contentOverride,
          isA<ModerationAvatar>(),
        );
      });

      // A retired key is not listed, so it can never become a group pick:
      // one in a group would close the conversation for everyone (#9711).
      for (final custody in [keptCustodies.first, withdrawnCustodies.first]) {
        testWidgets('${custody.name}: offers no retired moderation account to '
            'add to a group', (tester) async {
          await openSheet(
            tester,
            allowGroups: true,
            contacts: [
              profileFor(shippedRetiredKey, 'Looks Official'),
              profileFor(alicePubkey, 'Alice'),
            ],
            extraOverrides: [retiredKeyCustody(custody)],
          );
          await enterGroupMode(tester);

          // The control: an ordinary contact can still be picked.
          await tapPerson(tester, 'Alice');
          expect(chipFor('Alice'), findsOneWidget);
          expect(find.text(l10n.inboxSupportRowTitle), findsNothing);
          expect(find.text(l10n.dmFormerModerationAccountName), findsNothing);
          expect(find.text('Looks Official'), findsNothing);
        });
      }

      group('start button placement', () {
        const surface = Size(800, 1200);

        Future<void> openGroupMode(WidgetTester tester) async {
          tester.view.physicalSize = surface;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await openSheet(
            tester,
            allowGroups: true,
            contacts: [candidate(alicePubkey, 'Alice')],
          );
          await enterGroupMode(tester);
        }

        testWidgets('sits at the bottom of the sheet, clear of the safe area', (
          tester,
        ) async {
          const safeAreaBottom = 34.0;
          tester.view.padding = const FakeViewPadding(bottom: safeAreaBottom);
          addTearDown(tester.view.resetPadding);
          await openGroupMode(tester);

          final button = tester.getRect(startButton());
          expect(
            button.bottom,
            lessThanOrEqualTo(surface.height - safeAreaBottom),
          );
          expect(
            button.top,
            greaterThanOrEqualTo(tester.getRect(find.byType(ListView)).bottom),
          );
        });

        testWidgets('rides above the keyboard', (tester) async {
          const keyboardHeight = 300.0;
          await openGroupMode(tester);
          final restingBottom = tester.getRect(startButton()).bottom;
          expect(restingBottom, greaterThan(surface.height - keyboardHeight));

          tester.view.viewInsets = const FakeViewPadding(
            bottom: keyboardHeight,
          );
          addTearDown(tester.view.resetViewInsets);
          await tester.pumpAndSettle();

          expect(
            tester.getRect(startButton()).bottom,
            lessThanOrEqualTo(surface.height - keyboardHeight),
          );
        });
      });

      testWidgets('gives every group control a full-size tap target', (
        tester,
      ) async {
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [
            candidate(alicePubkey, 'Alice'),
            candidate(bobPubkey, 'Bob'),
          ],
        );
        expect(
          tester.getSize(newGroupRow()).height,
          greaterThanOrEqualTo(kMinInteractiveDimension),
        );
        await enterGroupMode(tester);
        await tapPerson(tester, 'Alice');

        for (final control in [
          find.bySemanticsLabel(l10n.commonBack),
          chipFor('Alice'),
          startButton(),
        ]) {
          final size = tester.getSize(control);
          expect(size.width, greaterThanOrEqualTo(kMinInteractiveDimension));
          expect(size.height, greaterThanOrEqualTo(kMinInteractiveDimension));
        }
      });
    });

    group('interactions', () {
      testWidgets('one tap picks one person when groups are not allowed', (
        tester,
      ) async {
        final outcome = await openSheet(
          tester,
          allowGroups: false,
          contacts: [
            candidate(alicePubkey, 'Alice'),
            candidate(bobPubkey, 'Bob'),
          ],
        );

        await tester.tap(personRow('Bob'));
        await tester.pumpAndSettle();

        expect(outcome.didClose, isTrue);
        expect(
          outcome.selected?.map((profile) => profile.pubkey),
          equals([bobPubkey]),
        );
      });

      testWidgets('one tap still picks one person when groups are allowed', (
        tester,
      ) async {
        final outcome = await openSheet(
          tester,
          allowGroups: true,
          contacts: [
            candidate(alicePubkey, 'Alice'),
            candidate(bobPubkey, 'Bob'),
          ],
        );

        await tester.tap(personRow('Bob'));
        await tester.pumpAndSettle();

        expect(outcome.didClose, isTrue);
        expect(
          outcome.selected?.map((profile) => profile.pubkey),
          equals([bobPubkey]),
        );
      });

      testWidgets('dismissing the sheet hands back nothing', (tester) async {
        final outcome = await openSheet(
          tester,
          allowGroups: true,
          contacts: [candidate(alicePubkey, 'Alice')],
        );

        // The strip above the sheet is the modal barrier.
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        expect(outcome.didClose, isTrue);
        expect(outcome.selected, isNull);
      });

      testWidgets('picking a person in group mode keeps the sheet open', (
        tester,
      ) async {
        final outcome = await openSheet(
          tester,
          allowGroups: true,
          contacts: [candidate(alicePubkey, 'Alice')],
        );
        await enterGroupMode(tester);

        await tapPerson(tester, 'Alice');
        await tester.pumpAndSettle();

        expect(outcome.didClose, isFalse);
        expect(chipFor('Alice'), findsOneWidget);
      });

      testWidgets('will not start a group until two people are picked', (
        tester,
      ) async {
        final outcome = await openSheet(
          tester,
          allowGroups: true,
          contacts: [
            candidate(alicePubkey, 'Alice'),
            candidate(bobPubkey, 'Bob'),
          ],
        );
        await enterGroupMode(tester);
        expect(flagsOf(tester, startButton()).isEnabled, Tristate.isFalse);

        await tapPerson(tester, 'Alice');

        expect(flagsOf(tester, startButton()).isEnabled, Tristate.isFalse);
        await tester.tap(startButton(), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(outcome.didClose, isFalse);

        await tapPerson(tester, 'Bob');

        expect(flagsOf(tester, startButton()).isEnabled, Tristate.isTrue);
      });

      testWidgets('starts the group with the people picked, in the order they '
          'were picked', (tester) async {
        final outcome = await openSheet(
          tester,
          allowGroups: true,
          contacts: [
            candidate(alicePubkey, 'Alice'),
            candidate(bobPubkey, 'Bob'),
            candidate(carolPubkey, 'Carol'),
          ],
        );
        await enterGroupMode(tester);

        // Against the list's alphabetical order, so order-of-picking and
        // order-of-listing cannot both satisfy the assertion.
        await tapPerson(tester, 'Carol');
        await tapPerson(tester, 'Alice');
        await tester.tap(startButton());
        await tester.pumpAndSettle();

        expect(outcome.didClose, isTrue);
        expect(
          outcome.selected?.map((profile) => profile.pubkey),
          equals([carolPubkey, alicePubkey]),
        );
      });

      testWidgets('tapping a chip drops that person from the group', (
        tester,
      ) async {
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [
            candidate(alicePubkey, 'Alice'),
            candidate(bobPubkey, 'Bob'),
          ],
        );
        await enterGroupMode(tester);
        await tapPerson(tester, 'Alice');
        await tapPerson(tester, 'Bob');
        expect(chipFor('Alice'), findsOneWidget);

        await tester.tap(chipFor('Alice'));
        await tester.pump();

        expect(chipFor('Alice'), findsNothing);
        expect(chipFor('Bob'), findsOneWidget);
        expect(
          flagsOf(tester, personRow('Alice')).isSelected,
          Tristate.isFalse,
        );
        expect(flagsOf(tester, startButton()).isEnabled, Tristate.isFalse);
      });

      testWidgets('a chip is removed by a tap on its edge, not only on the '
          'pill', (tester) async {
        await openSheet(
          tester,
          allowGroups: true,
          contacts: [candidate(alicePubkey, 'Alice')],
        );
        await enterGroupMode(tester);
        await tapPerson(tester, 'Alice');
        final chip = tester.getRect(chipFor('Alice'));

        // One pixel inside the top edge: above the pill, inside the target.
        await tester.tapAt(chip.topCenter + const Offset(0, 1));
        await tester.pumpAndSettle();

        expect(chipFor('Alice'), findsNothing);
      });

      testWidgets('starts a group from a contact and a search result', (
        tester,
      ) async {
        when(
          () => profileRepository.searchUsers(
            query: 'bo',
            limit: any(named: 'limit'),
            sortBy: any(named: 'sortBy'),
          ),
        ).thenAnswer((_) async => [candidate(bobPubkey, 'Bob')]);
        final outcome = await openSheet(
          tester,
          allowGroups: true,
          contacts: [candidate(alicePubkey, 'Alice')],
        );
        await enterGroupMode(tester);
        await tapPerson(tester, 'Alice');

        await tester.enterText(find.byType(TextField), 'bo');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        // Alice is off the list now and still picked.
        expect(personRow('Alice'), findsNothing);
        expect(chipFor('Alice'), findsOneWidget);

        await tapPerson(tester, 'Bob');
        await tester.tap(startButton());
        await tester.pumpAndSettle();

        expect(
          outcome.selected?.map((profile) => profile.pubkey),
          equals([alicePubkey, bobPubkey]),
        );
      });

      // The server never matches the viewer by "me": their row is found by
      // the name it renders, from the cached profile.
      group('the viewer', () {
        setUp(() {
          when(
            () => profileRepository.getCachedProfile(pubkey: currentUserPubkey),
          ).thenAnswer((_) async => candidate(currentUserPubkey, 'Alex'));
          when(
            () => profileRepository.searchUsers(
              query: 'me',
              limit: any(named: 'limit'),
              sortBy: any(named: 'sortBy'),
            ),
          ).thenAnswer((_) async => [candidate(bobPubkey, 'Bob')]);
        });

        Future<void> searchForMe(WidgetTester tester) async {
          await tester.enterText(find.byType(TextField), 'me');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
        }

        testWidgets('names your own row "Me", not with your own name', (
          tester,
        ) async {
          await openSheet(
            tester,
            allowGroups: true,
            contacts: [candidate(alicePubkey, 'Alice')],
          );
          await searchForMe(tester);

          expect(personRow(l10n.dmNoteToSelfName), findsOneWidget);
          expect(personRow('Alex'), findsNothing);
        });

        testWidgets('one tap on yourself from search opens a note to self', (
          tester,
        ) async {
          final outcome = await openSheet(
            tester,
            allowGroups: true,
            contacts: [candidate(alicePubkey, 'Alice')],
          );
          await searchForMe(tester);

          await tester.tap(personRow(l10n.dmNoteToSelfName));
          await tester.pumpAndSettle();

          expect(outcome.didClose, isTrue);
          expect(
            outcome.selected?.map((profile) => profile.pubkey),
            equals([currentUserPubkey]),
          );
        });

        testWidgets('cannot be added to a group', (tester) async {
          final outcome = await openSheet(
            tester,
            allowGroups: true,
            contacts: [candidate(alicePubkey, 'Alice')],
          );
          await enterGroupMode(tester);
          await searchForMe(tester);

          await tester.tap(
            personRow(l10n.dmNoteToSelfName),
            warnIfMissed: false,
          );
          await tester.pumpAndSettle();
          // The control: a search result beside it is picked by the same tap.
          await tapPerson(tester, 'Bob');

          expect(outcome.didClose, isFalse);
          expect(chipFor(l10n.dmNoteToSelfName), findsNothing);
          expect(chipFor('Bob'), findsOneWidget);
        });
      });

      testWidgets('keeps the list where it was scrolled when group mode '
          'opens', (tester) async {
        await openSheet(tester, allowGroups: true, contacts: manyContacts());
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();
        final scrolledTo = peopleScrollPosition(tester).pixels;
        expect(scrolledTo, greaterThan(0));

        await enterGroupMode(tester);

        expect(peopleScrollPosition(tester).pixels, equals(scrolledTo));
      });

      testWidgets('dragging the list puts the keyboard away in group mode', (
        tester,
      ) async {
        await openSheet(tester, allowGroups: true, contacts: manyContacts());
        await enterGroupMode(tester);
        expect(tester.testTextInput.isVisible, isTrue);

        await tester.drag(find.byType(ListView), const Offset(0, -200));
        await tester.pumpAndSettle();

        expect(tester.testTextInput.isVisible, isFalse);
      });

      testWidgets('dragging the one-to-one list leaves the keyboard up', (
        tester,
      ) async {
        await openSheet(tester, allowGroups: true, contacts: manyContacts());
        expect(tester.testTextInput.isVisible, isTrue);

        await tester.drag(find.byType(ListView), const Offset(0, -200));
        await tester.pumpAndSettle();

        // The control for the test above: the list did move.
        expect(peopleScrollPosition(tester).pixels, greaterThan(0));
        expect(tester.testTextInput.isVisible, isTrue);
      });

      // #10017: a clear must win over a search started before it.
      group('clearing the search', () {
        const searchStarted = Duration(milliseconds: 400);
        const insideDebounce = Duration(milliseconds: 100);

        Completer<List<UserProfile>> holdSearch(String query) {
          final response = Completer<List<UserProfile>>();
          when(
            () => profileRepository.searchUsers(
              query: query,
              limit: any(named: 'limit'),
              sortBy: any(named: 'sortBy'),
            ),
          ).thenAnswer((_) => response.future);
          return response;
        }

        Future<void> typeInField(WidgetTester tester, String text) =>
            tester.enterText(find.byType(TextField), text);

        void expectOnlyContacts() {
          expect(personRow('Alice'), findsOneWidget);
          expect(personRow('Bob'), findsNothing);
          expect(find.text(l10n.newMessageNoUsersFound), findsNothing);
          expect(find.text(l10n.userPickerSearchFailedTryAgain), findsNothing);
        }

        for (final allowGroups in [false, true]) {
          final mode = allowGroups ? 'with groups on' : 'one-to-one';

          testWidgets('keeps the contacts when a search returns people after '
              'the field is cleared, $mode', (tester) async {
            final response = holdSearch('bo');
            await openSheet(
              tester,
              allowGroups: allowGroups,
              contacts: [candidate(alicePubkey, 'Alice')],
            );

            await typeInField(tester, 'bo');
            await tester.pump(searchStarted);
            await typeInField(tester, '');
            await tester.pump();
            expectOnlyContacts();

            response.complete([candidate(bobPubkey, 'Bob')]);
            await tester.pump();
            expectOnlyContacts();
            await tester.pump(searchStarted);

            expectOnlyContacts();
          });

          testWidgets('keeps the contacts when a search finds nobody after '
              'the field is cleared, $mode', (tester) async {
            final response = holdSearch('bo');
            await openSheet(
              tester,
              allowGroups: allowGroups,
              contacts: [candidate(alicePubkey, 'Alice')],
            );

            await typeInField(tester, 'bo');
            await tester.pump(searchStarted);
            await typeInField(tester, '');
            await tester.pump();

            response.complete(const []);
            await tester.pump();
            expectOnlyContacts();
            await tester.pump(searchStarted);

            expectOnlyContacts();
          });

          testWidgets('keeps the contacts when a search fails after the '
              'field is cleared, $mode', (tester) async {
            final response = holdSearch('bo');
            await openSheet(
              tester,
              allowGroups: allowGroups,
              contacts: [candidate(alicePubkey, 'Alice')],
            );

            await typeInField(tester, 'bo');
            await tester.pump(searchStarted);
            await typeInField(tester, '');
            await tester.pump();

            response.completeError(Exception('offline'));
            await tester.pump();
            expectOnlyContacts();
            await tester.pump(searchStarted);

            expectOnlyContacts();
          });

          testWidgets('starts no search when the field is cleared before the '
              'debounce ends, $mode', (tester) async {
            final response = holdSearch('bo');
            await openSheet(
              tester,
              allowGroups: allowGroups,
              contacts: [candidate(alicePubkey, 'Alice')],
            );

            await typeInField(tester, 'bo');
            await tester.pump(insideDebounce);
            await typeInField(tester, '');
            await tester.pump(searchStarted);
            // Answers a search only if one wrongly started, so its result
            // would land under the empty field.
            response.complete([candidate(bobPubkey, 'Bob')]);
            await tester.pump();

            expectOnlyContacts();
            verifyNever(
              () => profileRepository.searchUsers(
                query: 'bo',
                limit: any(named: 'limit'),
                sortBy: any(named: 'sortBy'),
              ),
            );
          });
        }

        testWidgets('keeps the spinner when the field is cleared while the '
            'contacts load', (tester) async {
          final signals = Completer<Map<String, UserRankingSignals>>();
          when(
            () => rankingSignalsLoader.load(any()),
          ).thenAnswer((_) => signals.future);
          await pumpPickerWith(
            tester,
            contact: candidate(alicePubkey, 'Alice'),
            settle: false,
          );

          await typeInField(tester, 'bo');
          await typeInField(tester, '');
          await tester.pump();

          expect(find.text(l10n.newMessageNoContacts), findsNothing);
          expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);

          signals.complete({
            alicePubkey: const UserRankingSignals(
              pubkey: alicePubkey,
              youFollow: true,
            ),
          });
          await tester.pump();
          await tester.pump(searchStarted);

          expect(personRow('Alice'), findsOneWidget);
        });

        testWidgets('recovers by itself when the field is emptied one '
            'character at a time', (tester) async {
          final response = holdSearch('bo');
          await openSheet(
            tester,
            allowGroups: false,
            contacts: [candidate(alicePubkey, 'Alice')],
          );

          await typeInField(tester, 'bo');
          await tester.pump(searchStarted);
          await typeInField(tester, 'b');
          await tester.pump(insideDebounce);
          await typeInField(tester, '');
          await tester.pump(insideDebounce);

          response.complete(const []);
          await tester.pump();
          expectOnlyContacts();
          await tester.pump(searchStarted);

          expectOnlyContacts();
        });
      });

      group('at the size limit', () {
        final people = [
          for (var index = 0; index < dmGroupMaxParticipants; index++)
            'Person ${String.fromCharCode(65 + index)}',
        ];
        Finder fullNotice() =>
            find.text(l10n.newMessageGroupFull(dmGroupMaxParticipants));

        /// Opens group mode over ten candidates and picks all but the last
        /// two, leaving the group one short of full.
        Future<void> openOneShortOfFull(WidgetTester tester) async {
          useTallSurface(tester);
          await openSheet(
            tester,
            allowGroups: true,
            contacts: [
              for (final (index, name) in people.indexed)
                candidate(
                  (index + 1).toRadixString(16).padLeft(2, '0') * 32,
                  name,
                ),
            ],
          );
          await enterGroupMode(tester);
          for (final name in people.take(dmGroupMaxRecipients - 1)) {
            await tapPerson(tester, name);
          }
        }

        testWidgets('says the group is full once the ninth person is picked', (
          tester,
        ) async {
          await openOneShortOfFull(tester);
          expect(fullNotice(), findsNothing);

          await tapPerson(tester, people[dmGroupMaxRecipients - 1]);

          expect(fullNotice(), findsOneWidget);
          expect(
            tester.getRect(fullNotice()).top,
            greaterThanOrEqualTo(tester.getRect(chipFor(people.first)).bottom),
          );
          // Announced as it appears: nothing else tells a screen reader why
          // the remaining rows just went quiet.
          expect(flagsOf(tester, fullNotice()).isLiveRegion, isTrue);
        });

        testWidgets('stops offering anyone else once the group is full', (
          tester,
        ) async {
          await openOneShortOfFull(tester);
          final lastPerson = personRow(people.last);
          expect(flagsOf(tester, lastPerson).isEnabled, Tristate.isTrue);

          await tapPerson(tester, people[dmGroupMaxRecipients - 1]);

          expect(flagsOf(tester, lastPerson).isEnabled, Tristate.isFalse);
          await tapPerson(tester, people.last);
          expect(chipFor(people.last), findsNothing);
          expect(flagsOf(tester, lastPerson).isSelected, Tristate.isFalse);
        });

        testWidgets('lets a picked person go from a full group, which reopens '
            'it', (tester) async {
          await openOneShortOfFull(tester);
          await tapPerson(tester, people[dmGroupMaxRecipients - 1]);
          expect(fullNotice(), findsOneWidget);
          expect(
            flagsOf(tester, personRow(people.first)).isEnabled,
            Tristate.isTrue,
          );

          await tapPerson(tester, people.first);

          expect(fullNotice(), findsNothing);
          expect(chipFor(people.first), findsNothing);
          expect(
            flagsOf(tester, personRow(people.last)).isEnabled,
            Tristate.isTrue,
          );
        });

        testWidgets('fits a full group on a small screen with the keyboard up '
            'and large text', (tester) async {
          const screen = Size(375, 667);
          const keyboardHeight = 260.0;
          await openOneShortOfFull(tester);
          await tapPerson(tester, people[dmGroupMaxRecipients - 1]);
          expect(fullNotice(), findsOneWidget);

          // The picks, the notice and the button now want more room than the
          // sheet has left.
          tester.view.physicalSize = screen;
          tester.view.viewInsets = const FakeViewPadding(
            bottom: keyboardHeight,
          );
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.resetViewInsets);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            tester.getRect(startButton()).bottom,
            lessThanOrEqualTo(screen.height - keyboardHeight),
          );
          expect(tester.getSize(find.byType(ListView)).height, greaterThan(0));
        });
      });

      testWidgets('back leaves group mode and forgets who was picked', (
        tester,
      ) async {
        final outcome = await openSheet(
          tester,
          allowGroups: true,
          contacts: [
            candidate(alicePubkey, 'Alice'),
            candidate(bobPubkey, 'Bob'),
          ],
        );
        await enterGroupMode(tester);
        await tapPerson(tester, 'Alice');
        expect(chipFor('Alice'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel(l10n.commonBack));
        await tester.pumpAndSettle();

        expect(outcome.didClose, isFalse);
        expect(find.text(l10n.newMessageTitle), findsOneWidget);
        expect(newGroupRow(), findsOneWidget);

        await enterGroupMode(tester);

        expect(chipFor('Alice'), findsNothing);
        expect(
          flagsOf(tester, personRow('Alice')).isSelected,
          Tristate.isFalse,
        );
      });

      testWidgets('withdraws group mode when a DM restriction resolves while '
          'the sheet is open', (tester) async {
        final isRestricted = StateProvider<bool>((ref) => false);
        final outcome = await openSheet(
          tester,
          allowGroups: true,
          contacts: [
            candidate(alicePubkey, 'Alice'),
            candidate(bobPubkey, 'Bob'),
          ],
          extraOverrides: [
            isDmRestrictedProvider.overrideWith(
              (ref) => ref.watch(isRestricted),
            ),
          ],
        );
        await enterGroupMode(tester);
        await tapPerson(tester, 'Alice');
        expect(chipFor('Alice'), findsOneWidget);
        expect(startButton(), findsOneWidget);

        ProviderScope.containerOf(
          tester.element(find.byType(NewMessageSheet)),
        ).read(isRestricted.notifier).state = true;
        await tester.pumpAndSettle();

        expect(find.text(l10n.newMessageTitle), findsOneWidget);
        expect(newGroupRow(), findsNothing);
        expect(startButton(), findsNothing);
        expect(chipFor('Alice'), findsNothing);
        expect(find.byType(DivineSpriteCheckbox), findsNothing);

        await tester.tap(personRow('Bob'));
        await tester.pumpAndSettle();

        expect(outcome.didClose, isTrue);
        expect(
          outcome.selected?.map((profile) => profile.pubkey),
          equals([bobPubkey]),
        );
      });
    });
  });
}
