// ABOUTME: Unit tests for FollowListSearchBloc.
// ABOUTME: Covers query gating, name resolution, filtering and repo swap.

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/follow_list_search/follow_list_search_bloc.dart';
import 'package:profile_repository/profile_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _Errors extends BlocObserver {
  final captured = <Object>[];
  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    captured.add(error);
    super.onError(bloc, error, stackTrace);
  }
}

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockFollowRepository extends Mock implements FollowRepository {}

// Full 64-character hex pubkeys — never truncate in app code, logs, or
// stored state. Full IDs only.
const String _alicePubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const String _bobPubkey =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const String _carolPubkey =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
const String _subjectPubkey =
    '1111111111111111111111111111111111111111111111111111111111111111';

const List<String> _allPubkeys = [_alicePubkey, _bobPubkey, _carolPubkey];

const _privateKeyQuery =
    'my key nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5';

/// Advance fake time beyond the 300 ms search debounce.
const _pastDebounce = Duration(milliseconds: 400);

UserProfile _profile({
  required String pubkey,
  String? displayName,
  String? nip05,
}) {
  return UserProfile(
    pubkey: pubkey,
    displayName: displayName,
    nip05: nip05,
    rawData: const {},
    createdAt: DateTime.utc(2026),
    eventId: 'event_for_$pubkey',
  );
}

/// Nothing is cached on this device, so every name comes from the network.
void _stubEmptyCache(_MockProfileRepository repository) {
  when(
    () => repository.getCachedProfiles(pubkeys: any(named: 'pubkeys')),
  ).thenAnswer((_) async => const <UserProfile>[]);
}

