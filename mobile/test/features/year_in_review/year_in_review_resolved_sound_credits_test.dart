// ABOUTME: Keeps resolved legacy sound credits with audible retained recap clips.

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Nip19;
import 'package:openvine/features/year_in_review/year_in_review_cubit.dart';
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_credits_repository.dart';

import '../../helpers/test_pubkeys.dart';
import '../../helpers/year_in_review_takedowns.dart';

class _Repository extends Mock implements YearInReviewRepository {}

const _id = 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
const _other =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _missing =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
const _failed =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _credit = '♫ “Known Sound – Known Creator” — “CC BY 4.0” (edited)';
const _mixed =
    'abababababababababababababababababababababababababababababababab';
const _sameTitle =
    'a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1';
const _commaArtist =
    'c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1';
// The same sound, credited at publication in the publisher's own format.
const _publishedCredit =
    '♪ Known Sound – Known Creator https://sounds.example.com/known, '
    'CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ (edited)';
const _editorMusic = '♪ Editor Music – Someone Else, CC BY 4.0 (edited)';
const _otherArtist = '♪ Known Sound – Other Artist, CC BY 4.0 (edited)';
// Reads as `Intro – Editor` licensed `CC BY 4.0`, not the resolved
// `Intro – Editor, Two` with no licence.
const _introEditor = '♪ Intro – Editor, CC BY 4.0 (edited)';

AudioEvent _sound(String id) => AudioEvent(
  id: id,
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1,
  title: 'Known Sound',
  creatorName: 'Known Creator',
  licenseName: 'CC BY 4.0',
);

YearInReviewRenderClip _clip(
  String id, {
  List<String>? credits,
  bool audible = true,
}) => YearInReviewRenderClip(
  audioSources: {recapAudioSource},
  url: Uri.https('media.example.com', '/$id.mp4'),
  title: 'Retained clip',
  includeAudio: audible,
  soundEventId: id,
  soundCredits: credits ?? ['nostr:${Nip19.encodeNoteId(id)}'],
);

YearInReviewRenderRequest _request(List<YearInReviewRenderClip> clips) =>
    YearInReviewRenderRequest(
      title: 'My year',
      endTitle: 'Keep creating',
      creatorName: 'Example Creator',
      creatorIdentifier: '@example',
      stats: const [],
      clips: clips,
    );

Future<YearInReviewCubit> _loaded({
  required Future<AudioEvent?> Function(String) lookup,
  required Future<YearInReviewRender> Function(YearInReviewRenderRequest)
  render,
  Future<Uri> Function(File, String, String, YearInReviewRecap)? publish,
}) async {
  final owner = testPubkeyFromSeed(1);
  final repository = _Repository();
  when(() => repository.load(owner: owner, year: 2026)).thenAnswer(
    (_) async => YearInReviewRecap(
      lastDay: DateTime.utc(2026, 12, 6),
      posts: 4,
      uniqueViewers: 1,
      comments: 1,
      likes: 1,
      videos: const [],
    ),
  );
  final cubit = YearInReviewCubit(
    soundTakedowns: noSoundTakedowns(),
    owner: owner,
    repository: repository,
    render: render,
    cancelRender: () async {},
    loadManifestSounds: () async =>
        throw StateError('unexpected manifest lookup'),
    soundCreditsRepository: YearInReviewSoundCreditsRepository(
      loadSound: lookup,
    ),
    publish:
        publish ??
        (_, _, _, _) async => throw StateError('unexpected publication'),
  );
  addTearDown(() async {
    if (!cubit.isClosed) await cubit.close();
  });
  await cubit.load();
  return cubit;
}

