// ABOUTME: Tests the local picker data lifecycle without mounting a widget.
// ABOUTME: Covers ranking, retained snapshots, identity, and obsolete async work.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/local_user_picker/local_user_picker_cubit.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/services/user_ranking/user_ranking_signals_loader.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:user_ranking/user_ranking.dart';

import '../../helpers/test_pubkeys.dart';

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockRankingLoader extends Mock implements UserRankingSignalsLoader {}

void main() {
  group('LocalUserPickerCubit', () {
    final a = 'a' * 64;
    final b = 'b' * 64;
    final c = 'c' * 64;
    UserProfile profile(String key, String name) => UserProfile(
      pubkey: key,
      displayName: name,
      rawData: const {},
      createdAt: DateTime.utc(2026),
      eventId: 'e' * 64,
    );
    late _MockFollowRepository follow;
    late _MockProfileRepository profiles;
    late _MockRankingLoader loader;
    late StreamController<List<String>> followers;
    LocalUserPickerCubit create({
      LocalUserPickerState? initialState,
      Set<String> blocked = const {},
    }) {
      final cubit = LocalUserPickerCubit(
        followRepository: follow,
        profileRepository: profiles,
        rankingSignalsLoader: loader,
        isBlocked: blocked.contains,
        initialState: initialState,
      );
      addTearDown(cubit.close);
      return cubit;
    }

    void stubCached(List<UserProfile> cached) =>
        when(() => profiles.getCachedProfiles(pubkeys: any(named: 'pubkeys')))
            .thenAnswer((_) async => cached);

    setUp(() {
      follow = _MockFollowRepository();
      profiles = _MockProfileRepository();
      loader = _MockRankingLoader();
      followers = StreamController<List<String>>.broadcast(sync: true);
      addTearDown(() {
        unawaited(followers.close());
      });
      when(() => follow.isInitialized).thenReturn(true);
      when(() => follow.followingPubkeys).thenReturn([a, b, c]);
      when(follow.streamMyFollowers).thenAnswer((_) => followers.stream);
      when(() => profiles.getCachedProfiles(pubkeys: any(named: 'pubkeys')))
          .thenAnswer(
            (_) async => [
              profile(a, 'Zoe'),
              profile(b, 'Maria'),
              profile(c, 'Aaron'),
            ],
          );
      when(() => loader.isEligible(any())).thenReturn(true);
      when(() => loader.load(any())).thenAnswer(
        (_) async => {
          a: UserRankingSignals(pubkey: a),
          b: UserRankingSignals(pubkey: b),
          c: UserRankingSignals(pubkey: c),
        },
      );
    });

    test(
      'refreshes after initial ranked emission without moving visible rows',
      () async {
        final cubit = create();
        when(() => loader.refreshInBackground(any())).thenAnswer((_) {
          expect(cubit.state.profiles.map((p) => p.pubkey), [b, a]);
        });
        await cubit.started();
        followers.add([a, b]);
        verify(() => loader.refreshInBackground([b, a])).called(1);
        expect(cubit.state.profiles.map((p) => p.pubkey), [b, a]);
      },
    );

    test(
      'confirmed mutuals override missing or stale follower cache signals',
      () async {
        when(() => loader.load(any())).thenAnswer(
          (_) async => {
            a: UserRankingSignals(pubkey: a, youFollow: true),
            b: UserRankingSignals(
              pubkey: b,
              youFollow: true,
              followsYou: false,
              videoCount: 12,
              lastInteractionAt: DateTime.utc(2026),
            ),
          },
        );
        final cubit = create();
        await cubit.started();
        followers.add([a]);
        expect(cubit.state.rankingSignals[a]!.youFollow, isTrue);
        expect(cubit.state.rankingSignals[a]!.followsYou, isTrue);
        followers.add([a, b]);
        expect(cubit.state.rankingSignals[b]!.followsYou, isTrue);
        expect(cubit.state.rankingSignals[b]!.videoCount, 12);
        expect(
          cubit.state.rankingSignals[b]!.lastInteractionAt,
          DateTime.utc(2026),
        );
        verify(() => loader.refreshInBackground(any())).called(1);
      },
    );

    test(
      'ranks initial mutuals then appends late mutuals under the active query',
      () async {
        final cubit = create();
        await cubit.started();
        followers.add([a, b]);
        expect(cubit.state.profiles.map((p) => p.pubkey), [b, a]);
        cubit.queryChanged('a');
        expect(cubit.state.visibleProfiles.map((p) => p.pubkey), [b]);
        followers.add([a, b, c]);
        expect(cubit.state.profiles.map((p) => p.pubkey), [b, a, c]);
        expect(cubit.state.visibleProfiles.map((p) => p.pubkey), [b, c]);
      },
    );

    test('same-owner replacement retains query metadata and first-visible positions while loading', () async {
      final original = create();
      await original.started();
      followers.add([a, b]);
      original.queryChanged('a');
      expect(original.state.profiles.map((p) => p.pubkey), [b, a]);
      final snapshot = original.state;
      await original.close();
      final cached = Completer<List<UserProfile>>();
      when(() => profiles.getCachedProfiles(pubkeys: any(named: 'pubkeys')))
          .thenAnswer((_) => cached.future);
      final replacement = create(initialState: snapshot);
      final loading = replacement.started();
      expect(replacement.state.visibleProfiles.map((p) => p.pubkey), [b]);
      cached.complete([profile(c, 'Aaron')]);
      await loading;
      followers.add([a, b, c]);
      expect(replacement.state.profiles.map((p) => p.pubkey), [b, a, c]);
      expect(replacement.state.visibleProfiles.map((p) => p.pubkey), [b, c]);
    });

    test('replacement retains mutuals until following initializes', () async {
      final original = create();
      await original.started();
      followers.add([a, b]);
      final snapshot = original.state;
      await original.close();
      final initialized = Completer<void>();
      when(() => follow.isInitialized).thenReturn(false);
      when(() => follow.initialized).thenAnswer((_) => initialized.future);
      when(() => follow.followingPubkeys).thenReturn([]);
      final replacement = create(initialState: snapshot);
      final loading = replacement.started();
      await pumpEventQueue();
      expect(replacement.state.profiles.map((p) => p.pubkey), [b, a]);
      verifyNever(() => loader.load(const <String>[]));
      when(() => follow.followingPubkeys).thenReturn([a, b, c]);
      when(() => follow.isInitialized).thenReturn(true);
      initialized.complete();
      await loading;
      followers.add([a, b, c]);
      expect(replacement.state.profiles.map((p) => p.pubkey), [b, a, c]);
    });

    test(
      'closing before following initializes ignores its late result',
      () async {
        final initialized = Completer<void>();
        when(() => follow.isInitialized).thenReturn(false);
        when(() => follow.initialized).thenAnswer((_) => initialized.future);
        when(() => follow.followingPubkeys).thenReturn([]);
        final cubit = create();
        final loading = cubit.started();
        await pumpEventQueue();
        await cubit.close();
        final closed = cubit.state;
        initialized.complete();
        await loading;
        expect(cubit.state, closed);
        verifyNever(() => loader.load(any()));
      },
    );

    test(
      'vanished identity updates matching without moving existing rows',
      () async {
        final cubit = create();
        await cubit.started();
        followers.add([a, b]);
        expect(cubit.state.profiles.map((p) => p.pubkey), [b, a]);
        cubit.queryChanged('Zoe');
        expect(cubit.state.visibleProfiles.map((p) => p.pubkey), [a]);
        cubit.identityChanged(
          vanishedPubkeys: {a},
          deletedAccountLabel: 'withdrawn',
        );
        expect(cubit.state.visibleProfiles, isEmpty);
        cubit.queryChanged('withdrawn');
        expect(cubit.state.visibleProfiles.map((p) => p.pubkey), [a]);
        expect(cubit.state.profiles.map((p) => p.pubkey), [b, a]);
      },
    );

    test(
      'retained state cannot be changed through caller-owned collections',
      () async {
        final rows = [profile(a, 'Zoe'), profile(b, 'Maria')];
        final order = [a, b];
        final signals = {
          a: UserRankingSignals(pubkey: a),
          b: UserRankingSignals(pubkey: b),
        };
        final vanished = <String>{};
        final snapshot = LocalUserPickerState(
          profiles: rows,
          order: order,
          rankingSignals: signals,
          vanishedPubkeys: vanished,
          status: LocalUserPickerStatus.ready,
          orderReady: true,
          query: 'Zoe',
        );
        rows.clear();
        order.clear();
        signals.clear();
        vanished.add(a);
        final cubit = create(initialState: snapshot);
        expect(cubit.state.visibleProfiles.map((p) => p.pubkey), [a]);
        expect(cubit.state.order, [a, b]);
        expect(cubit.state.rankingSignals.keys, [a, b]);
        expect(() => cubit.state.profiles.clear(), throwsUnsupportedError);
        expect(() => cubit.state.order.clear(), throwsUnsupportedError);
        expect(
          () => cubit.state.rankingSignals.clear(),
          throwsUnsupportedError,
        );
        expect(
          () => cubit.state.vanishedPubkeys.add(a),
          throwsUnsupportedError,
        );
      },
    );

    test('successful signal omissions remove retained rows even when profile reads fail', () async {
      final original = create();
      await original.started();
      followers.add([a, b, c]);
      expect(original.state.profiles.map((p) => p.pubkey), [c, b, a]);
      final snapshot = original.state;
      await original.close();
      when(() => loader.load(any()))
          .thenAnswer((_) async => {b: UserRankingSignals(pubkey: b)});
      when(() => profiles.getCachedProfiles(pubkeys: any(named: 'pubkeys')))
          .thenThrow(StateError('cache unavailable'));
      final replacement = create(initialState: snapshot);
      await replacement.started();
      expect(replacement.state.profiles.map((p) => p.pubkey), [b]);
    });

    test('failed reads retain only still-followed eligible metadata', () async {
      final original = create();
      await original.started();
      followers.add([a, b, c]);
      expect(original.state.profiles.length, 3);
      final snapshot = original.state;
      await original.close();
      final replacement = create(initialState: snapshot);
      when(() => follow.followingPubkeys).thenReturn([a, b]);
      when(() => loader.isEligible(a)).thenReturn(false);
      when(() => loader.load(any()))
          .thenThrow(StateError('signals unavailable'));
      when(() => profiles.getCachedProfiles(pubkeys: any(named: 'pubkeys')))
          .thenThrow(StateError('cache unavailable'));
      await replacement.started();
      expect(replacement.state.profiles.map((p) => p.pubkey), [b]);
    });

    test(
      'older overlapping load cannot replace the newer eligibility snapshot',
      () async {
        final pending = Completer<Map<String, UserRankingSignals>>();
        final entered = Completer<void>();
        when(() => loader.load(any())).thenAnswer((_) {
          entered.complete();
          return pending.future;
        });
        final cubit = create();
        final oldLoad = cubit.started();
        await entered.future;
        when(() => loader.load(any()))
            .thenAnswer((_) async => {b: UserRankingSignals(pubkey: b)});
        await cubit.started();
        followers.add([a, b, c]);
        expect(cubit.state.profiles.map((p) => p.pubkey), [b]);
        final current = cubit.state;
        pending.complete({a: UserRankingSignals(pubkey: a)});
        await oldLoad;
        expect(cubit.state, current);
      },
    );

    test('closing during profile read discards late data', () async {
      final pending = Completer<List<UserProfile>>();
      final entered = Completer<void>();
      when(() => profiles.getCachedProfiles(pubkeys: any(named: 'pubkeys')))
          .thenAnswer((_) {
            entered.complete();
            return pending.future;
          });
      final cubit = create();
      final loading = cubit.started();
      await entered.future;
      await cubit.close();
      final closed = cubit.state;
      pending.complete([profile(a, 'Zoe')]);
      await loading;
      expect(cubit.state, closed);
      expect(cubit.state.profiles, isEmpty);
    });

    test('all follower sources failing falls back to currently eligible candidates', () async {
      final cubit = create();
      await cubit.started();
      when(() => loader.isEligible(a)).thenReturn(false);
      when(() => follow.followingPubkeys).thenReturn([a, b]);
      followers.addError(
        StateError('followers unavailable'),
        StackTrace.current,
      );
      expect(cubit.state.profiles.map((p) => p.pubkey), [b]);
      expect(cubit.state.status, LocalUserPickerStatus.failure);
    });

    test('lists nobody unconfirmed when part of the lookup answered', () async {
      final cubit = create(
        initialState: LocalUserPickerState(
          profiles: [profile(a, 'Zoe')],
          status: LocalUserPickerStatus.ready,
        ),
      );
      await cubit.started();
      expect(cubit.state.profiles, hasLength(1));
      followers.addError(const IncompleteFollowerLookupException());

      expect(cubit.state.profiles, isEmpty);
      expect(cubit.state.status, LocalUserPickerStatus.failure);
    });

    test('typing filters the fallback without another lookup', () async {
      final cubit = create();
      await cubit.started();
      followers.addError(Exception('relay down'));
      cubit.queryChanged('mar');
      await pumpEventQueue();

      expect(cubit.state.visibleProfiles.map((p) => p.pubkey), [b]);
      verify(follow.streamMyFollowers).called(1);
    });

    test('is ready only once every follower source answered', () async {
      final cubit = create();
      await cubit.started();
      followers.add([a]);
      expect(cubit.state.profiles.map((p) => p.pubkey), [a]);
      expect(cubit.state.status, LocalUserPickerStatus.loading);

      await followers.close();
      await pumpEventQueue();
      expect(cubit.state.status, LocalUserPickerStatus.ready);
    });

    test('refreshes the ranking only once per load', () async {
      final cubit = create();
      await cubit.started();
      followers.add([a, b]);
      await followers.close();
      await pumpEventQueue();

      verify(() => loader.refreshInBackground(any())).called(1);
    });

    group('mutuals whose profile is not cached', () {
      late List<List<String>> requests;

      /// Answers profile requests with whichever of [published] they name.
      void stubPublished(List<UserProfile> published) =>
          when(
            () => profiles.fetchBatchProfiles(pubkeys: any(named: 'pubkeys')),
          ).thenAnswer((invocation) async {
            final keys = invocation.namedArguments[#pubkeys] as List<String>;
            requests.add(keys);
            return {
              for (final profile in published)
                if (keys.contains(profile.pubkey)) profile.pubkey: profile,
            };
          });

      /// Leaves request number n unanswered until completer n completes.
      List<Completer<Map<String, UserProfile>>> holdRequests(int count) {
        final answers = List.generate(
          count,
          (_) => Completer<Map<String, UserProfile>>(),
        );
        when(() => profiles.fetchBatchProfiles(pubkeys: any(named: 'pubkeys')))
            .thenAnswer((invocation) {
              requests.add(invocation.namedArguments[#pubkeys] as List<String>);
              return answers[requests.length - 1].future;
            });
        return answers;
      }

      /// Follows one account more than fits into one request.
      List<String> followMoreThanOneBatch() {
        final keys = [
          for (var seed = 1; seed <= searchProfileResolveChunkSize + 1; seed++)
            testPubkeyFromSeed(seed),
        ];
        when(() => follow.followingPubkeys).thenReturn(keys);
        when(() => loader.load(any())).thenAnswer(
          (_) async => {
            for (final key in keys) key: UserRankingSignals(pubkey: key),
          },
        );
        return keys;
      }

      setUp(() {
        requests = [];
        stubCached([]);
        stubPublished([profile(a, 'Zoe'), profile(b, 'Maria')]);
        when(() => profiles.isVanished(any())).thenReturn(false);
      });

      test('are listed when no follow is cached', () async {
        final cubit = create();
        await cubit.started();
        followers.add([a]);
        await pumpEventQueue();

        expect(cubit.state.profiles.map((p) => p.pubkey), [a]);
      });

      test('are listed when only a non-mutual follow is cached', () async {
        stubCached([profile(c, 'Aaron')]);
        final cubit = create();
        await cubit.started();
        followers.add([a]);
        await pumpEventQueue();

        expect(cubit.state.profiles.map((p) => p.pubkey), [a]);
      });

      test('are listed when the cached profiles cannot be read', () async {
        when(() => profiles.getCachedProfiles(pubkeys: any(named: 'pubkeys')))
            .thenThrow(StateError('cache unavailable'));
        final cubit = create();
        await cubit.started();
        followers.add([a]);
        await pumpEventQueue();

        expect(cubit.state.profiles.map((p) => p.pubkey), [a]);
      });

      test('are added below cached mutuals, which show at once', () async {
        stubCached([profile(a, 'Zoe')]);
        final answers = holdRequests(1);
        final cubit = create();
        await cubit.started();
        followers.add([a, b]);
        expect(cubit.state.profiles.map((p) => p.pubkey), [a]);

        answers.single.complete({b: profile(b, 'Maria')});
        await pumpEventQueue();
        expect(cubit.state.profiles.map((p) => p.pubkey), [a, b]);
      });

      test(
        'do not end in an empty list before a follower source answers',
        () async {
          final cubit = create();
          await cubit.started();
          await pumpEventQueue();

          expect(cubit.state.status, LocalUserPickerStatus.loading);
        },
      );

      test('keep the picker loading until their profiles arrive', () async {
        final answers = holdRequests(1);
        final cubit = create();
        await cubit.started();
        followers.add([a]);
        await followers.close();
        await pumpEventQueue();
        expect(cubit.state.status, LocalUserPickerStatus.loading);

        answers.single.complete({a: profile(a, 'Zoe')});
        await pumpEventQueue();
        expect(cubit.state.profiles.map((p) => p.pubkey), [a]);
        expect(cubit.state.status, LocalUserPickerStatus.ready);
      });

      test('are the only follows whose profile is requested', () async {
        final cubit = create();
        await cubit.started();
        followers.add([a]);
        await pumpEventQueue();

        expect(requests, [
          [a],
        ]);
      });

      test('are requested in follow order, not by closeness', () async {
        when(() => follow.followingPubkeys).thenReturn([b, a, c]);
        when(() => loader.load(any())).thenAnswer(
          (_) async => {
            a: UserRankingSignals(pubkey: a),
            b: UserRankingSignals(pubkey: b),
            c: UserRankingSignals(
              pubkey: c,
              lastInteractionAt: DateTime.utc(2026),
            ),
          },
        );
        final cubit = create();
        await cubit.started();
        followers.add([a, c, b]);
        await pumpEventQueue();

        expect(cubit.state.profiles.map((p) => p.pubkey), [c, b, a]);
        expect(requests, [
          [b, a, c],
        ]);
      });

      test('are requested in batches and shown as each one arrives', () async {
        final keys = followMoreThanOneBatch();
        final answers = holdRequests(2);
        final cubit = create();
        await cubit.started();
        followers.add(keys);
        await pumpEventQueue();
        expect(requests, [keys.take(searchProfileResolveChunkSize).toList()]);

        answers.first.complete({});
        await pumpEventQueue();
        expect(cubit.state.profiles, hasLength(searchProfileResolveChunkSize));
        expect(requests, hasLength(2));
        expect(requests.last, [keys.last]);

        answers.last.complete({});
        await pumpEventQueue();
        expect(cubit.state.profiles, hasLength(keys.length));
      });

      test('are all listed when one of several requests fails', () async {
        final keys = followMoreThanOneBatch();
        final answers = holdRequests(2);
        final cubit = create();
        await cubit.started();
        followers.add(keys);
        await pumpEventQueue();
        answers.first.completeError(Exception('offline'));
        answers.last.complete({});
        await pumpEventQueue();

        expect(requests, hasLength(2));
        expect(cubit.state.profiles, hasLength(keys.length));
      });

      test(
        'are requested once when a later source confirms them again',
        () async {
          final cubit = create();
          await cubit.started();
          followers
            ..add([a])
            ..add([a, b]);
          await pumpEventQueue();

          expect(requests, [
            [a],
            [b],
          ]);
          expect(cubit.state.profiles.map((p) => p.pubkey), [a, b]);
        },
      );

      test(
        'have a generated name when they never published a profile',
        () async {
          stubPublished([]);
          final cubit = create();
          await cubit.started();
          followers.add([a]);
          await pumpEventQueue();

          expect(cubit.state.profiles.map((p) => p.bestDisplayName), [
            UserProfile.defaultDisplayNameFor(a),
          ]);
        },
      );

      test('have a generated name when the request fails', () async {
        when(() => profiles.fetchBatchProfiles(pubkeys: any(named: 'pubkeys')))
            .thenAnswer((_) async => throw Exception('offline'));
        final cubit = create();
        await cubit.started();
        followers.add([a]);
        await pumpEventQueue();

        expect(cubit.state.profiles.map((p) => p.bestDisplayName), [
          UserProfile.defaultDisplayNameFor(a),
        ]);
      });

      test('are looked up again after a replaced picker failed to', () async {
        when(() => profiles.fetchBatchProfiles(pubkeys: any(named: 'pubkeys')))
            .thenAnswer((_) async => throw Exception('offline'));
        final original = create();
        await original.started();
        followers.add([a]);
        await pumpEventQueue();
        final snapshot = original.state;
        expect(snapshot.profiles.map((p) => p.pubkey), [a]);
        await original.close();

        stubPublished([profile(a, 'Zoe')]);
        final replacement = create(initialState: snapshot);
        await replacement.started();
        followers.add([a]);
        await pumpEventQueue();

        expect(replacement.state.profiles.map((p) => p.bestDisplayName), [
          'Zoe',
        ]);
      });

      test('stay out when their account was deleted', () async {
        when(() => profiles.isVanished(a)).thenReturn(true);
        final cubit = create();
        await cubit.started();
        followers.add([a, b]);
        await pumpEventQueue();

        expect(cubit.state.profiles.map((p) => p.pubkey), [b]);
      });

      test('stay out when already recorded as deleted', () async {
        final cubit = create()
          ..identityChanged(
            vanishedPubkeys: {a},
            deletedAccountLabel: 'withdrawn',
          );
        await cubit.started();
        followers.add([a, b]);
        await pumpEventQueue();

        expect(cubit.state.profiles.map((p) => p.pubkey), [b]);
      });

      test('leave a replaced picker when their account was deleted', () async {
        when(() => profiles.isVanished(a)).thenReturn(true);
        stubPublished([profile(b, 'Maria')]);
        final cubit = create(
          initialState: LocalUserPickerState(
            profiles: [UserProfile.withoutMetadata(a)],
          ),
        );
        await cubit.started();
        expect(cubit.state.profiles.map((p) => p.pubkey), [a]);
        followers.add([a, b]);
        await pumpEventQueue();

        expect(cubit.state.profiles.map((p) => p.pubkey), [b]);
      });

      test('are neither requested nor listed when blocked', () async {
        final cubit = create(blocked: {a});
        await cubit.started();
        followers.add([a, b]);
        await pumpEventQueue();

        expect(requests, [
          [b],
        ]);
        expect(cubit.state.profiles.map((p) => p.pubkey), [b]);
      });

      test('are not requested when blocked while another is open', () async {
        final answers = holdRequests(2);
        final blocked = <String>{};
        final cubit = create(blocked: blocked);
        await cubit.started();
        followers
          ..add([a])
          ..add([a, b, c]);
        await pumpEventQueue();
        blocked.add(b);
        answers.first.complete({});
        await pumpEventQueue();

        expect(requests, [
          [a],
          [c],
        ]);
      });

      test('stay out when unfollowed before their profile arrives', () async {
        final answers = holdRequests(1);
        final cubit = create();
        await cubit.started();
        followers.add([a, b]);
        await pumpEventQueue();
        when(() => follow.followingPubkeys).thenReturn([b, c]);
        answers.single.complete({a: profile(a, 'Zoe'), b: profile(b, 'Maria')});
        await pumpEventQueue();

        expect(cubit.state.profiles.map((p) => p.pubkey), [b]);
      });

      test('are not requested once the picker is closed', () async {
        final answers = holdRequests(2);
        final cubit = create();
        await cubit.started();
        followers
          ..add([a])
          ..add([a, b]);
        await pumpEventQueue();
        await cubit.close();
        answers.first.complete({a: profile(a, 'Zoe')});
        await pumpEventQueue();

        expect(requests, [
          [a],
        ]);
        expect(cubit.state.profiles, isEmpty);
      });

      test('from an older load neither show in nor end a newer one', () async {
        final answers = holdRequests(1);
        final cubit = create();
        await cubit.started();
        followers.add([a]);
        await followers.close();
        await pumpEventQueue();
        expect(requests, hasLength(1));

        final newerFollowers = StreamController<List<String>>();
        addTearDown(newerFollowers.close);
        when(follow.streamMyFollowers).thenAnswer((_) => newerFollowers.stream);
        await cubit.started();
        answers.single.complete({a: profile(a, 'Zoe')});
        await pumpEventQueue();

        expect(cubit.state.profiles, isEmpty);
        expect(cubit.state.status, LocalUserPickerStatus.loading);
      });
    });

    group('with nobody to list', () {
      setUp(() => stubCached([]));

      test('fails and logs why when no follower source answers', () async {
        final logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
        addTearDown(logCapture.clearAllLogs);
        final cubit = create();
        await cubit.started();
        followers.addError(
          StateError('followers unavailable'),
          StackTrace.current,
        );
        await followers.close();
        await pumpEventQueue();

        expect(cubit.state.profiles, isEmpty);
        expect(cubit.state.status, LocalUserPickerStatus.failure);
        expect(
          logCapture.getRecentLogs().map((entry) => entry.message),
          contains(contains('followers unavailable')),
        );
        verify(() => loader.refreshInBackground([])).called(1);
      });

      test('looks again when a name is typed after a failed lookup', () async {
        final cubit = create();
        await cubit.started();
        followers.addError(Exception('relay down'));
        expect(cubit.state.status, LocalUserPickerStatus.failure);

        cubit
          ..queryChanged('m')
          ..queryChanged('ma');
        await pumpEventQueue();
        expect(cubit.state.status, LocalUserPickerStatus.loading);
        expect(cubit.state.query, 'ma');
        verify(follow.streamMyFollowers).called(2);
      });

      test('does not look again when a name is typed otherwise', () async {
        final cubit = create();
        await cubit.started();
        cubit.queryChanged('m');
        followers.add([]);
        await followers.close();
        await pumpEventQueue();
        expect(cubit.state.status, LocalUserPickerStatus.ready);
        cubit.queryChanged('ma');
        await pumpEventQueue();

        expect(cubit.state.status, LocalUserPickerStatus.ready);
        verify(follow.streamMyFollowers).called(1);
      });

      test('is ready once the lookup finished without a mutual', () async {
        final cubit = create();
        await cubit.started();
        followers.add([]);
        await pumpEventQueue();
        expect(cubit.state.status, LocalUserPickerStatus.loading);

        await followers.close();
        await pumpEventQueue();
        expect(cubit.state.profiles, isEmpty);
        expect(cubit.state.status, LocalUserPickerStatus.ready);
        verify(() => loader.refreshInBackground([])).called(1);
      });

      test('is ready without a lookup when nobody is followed', () async {
        when(() => follow.followingPubkeys).thenReturn([]);
        when(() => loader.load(any())).thenAnswer((_) async => {});
        final cubit = create();
        await cubit.started();

        expect(cubit.state.status, LocalUserPickerStatus.ready);
        verifyNever(follow.streamMyFollowers);
        verify(() => loader.refreshInBackground([])).called(1);
      });

      test('loads again when no inherited row is confirmed yet', () async {
        final cubit = create(
          initialState: LocalUserPickerState(
            profiles: [profile(a, 'Zoe')],
            status: LocalUserPickerStatus.ready,
          ),
        );
        await cubit.started();
        expect(cubit.state.profiles.map((p) => p.pubkey), [a]);
        followers.add([]);

        expect(cubit.state.profiles, isEmpty);
        expect(cubit.state.status, LocalUserPickerStatus.loading);
      });

      test(
        'clears inherited rows when the follower stream completes empty',
        () async {
          final cubit = create(
            initialState: LocalUserPickerState(
              profiles: [profile(a, 'Zoe')],
              status: LocalUserPickerStatus.ready,
            ),
          );
          await cubit.started();
          expect(cubit.state.profiles.map((p) => p.pubkey), [a]);

          // The repository does not emit an empty union.
          await followers.close();
          await pumpEventQueue();

          expect(cubit.state.profiles, isEmpty);
          expect(cubit.state.status, LocalUserPickerStatus.ready);
        },
      );

      test('loads again when every inherited row was unfollowed', () async {
        final cubit = create(
          initialState: LocalUserPickerState(
            profiles: [profile(a, 'Zoe')],
            status: LocalUserPickerStatus.ready,
          ),
        );
        when(() => follow.followingPubkeys).thenReturn([b, c]);
        await cubit.started();

        expect(cubit.state.profiles, isEmpty);
        expect(cubit.state.status, LocalUserPickerStatus.loading);
      });

      test('drops an inherited empty result as soon as it starts', () async {
        final cubit = create(
          initialState: LocalUserPickerState(
            status: LocalUserPickerStatus.failure,
          ),
        );
        final started = cubit.started();
        expect(cubit.state.status, LocalUserPickerStatus.loading);

        await started;
        expect(cubit.state.status, LocalUserPickerStatus.loading);
      });
    });

    test(
      'hydrated metadata for the same event refreshes visible rows',
      () async {
        final original = create();
        await original.started();
        followers.add([a, b]);
        expect(original.state.profiles.map((p) => p.displayName), [
          'Maria',
          'Zoe',
        ]);
        final snapshot = original.state;
        await original.close();
        when(() => profiles.getCachedProfiles(pubkeys: any(named: 'pubkeys')))
            .thenAnswer((_) async => [profile(a, 'Aaron')]);
        final replacement = create(initialState: snapshot);
        await replacement.started();
        followers.add([a, b]);
        expect(replacement.state.profiles.map((p) => p.displayName), [
          'Maria',
          'Aaron',
        ]);
      },
    );
  });
}
