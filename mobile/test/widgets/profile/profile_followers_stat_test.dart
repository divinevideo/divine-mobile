// ABOUTME: Tests for ProfileFollowersStat, the profile header's followers column
// ABOUTME: Pins the single isOwnProfile flag that gates the OthersFollowersBloc read

import 'package:bloc_test/bloc_test.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/others_followers/others_followers_bloc.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/widgets/profile/profile_followers_stat.dart';

import '../../helpers/test_provider_overrides.dart';

class _MockOthersFollowersBloc
    extends MockBloc<OthersFollowersEvent, OthersFollowersState>
    implements OthersFollowersBloc {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

const _targetPubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

void main() {
  group(ProfileFollowersStat, () {
    late _MockOthersFollowersBloc othersFollowersBloc;
    late MockFollowRepository followRepository;
    late _MockContentBlocklistRepository blocklistRepository;

    setUp(() {
      blocklistRepository = _MockContentBlocklistRepository();
      when(() => blocklistRepository.isBlocked(any())).thenReturn(false);
      othersFollowersBloc = _MockOthersFollowersBloc();
      when(() => othersFollowersBloc.state).thenReturn(
        const OthersFollowersState(
          status: OthersFollowersStatus.success,
          followersPubkeys: ['a', 'b', 'c'],
          rawFollowersPubkeys: ['a', 'b', 'c'],
          authoritativeFollowerCount: 42,
          targetPubkey: _targetPubkey,
        ),
      );
    });

    /// Mirrors [ProfileGridView]: the ancestor `OthersFollowersBloc` exists
    /// only for other people's profiles, and the same flag is handed down to
    /// the stat. Both must be driven by one value — see below.
    Widget buildSubject({
      required bool isOwnProfile,
      int? initialCount = 7,
      FollowersSnapshot? mySummary = const FollowersSnapshot(
        pubkeys: [],
        count: 51,
      ),
    }) {
      final stat = ProfileFollowersStat(
        pubkey: _targetPubkey,
        displayName: 'Target',
        isOwnProfile: isOwnProfile,
        initialCount: initialCount,
      );

      followRepository = createMockFollowRepository();
      when(() => followRepository.watchMyFollowerSummary(_targetPubkey))
          .thenAnswer((_) => Stream.fromIterable([?mySummary]));
      return testMaterialApp(
        mockFollowRepository: followRepository,
        additionalOverrides: [
          contentBlocklistRepositoryProvider.overrideWithValue(
            blocklistRepository,
          ),
        ],
        home: Scaffold(
          body: SizedBox(
            width: 120,
            child: isOwnProfile
                ? stat
                : BlocProvider<OthersFollowersBloc>.value(
                    value: othersFollowersBloc,
                    child: stat,
                  ),
          ),
        ),
      );
    }

    testWidgets('showing my count does not start a follower list download', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(isOwnProfile: true));
      await tester.pumpAndSettle();

      verifyNever(followRepository.watchMyFollowersCached);
      verify(() => followRepository.watchMyFollowerSummary(_targetPubkey))
          .called(1);
      expect(find.text('51'), findsOneWidget);
    });

    testWidgets('keeps my known count when the loaded one is zero', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          mySummary: const FollowersSnapshot(pubkeys: [], count: 0),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('7'), findsOneWidget);
    });

    testWidgets('shows my loaded zero when no count is known', (tester) async {
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          initialCount: null,
          mySummary: const FollowersSnapshot(pubkeys: [], count: 0),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('shows no number while my count is unknown', (tester) async {
      await tester.pumpWidget(
        buildSubject(isOwnProfile: true, initialCount: null, mySummary: null),
      );
      await tester.pumpAndSettle();

      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('does not count my only follower when I blocked them', (
      tester,
    ) async {
      when(() => blocklistRepository.isBlocked('blocked')).thenReturn(true);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          initialCount: 1,
          mySummary: const FollowersSnapshot(pubkeys: ['blocked'], count: 1),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('shows the ancestor bloc count on another profile', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(isOwnProfile: false));
      await tester.pump();

      expect(find.text('42'), findsOneWidget);
    });

    // Regression guard for #1695 (Crashlytics `Provider<OthersFollowersBloc>
    // not found for BlocBuilder<OthersFollowersBloc, OthersFollowersState>`,
    // #6527). The stat used to decide "is this me?" from
    // `nostrServiceProvider.publicKey` while ProfileGridView gated the
    // provider on `authService.currentPublicKeyHex`. During startup the two
    // disagreed, so an own profile got no provider but still built the
    // other-profile view. Any second source of truth reintroduces that crash
    // here, because this tree deliberately has no OthersFollowersBloc.
    testWidgets('never reads OthersFollowersBloc on the own profile', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(isOwnProfile: true));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(ProfileFollowersStat), findsOneWidget);
    });
  });
}