void main() {
  group('resolved recap sound credits', () {
    for (final sample in [
      ('title comma', '♪ Live, Again (edited)', 'Live', 'Again'),
      (
        'licence comma',
        '♪ Song, CC BY 4.0, custom condition (edited)',
        'Song, CC BY 4.0',
        'custom condition',
      ),
    ]) {
      test(
        'preserves ambiguous legacy ${sample.$1} and resolved claims through render and publish',
        () async {
          final existing = sample.$2;
          final pointer = 'nostr:${Nip19.encodeNoteId(_id)}';
          if (sample.$1 == 'licence comma') {
            final originalSound = AudioEvent(
              id: _id,
              pubkey: testPubkeyFromSeed(1),
              createdAt: 1,
              title: 'Song',
              licenseName: 'CC BY 4.0, custom condition',
            );
            expect(soundCreditLine(originalSound), existing);
          }
          final resolvedSound = AudioEvent(
            id: _id,
            pubkey: testPubkeyFromSeed(1),
            createdAt: 1,
            title: sample.$3,
            licenseName: sample.$4,
          );
          final resolved = soundCreditLine(
            resolvedSound,
            includeOptionalAttribution: true,
          )!;
          final originalParsed = soundCreditsFromContent(existing).single;
          final resolvedParsed = soundCreditsFromContent(resolved).single;
          expect(originalParsed.work, resolvedParsed.work);
          expect(originalParsed.license, resolvedParsed.license);
          final renders = <YearInReviewRenderRequest>[];
          final captions = <String>[];
          final cubit = await _loaded(
            lookup: (_) async => resolvedSound,
            render: (request) async {
              renders.add(request);
              return YearInReviewRender(
                file: File('/not-created.mp4'),
                soundCredits: request.clips.single.soundCredits,
              );
            },
            publish: (_, _, caption, _) async {
              captions.add(caption);
              return Uri.parse('https://divine.video/video/recap');
            },
          );
          await cubit.render(
            _request([
              _clip(_id, credits: [pointer, existing]),
            ]),
          );
          await cubit.publish(title: 'My year', caption: 'My caption');
          expect(
            {
              'render': renders.single.clips.single.soundCredits,
              'caption': captions,
            },
            {
              'render': [pointer, existing, resolved],
              'caption': ['My caption\n\n$pointer\n\n$existing\n$resolved'],
            },
          );
        },
      );
    }

    for (final links in ['none', 'same', 'additional']) {
      test('deduplicates only equivalent explicit licence link sets: $links', () async {
        final uris = switch (links) {
          'same' => ' http://www.creativecommons.org/licenses/by/4.0',
          'additional' => ' https://creativecommons.org/licenses/by/4.0/ https://creativecommons.org/licenses/by-sa/4.0/',
          _ => '',
        };
        final existing =
            '♫ “Known Sound – Known Creator https://sounds.example.com/source” — “Creative Commons$uris” (edited)';
        const resolved =
            '♫ “Known Sound – Known Creator” — “Creative Commons https://creativecommons.org/licenses/by/4.0/” (edited)';
        final renders = <YearInReviewRenderRequest>[];
        final cubit = await _loaded(
          lookup: (id) async => AudioEvent(
            id: id,
            pubkey: testPubkeyFromSeed(1),
            createdAt: 1,
            title: 'Known Sound',
            creatorName: 'Known Creator',
            licenseName: 'Creative Commons',
            licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
          ),
          render: (request) async {
            renders.add(request);
            return YearInReviewRender(file: File('/not-created.mp4'));
          },
        );
        await cubit.render(
          _request([
            _clip(_id, credits: [existing]),
          ]),
        );
        expect(
          renders.single.clips.single.soundCredits,
          links == 'same' ? [existing] : [existing, resolved],
        );
      });
    }

    for (final path in ['by-sa/4.0/', 'by/3.0/']) {
      test('keeps actual resolved licence identity $path through render and publish', () async {
        const existing =
            '♫ “Known Sound – Known Creator” — “Creative Commons https://creativecommons.org/licenses/by/4.0/” (edited)';
        final resolved =
            '♫ “Known Sound – Known Creator” — “Creative Commons https://creativecommons.org/licenses/$path” (edited)';
        final renders = <YearInReviewRenderRequest>[];
        final captions = <String>[];
        final cubit = await _loaded(
          lookup: (id) async => AudioEvent(
            id: id,
            pubkey: testPubkeyFromSeed(1),
            createdAt: 1,
            title: 'Known Sound',
            creatorName: 'Known Creator',
            licenseName: 'Creative Commons',
            licenseUrl: 'https://creativecommons.org/licenses/$path',
          ),
          render: (request) async {
            renders.add(request);
            return YearInReviewRender(
              file: File('/not-created.mp4'),
              soundCredits: request.clips.single.soundCredits,
            );
          },
          publish: (_, _, caption, _) async {
            captions.add(caption);
            return Uri.parse('https://divine.video/video/recap');
          },
        );
        await cubit.render(
          _request([
            _clip(_id, credits: [existing]),
          ]),
        );
        await cubit.publish(title: 'My year', caption: 'My caption');
        expect(renders.single.clips.single.soundCredits, [existing, resolved]);
        expect(captions, ['My caption\n\n$existing\n$resolved']);
      });
    }

    test(
      'keeps a resolved credit whose licence wording differs only in a word '
      'starting with http',
      () async {
        const existing =
            '♫ “Known Sound – Known Creator” — “Attribution https-only '
            'https://creativecommons.org/licenses/by/4.0/” (edited)';
        const resolved =
            '♫ “Known Sound – Known Creator” — “Attribution http-only '
            'https://creativecommons.org/licenses/by/4.0/” (edited)';
        final renders = <YearInReviewRenderRequest>[];
        final cubit = await _loaded(
          lookup: (id) async => AudioEvent(
            id: id,
            pubkey: testPubkeyFromSeed(1),
            createdAt: 1,
            title: 'Known Sound',
            creatorName: 'Known Creator',
            licenseName: 'Attribution http-only',
            licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
          ),
          render: (request) async {
            renders.add(request);
            return YearInReviewRender(file: File('/not-created.mp4'));
          },
        );
        await cubit.render(
          _request([
            _clip(_id, credits: [existing]),
          ]),
        );
        expect(renders.single.clips.single.soundCredits, [existing, resolved]);
      },
    );

    test(
      'oversized attribution retains the original reference and audio',
      () async {
        final renders = <YearInReviewRenderRequest>[];
        final cubit = await _loaded(
          lookup: (id) async => AudioEvent(
            id: id,
            pubkey: testPubkeyFromSeed(1),
            createdAt: 1,
            title: 'Known Sound',
            creatorName: 'Creator ' * 100,
            licenseName: 'CC BY 4.0',
          ),
          render: (request) async {
            renders.add(request);
            return YearInReviewRender(
              file: File('/not-created.mp4'),
              soundCredits: request.clips.single.soundCredits,
            );
          },
        );
        await cubit.render(_request([_clip(_id)]));
        final clip = renders.single.clips.single;
        expect(clip.includeAudio, isTrue);
        expect(clip.soundCredits, ['nostr:${Nip19.encodeNoteId(_id)}']);
        expect(cubit.state.soundCredits, clip.soundCredits);
        expect(cubit.state.failure, isNull);
      },
    );

    test(
      'publishes optional and legacy credits in one final mixed block',
      () async {
        const legacy = '♪ Legacy Sound – Legacy Creator, CC BY 4.0 (edited)';
        final captions = <String>[];
        final cubit = await _loaded(
          lookup: (id) async => _sound(id),
          render: (request) async => YearInReviewRender(
            file: File('/not-created.mp4'),
            soundCredits: request.clips
                .expand((clip) => clip.soundCredits)
                .toList(),
          ),
          publish: (_, _, caption, _) async {
            captions.add(caption);
            return Uri.parse('https://divine.video/video/recap');
          },
        );
        await cubit.render(
          _request([
            _clip(_id),
            _clip(_other, credits: [legacy]),
          ]),
        );
        await cubit.publish(title: 'My year', caption: 'My caption');

        expect(captions, [
          'My caption\n\nnostr:${Nip19.encodeNoteId(_id)}\n\n$_credit\n$legacy',
        ]);
        final video = VideoEvent(
          id: 'a' * 64,
          pubkey: testPubkeyFromSeed(1),
          createdAt: 1,
          timestamp: DateTime.utc(2026),
          content: captions.single,
        );
        expect(video.soundCredits.map((credit) => credit.line), [
          _credit,
          legacy,
        ]);
        expect(
          video.displayContent,
          'My caption\n\nnostr:${Nip19.encodeNoteId(_id)}',
        );
      },
    );

    test(
      'deduplicates exact structured credits and preserves legacy claims',
      () async {
        final calls = <String>[];
        final renders = <YearInReviewRenderRequest>[];
        final cubit = await _loaded(
          lookup: (id) async {
            calls.add(id);
            if (id == _failed) throw StateError('offline');
            if (id == _commaArtist) {
              return AudioEvent(
                id: id,
                pubkey: testPubkeyFromSeed(1),
                createdAt: 1,
                title: 'Intro',
                creatorName: 'Editor, Two',
              );
            }
            return id == _missing ? null : _sound(id);
          },
          render: (request) async {
            renders.add(request);
            return YearInReviewRender(file: File('/not-created.mp4'));
          },
        );
        await cubit.render(
          _request([
            _clip(_id),
            _clip(_id),
            _clip(_other, credits: [_credit]),
            _clip(_mixed, credits: [_publishedCredit]),
            _clip(_sameTitle, credits: [_editorMusic]),
            _clip(_sameTitle, credits: [_otherArtist]),
            _clip(_commaArtist, credits: [_introEditor]),
            _clip(_missing),
            _clip(_failed),
            _clip('f' * 64, audible: false),
          ]),
        );

        expect(calls, [
          _id,
          _other,
          _mixed,
          _sameTitle,
          _commaArtist,
          _missing,
          _failed,
        ]);
        final clips = renders.single.clips;
        expect(clips.map((clip) => clip.includeAudio), [
          for (var i = 0; i < 9; i++) true,
          false,
        ]);
        expect(clips[0].soundCredits, [
          'nostr:${Nip19.encodeNoteId(_id)}',
          _credit,
        ]);
        expect(clips[1].soundCredits, clips[0].soundCredits);
        expect(clips[2].soundCredits, [_credit]);
        expect(clips[3].soundCredits, [_publishedCredit, _credit]);
        expect(clips[4].soundCredits, [_editorMusic, _credit]);
        expect(clips[5].soundCredits, [_otherArtist, _credit]);
        expect(clips[6].soundCredits, [
          _introEditor,
          '♫ “Intro – Editor, Two” (edited)',
        ]);
        expect(clips[7].soundCredits, [
          'nostr:${Nip19.encodeNoteId(_missing)}',
        ]);
        expect(clips[8].soundCredits, ['nostr:${Nip19.encodeNoteId(_failed)}']);
        expect(
          () => clips[0].soundCredits.add('changed'),
          throwsUnsupportedError,
        );
        expect(cubit.state.failure, isNull);
      },
    );

    test('closing during lookup cancels preparation before rendering and ignores late credits', () async {
      final pending = Completer<AudioEvent?>();
      var calls = 0;
      var renders = 0;
      final cubit = await _loaded(
        lookup: (_) {
          calls++;
          return pending.future;
        },
        render: (_) async {
          renders++;
          return YearInReviewRender(file: File('/not-created.mp4'));
        },
      );
      final rendering = cubit.render(_request([_clip(_id)]));
      await pumpEventQueue();
      expect(calls, 1);
      await cubit.close();
      await rendering;
      expect(renders, 0);

      pending.complete(_sound(_id));
      await pumpEventQueue();
      expect(renders, 0);
      expect(cubit.state.file, isNull);
    });

    test(
      'keeps the selected source and credit snapshot while metadata is loading',
      () async {
        final pending = Completer<AudioEvent?>();
        final renders = <YearInReviewRenderRequest>[];
        final credits = ['nostr:${Nip19.encodeNoteId(_id)}'];
        final clips = [_clip(_id, credits: credits)];
        final cubit = await _loaded(
          lookup: (_) => pending.future,
          render: (request) async {
            renders.add(request);
            return YearInReviewRender(file: File('/not-created.mp4'));
          },
        );
        final rendering = cubit.render(_request(clips));
        credits.add('Unrelated stale credit');
        clips
          ..clear()
          ..add(_clip(_other));
        pending.complete(_sound(_id));
        await rendering;

        expect(renders.single.clips.single.soundEventId, _id);
        expect(renders.single.clips.single.soundCredits, [
          'nostr:${Nip19.encodeNoteId(_id)}',
          _credit,
        ]);
        expect(renders.single.clips.single.includeAudio, isTrue);
      },
    );

    test(
      'publishing and retry use only the retained immutable resolved credits',
      () async {
        final captions = <String>[];
        final calls = <String>[];
        final cubit = await _loaded(
          lookup: (id) async {
            calls.add(id);
            return id == _id
                ? _sound(id)
                : AudioEvent(
                    id: id,
                    pubkey: testPubkeyFromSeed(1),
                    createdAt: 1,
                    creatorName: 'Omitted Creator',
                  );
          },
          render: (request) async => YearInReviewRender(
            file: File('/not-created.mp4'),
            // The renderer leaves out the second source.
            soundCredits: request.clips.first.soundCredits,
          ),
          publish: (_, _, caption, _) async {
            captions.add(caption);
            if (captions.length == 1) throw StateError('retry publication');
            return Uri.parse('https://divine.video/video/recap');
          },
        );
        await cubit.render(_request([_clip(_id), _clip(_other)]));
        expect(cubit.state.soundCredits, [
          'nostr:${Nip19.encodeNoteId(_id)}',
          _credit,
        ]);
        expect(
          () => cubit.state.soundCredits.add('changed'),
          throwsUnsupportedError,
        );
        await cubit.publish(title: 'My year', caption: 'My caption');
        expect(cubit.state.failure, YearInReviewFailure.publish);
        await cubit.publish(title: 'My year', caption: 'My caption');

        final expected =
            'My caption\n\nnostr:${Nip19.encodeNoteId(_id)}\n\n$_credit';
        expect(captions, [expected, expected]);
        expect(calls, [_id, _other]);
        expect(cubit.state.published, isNotNull);
      },
    );
  });
}
