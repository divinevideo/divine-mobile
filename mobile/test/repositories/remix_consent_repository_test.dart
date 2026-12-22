// ABOUTME: Tests for RemixConsentRepository — reads a creator's account-wide
// ABOUTME: remix block from their raw kind 0 and fails closed on any doubt.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/repositories/remix_consent_repository.dart';
import 'package:profile_repository/profile_repository.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  group(RemixConsentRepository, () {
    const authorPubkey =
        'b1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2';
    const otherPubkey =
        'c1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2';
    const defaultRelayUrl = 'wss://relay.divine.test';

    /// How long a relay that never answers holds a settled read open.
    const relayTimeout = Duration(seconds: 5);

    const conclusiveMiss = (profile: null, conclusive: true);
    const inconclusiveMiss = (profile: null, conclusive: false);

    late _MockProfileRepository profileRepository;
    late RemixConsentRepository repository;
    late List<String> connectedRelayUrls;
    late VideoReusePolicyReader readVideoReusePolicy;

    UserProfile profileWith(
      Map<String, dynamic> rawData, {
      String pubkey = authorPubkey,
    }) => UserProfile(
      pubkey: pubkey,
      rawData: rawData,
      createdAt: DateTime.utc(2026),
      eventId: 'e' * 64,
    );

    final blocking = profileWith(const {divineAllowVideoReuseKey: false});

    /// Answers the read of every connected relay.
    void stubWiderRead(Future<FreshProfileRead> Function() answer) {
      when(
        () => profileRepository.readRawProfileFromRelays(pubkey: authorPubkey),
      ).thenAnswer((_) => answer());
    }

    /// Answers the read of the default relay alone.
    void stubDefaultRelayRead(Future<FreshProfileRead> Function() answer) {
      when(
        () => profileRepository.readRawProfileFromRelays(
          pubkey: authorPubkey,
          onlyRelayUrl: defaultRelayUrl,
        ),
      ).thenAnswer((_) => answer());
    }

    /// A read that answers [read] once [after] has passed.
    Future<FreshProfileRead> Function() answersAfter(
      Duration after,
      FreshProfileRead read,
    ) => () {
      final answer = Completer<FreshProfileRead>();
      Timer(after, () => answer.complete(read));
      return answer.future;
    };

    /// Runs [consentFor] in fake time and reports what it answered and when.
    ({RemixConsent? consent, Duration? at}) consentInFakeTime(
      FakeAsync async, {
      Duration elapse = const Duration(seconds: 10),
    }) {
      RemixConsent? consent;
      Duration? at;
      unawaited(
        repository.consentFor(authorPubkey).then((value) {
          consent = value;
          at = async.elapsed;
        }),
      );
      async.elapse(elapse);
      return (consent: consent, at: at);
    }

    setUp(() {
      profileRepository = _MockProfileRepository();
      // Unless a test says otherwise, the viewer is connected to the default
      // relay, so the read of every connected relay asks it too.
      connectedRelayUrls = [defaultRelayUrl, 'wss://other.relay.test'];
      readVideoReusePolicy = (_) => fail('asked the server about a video');
      repository = RemixConsentRepository(
        profileRepository: profileRepository,
        readVideoReusePolicy: (video) => readVideoReusePolicy(video),
        defaultRelayUrl: defaultRelayUrl,
        connectedRelayUrls: () => connectedRelayUrls,
      );
      // Unless a test says otherwise, the default relay never answers.
      stubDefaultRelayRead(() => Completer<FreshProfileRead>().future);
    });

    group('consentForVideo', () {
      VideoEvent video({
        List<List<String>> tags = const [],
        Map<String, String> rawTags = const {},
      }) => VideoEvent(
        id: 'd' * 64,
        pubkey: authorPubkey,
        createdAt: 1778120201,
        content: '',
        timestamp: DateTime.utc(2026),
        nostrEventTags: tags,
        rawTags: rawTags,
      );

      /// A video as a compact REST list returns it, without any tags.
      final tagless = video();
      final granting = video(
        tags: const [
          ['allow_video_reuse', 'true'],
        ],
      );

      void answerWith({required bool? allowVideoReuse, bool found = true}) {
        readVideoReusePolicy = (_) async => AudioReusePolicy(
          allowAudioReuse: true,
          videoFound: found,
          allowVideoReuse: allowVideoReuse,
        );
      }

      void failToAnswer() {
        readVideoReusePolicy = (_) async =>
            throw const FunnelcakeException('offline');
      }

      setUp(() => stubWiderRead(() async => conclusiveMiss));

      test('is blocked by a decline at hand without asking anyone', () async {
        final declining = video(
          tags: const [
            ['allow_video_reuse', 'false'],
          ],
        );

        expect(
          await repository.consentForVideo(declining),
          RemixConsent.blocked,
        );
        verifyZeroInteractions(profileRepository);
      });

      test('is blocked when a video without tags was declined', () async {
        answerWith(allowVideoReuse: false);

        expect(
          await repository.consentForVideo(tagless),
          RemixConsent.blocked,
        );
      });

      test('is blocked when the video was declined after it loaded', () async {
        answerWith(allowVideoReuse: false);

        expect(
          await repository.consentForVideo(granting),
          RemixConsent.blocked,
        );
      });

      test(
        'is allowed when neither the video nor the account blocks',
        () async {
          answerWith(allowVideoReuse: true);

          expect(
            await repository.consentForVideo(tagless),
            RemixConsent.allowed,
          );
        },
      );

      test('is blocked when only the account blocks', () async {
        answerWith(allowVideoReuse: true);
        stubWiderRead(() async => (profile: blocking, conclusive: true));

        expect(
          await repository.consentForVideo(granting),
          RemixConsent.blocked,
        );
      });

      group('when the server cannot answer', () {
        test('is unknown for a video without tags', () async {
          failToAnswer();

          expect(
            await repository.consentForVideo(tagless),
            RemixConsent.unknown,
          );
        });

        test('is unknown for a video without tags it does not know', () async {
          answerWith(allowVideoReuse: true, found: false);

          expect(
            await repository.consentForVideo(tagless),
            RemixConsent.unknown,
          );
        });

        test('follows the tags at hand', () async {
          failToAnswer();

          expect(
            await repository.consentForVideo(granting),
            RemixConsent.allowed,
          );
        });

        test('follows a grant kept by the feed cache, which drops the event '
            'tags', () async {
          failToAnswer();

          expect(
            await repository.consentForVideo(
              video(rawTags: const {'allow_video_reuse': 'true'}),
            ),
            RemixConsent.allowed,
          );
        });
      });

      test('asks only the account about a classic Vine, whose imported tag '
          'says nothing', () async {
        final vine = video(
          rawTags: const {'platform': 'vine', 'allow_video_reuse': 'false'},
        );

        expect(await repository.consentForVideo(vine), RemixConsent.allowed);

        stubWiderRead(() async => (profile: blocking, conclusive: true));
        repository = RemixConsentRepository(
          profileRepository: profileRepository,
          readVideoReusePolicy: (video) => readVideoReusePolicy(video),
          defaultRelayUrl: defaultRelayUrl,
          connectedRelayUrls: () => connectedRelayUrls,
        );
        expect(await repository.consentForVideo(vine), RemixConsent.blocked);
      });
    });

    group('consentFor', () {
      test('is blocked when the kind 0 carries a JSON false', () async {
        stubWiderRead(() async => (profile: blocking, conclusive: true));

        expect(
          await repository.consentFor(authorPubkey),
          RemixConsent.blocked,
        );
      });

      test('is allowed when the key is absent', () async {
        stubWiderRead(
          () async => (
            profile: profileWith(const {'name': 'alice'}),
            conclusive: true,
          ),
        );

        expect(
          await repository.consentFor(authorPubkey),
          RemixConsent.allowed,
        );
      });

      test('is allowed when the key is true', () async {
        stubWiderRead(
          () async => (
            profile: profileWith(const {divineAllowVideoReuseKey: true}),
            conclusive: true,
          ),
        );

        expect(
          await repository.consentFor(authorPubkey),
          RemixConsent.allowed,
        );
      });

      test('is allowed when the author confirmably has no kind 0', () async {
        stubWiderRead(() async => conclusiveMiss);

        expect(
          await repository.consentFor(authorPubkey),
          RemixConsent.allowed,
        );
      });

      test('asks every relay and the default relay at once', () {
        fakeAsync((async) {
          stubWiderRead(answersAfter(relayTimeout, inconclusiveMiss));

          unawaited(repository.consentFor(authorPubkey));
          async.flushMicrotasks();

          verify(
            () => profileRepository.readRawProfileFromRelays(
              pubkey: authorPubkey,
            ),
          ).called(1);
          verify(
            () => profileRepository.readRawProfileFromRelays(
              pubkey: authorPubkey,
              onlyRelayUrl: defaultRelayUrl,
            ),
          ).called(1);
          async.elapse(relayTimeout);
        });
      });

      test('is unknown when the profile belongs to someone else', () async {
        stubWiderRead(
          () async => (
            profile: profileWith(const {}, pubkey: otherPubkey),
            conclusive: true,
          ),
        );
        stubDefaultRelayRead(() async => inconclusiveMiss);

        expect(
          await repository.consentFor(authorPubkey),
          RemixConsent.unknown,
        );
      });

      test('is unknown when both reads throw', () async {
        stubWiderRead(() async => throw Exception('relay down'));
        stubDefaultRelayRead(() async => throw Exception('socket closed'));

        expect(
          await repository.consentFor(authorPubkey),
          RemixConsent.unknown,
        );
      });

      group('when a read fails with an Error', () {
        test('completes with the error instead of hanging', () {
          fakeAsync((async) {
            stubWiderRead(() async => throw TypeError());
            stubDefaultRelayRead(answersAfter(relayTimeout, inconclusiveMiss));

            Object? error;
            unawaited(
              repository
                  .consentFor(authorPubkey)
                  .then<void>(
                    (_) {},
                    onError: (Object e) => error = e,
                  ),
            );
            async.elapse(Duration.zero);

            expect(error, isA<TypeError>());
          });
        });

        test('completes when both reads fail with an Error', () async {
          stubWiderRead(() async => throw TypeError());
          stubDefaultRelayRead(() async => throw TypeError());

          await expectLater(
            repository.consentFor(authorPubkey),
            throwsA(isA<TypeError>()),
          );
        });

        test('keeps an answer another read already settled', () {
          fakeAsync((async) {
            stubDefaultRelayRead(
              () async => (profile: blocking, conclusive: true),
            );
            stubWiderRead(() {
              final failure = Completer<FreshProfileRead>();
              Timer(
                const Duration(seconds: 1),
                () => failure.completeError(TypeError()),
              );
              return failure.future;
            });

            final result = consentInFakeTime(async);

            expect(result.consent, RemixConsent.blocked);
            expect(result.at, Duration.zero);
          });
        });
      });

      test('completes as unknown when a read fails with an Exception', () {
        fakeAsync((async) {
          stubWiderRead(() async => throw Exception('relay down'));
          stubDefaultRelayRead(answersAfter(relayTimeout, inconclusiveMiss));

          final result = consentInFakeTime(async);

          expect(result.consent, RemixConsent.unknown);
          expect(result.at, relayTimeout);
        });
      });

      group('while another relay stays silent', () {
        setUp(() {
          stubWiderRead(answersAfter(relayTimeout, inconclusiveMiss));
          stubDefaultRelayRead(answersAfter(relayTimeout, inconclusiveMiss));
        });

        test('is allowed as soon as the default relay confirms no kind 0', () {
          fakeAsync((async) {
            stubDefaultRelayRead(
              answersAfter(const Duration(milliseconds: 100), conclusiveMiss),
            );

            final result = consentInFakeTime(async);

            expect(result.consent, RemixConsent.allowed);
            expect(result.at, const Duration(milliseconds: 100));
          });
        });

        test(
          'is unknown at the timeout when the default relay is silent too',
          () {
            fakeAsync((async) {
              RemixConsent? consent;
              unawaited(
                repository
                    .consentFor(authorPubkey)
                    .then((value) => consent = value),
              );

              async.elapse(relayTimeout - const Duration(milliseconds: 1));
              expect(consent, isNull);
              async.elapse(const Duration(milliseconds: 1));
              expect(consent, RemixConsent.unknown);
            });
          },
        );

        test('is blocked as soon as the default relay holds a JSON false', () {
          fakeAsync((async) {
            stubDefaultRelayRead(
              answersAfter(
                const Duration(milliseconds: 100),
                (profile: blocking, conclusive: true),
              ),
            );

            final result = consentInFakeTime(async);

            expect(result.consent, RemixConsent.blocked);
            expect(result.at, const Duration(milliseconds: 100));
          });
        });

        test('is allowed when the default relay kind 0 does not block', () {
          fakeAsync((async) {
            stubDefaultRelayRead(
              () async => (
                profile: profileWith(const {'name': 'alice'}),
                conclusive: true,
              ),
            );

            final result = consentInFakeTime(async);

            expect(result.consent, RemixConsent.allowed);
            expect(result.at, Duration.zero);
          });
        });

        test('is unknown when the default relay answers for someone else', () {
          fakeAsync((async) {
            stubDefaultRelayRead(
              () async => (
                profile: profileWith(const {}, pubkey: otherPubkey),
                conclusive: true,
              ),
            );

            expect(consentInFakeTime(async).consent, RemixConsent.unknown);
          });
        });

        test('is unknown when the default relay read throws', () {
          fakeAsync((async) {
            stubDefaultRelayRead(() async => throw Exception('socket closed'));

            expect(consentInFakeTime(async).consent, RemixConsent.unknown);
          });
        });
      });

      group('a JSON false seen in an incomplete read', () {
        test('blocks even when the default relay then answers empty', () {
          fakeAsync((async) {
            stubWiderRead(
              answersAfter(
                const Duration(seconds: 1),
                (profile: blocking, conclusive: false),
              ),
            );
            stubDefaultRelayRead(
              answersAfter(const Duration(seconds: 2), conclusiveMiss),
            );

            final result = consentInFakeTime(async);

            expect(result.consent, RemixConsent.blocked);
            expect(result.at, const Duration(seconds: 1));
          });
        });

        test('blocks when the default relay read is the incomplete one', () {
          fakeAsync((async) {
            stubWiderRead(answersAfter(relayTimeout, inconclusiveMiss));
            stubDefaultRelayRead(
              () async => (profile: blocking, conclusive: false),
            );

            expect(consentInFakeTime(async).consent, RemixConsent.blocked);
          });
        });
      });

      group('when the viewer is not connected to the default relay', () {
        setUp(() {
          connectedRelayUrls = ['wss://other.relay.test'];
        });

        test('is not allowed until the default relay answers', () {
          fakeAsync((async) {
            stubWiderRead(() async => conclusiveMiss);
            stubDefaultRelayRead(
              answersAfter(const Duration(seconds: 2), conclusiveMiss),
            );

            final result = consentInFakeTime(async);

            expect(result.consent, RemixConsent.allowed);
            expect(result.at, const Duration(seconds: 2));
          });
        });

        test('is blocked when the default relay later holds a JSON false', () {
          fakeAsync((async) {
            stubWiderRead(() async => conclusiveMiss);
            stubDefaultRelayRead(
              answersAfter(
                const Duration(seconds: 2),
                (profile: blocking, conclusive: true),
              ),
            );

            final result = consentInFakeTime(async);

            expect(result.consent, RemixConsent.blocked);
            expect(result.at, const Duration(seconds: 2));
          });
        });

        test('is unknown when only the other relays answer', () {
          fakeAsync((async) {
            stubWiderRead(
              () async => (
                profile: profileWith(const {'name': 'alice'}),
                conclusive: true,
              ),
            );
            stubDefaultRelayRead(answersAfter(relayTimeout, inconclusiveMiss));

            final result = consentInFakeTime(async);

            expect(result.consent, RemixConsent.unknown);
            expect(result.at, relayTimeout);
          });
        });

        test('does not remember a miss only the other relays confirmed', () {
          fakeAsync((async) {
            stubWiderRead(() async => conclusiveMiss);
            stubDefaultRelayRead(answersAfter(relayTimeout, inconclusiveMiss));
            expect(consentInFakeTime(async).consent, RemixConsent.unknown);
            clearInteractions(profileRepository);

            consentInFakeTime(async);

            verify(
              () => profileRepository.readRawProfileFromRelays(
                pubkey: authorPubkey,
                onlyRelayUrl: defaultRelayUrl,
              ),
            ).called(1);
          });
        });

        test('counts the default relay under another spelling of its URL', () {
          fakeAsync((async) {
            connectedRelayUrls = ['WSS://relay.divine.test/'];
            stubWiderRead(() async => conclusiveMiss);

            final result = consentInFakeTime(async);

            expect(result.consent, RemixConsent.allowed);
            expect(result.at, Duration.zero);
          });
        });
      });

      group('within a session', () {
        test('remembers a default-relay confirmed miss', () {
          fakeAsync((async) {
            stubWiderRead(answersAfter(relayTimeout, inconclusiveMiss));
            stubDefaultRelayRead(
              answersAfter(const Duration(milliseconds: 100), conclusiveMiss),
            );
            expect(consentInFakeTime(async).consent, RemixConsent.allowed);
            clearInteractions(profileRepository);

            final again = consentInFakeTime(async, elapse: Duration.zero);

            expect(again.consent, RemixConsent.allowed);
            expect(again.at, async.elapsed);
            verifyNever(
              () => profileRepository.readRawProfileFromRelays(
                pubkey: any(named: 'pubkey'),
                onlyRelayUrl: any(named: 'onlyRelayUrl'),
              ),
            );
          });
        });

        test('does not remember a miss after a JSON false', () {
          fakeAsync((async) {
            stubDefaultRelayRead(
              () async => (profile: blocking, conclusive: true),
            );
            stubWiderRead(
              answersAfter(const Duration(seconds: 1), conclusiveMiss),
            );
            expect(consentInFakeTime(async).consent, RemixConsent.blocked);

            expect(consentInFakeTime(async).consent, RemixConsent.blocked);
            verify(
              () => profileRepository.readRawProfileFromRelays(
                pubkey: authorPubkey,
                onlyRelayUrl: defaultRelayUrl,
              ),
            ).called(2);
          });
        });

        test('forgets a remembered miss once a JSON false turns up', () {
          fakeAsync((async) {
            stubDefaultRelayRead(
              answersAfter(const Duration(milliseconds: 100), conclusiveMiss),
            );
            stubWiderRead(
              answersAfter(
                const Duration(seconds: 1),
                (profile: blocking, conclusive: false),
              ),
            );
            expect(consentInFakeTime(async).consent, RemixConsent.allowed);

            clearInteractions(profileRepository);

            // Asked again rather than answered from the memo.
            consentInFakeTime(async);
            verify(
              () => profileRepository.readRawProfileFromRelays(
                pubkey: authorPubkey,
              ),
            ).called(1);
          });
        });

        test('remembers a miss every relay confirmed', () async {
          stubWiderRead(() async => conclusiveMiss);
          await repository.consentFor(authorPubkey);
          clearInteractions(profileRepository);

          expect(
            await repository.consentFor(authorPubkey.toUpperCase()),
            RemixConsent.allowed,
          );
          verifyNever(
            () => profileRepository.readRawProfileFromRelays(
              pubkey: any(named: 'pubkey'),
              onlyRelayUrl: any(named: 'onlyRelayUrl'),
            ),
          );
        });

        test('reads again after an answer that was not a miss', () async {
          stubWiderRead(
            () async => (
              profile: profileWith(const {'name': 'alice'}),
              conclusive: true,
            ),
          );
          await repository.consentFor(authorPubkey);
          clearInteractions(profileRepository);

          await repository.consentFor(authorPubkey);

          verify(
            () => profileRepository.readRawProfileFromRelays(
              pubkey: authorPubkey,
            ),
          ).called(1);
        });
      });
    });
  });
}
