// ABOUTME: Proves a taken-down sound is neither rendered nor published in a
// ABOUTME: recap, while a later reuse opt-out leaves the sound in place.

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart'
    show AudioReusePolicy, FunnelcakeException, FunnelcakeTimeoutException;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Nip19;
import 'package:openvine/features/year_in_review/year_in_review_cubit.dart';
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_credits_repository.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_takedowns.dart';
import 'package:unified_logger/unified_logger.dart';

import '../../helpers/test_pubkeys.dart';

class _Repository extends Mock implements YearInReviewRepository {}

final String _owner = testPubkeyFromSeed(1);
final String _soundCreator = testPubkeyFromSeed(2);
final String _ownVideo = '34236:$_owner:own-video';
final String _sourceVideo = '34236:$_soundCreator:source-video';
final String _soundId = 'e' * 64;

/// Stands for the sound's creator, whatever video the sound came from.
final String _creator = '34236:$_soundCreator:$_soundId';

/// A source that is no video, which the policy lookup leaves out unasked.
final String _article = '30023:$_soundCreator:article';

const _allowed = AudioReusePolicy(allowAudioReuse: true);
const _optedOut = AudioReusePolicy(allowAudioReuse: false);
const _takenDown = AudioReusePolicy(
  allowAudioReuse: false,
  audioReuseSuppressed: true,
);

AudioEvent _sound({String? source}) => AudioEvent(
  id: _soundId,
  pubkey: _soundCreator,
  createdAt: 1,
  title: 'Known Sound',
  creatorName: 'Known Creator',
  sourceVideoReference: source ?? _sourceVideo,
);

YearInReviewRenderClip _clip({
  String? soundEventId,
  Set<String>? audioSources,
  bool includeAudio = true,
  String title = '#1',
}) => YearInReviewRenderClip(
  url: Uri.https('media.example.com', '/clip.mp4'),
  title: title,
  includeAudio: includeAudio,
  soundCredits: [
    if (soundEventId != null) 'nostr:${Nip19.encodeNoteId(soundEventId)}',
  ],
  audioSources: audioSources ?? {_ownVideo},
  soundEventId: soundEventId,
);

