import 'dart:async';
import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart'
    show Event, EventKind, Filter, QueryEnd, QueryResult;
import 'package:openvine/models/content_label.dart';
import 'package:openvine/repositories/community_content_label_repository.dart';
import 'package:openvine/services/community_content_warning_constants.dart';
import 'package:profile_repository/profile_repository.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockVideoEvent extends Mock implements VideoEvent {}

// 64-hex pubkeys for distinct authors.
String _hex(String seed) => (seed * 64).substring(0, 64);

const _placeholderPubkey =
    '0000000000000000000000000000000000000000000000000000000000000000';

Event _labelEvent(
  String author,
  List<String> labelValues, {
  required String videoId,
  String namespace = 'content-warning',
}) {
  return Event(author, EventKind.label, [
    ['L', namespace],
    for (final value in labelValues) ['l', value, namespace],
    ['e', videoId],
  ], '');
}

void main() {
  group(CommunityContentLabelRepository, () {
    late _MockNostrClient nostrClient;
    late _MockProfileRepository profileRepository;
    late CommunityContentLabelRepository repository;
    late _MockVideoEvent video;

    const videoId =
        'f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2';
    const creatorPubkey =
        'c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0';
    const addressableId = '34236:$creatorPubkey:vine123';

    final authorA = _hex('a');
    final authorB = _hex('b');
    final authorC = _hex('d');

    setUpAll(() {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(Duration.zero);
      registerFallbackValue(QueryPriority.normal);
      registerFallbackValue(
        Event(_placeholderPubkey, EventKind.label, const [], ''),
      );
    });

    setUp(() {
      nostrClient = _MockNostrClient();
      profileRepository = _MockProfileRepository();
      repository = CommunityContentLabelRepository(
        nostrClient: nostrClient,
        resolveDivineIdentity: profileRepository.resolveDivineIdentity,
      );
      video = _MockVideoEvent();
      when(() => video.id).thenReturn(videoId);
      when(() => video.pubkey).thenReturn(creatorPubkey);
      when(() => video.addressableId).thenReturn(addressableId);
      when(() => video.vineId).thenReturn('vine123');
      when(() => video.addressableDTag).thenReturn('vine123');
      when(() => video.shareKind).thenReturn(34236);
      when(() => video.isAddressableShareKind).thenReturn(true);
      // Default: every author resolves to a Divine identity unless overridden.
      when(
        () => profileRepository.resolveDivineIdentity(any()),
      ).thenAnswer((_) async => true);
    });

    QueryResult result(List<Event> events) => QueryResult(
      events: events,
      endedBy: QueryEnd.complete,
      answeredNetworkRelayCount: 1,
    );

    void stubQuery(List<Event> events) {
      when(
        () => nostrClient.readEvents(
          any(),
          timeout: any(named: 'timeout'),
          requireAllRelaysSettled: true,
          priority: any(named: 'priority'),
        ),
      ).thenAnswer((_) async => result(events));
    }

    group('communityLabelsForVideo', () {
      test('queries e and a targets for addressable videos', () async {
        final captured = <List<Filter>>[];
        when(
          () => nostrClient.readEvents(
            captureAny(),
            timeout: any(named: 'timeout'),
            requireAllRelaysSettled: true,
            priority: QueryPriority.high,
          ),
        ).thenAnswer((
          invocation,
        ) async {
          captured.add(invocation.positionalArguments.first as List<Filter>);
          return result(const []);
        });

        await repository.communityLabelsForVideo(video);

        expect(captured, hasLength(1));
        expect(captured.single, hasLength(2));
        expect(captured.single[0].e, equals([videoId]));
        expect(captured.single[1].a, equals([addressableId]));
      });

      test('does not query an a target for non-addressable videos', () async {
        when(() => video.vineId).thenReturn(videoId);
        when(() => video.shareKind).thenReturn(22);
        when(() => video.isAddressableShareKind).thenReturn(false);
        final captured = <List<Filter>>[];
        when(
          () => nostrClient.readEvents(
            captureAny(),
            timeout: any(named: 'timeout'),
            requireAllRelaysSettled: true,
            priority: QueryPriority.high,
          ),
        ).thenAnswer((
          invocation,
        ) async {
          captured.add(invocation.positionalArguments.first as List<Filter>);
          return result(const []);
        });

        await repository.communityLabelsForVideo(video);

        expect(captured, hasLength(1));
        expect(captured.single, hasLength(1));
        expect(captured.single.single.e, equals([videoId]));
      });

      test(
        'surfaces a label once 3 distinct Divine authors suggest it',
        () async {
          stubQuery([
            _labelEvent(authorA, ['gambling'], videoId: videoId),
            _labelEvent(authorB, ['gambling'], videoId: videoId),
            _labelEvent(authorC, ['gambling'], videoId: videoId),
          ]);

          final result = await repository.communityLabelsForVideo(video);

          expect(result, equals({'gambling'}));
        },
      );

      test('does not surface a label with only 2 distinct authors', () async {
        stubQuery([
          _labelEvent(authorA, ['gambling'], videoId: videoId),
          _labelEvent(authorB, ['gambling'], videoId: videoId),
        ]);

        final result = await repository.communityLabelsForVideo(video);

        expect(result, isEmpty);
      });

      test('counts a repeated author only once', () async {
        stubQuery([
          _labelEvent(authorA, ['gambling'], videoId: videoId),
          _labelEvent(authorA, ['gambling'], videoId: videoId),
          _labelEvent(authorB, ['gambling'], videoId: videoId),
        ]);

        final result = await repository.communityLabelsForVideo(video);

        expect(result, isEmpty);
      });

      test(
        'skips identity lookups for labels below the display threshold',
        () async {
          stubQuery([
            _labelEvent(authorA, ['gambling'], videoId: videoId),
            _labelEvent(authorB, ['gambling'], videoId: videoId),
          ]);

          await repository.communityLabelsForVideo(video);

          verifyNever(() => profileRepository.resolveDivineIdentity(any()));
        },
      );

      test(
        'excludes authors without a Divine identity from the count',
        () async {
          when(
            () => profileRepository.resolveDivineIdentity(authorC),
          ).thenAnswer((_) async => false);
          stubQuery([
            _labelEvent(authorA, ['gambling'], videoId: videoId),
            _labelEvent(authorB, ['gambling'], videoId: videoId),
            _labelEvent(authorC, ['gambling'], videoId: videoId),
          ]);

          final result = await repository.communityLabelsForVideo(video);

          expect(result, isEmpty);
        },
      );

      test('normalizes label aliases before counting', () async {
        stubQuery([
          _labelEvent(authorA, ['NSFW'], videoId: videoId),
          _labelEvent(authorB, ['nsfw'], videoId: videoId),
          _labelEvent(authorC, ['Nsfw'], videoId: videoId),
        ]);

        final result = await repository.communityLabelsForVideo(video);

        expect(result, equals({'nudity'}));
      });

      test('ignores label values outside the known ContentLabel set', () async {
        stubQuery([
          _labelEvent(authorA, ['banana'], videoId: videoId),
          _labelEvent(authorB, ['banana'], videoId: videoId),
          _labelEvent(authorC, ['banana'], videoId: videoId),
        ]);

        final result = await repository.communityLabelsForVideo(video);

        expect(result, isEmpty);
      });

      for (final end in [QueryEnd.relayClosed, QueryEnd.socketDropped]) {
        test(
          'rejects an empty read ended by ${end.name}, then retries',
          () async {
            when(
              () => nostrClient.readEvents(
                any(),
                timeout: any(named: 'timeout'),
                requireAllRelaysSettled: true,
                priority: any(named: 'priority'),
              ),
            ).thenAnswer(
              (_) async => QueryResult(events: const [], endedBy: end),
            );

            await expectLater(
              repository.communityLabelsForVideo(video),
              throwsA(isA<CommunityLabelUnavailableException>()),
            );

            stubQuery(const []);
            expect(await repository.communityLabelsForVideo(video), isEmpty);
          },
        );
      }

      test('preserves verified labels even when a relay read drops', () async {
        when(
          () => nostrClient.readEvents(
            any(),
            timeout: any(named: 'timeout'),
            requireAllRelaysSettled: true,
            priority: any(named: 'priority'),
          ),
        ).thenAnswer(
          (_) async => QueryResult(
            endedBy: QueryEnd.socketDropped,
            events: [
              _labelEvent(authorA, ['gambling'], videoId: videoId),
              _labelEvent(authorB, ['gambling'], videoId: videoId),
              _labelEvent(authorC, ['gambling'], videoId: videoId),
            ],
          ),
        );

        await expectLater(
          repository.communityLabelsForVideo(video),
          throwsA(
            isA<CommunityLabelUnavailableException>().having(
              (error) => error.confirmedLabels,
              'confirmed labels',
              {'gambling'},
            ),
          ),
        );
      });

      test(
        'ends the relay read before its own timeout, so labels received from '
        'other relays survive a silent one',
        () {
          fakeAsync((async) {
            when(
              () => nostrClient.readEvents(
                any(),
                timeout: any(named: 'timeout'),
                requireAllRelaysSettled: true,
                priority: any(named: 'priority'),
              ),
            ).thenAnswer((invocation) {
              // A relay that never answers holds the read until its deadline,
              // which then reports what the other relays sent.
              final read = Completer<QueryResult>();
              Timer(invocation.namedArguments[#timeout] as Duration, () {
                read.complete(
                  QueryResult(
                    endedBy: QueryEnd.deadline,
                    events: [
                      _labelEvent(authorA, ['gambling'], videoId: videoId),
                      _labelEvent(authorB, ['gambling'], videoId: videoId),
                      _labelEvent(authorC, ['gambling'], videoId: videoId),
                    ],
                  ),
                );
              });
              return read.future;
            });

            Object? caught;
            unawaited(
              repository
                  .communityLabelsForVideo(video)
                  .then<void>(
                    (_) {},
                    onError: (Object error) {
                      caught = error;
                    },
                  ),
            );
            async.elapse(CommunityContentWarningConstants.queryTimeout);

            expect(
              caught,
              isA<CommunityLabelUnavailableException>().having(
                (error) => error.confirmedLabels,
                'confirmed labels',
                {'gambling'},
              ),
            );
          });
        },
      );

      test('throws CommunityLabelUnavailable when the query fails', () async {
        when(
          () => nostrClient.readEvents(
            any(),
            timeout: any(named: 'timeout'),
            requireAllRelaysSettled: true,
            priority: any(named: 'priority'),
          ),
        ).thenThrow(Exception('relay down'));

        expect(
          () => repository.communityLabelsForVideo(video),
          throwsA(isA<CommunityLabelUnavailableException>()),
        );
      });

      test(
        'treats a hanging relay query as degraded (not a genuine empty)',
        () {
          // The SDK swallows its own timeout and resolves with an empty list,
          // so a hang would otherwise be cached as "no warnings". Our shorter
          // outer timeout must surface it as a degraded result instead.
          fakeAsync((async) {
            when(
              () => nostrClient.readEvents(
                any(),
                timeout: any(named: 'timeout'),
                requireAllRelaysSettled: true,
                priority: any(named: 'priority'),
              ),
            ).thenAnswer((_) => Completer<QueryResult>().future);

            Object? caught;
            // Hold the request open so fake time trips the repository timeout;
            // onError captures the degraded result asserted below.
            unawaited(
              repository
                  .communityLabelsForVideo(video)
                  .then<void>(
                    (_) {},
                    onError: (Object error) {
                      caught = error;
                    },
                  ),
            );

            async.elapse(
              CommunityContentWarningConstants.queryTimeout -
                  const Duration(milliseconds: 1),
            );
            expect(caught, isNull);

            async
              ..elapse(const Duration(seconds: 1))
              ..flushMicrotasks();

            expect(caught, isA<CommunityLabelUnavailableException>());
          });
        },
      );

      test('throws CommunityLabelUnavailable when an undetermined identity '
          'could have crossed the threshold', () async {
        // 3 raw authors, one lookup undetermined (null): confirmed 2 < 3
        // but 2 + 1 >= 3, so the failure could have been the deciding vote.
        when(
          () => profileRepository.resolveDivineIdentity(authorC),
        ).thenAnswer((_) async => null);
        stubQuery([
          _labelEvent(authorA, ['gambling'], videoId: videoId),
          _labelEvent(authorB, ['gambling'], videoId: videoId),
          _labelEvent(authorC, ['gambling'], videoId: videoId),
        ]);

        expect(
          () => repository.communityLabelsForVideo(video),
          throwsA(isA<CommunityLabelUnavailableException>()),
        );
      });

      test(
        'reports incomplete results even when another label crosses',
        () async {
          final unresolvedAuthor = _hex('e');
          when(
            () => profileRepository.resolveDivineIdentity(unresolvedAuthor),
          ).thenAnswer((_) async => null);
          stubQuery([
            _labelEvent(authorA, ['gambling', 'violence'], videoId: videoId),
            _labelEvent(authorB, ['gambling', 'violence'], videoId: videoId),
            _labelEvent(authorC, ['gambling'], videoId: videoId),
            _labelEvent(unresolvedAuthor, ['violence'], videoId: videoId),
          ]);

          await expectLater(
            repository.communityLabelsForVideo(video),
            throwsA(
              isA<CommunityLabelUnavailableException>().having(
                (error) => error.confirmedLabels,
                'confirmed labels',
                {'gambling'},
              ),
            ),
          );
        },
      );

      test('does not throw when confirmed authors already cross, despite an '
          'undetermined lookup', () async {
        // 4 raw authors, 3 confirmed Divine + 1 undetermined: the label
        // crosses regardless, so the uncertainty is irrelevant.
        final authorD = _hex('e');
        when(
          () => profileRepository.resolveDivineIdentity(authorD),
        ).thenAnswer((_) async => null);
        stubQuery([
          _labelEvent(authorA, ['gambling'], videoId: videoId),
          _labelEvent(authorB, ['gambling'], videoId: videoId),
          _labelEvent(authorC, ['gambling'], videoId: videoId),
          _labelEvent(authorD, ['gambling'], videoId: videoId),
        ]);

        final result = await repository.communityLabelsForVideo(video);

        expect(result, equals({'gambling'}));
      });

      test('returns empty (not degraded) when an undetermined lookup cannot '
          'reach the threshold', () async {
        // 3 raw authors, 2 confirmed NOT Divine + 1 undetermined: even if
        // the undetermined one is Divine, 1 < 3, so it cannot cross.
        when(
          () => profileRepository.resolveDivineIdentity(authorA),
        ).thenAnswer((_) async => false);
        when(
          () => profileRepository.resolveDivineIdentity(authorB),
        ).thenAnswer((_) async => false);
        when(
          () => profileRepository.resolveDivineIdentity(authorC),
        ).thenAnswer((_) async => null);
        stubQuery([
          _labelEvent(authorA, ['gambling'], videoId: videoId),
          _labelEvent(authorB, ['gambling'], videoId: videoId),
          _labelEvent(authorC, ['gambling'], videoId: videoId),
        ]);

        final result = await repository.communityLabelsForVideo(video);

        expect(result, isEmpty);
      });

      test(
        'bounds concurrent identity lookups when many authors label a video',
        () async {
          // 12 distinct authors all suggest the same label, so every author
          // must be resolved — but not all at once (a video farmed with many
          // throwaway-key labels would otherwise burst that many name-server
          // requests simultaneously).
          final authors = List.generate(
            12,
            (i) => i.toString().padLeft(64, '0'),
          );
          stubQuery([
            for (final author in authors)
              _labelEvent(author, ['gambling'], videoId: videoId),
          ]);

          final pendingLookups = <Completer<void>>[];
          var inFlight = 0;
          var peakInFlight = 0;
          when(() => profileRepository.resolveDivineIdentity(any())).thenAnswer(
            (_) async {
              inFlight++;
              peakInFlight = max(peakInFlight, inFlight);
              final lookup = Completer<void>();
              pendingLookups.add(lookup);
              await lookup.future;
              inFlight--;
              return true;
            },
          );

          Set<String>? result;
          unawaited(
            repository
                .communityLabelsForVideo(video)
                .then((value) => result = value),
          );
          // Each round releases at least one of the twelve held lookups.
          // A stalled result must reach the assertion instead of spinning.
          for (
            var round = 0;
            result == null && round <= authors.length;
            round++
          ) {
            await pumpEventQueue();
            final batch = List<Completer<void>>.of(pendingLookups);
            pendingLookups.clear();
            for (final lookup in batch) {
              lookup.complete();
            }
          }

          // Correctness under chunking: every author is still counted.
          expect(result, equals({'gambling'}));
          verify(
            () => profileRepository.resolveDivineIdentity(any()),
          ).called(12);
          // Concurrency is capped by the configured bound, and the lookups
          // do run concurrently within a chunk (not serialized to 1).
          expect(
            peakInFlight,
            lessThanOrEqualTo(
              CommunityContentWarningConstants.identityLookupConcurrency,
            ),
          );
          expect(peakInFlight, greaterThan(1));
        },
      );

      test(
        'ignores label tags outside the content-warning namespace',
        () async {
          stubQuery([
            _labelEvent(
              authorA,
              ['gambling'],
              videoId: videoId,
              namespace: 'other.namespace',
            ),
            _labelEvent(
              authorB,
              ['gambling'],
              videoId: videoId,
              namespace: 'other.namespace',
            ),
            _labelEvent(
              authorC,
              ['gambling'],
              videoId: videoId,
              namespace: 'other.namespace',
            ),
          ]);

          final result = await repository.communityLabelsForVideo(video);

          expect(result, isEmpty);
        },
      );
    });

    group('communityLabelsForVideos', () {
      _MockVideoEvent mockVideo(
        String id, {
        String? dTag,
        bool addressable = true,
      }) {
        final v = _MockVideoEvent();
        when(() => v.id).thenReturn(id);
        when(() => v.pubkey).thenReturn(creatorPubkey);
        when(() => v.vineId).thenReturn(dTag ?? id);
        when(() => v.addressableDTag).thenReturn(addressable ? dTag : null);
        when(() => v.shareKind).thenReturn(addressable ? 34236 : 22);
        when(() => v.isAddressableShareKind).thenReturn(addressable);
        when(() => v.addressableId).thenReturn(
          addressable && dTag != null ? '34236:$creatorPubkey:$dTag' : null,
        );
        return v;
      }

      test(
        'batches e and a filters in one high-priority REQ and routes labels '
        'to the matching videos',
        () async {
          final v1 = mockVideo(_hex('1'), dTag: 'd1');
          final v2 = mockVideo(_hex('2'), dTag: 'd2');
          final v3 = mockVideo(_hex('3'), addressable: false);

          final captured = <List<Filter>>[];
          when(
            () => nostrClient.readEvents(
              captureAny(),
              timeout: any(named: 'timeout'),
              requireAllRelaysSettled: true,
              priority: QueryPriority.high,
            ),
          ).thenAnswer((invocation) async {
            captured.add(invocation.positionalArguments.first as List<Filter>);
            return result([
              // v1 matched via `e` tag
              _labelEvent(authorA, ['gambling'], videoId: v1.id),
              _labelEvent(authorB, ['gambling'], videoId: v1.id),
              _labelEvent(authorC, ['gambling'], videoId: v1.id),
              // v2 matched via `a` tag
              Event(authorA, EventKind.label, [
                ['L', 'content-warning'],
                ['l', 'violence', 'content-warning'],
                ['a', '34236:$creatorPubkey:d2'],
              ], ''),
              Event(authorB, EventKind.label, [
                ['L', 'content-warning'],
                ['l', 'violence', 'content-warning'],
                ['a', '34236:$creatorPubkey:d2'],
              ], ''),
              Event(authorC, EventKind.label, [
                ['L', 'content-warning'],
                ['l', 'violence', 'content-warning'],
                ['a', '34236:$creatorPubkey:d2'],
              ], ''),
            ]);
          });

          final outcomes = await repository.communityLabelsForVideos([
            v1,
            v2,
            v3,
          ]);

          expect(captured, hasLength(1));
          expect(captured.single, hasLength(2));
          expect(captured.single[0].e, equals([v1.id, v2.id, v3.id]));
          expect(
            captured.single[1].a,
            equals(['34236:$creatorPubkey:d1', '34236:$creatorPubkey:d2']),
          );

          expect(outcomes[v1.id]?.isComplete, isTrue);
          expect(outcomes[v1.id]?.labels, equals({'gambling'}));
          expect(outcomes[v2.id]?.isComplete, isTrue);
          expect(outcomes[v2.id]?.labels, equals({'violence'}));
          expect(outcomes[v3.id]?.isComplete, isTrue);
          expect(outcomes[v3.id]?.labels, isEmpty);
          // Authors shared across v1 and v2 are resolved only once each.
          verify(() => profileRepository.resolveDivineIdentity(authorA))
              .called(1);
          verify(() => profileRepository.resolveDivineIdentity(authorB))
              .called(1);
          verify(() => profileRepository.resolveDivineIdentity(authorC))
              .called(1);
        },
      );

      test(
        'marks all videos unavailable when batch read is possiblyCapped '
        'while preserving confirmed labels',
        () async {
          final v1 = mockVideo(_hex('1'), dTag: 'd1');
          final v2 = mockVideo(_hex('2'), dTag: 'd2');
          when(
            () => nostrClient.readEvents(
              any(),
              timeout: any(named: 'timeout'),
              requireAllRelaysSettled: true,
              priority: QueryPriority.high,
            ),
          ).thenAnswer(
            (_) async => QueryResult(
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 1,
              possiblyCapped: true,
              events: [
                _labelEvent(authorA, ['gambling'], videoId: v1.id),
                _labelEvent(authorB, ['gambling'], videoId: v1.id),
                _labelEvent(authorC, ['gambling'], videoId: v1.id),
              ],
            ),
          );

          final outcomes = await repository.communityLabelsForVideos([v1, v2]);

          expect(outcomes[v1.id]?.isComplete, isFalse);
          expect(outcomes[v1.id]?.labels, equals({'gambling'}));
          expect(outcomes[v2.id]?.isComplete, isFalse);
          expect(outcomes[v2.id]?.labels, isEmpty);
        },
      );

      test('chunks batches larger than batchLookupMaxVideos', () async {
        const count = CommunityContentWarningConstants.batchLookupMaxVideos + 5;
        final videos = List.generate(
          count,
          (i) => mockVideo(
            i.toRadixString(16).padLeft(64, '0'),
            addressable: false,
          ),
        );
        final chunkSizes = <int>[];
        when(
          () => nostrClient.readEvents(
            captureAny(),
            timeout: any(named: 'timeout'),
            requireAllRelaysSettled: true,
            priority: QueryPriority.high,
          ),
        ).thenAnswer((invocation) async {
          final filters = invocation.positionalArguments.first as List<Filter>;
          chunkSizes.add(filters.single.e!.length);
          return result(const []);
        });

        final outcomes = await repository.communityLabelsForVideos(videos);

        expect(
          chunkSizes,
          equals([CommunityContentWarningConstants.batchLookupMaxVideos, 5]),
        );
        expect(outcomes.length, equals(count));
        expect(outcomes.values.every((o) => o.isComplete), isTrue);
      });
    });

    group('suggestLabels', () {
      test(
        'publishes a kind 1985 event with L/l/e/a tags (no p target)',
        () async {
          when(() => nostrClient.publicKey).thenReturn(authorA);
          final captured = <Event>[];
          when(() => nostrClient.publishEvent(captureAny())).thenAnswer((
            invocation,
          ) async {
            captured.add(invocation.positionalArguments.first as Event);
            return PublishSuccess(
              event: Event(_placeholderPubkey, EventKind.label, const [], ''),
            );
          });

          await repository.suggestLabels(
            video: video,
            labels: {ContentLabel.gambling},
          );

          expect(captured, hasLength(1));
          final event = captured.single;
          expect(event.kind, equals(EventKind.label));
          expect(event.tags, contains(equals(['L', 'content-warning'])));
          expect(
            event.tags,
            contains(equals(['l', 'gambling', 'content-warning'])),
          );
          expect(event.tags, contains(equals(['e', videoId])));
          expect(event.tags, contains(equals(['a', addressableId])));
          // No `p` target: a p-scoped 1985 label would flag the creator's
          // account, not the video (NIP-32). Video-scoped e/a only.
          expect(
            event.tags.any((tag) => tag.isNotEmpty && tag[0] == 'p'),
            isFalse,
          );
        },
      );

      test(
        'uses the video share kind for addressable normal-video a tags',
        () async {
          when(() => video.shareKind).thenReturn(34235);
          const normalVideoAddressableId = '34235:$creatorPubkey:vine123';
          when(() => nostrClient.publicKey).thenReturn(authorA);
          final captured = <Event>[];
          when(() => nostrClient.publishEvent(captureAny())).thenAnswer((
            invocation,
          ) async {
            captured.add(invocation.positionalArguments.first as Event);
            return PublishSuccess(
              event: Event(_placeholderPubkey, EventKind.label, const [], ''),
            );
          });

          await repository.suggestLabels(
            video: video,
            labels: {ContentLabel.gambling},
          );

          expect(
            captured.single.tags,
            contains(equals(['a', normalVideoAddressableId])),
          );
        },
      );

      test('does not publish an a tag for non-addressable videos', () async {
        when(() => video.vineId).thenReturn(videoId);
        when(() => video.addressableDTag).thenReturn(null);
        when(() => video.shareKind).thenReturn(22);
        when(() => video.isAddressableShareKind).thenReturn(false);
        when(() => nostrClient.publicKey).thenReturn(authorA);
        final captured = <Event>[];
        when(() => nostrClient.publishEvent(captureAny())).thenAnswer((
          invocation,
        ) async {
          captured.add(invocation.positionalArguments.first as Event);
          return PublishSuccess(
            event: Event(_placeholderPubkey, EventKind.label, const [], ''),
          );
        });

        await repository.suggestLabels(
          video: video,
          labels: {ContentLabel.gambling},
        );

        expect(
          captured.single.tags.any((tag) => tag.isNotEmpty && tag[0] == 'a'),
          isFalse,
        );
      });

      test('throws ArgumentError when no labels are provided', () async {
        expect(
          () => repository.suggestLabels(video: video, labels: const {}),
          throwsArgumentError,
        );
      });

      test(
        'throws CommunityLabelPublishException when publish fails',
        () async {
          when(() => nostrClient.publicKey).thenReturn(authorA);
          when(
            () => nostrClient.publishEvent(any()),
          ).thenAnswer((_) async => const PublishNoRelays());

          expect(
            () => repository.suggestLabels(
              video: video,
              labels: {ContentLabel.gambling},
            ),
            throwsA(isA<CommunityLabelPublishException>()),
          );
        },
      );
    });

    group('mySuggestedLabels', () {
      test('returns only the labels the given pubkey suggested', () async {
        stubQuery([
          _labelEvent(authorA, ['gambling'], videoId: videoId),
          _labelEvent(authorB, ['violence'], videoId: videoId),
        ]);

        final result = await repository.mySuggestedLabels(video, authorA);

        expect(result, equals({'gambling'}));
      });

      test('includes a just-published suggestion before the relay echoes it '
          '(read-after-write gap)', () async {
        // The relay read model lags writes by a few seconds; the relay
        // query returns nothing yet.
        stubQuery(const []);
        when(() => nostrClient.publicKey).thenReturn(authorA);
        when(() => nostrClient.publishEvent(any())).thenAnswer(
          (_) async => PublishSuccess(
            event: Event(_placeholderPubkey, EventKind.label, const [], ''),
          ),
        );

        await repository.suggestLabels(
          video: video,
          labels: {ContentLabel.gambling},
        );

        final result = await repository.mySuggestedLabels(video, authorA);

        expect(result, equals({'gambling'}));
      });

      test('does not remember a suggestion whose publish failed', () async {
        stubQuery(const []);
        when(() => nostrClient.publicKey).thenReturn(authorA);
        when(
          () => nostrClient.publishEvent(any()),
        ).thenAnswer((_) async => const PublishNoRelays());

        await expectLater(
          repository.suggestLabels(
            video: video,
            labels: {ContentLabel.gambling},
          ),
          throwsA(isA<CommunityLabelPublishException>()),
        );

        final result = await repository.mySuggestedLabels(video, authorA);

        expect(result, isEmpty);
      });
    });
  });
}