void main() {
  setUpAll(() {
    registerFallbackValue(FollowListKind.followers);
  });

  group(FollowListSearchBloc, () {
    late _MockProfileRepository profileRepository;
    late _MockFollowRepository followRepository;

    setUp(() {
      profileRepository = _MockProfileRepository();
      followRepository = _MockFollowRepository();
      _stubEmptyCache(profileRepository);
      // Default: the API cannot answer, so every assertion below is about
      // on-device matching unless it stubs this differently.
      when(
        () => followRepository.searchFollowList(
          pubkey: any(named: 'pubkey'),
          query: any(named: 'query'),
          kind: any(named: 'kind'),
        ),
      ).thenAnswer((_) async => null);
      when(
        () => profileRepository.fetchBatchProfiles(
          pubkeys: any(named: 'pubkeys'),
        ),
      ).thenAnswer(
        (_) async => {
          _alicePubkey: _profile(pubkey: _alicePubkey, displayName: 'Alice'),
          _bobPubkey: _profile(
            pubkey: _bobPubkey,
            displayName: 'Bob',
            nip05: '_@bobby.divine.video',
          ),
          _carolPubkey: _profile(pubkey: _carolPubkey, displayName: 'Carol'),
        },
      );
    });

    FollowListSearchBloc createBloc({bool withRepository = true}) {
      return FollowListSearchBloc(
        followRepository: followRepository,
        subjectPubkey: _subjectPubkey,
        listKind: FollowListKind.followers,
        profileRepository: withRepository ? profileRepository : null,
      );
    }

    test(
      'fresh dependencies resume unresolved names in an inherited query',
      () {
        fakeAsync((clock) {
          final bloc = FollowListSearchBloc(
            followRepository: followRepository,
            profileRepository: profileRepository,
            subjectPubkey: _subjectPubkey,
            listKind: FollowListKind.followers,
            initialState: const FollowListSearchState(
              query: 'alice',
              candidatePubkeys: _allPubkeys,
            ),
          );
          expect(bloc.state.query, 'alice');
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(bloc.state.visibleFrom(_allPubkeys), [_alicePubkey]);
          verify(
            () => profileRepository.fetchBatchProfiles(pubkeys: _allPubkeys),
          ).called(1);
          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test('resolves names in key order, not the list order on screen', () {
      fakeAsync((clock) {
        final bloc = createBloc();
        bloc.add(
          const FollowListSearchQueryChanged('alice', [
            _carolPubkey,
            _alicePubkey,
            _bobPubkey,
          ]),
        );
        clock.flushMicrotasks();
        clock.elapse(_pastDebounce);
        clock.flushMicrotasks();
        expect(bloc.state.visibleFrom(_allPubkeys), [_alicePubkey]);
        verify(
          () => profileRepository.fetchBatchProfiles(pubkeys: _allPubkeys),
        ).called(1);
        unawaited(bloc.close());
        clock.flushMicrotasks();
      });
    });

    test('starts with no query and shows every pubkey', () {
      final bloc = createBloc();
      addTearDown(bloc.close);

      expect(bloc.state.isActive, isFalse);
      expect(bloc.state.visibleFrom(_allPubkeys), _allPubkeys);
    });

    test(
      'ignores a query shorter than the minimum and resolves no profiles',
      () {
        fakeAsync((clock) {
          final bloc = createBloc();
          bloc.add(const FollowListSearchQueryChanged('a', _allPubkeys));
          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.query, isEmpty);
          expect(bloc.state.visibleFrom(_allPubkeys), _allPubkeys);
          verifyNever(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          );

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'treats a query holding a private key as no query and never sends it',
      () {
        fakeAsync((clock) {
          final bloc = createBloc();
          bloc.add(const FollowListSearchQueryChanged('ali', _allPubkeys));
          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(bloc.state.query, 'ali');

          bloc.add(
            const FollowListSearchQueryChanged(_privateKeyQuery, _allPubkeys),
          );
          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.query, isEmpty);
          expect(bloc.state.visibleFrom(_allPubkeys), _allPubkeys);
          verifyNever(
            () => followRepository.searchFollowList(
              pubkey: any(named: 'pubkey'),
              query: any(named: 'query', that: contains('nsec1')),
              kind: any(named: 'kind'),
            ),
          );

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'filters the list down to the display name that matches',
      () {
        fakeAsync((clock) {
          final bloc = createBloc();
          bloc.add(const FollowListSearchQueryChanged('ali', _allPubkeys));
          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(_allPubkeys), [_alicePubkey]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'matches on the NIP-05 handle as well as the display name',
      () {
        fakeAsync((clock) {
          final bloc = createBloc();
          bloc.add(const FollowListSearchQueryChanged('bobby', _allPubkeys));
          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(_allPubkeys), [_bobPubkey]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'matches a pasted hex pubkey prefix',
      () {
        fakeAsync((clock) {
          final bloc = createBloc();
          bloc.add(const FollowListSearchQueryChanged('cccccc', _allPubkeys));
          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(_allPubkeys), [_carolPubkey]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'falls back to the generated name when no repository is wired yet',
      () {
        fakeAsync((clock) {
          final bloc = createBloc(withRepository: false);
          bloc.add(
            FollowListSearchQueryChanged(
              UserProfile.defaultDisplayNameFor(_bobPubkey),
              _allPubkeys,
            ),
          );
          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(_allPubkeys), [_bobPubkey]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'resolves names once a late profile repository arrives',
      () {
        fakeAsync((clock) {
          final bloc = createBloc(withRepository: false);

          bloc.add(const FollowListSearchQueryChanged('ali', _allPubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          bloc.add(FollowListSearchProfileRepositoryChanged(profileRepository));

          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(_allPubkeys), [_alicePubkey]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'keeps matching on generated names when the batch fetch throws',
      () {
        fakeAsync((clock) {
          final previousObserver = Bloc.observer;
          final observer = _Errors();
          Bloc.observer = observer;
          try {
            when(
              () => profileRepository.fetchBatchProfiles(
                pubkeys: any(named: 'pubkeys'),
              ),
            ).thenThrow(Exception('offline'));

            final bloc = createBloc();
            bloc.add(
              FollowListSearchQueryChanged(
                UserProfile.defaultDisplayNameFor(_carolPubkey),
                _allPubkeys,
              ),
            );
            clock.flushMicrotasks();
            clock.elapse(_pastDebounce);
            clock.flushMicrotasks();

            expect(bloc.state.visibleFrom(_allPubkeys), [_carolPubkey]);

            expect(observer.captured, [isA<Exception>()]);
            unawaited(bloc.close());
            clock.flushMicrotasks();
          } finally {
            Bloc.observer = previousObserver;
          }
        });
      },
    );

    test(
      'keeps a row the API matched but this device has no name for',
      () {
        fakeAsync((clock) {
          // The cold-cache case: no profile resolves on device, so on-device
          // matching can only see generated fallback names.
          when(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer((_) async => const {});
          when(
            () => followRepository.searchFollowList(
              pubkey: _subjectPubkey,
              query: 'ali',
              kind: FollowListKind.followers,
            ),
          ).thenAnswer((_) async => const [_alicePubkey]);

          final bloc = createBloc();
          bloc.add(const FollowListSearchQueryChanged('ali', _allPubkeys));
          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(_allPubkeys), [_alicePubkey]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'lists the API matches first, then the ones only this device knows',
      () {
        fakeAsync((clock) {
          // The API knows Carol but not Bob; this device has Bob's name.
          when(
            () => profileRepository.getCachedProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer(
            (_) async => [
              _profile(pubkey: _bobPubkey, displayName: 'Zeta Bob'),
            ],
          );
          when(
            () => followRepository.searchFollowList(
              pubkey: _subjectPubkey,
              query: 'zeta',
              kind: FollowListKind.followers,
            ),
          ).thenAnswer((_) async => const [_carolPubkey]);

          final bloc = createBloc();
          bloc.add(const FollowListSearchQueryChanged('zeta', _allPubkeys));
          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(_allPubkeys), [
            _carolPubkey,
            _bobPubkey,
          ]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'drops API matches from the previous query',
      () {
        fakeAsync((clock) {
          when(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer((_) async => const {});
          when(
            () => followRepository.searchFollowList(
              pubkey: _subjectPubkey,
              query: 'ali',
              kind: FollowListKind.followers,
            ),
          ).thenAnswer((_) async => const [_alicePubkey]);

          final bloc = createBloc();

          bloc.add(const FollowListSearchQueryChanged('ali', _allPubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          bloc.add(const FollowListSearchQueryChanged('zzz', _allPubkeys));

          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.remoteMatches, isEmpty);
          expect(bloc.state.visibleFrom(_allPubkeys), isEmpty);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'skips the API search when there is no subject pubkey',
      () {
        fakeAsync((clock) {
          final bloc = FollowListSearchBloc(
            followRepository: followRepository,
            subjectPubkey: '',
            listKind: FollowListKind.followers,
            profileRepository: profileRepository,
          );
          bloc.add(const FollowListSearchQueryChanged('ali', _allPubkeys));
          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(_allPubkeys), [_alicePubkey]);
          verifyNever(
            () => followRepository.searchFollowList(
              pubkey: any(named: 'pubkey'),
              query: any(named: 'query'),
              kind: any(named: 'kind'),
            ),
          );

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'retries a chunk whose profile fetch threw instead of pinning it',
      () {
        fakeAsync((clock) {
          final previousObserver = Bloc.observer;
          final observer = _Errors();
          Bloc.observer = observer;
          try {
            var attempt = 0;
            when(
              () => profileRepository.fetchBatchProfiles(
                pubkeys: any(named: 'pubkeys'),
              ),
            ).thenAnswer((_) async {
              if (attempt++ == 0) throw Exception('offline');
              return {
                _alicePubkey: _profile(
                  pubkey: _alicePubkey,
                  displayName: 'Alice',
                ),
              };
            });

            final bloc = createBloc();

            bloc.add(const FollowListSearchQueryChanged('ali', _allPubkeys));
            clock.elapse(_pastDebounce);
            clock.flushMicrotasks();
            bloc.add(const FollowListSearchQueryChanged('alic', _allPubkeys));

            clock.flushMicrotasks();
            clock.elapse(_pastDebounce);
            clock.flushMicrotasks();

            expect(bloc.state.visibleFrom(_allPubkeys), [_alicePubkey]);

            expect(observer.captured, [isA<Exception>()]);
            unawaited(bloc.close());
            clock.flushMicrotasks();
          } finally {
            Bloc.observer = previousObserver;
          }
        });
      },
    );

    test(
      'retries a partial profile fetch instead of pinning missing rows',
      () {
        fakeAsync((clock) {
          var attempt = 0;
          when(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer((_) async {
            if (attempt++ == 0) return const <String, UserProfile>{};
            return {
              _alicePubkey: _profile(
                pubkey: _alicePubkey,
                displayName: 'Alice',
              ),
            };
          });

          final bloc = createBloc();

          bloc.add(const FollowListSearchQueryChanged('ali', _allPubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(bloc.state.searchTerms, isNot(contains(_alicePubkey)));

          bloc.add(const FollowListSearchQueryChanged('alic', _allPubkeys));

          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.searchTerms[_alicePubkey]?.name, 'alice');
          expect(bloc.state.visibleFrom(_allPubkeys), [_alicePubkey]);
          verify(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).called(2);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'drops terms resolved through the previous profile repository',
      () {
        fakeAsync((clock) {
          // This repository only knows Alice by a name the query does not
          // match, so the pass pins her to it until the repository changes.
          when(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer(
            (_) async => {
              _alicePubkey: _profile(pubkey: _alicePubkey, displayName: 'Zed'),
            },
          );

          final bloc = createBloc();

          bloc.add(const FollowListSearchQueryChanged('ali', _allPubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(bloc.state.searchTerms[_alicePubkey]?.name, 'zed');
          expect(bloc.state.visibleFrom(_allPubkeys), isEmpty);

          final replacement = _MockProfileRepository();
          _stubEmptyCache(replacement);
          when(
            () =>
                replacement.fetchBatchProfiles(pubkeys: any(named: 'pubkeys')),
          ).thenAnswer(
            (_) async => {
              _alicePubkey: _profile(
                pubkey: _alicePubkey,
                displayName: 'Alice',
              ),
            },
          );
          bloc.add(FollowListSearchProfileRepositoryChanged(replacement));

          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(_allPubkeys), [_alicePubkey]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'ignores stale resolver emissions after the profile repository changes',
      () {
        fakeAsync((clock) {
          final bloc = createBloc();

          final candidatePubkeys = [
            _alicePubkey,
            for (var i = 0; i < 50; i++) i.toRadixString(16).padLeft(64, '0'),
          ];

          final secondOldFetchStarted = Completer<void>();
          final secondOldFetch = Completer<Map<String, UserProfile>>();
          // The old pass's second chunk holds only the last candidate, so only
          // a reply for it can reach the stale-emission guard.
          final stalePubkey = candidatePubkeys.last;
          var oldCalls = 0;
          when(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer((_) {
            if (oldCalls++ == 0) {
              return Future.value({
                _alicePubkey: _profile(
                  pubkey: _alicePubkey,
                  displayName: 'Alicia',
                ),
              });
            }
            if (!secondOldFetchStarted.isCompleted) {
              secondOldFetchStarted.complete();
            }
            return secondOldFetch.future;
          });

          bloc.add(FollowListSearchQueryChanged('ali', candidatePubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(secondOldFetchStarted.isCompleted, isTrue);

          final replacement = _MockProfileRepository();
          _stubEmptyCache(replacement);
          when(
            () =>
                replacement.fetchBatchProfiles(pubkeys: any(named: 'pubkeys')),
          ).thenAnswer(
            (_) async => {
              _alicePubkey: _profile(
                pubkey: _alicePubkey,
                displayName: 'Alice',
              ),
            },
          );
          bloc.add(FollowListSearchProfileRepositoryChanged(replacement));
          clock.flushMicrotasks();

          secondOldFetch.complete({
            stalePubkey: _profile(pubkey: stalePubkey, displayName: 'Stale'),
          });

          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.searchTerms[_alicePubkey]?.name, 'alice');
          expect(bloc.state.searchTerms, isNot(contains(stalePubkey)));

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'a replacement built for the arrived subject pubkey runs the API search',
      () {
        fakeAsync((clock) {
          // Nothing resolves on device, so only the API can produce this match.
          when(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer((_) async => const {});
          when(
            () => followRepository.searchFollowList(
              pubkey: _subjectPubkey,
              query: 'ali',
              kind: FollowListKind.followers,
            ),
          ).thenAnswer((_) async => const [_alicePubkey]);

          final coldStart = FollowListSearchBloc(
            followRepository: followRepository,
            subjectPubkey: '',
            listKind: FollowListKind.followers,
            profileRepository: profileRepository,
          );

          coldStart.add(const FollowListSearchQueryChanged('ali', _allPubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(coldStart.state.visibleFrom(_allPubkeys), isEmpty);

          // What RetainedBlocProvider does once the signed-in key resolves.
          final bloc = FollowListSearchBloc(
            followRepository: followRepository,
            subjectPubkey: _subjectPubkey,
            listKind: FollowListKind.followers,
            profileRepository: profileRepository,
            initialState: coldStart.state,
          );
          unawaited(coldStart.close());

          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(_allPubkeys), [_alicePubkey]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'clearing the query restores the full list',
      () {
        fakeAsync((clock) {
          final bloc = createBloc();

          bloc.add(const FollowListSearchQueryChanged('ali', _allPubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          bloc.add(const FollowListSearchQueryChanged('', _allPubkeys));

          clock.flushMicrotasks();
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.isActive, isFalse);
          expect(bloc.state.visibleFrom(_allPubkeys), _allPubkeys);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'keeps a row already shown in place when a later name matches',
      () {
        fakeAsync((clock) {
          final listFirst = testPubkeyFromSeed(1);
          final listSecond = testPubkeyFromSeed(2);
          final pubkeys = [listFirst, listSecond];
          // The second row's name is on this device; the first row's has to
          // come from the network.
          when(
            () => profileRepository.getCachedProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer(
            (_) async => [
              _profile(pubkey: listSecond, displayName: 'Quinzel B'),
            ],
          );
          final network = Completer<Map<String, UserProfile>>();
          when(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer((_) => network.future);

          final bloc = createBloc();
          bloc.add(FollowListSearchQueryChanged('quinzel', pubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(bloc.state.visibleFrom(pubkeys), [listSecond]);

          network.complete({
            listFirst: _profile(pubkey: listFirst, displayName: 'Quinzel A'),
          });
          clock.flushMicrotasks();

          // Inserting the late match above it would push down the row the
          // user is already looking at.
          expect(bloc.state.visibleFrom(pubkeys), [listSecond, listFirst]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'keeps the whole list until the API answers, then shows its order',
      () {
        fakeAsync((clock) {
          final listFirst = testPubkeyFromSeed(1);
          final listSecond = testPubkeyFromSeed(2);
          final pubkeys = [listFirst, listSecond];
          final api = Completer<List<String>>();
          when(
            () => followRepository.searchFollowList(
              pubkey: _subjectPubkey,
              query: 'quinzel',
              kind: FollowListKind.followers,
            ),
          ).thenAnswer((_) => api.future);

          final bloc = createBloc();
          bloc.add(FollowListSearchQueryChanged('quinzel', pubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(bloc.state.visibleFrom(pubkeys), pubkeys);
          expect(bloc.state.isSearching, isTrue);

          api.complete([listSecond, listFirst]);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(pubkeys), [listSecond, listFirst]);
          expect(bloc.state.isSearching, isFalse);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'starts a new query over in list order',
      () {
        fakeAsync((clock) {
          final listFirst = testPubkeyFromSeed(1);
          final listSecond = testPubkeyFromSeed(2);
          final pubkeys = [listFirst, listSecond];
          when(
            () => profileRepository.getCachedProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer(
            (_) async => [
              _profile(pubkey: listSecond, displayName: 'Quinzel B'),
            ],
          );
          when(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer(
            (_) async => {
              listFirst: _profile(pubkey: listFirst, displayName: 'Quinzel A'),
            },
          );

          final bloc = createBloc();
          bloc.add(FollowListSearchQueryChanged('quinzel', pubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(bloc.state.visibleFrom(pubkeys), [listSecond, listFirst]);

          bloc.add(FollowListSearchQueryChanged('quinz', pubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(pubkeys), [listFirst, listSecond]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'waits for names from the network when the API cannot answer',
      () {
        fakeAsync((clock) {
          final network = Completer<Map<String, UserProfile>>();
          when(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer((_) => network.future);
          final api = Completer<List<String>?>();
          when(
            () => followRepository.searchFollowList(
              pubkey: any(named: 'pubkey'),
              query: any(named: 'query'),
              kind: any(named: 'kind'),
            ),
          ).thenAnswer((_) => api.future);

          final bloc = createBloc();
          bloc.add(const FollowListSearchQueryChanged('zzz', _allPubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(bloc.state.isSearching, isTrue);

          api.complete(null);
          clock.flushMicrotasks();
          expect(bloc.state.remoteSearch, FollowListRemoteSearch.none);
          expect(bloc.state.isSearching, isTrue);

          network.complete(const {});
          clock.flushMicrotasks();
          expect(bloc.state.isSearching, isFalse);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'requests no names from the network once the API has answered',
      () {
        fakeAsync((clock) {
          final api = Completer<List<String>?>();
          when(
            () => followRepository.searchFollowList(
              pubkey: any(named: 'pubkey'),
              query: any(named: 'query'),
              kind: any(named: 'kind'),
            ),
          ).thenAnswer((_) => api.future);

          final bloc = createBloc();
          bloc.add(const FollowListSearchQueryChanged('zzz', _allPubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(bloc.state.isSearching, isTrue);

          api.complete(const []);
          clock.flushMicrotasks();

          expect(bloc.state.nameLookup, FollowListNameLookup.done);
          expect(bloc.state.isSearching, isFalse);
          verifyNever(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          );

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'still reads the names cached on this device after the API answered',
      () {
        fakeAsync((clock) {
          final cache = Completer<List<UserProfile>>();
          when(
            () => profileRepository.getCachedProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer((_) => cache.future);
          when(
            () => followRepository.searchFollowList(
              pubkey: any(named: 'pubkey'),
              query: any(named: 'query'),
              kind: any(named: 'kind'),
            ),
          ).thenAnswer((_) async => const []);

          final bloc = createBloc();
          bloc.add(const FollowListSearchQueryChanged('zzz', _allPubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.remoteSearch, FollowListRemoteSearch.answered);
          expect(bloc.state.isSearching, isTrue);

          cache.complete(const []);
          clock.flushMicrotasks();
          expect(bloc.state.isSearching, isFalse);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'does not wait again on names that did not come back the first time',
      () {
        fakeAsync((clock) {
          var calls = 0;
          final retry = Completer<Map<String, UserProfile>>();
          when(
            () => profileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer((_) {
            if (calls++ == 0) {
              return Future.value(const <String, UserProfile>{});
            }
            return retry.future;
          });
          // Without an API answer, only the name lookups decide when the
          // search is over.
          when(
            () => followRepository.searchFollowList(
              pubkey: any(named: 'pubkey'),
              query: any(named: 'query'),
              kind: any(named: 'kind'),
            ),
          ).thenAnswer((_) async => null);

          final bloc = createBloc();
          bloc.add(const FollowListSearchQueryChanged('zzz', _allPubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(bloc.state.query, 'zzz');
          expect(bloc.state.isSearching, isFalse);

          bloc.add(const FollowListSearchQueryChanged('zzzz', _allPubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          // The names are requested again, but the answer does not wait on
          // accounts that publish no profile.
          expect(calls, 2);
          expect(bloc.state.query, 'zzzz');
          expect(bloc.state.isSearching, isFalse);

          retry.complete(const {});
          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'lists the strongest matches first, then in list order',
      () {
        fakeAsync((clock) {
          final wordPrefix = testPubkeyFromSeed(1);
          final handleOnly = testPubkeyFromSeed(2);
          final nameContains = testPubkeyFromSeed(3);
          final namePrefix = testPubkeyFromSeed(4);
          final pubkeys = [wordPrefix, handleOnly, nameContains, namePrefix];
          when(
            () => profileRepository.getCachedProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer(
            (_) async => [
              _profile(pubkey: wordPrefix, displayName: 'Zakone divine'),
              _profile(
                pubkey: handleOnly,
                displayName: 'Fan',
                nip05: '_@divinefan.divine.video',
              ),
              _profile(pubkey: nameContains, displayName: 'Thedivineone'),
              _profile(pubkey: namePrefix, displayName: 'Divine HQ'),
            ],
          );

          final bloc = createBloc();
          bloc.add(FollowListSearchQueryChanged('divine', pubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(pubkeys), [
            namePrefix,
            wordPrefix,
            nameContains,
            handleOnly,
          ]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'shows an API match even when the name on this device does not match',
      () {
        fakeAsync((clock) {
          // The profile was renamed since this device cached it.
          final renamed = testPubkeyFromSeed(1);
          when(
            () => profileRepository.getCachedProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer(
            (_) async => [_profile(pubkey: renamed, displayName: 'Old name')],
          );
          when(
            () => followRepository.searchFollowList(
              pubkey: _subjectPubkey,
              query: 'quinzel',
              kind: FollowListKind.followers,
            ),
          ).thenAnswer((_) async => [renamed]);

          final bloc = createBloc();
          bloc.add(FollowListSearchQueryChanged('quinzel', [renamed]));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom([renamed]), [renamed]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );

    test(
      'keeps the last results on screen until the next query is ready',
      () {
        fakeAsync((clock) {
          final listFirst = testPubkeyFromSeed(1);
          final listSecond = testPubkeyFromSeed(2);
          final pubkeys = [listFirst, listSecond];
          when(
            () => profileRepository.getCachedProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer(
            (_) async => [
              _profile(pubkey: listFirst, displayName: 'Quinzel A'),
              _profile(pubkey: listSecond, displayName: 'Quinzel B'),
            ],
          );
          final api = Completer<List<String>?>();
          when(
            () => followRepository.searchFollowList(
              pubkey: _subjectPubkey,
              query: 'quinzel b',
              kind: FollowListKind.followers,
            ),
          ).thenAnswer((_) => api.future);

          final bloc = createBloc();
          bloc.add(FollowListSearchQueryChanged('quinzel', pubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(bloc.state.visibleFrom(pubkeys), pubkeys);
          expect(bloc.state.isSearching, isFalse);

          bloc.add(FollowListSearchQueryChanged('quinzel b', pubkeys));
          clock.elapse(_pastDebounce);
          clock.flushMicrotasks();
          expect(bloc.state.isSearching, isTrue);
          expect(bloc.state.visibleFrom(pubkeys), pubkeys);

          api.complete(const []);
          clock.flushMicrotasks();

          expect(bloc.state.visibleFrom(pubkeys), [listSecond]);

          unawaited(bloc.close());
          clock.flushMicrotasks();
        });
      },
    );
  });
}