void main() {
  group(YearInReviewSoundTakedowns, () {
    late Map<String, AudioReusePolicy> policies;
    late List<Set<String>> asked;
    late Future<AudioEvent?> Function(String) loadSound;

    setUp(() {
      policies = {
        for (final address in [_ownVideo, _sourceVideo, _creator])
          address: _allowed,
      };
      asked = [];
      loadSound = (_) async => _sound();
    });

    YearInReviewSoundTakedowns takedowns({Duration? timeout}) =>
        YearInReviewSoundTakedowns(
          loadSound: (id) => loadSound(id),
          refreshPolicies: (addresses) async {
            asked.add(addresses.toSet());
            return policies;
          },
          timeout: timeout ?? const Duration(seconds: 3),
        );

    Future<YearInReviewRenderClip> check(YearInReviewRenderClip clip) async =>
        (await takedowns().silence([clip])).single;

    group('silence', () {
      test('keeps a sound whose videos have no takedown', () async {
        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isTrue);
        expect(clip.audioSources, {_ownVideo, _sourceVideo, _creator});
        expect(clip.soundCredits, hasLength(1));
        expect(asked, [
          {_ownVideo, _sourceVideo, _creator},
        ]);
      });

      test('keeps a sound whose creator later turned off reuse', () async {
        policies.updateAll((_, _) => _optedOut);

        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isTrue);
        expect(clip.soundCredits, hasLength(1));
      });

      test('silences a reused sound that was taken down', () async {
        policies[_sourceVideo] = _takenDown;

        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isFalse);
        expect(clip.soundCredits, isEmpty);
        expect(clip.audioSources, isEmpty);
      });

      test("silences the creator's own video when it was taken down", () async {
        policies[_ownVideo] = _takenDown;

        expect((await check(_clip())).includeAudio, isFalse);
      });

      test('silences a taken-down source video that is gone', () async {
        policies[_sourceVideo] = const AudioReusePolicy(
          allowAudioReuse: false,
          videoFound: false,
          audioReuseSuppressed: true,
        );

        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isFalse);
      });

      test('silences only the clips a takedown names', () async {
        policies[_sourceVideo] = _takenDown;

        final clips = await takedowns().silence([
          _clip(),
          _clip(soundEventId: _soundId),
          _clip(includeAudio: false),
        ]);

        expect(
          [for (final clip in clips) clip.includeAudio],
          [true, false, false],
        );
        expect(asked, hasLength(1));
      });

      test('silences a source the policy lookup leaves out', () async {
        policies.remove(_sourceVideo);

        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isFalse);
      });

      test('silences a sound that no longer exists', () async {
        loadSound = (_) async => null;

        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isFalse);
      });

      test(
        'fails rather than muting when the server does not answer',
        () async {
          loadSound = (_) async => throw const FunnelcakeTimeoutException();
          await expectLater(
            check(_clip(soundEventId: _soundId)),
            throwsA(isA<FunnelcakeTimeoutException>()),
          );

          loadSound = (_) => Completer<AudioEvent?>().future;
          await expectLater(
            takedowns(
              timeout: Duration.zero,
            ).silence([_clip(soundEventId: _soundId)]),
            throwsA(isA<TimeoutException>()),
          );
        },
      );

      test('keeps the sound of a source video edited since, and still checks '
          'that video', () async {
        loadSound = (_) async => AudioEvent(
          id: 'video_${'d' * 64}',
          pubkey: _soundCreator,
          createdAt: 2,
          sourceVideoReference: _sourceVideo,
        );
        policies[_sourceVideo] = _optedOut;

        final kept = await check(_clip(soundEventId: _soundId));
        expect(kept.includeAudio, isTrue);
        expect(kept.audioSources, contains(_sourceVideo));

        policies[_sourceVideo] = _takenDown;
        final muted = await check(_clip(soundEventId: _soundId));
        expect(muted.includeAudio, isFalse);
      });

      test('silences a clip whose own video has no address', () async {
        expect((await check(_clip(audioSources: {}))).includeAudio, isFalse);
      });

      test('keeps a standalone sound that has no source video', () async {
        loadSound = (_) async => _sound(source: '');

        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isTrue);
        expect(clip.audioSources, {_ownVideo, _creator});
      });

      test(
        'silences a standalone sound whose creator was taken down',
        () async {
          loadSound = (_) async => _sound(source: '');
          policies[_creator] = _takenDown;

          final clip = await check(_clip(soundEventId: _soundId));

          expect(clip.includeAudio, isFalse);
        },
      );

      test("follows a reference to another video's own sound", () async {
        final source = VideoEvent(
          id: _soundId,
          pubkey: _soundCreator,
          createdAt: 1,
          content: '',
          timestamp: DateTime.utc(2026),
          addressableDTag: 'source-video',
        );
        loadSound = (_) async => AudioEvent.fromVideoOriginalSound(source);
        policies[_sourceVideo] = _takenDown;

        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isFalse);
        expect(asked.single, contains(_sourceVideo));
      });

      test("silences another video's own sound without an address", () async {
        final source = VideoEvent(
          id: _soundId,
          pubkey: _soundCreator,
          createdAt: 1,
          content: '',
          timestamp: DateTime.utc(2026),
        );
        loadSound = (_) async => AudioEvent.fromVideoOriginalSound(source);

        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isFalse);
      });
    });

    group('mute logging', () {
      late LogCaptureService logs;

      setUp(() async {
        logs = LogCaptureService();
        await logs.clearAllLogs();
      });

      tearDown(() async => logs.clearAllLogs());

      List<String> muteMessages() => logs
          .getRecentLogs()
          .where(
            (entry) =>
                entry.name == 'YearInReviewSoundTakedowns' &&
                entry.level == LogLevel.info,
          )
          .map((entry) => entry.message)
          .toList();

      test('logs nothing when a clip remains audible', () async {
        await check(_clip(soundEventId: _soundId));

        expect(muteMessages(), isEmpty);
      });

      test('logs taken_down and the suppressed address', () async {
        policies[_sourceVideo] = _takenDown;

        await check(_clip(soundEventId: _soundId));

        expect(muteMessages(), [
          'Muted recap clip #1 audio: taken_down ("$_sourceVideo")',
        ]);
      });

      test(
        'logs each muted clip once when several addresses are taken down',
        () async {
          policies[_sourceVideo] = _takenDown;
          policies[_creator] = _takenDown;
          final otherVideo = '34236:$_owner:other-video';
          final audibleVideo = '34236:$_owner:audible-video';
          policies[otherVideo] = _allowed;
          policies[audibleVideo] = _allowed;

          final clips = await takedowns().silence([
            _clip(title: '#3', soundEventId: _soundId),
            _clip(title: '#2', audioSources: {audibleVideo}),
            _clip(
              soundEventId: _soundId,
              audioSources: {otherVideo},
            ),
          ]);

          expect(clips.map((clip) => clip.includeAudio), [false, true, false]);
          expect(
            muteMessages(),
            unorderedEquals([
              'Muted recap clip #3 audio: taken_down ("$_sourceVideo")',
              'Muted recap clip #1 audio: taken_down ("$_sourceVideo")',
            ]),
          );
        },
      );

      test('logs untraceable_source and a source that is no video', () async {
        loadSound = (_) async => _sound(source: _article);

        await check(_clip(soundEventId: _soundId));

        expect(muteMessages(), [
          'Muted recap clip #1 audio: untraceable_source ("$_article")',
        ]);
      });

      test('escapes line breaks in an untraceable source address', () async {
        loadSound = (_) async => _sound(source: '$_article\r\nsecond line');

        expect(
          (await check(_clip(soundEventId: _soundId))).includeAudio,
          isFalse,
        );
        expect(muteMessages(), [
          'Muted recap clip #1 audio: untraceable_source ("$_article\\r\\nsecond line")',
        ]);
      });

      test('logs taken_down ahead of an untraceable source', () async {
        loadSound = (_) async => _sound(source: _article);
        policies[_creator] = _takenDown;

        await check(_clip(soundEventId: _soundId));

        expect(muteMessages(), [
          'Muted recap clip #1 audio: taken_down ("$_creator")',
        ]);
      });

      test('logs sound_missing_or_hidden and the sound event id', () async {
        loadSound = (_) async => null;

        await check(_clip(soundEventId: _soundId));

        expect(muteMessages(), [
          'Muted recap clip #1 audio: sound_missing_or_hidden ("$_soundId")',
        ]);
      });

      test('logs unknown_sound for a clip that arrives muted', () async {
        await check(_clip(includeAudio: false));

        expect(muteMessages(), [
          'Muted recap clip #1 audio: unknown_sound ("$_ownVideo")',
        ]);
      });

      test(
        'logs unknown_sound alone when a muted clip has no address',
        () async {
          await check(_clip(includeAudio: false, audioSources: {}));

          expect(muteMessages(), ['Muted recap clip #1 audio: unknown_sound']);
        },
      );

      test('logs untraceable_clip when the clip has no address', () async {
        await check(_clip(audioSources: {}));

        expect(muteMessages(), ['Muted recap clip #1 audio: untraceable_clip']);
      });

      test(
        'logs untraceable_original_sound when original audio lacks an address',
        () async {
          final source = VideoEvent(
            id: _soundId,
            pubkey: _soundCreator,
            createdAt: 1,
            content: '',
            timestamp: DateTime.utc(2026),
          );
          loadSound = (_) async => AudioEvent.fromVideoOriginalSound(source);

          await check(_clip(soundEventId: _soundId));

          expect(muteMessages(), [
            'Muted recap clip #1 audio: untraceable_original_sound ("$_soundId")',
          ]);
        },
      );
    });

    group('in a recap', () {
      late List<YearInReviewRenderRequest> renders;
      late List<String> captions;
      late File file;

      Future<YearInReviewCubit> loaded({
        Future<Map<String, AudioReusePolicy>> Function()? refresh,
        Future<void> Function()? upload,
      }) async {
        final folder = await Directory.systemTemp.createTemp();
        addTearDown(() => folder.delete(recursive: true));
        file = File('${folder.path}/recap.mp4');
        renders = [];
        captions = [];
        final repository = _Repository();
        when(() => repository.load(owner: _owner, year: 2026)).thenAnswer(
          (_) async => YearInReviewRecap(
            lastDay: DateTime.utc(2026, 12, 6),
            posts: 1,
            uniqueViewers: 1,
            comments: 1,
            likes: 1,
            videos: const [],
          ),
        );
        final cubit = YearInReviewCubit(
          owner: _owner,
          repository: repository,
          render: (request) async {
            renders.add(request);
            return YearInReviewRender(
              file: await file.writeAsBytes([0]),
              soundCredits: [
                for (final clip in request.clips) ...clip.soundCredits,
              ],
              audioSources: {
                for (final clip in request.clips) ...clip.audioSources,
              },
            );
          },
          cancelRender: () async {},
          loadManifestSounds: () async => throw StateError('unexpected'),
          soundTakedowns: YearInReviewSoundTakedowns(
            loadSound: (id) => loadSound(id),
            refreshPolicies: (_) async =>
                refresh == null ? policies : await refresh(),
          ),
          soundCreditsRepository: YearInReviewSoundCreditsRepository(
            loadSound: (id) => loadSound(id),
          ),
          publish: (_, _, caption, _, checkSounds) async {
            await upload?.call();
            await checkSounds();
            captions.add(caption);
            return Uri.parse('https://divine.video/video/recap');
          },
        );
        addTearDown(cubit.close);
        await cubit.load();
        return cubit;
      }

      final request = YearInReviewRenderRequest(
        title: 'My year',
        endTitle: 'Keep creating',
        creatorName: 'Example Creator',
        creatorIdentifier: '@example',
        stats: const [],
        clips: [_clip(soundEventId: _soundId)],
      );

      test('renders and publishes nothing of a taken-down sound', () async {
        policies[_sourceVideo] = _takenDown;
        final cubit = await loaded();

        await cubit.render(request);
        await cubit.publish(title: 'My year', caption: 'My caption');

        expect(renders.single.clips.single.includeAudio, isFalse);
        expect(captions, ['My caption']);
      });

      test('keeps the sound and its credit after a reuse opt-out', () async {
        policies[_sourceVideo] = _optedOut;
        final cubit = await loaded();

        await cubit.render(request);
        await cubit.publish(title: 'My year', caption: 'My caption');

        expect(renders.single.clips.single.includeAudio, isTrue);
        expect(captions.single, contains(Nip19.encodeNoteId(_soundId)));
        expect(captions.single, contains('Known Sound'));
      });

      test('does not render while takedowns cannot be checked', () async {
        var online = false;
        final cubit = await loaded(
          refresh: () async => online
              ? policies
              : throw const FunnelcakeException('unavailable'),
        );

        await cubit.render(request);
        expect(renders, isEmpty);
        expect(cubit.state.failure, YearInReviewFailure.render);

        online = true;
        await cubit.render(request);
        expect(renders.single.clips.single.includeAudio, isTrue);
        expect(cubit.state.failure, isNull);
      });

      test('drops a finished recap when its sound is taken down', () async {
        final cubit = await loaded();
        await cubit.render(request);
        expect(file.existsSync(), isTrue);

        policies[_sourceVideo] = _takenDown;
        await cubit.publish(title: 'My year', caption: '');

        expect(captions, isEmpty);
        expect(file.existsSync(), isFalse);
        expect(cubit.state.file, isNull);
        expect(cubit.state.recap, isNotNull);
        expect(cubit.state.failure, YearInReviewFailure.publish);

        await cubit.render(request);
        await cubit.publish(title: 'My year', caption: 'Again');
        expect(renders.last.clips.single.includeAudio, isFalse);
        expect(captions, ['Again']);
      });

      test('stops a post whose sound is taken down during upload', () async {
        final cubit = await loaded(
          upload: () async => policies[_sourceVideo] = _takenDown,
        );
        await cubit.render(request);

        await cubit.publish(title: 'My year', caption: '');

        expect(captions, isEmpty);
        expect(file.existsSync(), isFalse);
        expect(cubit.state.file, isNull);
        expect(cubit.state.failure, YearInReviewFailure.publish);
      });

      test('closing during the first check renders nothing', () async {
        final answer = Completer<Map<String, AudioReusePolicy>>();
        final cubit = await loaded(refresh: () => answer.future);

        final rendering = cubit.render(request);
        await pumpEventQueue();
        await cubit.close();
        answer.complete(policies);
        await rendering;

        expect(renders, isEmpty);
      });

      test('a page closed while posting still cannot post it', () async {
        final answer = Completer<Map<String, AudioReusePolicy>>();
        var rendered = false;
        final cubit = await loaded(
          refresh: () async => rendered ? await answer.future : policies,
        );
        await cubit.render(request);
        rendered = true;

        final publishing = cubit.publish(title: 'My year', caption: '');
        await cubit.close();
        answer.complete({...policies, _sourceVideo: _takenDown});
        await publishing;

        expect(captions, isEmpty);
        expect(file.existsSync(), isFalse);
      });

      test('keeps the recap for a retry when the last check fails', () async {
        var online = true;
        final cubit = await loaded(
          refresh: () async => online
              ? policies
              : throw const FunnelcakeException('unavailable'),
        );
        await cubit.render(request);

        online = false;
        await cubit.publish(title: 'My year', caption: 'Kept');
        expect(captions, isEmpty);
        expect(cubit.state.file, file);
        expect(cubit.state.failure, YearInReviewFailure.publish);

        online = true;
        await cubit.publish(title: 'My year', caption: 'Kept');
        expect(captions.single, startsWith('Kept'));
      });
    });
  });
}
