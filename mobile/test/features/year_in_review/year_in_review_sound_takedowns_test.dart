// ABOUTME: Proves a taken-down sound is neither rendered nor published in a
// ABOUTME: recap, while a later reuse opt-out leaves the sound in place.

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart'
    show AudioReusePolicy, FunnelcakeException;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Nip19;
import 'package:openvine/features/year_in_review/year_in_review_cubit.dart';
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_credits_repository.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_takedowns.dart';

import '../../helpers/test_pubkeys.dart';

class _Repository extends Mock implements YearInReviewRepository {}

final String _owner = testPubkeyFromSeed(1);
final String _soundCreator = testPubkeyFromSeed(2);
final String _ownVideo = '34236:$_owner:own-video';
final String _sourceVideo = '34236:$_soundCreator:source-video';
final String _soundId = 'e' * 64;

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
}) => YearInReviewRenderClip(
  url: Uri.https('media.example.com', '/clip.mp4'),
  title: '#1',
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
      policies = {_ownVideo: _allowed, _sourceVideo: _allowed};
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
        expect(clip.audioSources, {_ownVideo, _sourceVideo});
        expect(clip.soundCredits, hasLength(1));
        expect(asked, [
          {_ownVideo, _sourceVideo},
        ]);
      });

      test('keeps a sound whose creator later turned off reuse', () async {
        policies = {_ownVideo: _optedOut, _sourceVideo: _optedOut};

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

      test('silences a source the server gave no answer for', () async {
        policies.remove(_sourceVideo);

        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isFalse);
      });

      test('silences a sound that cannot be found', () async {
        loadSound = (_) async => null;

        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isFalse);
      });

      test('silences a sound whose lookup fails or never answers', () async {
        loadSound = (_) async => throw StateError('offline');
        expect(
          (await check(_clip(soundEventId: _soundId))).includeAudio,
          isFalse,
        );

        loadSound = (_) => Completer<AudioEvent?>().future;
        final clips = await takedowns(
          timeout: Duration.zero,
        ).silence([_clip(soundEventId: _soundId)]);
        expect(clips.single.includeAudio, isFalse);
      });

      test('silences a clip answered with another sound', () async {
        loadSound = (_) async => _sound().copyWith(id: 'd' * 64);

        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isFalse);
      });

      test('silences a clip whose own video has no address', () async {
        expect((await check(_clip(audioSources: {}))).includeAudio, isFalse);
      });

      test('keeps a standalone sound that has no source video', () async {
        loadSound = (_) async => _sound(source: '');

        final clip = await check(_clip(soundEventId: _soundId));

        expect(clip.includeAudio, isTrue);
        expect(clip.audioSources, {_ownVideo});
      });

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

    group('in a recap', () {
      late List<YearInReviewRenderRequest> renders;
      late List<String> captions;
      late File file;

      Future<YearInReviewCubit> loaded({
        Future<Map<String, AudioReusePolicy>> Function()? refresh,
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
          publish: (_, _, caption, _) async {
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
