// ABOUTME: Exercises recap composition, source audio, and temporary files.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Size, TextDirection;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:media_cache/media_cache.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:nostr_sdk/nostr_sdk.dart' show Nip19;
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/features/year_in_review/year_in_review_publish_format.dart';
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_credits_repository.dart';
import 'package:path/path.dart' as p;
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

import '../../helpers/test_pubkeys.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(YearInReviewRenderer, () {
    late Directory temporary;
    late ProVideoEditor previousEditor;
    late _RecordingEditor editor;
    late bool previousUseBundledFonts;
    late YearInReviewRenderer renderer;

    YearInReviewRenderRequest request(
      List<YearInReviewRenderClip> clips, {
      bool includeStats = true,
      String creatorIdentifier = '@jamierivers',
      String rankingLabel = 'My 10 most-liked videos',
      String clipsUnavailableLabel =
          'Some videos were unavailable and left out.',
      void Function(int)? onOmittedClips,
      TextDirection textDirection = TextDirection.ltr,
    }) {
      return YearInReviewRenderRequest(
        title: '2026 in Loops',
        endTitle: 'See you in the next loop.',
        creatorName: 'Jamie Rivers',
        creatorIdentifier: creatorIdentifier,
        rankingLabel: rankingLabel,
        clipsUnavailableLabel: clipsUnavailableLabel,
        stats: includeStats
            ? const [
                YearInReviewRenderStat(value: '24', label: 'Videos I posted'),
                YearInReviewRenderStat(
                  value: '3,810',
                  label: 'People who watched',
                ),
                YearInReviewRenderStat(
                  value: '286',
                  label: 'Comments received',
                ),
                YearInReviewRenderStat(value: '1,204', label: 'Likes received'),
              ]
            : const [],
        clips: clips,
        onOmittedClips: onOmittedClips,
        textDirection: textDirection,
      );
    }

    YearInReviewRenderClip clip(
      int rank, {
      bool includeAudio = false,
      List<String> soundCredits = const [],
      Set<String> audioSources = const {},
    }) {
      return YearInReviewRenderClip(
        url: Uri.https('media.example.com', '/$rank.mp4'),
        title: 'No. $rank',
        includeAudio: includeAudio,
        soundCredits: soundCredits,
        audioSources: audioSources,
      );
    }

    /// Renders [recap] on a fresh editor and returns its cover frame bytes.
    Future<Uint8List> coverOf(YearInReviewRenderRequest recap) async {
      final recorder = _RecordingEditor();
      ProVideoEditor.instance = recorder;
      await renderer.render(recap);
      return recorder.cards.first.frames.first.image.byteArray!;
    }

    setUp(() async {
      temporary = await Directory.systemTemp.createTemp('year_in_review_test_');
      previousUseBundledFonts = VineTheme.useBundledFonts;
      VineTheme.useBundledFonts = true;
      previousEditor = ProVideoEditor.instance;
      editor = _RecordingEditor();
      ProVideoEditor.instance = editor;
      renderer = YearInReviewRenderer(
        temporaryDirectory: () async => temporary,
        createDownloader: () => HttpCancellableDownloader(
          MockClient((request) async => http.Response(request.url.path, 200)),
        ),
      );
    });

    tearDown(() async {
      ProVideoEditor.instance = previousEditor;
      VineTheme.useBundledFonts = previousUseBundledFonts;
      await temporary.delete(recursive: true);
    });

    test(
      'exports the story and ten full clips in the supplied order',
      () async {
        final result = await renderer.render(
          request([
            for (var rank = 10; rank >= 1; rank--)
              clip(rank, includeAudio: rank == 1),
          ]),
        );

        expect(result.file.existsSync(), isTrue);
        expect(result.file.path, endsWith('.mp4'));
        expect(editor.cards, hasLength(2));
        expect(editor.cards.first.frames, hasLength(5));
        expect(
          editor.cards.first.frames.map((entry) => entry.duration),
          everyElement(const Duration(seconds: 3)),
        );
        expect(
          editor.cards.last.frames.single.duration,
          const Duration(seconds: 4),
        );
        final task = editor.tasks.single;
        final canvas = task.composition!;
        expect(canvas.canvasSize, const Size(720, 1280));
        final layer = canvas.layers.single;
        expect(layer.transform!.fit, SegmentFit.contain);
        expect(layer.clips, hasLength(12));
        final highlights = layer.clips.skip(1).take(10).toList();
        expect(highlights.first.timelineStart, const Duration(seconds: 15));
        expect(highlights.last.timelineStart, const Duration(seconds: 69));
        expect(
          highlights.map((v) => v.endTime),
          everyElement(const Duration(seconds: 6)),
        );
        expect(highlights.map((v) => v.volume), [...List.filled(9, 0.0), 1.0]);
        expect(editor.sourceContents, [
          for (var rank = 10; rank >= 1; rank--) '/$rank.mp4',
        ]);
        expect(task.endTime, const Duration(seconds: 79));
        expect(task.imageLayers, hasLength(10));
        expect(task.imageLayers!.last.startTime, const Duration(seconds: 69));
        expect(
          await temporary
              .list(recursive: true)
              .where((entry) => entry is File)
              .toList(),
          hasLength(1),
        );
      },
    );

    test(
      'fades louder intro music out before clips and keeps the closing card silent',
      () async {
        editor.sourceDuration = AppConstants.maxFeedPlaybackDuration;
        await renderer.render(
          request([
            for (var rank = 10; rank >= 1; rank--)
              clip(rank, includeAudio: true),
          ]),
        );

        final export = editor.tasks.single;
        expect(export.enableAudio, isTrue);
        final music = export.audioTracks.single;
        expect(music.loop, isFalse);
        expect(music.volume, 1.0);
        final segments = export.composition!.layers.single.clips;
        final firstClipStart = segments[1].timelineStart!;
        expect(music.endTime, firstClipStart);
        expect(music.endTime, lessThan(segments.last.timelineStart!));
        expect(music.volumeCurve, isNull);
        expect(music.fadeOutDuration, const Duration(milliseconds: 750));
        expect(
          segments.skip(1).take(10).map((segment) => segment.volume),
          everyElement(1.0),
        );
        expect(music.startTime, Duration.zero);
        expect(music.fadeOutDuration, greaterThan(Duration.zero));
        expect(editor.soundtrackBytes, greaterThan(0));
      },
    );

    test('keeps the countdown and metrics in a compact footer', () async {
      await renderer.render(
        request([
          YearInReviewRenderClip(
            url: Uri.https('media.example.com', '/1.mp4'),
            title: 'No. 1',
            includeAudio: true,
            stats: const [
              YearInReviewRenderStat(value: '12K', label: 'Loops'),
              YearInReviewRenderStat(value: '34', label: 'Likes'),
              YearInReviewRenderStat(value: '5', label: 'Comments'),
            ],
          ),
        ]),
      );
      final overlay = editor.tasks.single.imageLayers!.single;
      expect(overlay.offset!.dy, greaterThan(1000));
      expect(overlay.size!.height, lessThanOrEqualTo(80));
      expect(overlay.startTime, const Duration(seconds: 15));
      expect(overlay.endTime, const Duration(seconds: 21));
    });

    test('puts the countdown badge on the side text starts from', () async {
      final starts = <double>[];
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        final recorder = _RecordingEditor();
        ProVideoEditor.instance = recorder;
        await renderer.render(request([clip(1)], textDirection: direction));
        starts.add(recorder.tasks.single.imageLayers!.single.offset!.dx);
      }

      expect(starts, equals([48, 572]));
    });

    test(
      'fits square and wide clips over a muted moving blurred fill',
      () async {
        editor.sourceSizes.addAll({
          'source_0.mp4': const Size(640, 640),
          'source_1.mp4': const Size(1920, 1080),
        });
        await renderer.render(request([clip(3), clip(2), clip(1)]));
        final task = editor.tasks.single;
        final layers = task.composition!.layers;
        expect(layers, hasLength(2));
        final fill = layers.first;
        final foreground = layers.last;
        expect(foreground.transform!.fit, SegmentFit.contain);
        expect(fill.transform!.fit, SegmentFit.cover);
        expect(fill.clips, hasLength(2));
        final masks = task.imageLayers!.where((layer) => layer.censor != null);
        expect(masks, hasLength(2));
        for (final (index, mask) in masks.indexed) {
          final clip = foreground.clips[index + 1];
          expect(fill.clips[index].video, clip.video);
          expect(fill.clips[index].timelineStart, clip.timelineStart);
          expect(fill.clips[index].endTime, clip.endTime);
          expect(fill.clips[index].volume, 0);
          expect(mask.startTime, clip.timelineStart);
          expect(mask.endTime, clip.timelineStart! + clip.endTime!);
          expect(mask.censor!.type, LayerCensorType.blur);
          final pixels = img.decodePng(mask.image.byteArray!)!;
          final top = index == 0 ? 280 : 437;
          expect(pixels.getPixel(360, top - 1).a, 255);
          expect(pixels.getPixel(360, top + 1).a, 0);
          expect(pixels.getPixel(360, 1279 - top + 1).a, 255);
          expect(pixels.getPixel(360, 1279 - top - 1).a, 0);
        }
      },
    );

    test(
      'retains Nostr references for publishing and omits them from frames',
      () async {
        const id =
            '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
        final ref = 'nostr:${Nip19.encodeNoteId(id)}';
        final npub = Nip19.encodePubKey(testPubkeyFromSeed(1));
        final credits = [ref, id];
        final render = await renderer.render(
          request([
            clip(1, includeAudio: true, soundCredits: credits),
          ], creatorIdentifier: npub),
        );
        expect(render.soundCredits, credits);
        expect(editor.tasks.single.imageLayers, hasLength(1));
        final cover = editor.cards.first.frames.first.image.byteArray!;
        final noIdentifier = await coverOf(
          request([clip(1)], creatorIdentifier: ''),
        );
        expect(cover, orderedEquals(noIdentifier));
        final named = await coverOf(request([clip(1)]));
        expect(named, isNot(orderedEquals(noIdentifier)));
      },
    );

    test(
      'keeps credit words that only contain an identifier-like substring',
      () async {
        const hash =
            '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
        const url = 'https://media.example.com/$hash.mp3';
        const lines = [
          '♪ Night Shift – note1music, CC BY 4.0 $url',
          '♪ Night Shift – CC BY 4.0 $url',
          '♪ Night Shift – note1music, CC BY 4.0',
        ];
        await renderer.render(
          request([
            for (final (index, line) in lines.indexed)
              clip(index + 1, includeAudio: true, soundCredits: [line]),
          ]),
        );

        final credits = [
          for (final layer in editor.tasks.single.imageLayers!)
            if (layer.size?.width == 624) layer.image.byteArray!,
        ];
        expect(credits, hasLength(3));
        expect(credits[0], isNot(orderedEquals(credits[1])));
        expect(credits[0], isNot(orderedEquals(credits[2])));
      },
    );

    test(
      'bakes resolved source credits into the shared video without muting it',
      () async {
        final id = 'e' * 64;
        final repository = YearInReviewSoundCreditsRepository(
          loadSound: (id) async => AudioEvent(
            id: id,
            pubkey: testPubkeyFromSeed(1),
            createdAt: 1,
            title: 'Example Sound, live "take"',
            creatorName: 'Doe, Jane',
            licenseName: 'CC BY 4.0',
            licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
            sourceUrl: 'https://sounds.example.com/track,part',
          ),
        );
        final credits = await repository.resolve([id]);
        final result = await renderer.render(
          request([
            YearInReviewRenderClip(
              url: Uri.https('media.example.com', '/1.mp4'),
              title: 'No. 1',
              includeAudio: true,
              soundEventId: id,
              soundCredits: ['nostr:${Nip19.encodeNoteId(id)}', credits[id]!],
            ),
          ]),
        );
        expect(result.soundCredits, [
          'nostr:${Nip19.encodeNoteId(id)}',
          credits[id]!,
        ]);
        final source = editor.tasks.single.composition!.layers.single.clips[1];
        expect(source.volume, 1.0);
        final overlays = editor.tasks.single.imageLayers!;
        expect(overlays, hasLength(2));
        final credit = overlays.last;
        expect(credit.startTime, const Duration(seconds: 15));
        expect(credit.endTime, const Duration(seconds: 21));
        expect(credit.size!.width, 624);
        expect(credit.size!.height, greaterThan(40));
        expect(credit.offset!.dy, greaterThan(800));
        final visiblePixels = credit.image.byteArray!;
        final expectedEditor = _RecordingEditor();
        ProVideoEditor.instance = expectedEditor;
        await renderer.render(
          request([
            clip(
              1,
              includeAudio: true,
              soundCredits: const [
                '♪ Example Sound, live "take" – Doe, Jane https://sounds.example.com/track,part, CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ (edited)',
              ],
            ),
          ]),
        );
        expect(
          expectedEditor.tasks.single.imageLayers!.last.image.byteArray,
          orderedEquals(visiblePixels),
        );
      },
    );

    test('cancels the native export and removes partial files', () async {
      editor.holdRender = true;
      final rendering = renderer.render(request([clip(1)]));
      final failed = expectLater(
        rendering,
        throwsA(isA<RenderCanceledException>()),
      );
      await editor.started.future;

      await renderer.cancel();

      await failed;
      expect(await temporary.list().toList(), isEmpty);
    });

    test(
      'keeps stats and playable highlights when sources expire or are unreadable',
      () async {
        renderer = YearInReviewRenderer(
          temporaryDirectory: () async => temporary,
          createDownloader: () => HttpCancellableDownloader(
            MockClient((request) async {
              final path = request.url.path;
              return path == '/2.mp4'
                  ? http.Response('expired', 404)
                  : http.Response(path, 200);
            }),
          ),
        );

        editor.metadataFailure = (file: 'source_2.mp4', code: 'METADATA_ERROR');
        final rankedClips = [
          clip(
            4,
            includeAudio: true,
            soundCredits: ['four'],
            audioSources: {'source four'},
          ),
          clip(
            2,
            includeAudio: true,
            soundCredits: ['two'],
            audioSources: {'source two'},
          ),
          clip(3),
          clip(1, soundCredits: ['one'], audioSources: {'source one'}),
        ];
        final omissions = <int>[];
        final logs = LogCaptureService();
        await logs.clearAllLogs();
        addTearDown(logs.clearAllLogs);
        final result = await renderer.render(
          request(
            rankedClips,
            onOmittedClips: omissions.add,
          ),
        );

        expect(result.file.existsSync(), isTrue);
        // No. 2 was left out and No. 1 kept no audio, so only No. 4 credits.
        expect(result.soundCredits, ['four']);
        expect(() => result.soundCredits.add('x'), throwsUnsupportedError);
        expect(result.audioSources, {'source four'});
        expect(editor.sourceContents, ['/4.mp4', '/1.mp4']);
        expect(editor.cards.first.frames, hasLength(5));
        // Two rank badges, plus the credits panel of No. 4's kept audio.
        expect(editor.tasks.single.imageLayers, hasLength(3));
        expect(omissions, [2]);
        expect(
          [
            for (final entry in logs.getRecentLogs())
              if (entry.message.startsWith('Recap highlight')) entry.message,
          ],
          [
            'Recap highlight No. 2 was left out: its download returned HTTP 404',
            'Recap highlight No. 3 was left out: its video could not be read',
          ],
        );

        final partialCover = editor.cards.first.frames.first.image.byteArray!;
        final secondEditor = _RecordingEditor()
          ..metadataFailure = editor.metadataFailure;
        ProVideoEditor.instance = secondEditor;
        await renderer.render(
          request(rankedClips, rankingLabel: 'My 4 most-liked videos'),
        );
        expect(
          secondEditor.cards.first.frames.first.image.byteArray,
          orderedEquals(partialCover),
        );
      },
    );

    test(
      'removes its private files when every highlight and stat is absent',
      () async {
        renderer = YearInReviewRenderer(
          temporaryDirectory: () async => temporary,
          createDownloader: () => HttpCancellableDownloader(
            MockClient((request) async => http.Response('missing', 404)),
          ),
        );

        await expectLater(
          renderer.render(request([clip(1)], includeStats: false)),
          throwsA(
            isA<YearInReviewRenderException>().having(
              (failure) => failure.reason,
              'reason',
              YearInReviewRenderFailure.source,
            ),
          ),
        );
        expect(await temporary.list().toList(), isEmpty);
        expect(editor.tasks, isEmpty);
      },
    );
    test('exports the stats when every highlight has expired', () async {
      renderer = YearInReviewRenderer(
        temporaryDirectory: () async => temporary,
        createDownloader: () => HttpCancellableDownloader(
          MockClient((request) async => http.Response('expired', 410)),
        ),
      );
      final omissions = <int>[];

      final result = await renderer.render(
        request([clip(1)], onOmittedClips: omissions.add),
      );

      expect(result.file.existsSync(), isTrue);
      expect(editor.cards.first.frames, hasLength(5));
      expect(editor.sourceContents, isEmpty);
      expect(omissions, [1]);
      final export = editor.tasks.single;
      final outroStart =
          export.composition!.layers.single.clips.last.timelineStart!;
      expect(export.audioTracks.single.endTime, export.endTime);
      expect(
        export.audioTracks.single.volumeCurve?.volumeAt(outroStart) ?? 1,
        1,
        reason: 'Without clips, the score must not dip between the cards.',
      );
    });

    test('propagates a native metadata-system failure', () async {
      editor.metadataFailure = (
        file: 'source_0.mp4',
        code: 'INVALID_ARGUMENTS',
      );
      final omissions = <int>[];

      await expectLater(
        renderer.render(
          request([clip(2), clip(1)], onOmittedClips: omissions.add),
        ),
        throwsA(
          isA<YearInReviewRenderException>().having(
            (failure) => failure.reason,
            'reason',
            YearInReviewRenderFailure.encode,
          ),
        ),
      );
      expect(editor.tasks, isEmpty);
      expect(omissions, isEmpty);
      expect(await temporary.list().toList(), isEmpty);
    });

    group('cover', () {
      test(
        'closes the identifier band when no renderable identifier remains',
        () async {
          final withoutRanking = img.decodePng(
            await coverOf(
              request([clip(1)], creatorIdentifier: '', rankingLabel: ''),
            ),
          )!;
          final ranked = img.decodePng(
            await coverOf(request([clip(1)], creatorIdentifier: '')),
          )!;
          final changedRows = <int>{};
          for (var y = 0; y < ranked.height; y++) {
            for (var x = 0; x < ranked.width; x++) {
              final before = withoutRanking.getPixel(x, y);
              final after = ranked.getPixel(x, y);
              if (before.r != after.r ||
                  before.g != after.g ||
                  before.b != after.b) {
                changedRows.add(y);
              }
            }
          }
          expect(changedRows, isNotEmpty);
          expect(changedRows.reduce((a, b) => a < b ? a : b), greaterThan(775));
          expect(changedRows.reduce((a, b) => a > b ? a : b), lessThan(890));
        },
      );

      test('names the unavailable highlights when some are left out', () async {
        renderer = YearInReviewRenderer(
          temporaryDirectory: () async => temporary,
          createDownloader: () => HttpCancellableDownloader(
            MockClient((request) async {
              final path = request.url.path;
              return path == '/2.mp4'
                  ? http.Response('expired', 404)
                  : http.Response(path, 200);
            }),
          ),
        );
        final partial = [clip(2), clip(1)];

        final first = await coverOf(request(partial));
        final second = await coverOf(
          request(partial, clipsUnavailableLabel: 'One video is missing.'),
        );

        expect(second, isNot(orderedEquals(first)));
      });

      test('shows the ranking when every highlight is present', () async {
        final complete = [clip(2), clip(1)];

        final first = await coverOf(request(complete));
        final second = await coverOf(
          request(complete, rankingLabel: 'My 2 most-liked videos'),
        );

        expect(second, isNot(orderedEquals(first)));
      });
    });

    test('plays a long highlight for the feed duration only', () async {
      editor.sourceDuration = const Duration(seconds: 30);

      await renderer.render(request([clip(1)]));

      const intro = Duration(seconds: 15);
      const outro = Duration(seconds: 4);
      const highlight = AppConstants.maxFeedPlaybackDuration;
      final task = editor.tasks.single;
      expect(task.composition!.layers.single.clips[1].endTime, highlight);
      expect(task.imageLayers!.single.endTime, intro + highlight);
      expect(task.endTime, intro + highlight + outro);
    });

    test('never runs past the recap permalink playback cap', () async {
      editor.sourceDuration = const Duration(seconds: 30);

      await renderer.render(
        request([for (var rank = 1; rank <= 10; rank++) clip(rank)]),
      );

      expect(editor.tasks.single.endTime, yearInReviewMaxPlaybackDuration);
    });

    test('cancels a source download and removes partial files', () async {
      final downloader = _StalledDownloader();
      renderer = YearInReviewRenderer(
        temporaryDirectory: () async => temporary,
        createDownloader: () => downloader,
      );
      final rendering = renderer.render(request([clip(1)]));
      final failed = expectLater(
        rendering,
        throwsA(isA<RenderCanceledException>()),
      );
      await downloader.started.future;
      expect(await temporary.list(recursive: true).toList(), isNotEmpty);

      await renderer.cancel();

      await failed;
      expect(editor.cards, isEmpty);
      expect(await temporary.list().toList(), isEmpty);
    });

    test('rejects a second export while one is running', () async {
      editor.holdRender = true;
      final running = renderer.render(request([clip(1)]));
      final cancelled = expectLater(
        running,
        throwsA(isA<RenderCanceledException>()),
      );
      await editor.started.future;

      await expectLater(
        renderer.render(request([clip(2)])),
        throwsA(
          isA<YearInReviewRenderException>().having(
            (failure) => failure.reason,
            'reason',
            YearInReviewRenderFailure.invalidRequest,
          ),
        ),
      );

      await renderer.cancel();
      await cancelled;
    });
  });

  group(YearInReviewRenderRequest, () {
    group('withClips', () {
      // The cubit adds bundled-sound credits through withClips, so a field it
      // drops falls back to its default in every render with such a clip.
      test('keeps the labels, omission callback and text direction', () {
        final omissions = <int>[];
        final original = YearInReviewRenderRequest(
          title: '2026 in Loops',
          endTitle: 'See you in the next loop.',
          creatorName: 'Jamie Rivers',
          creatorIdentifier: '@jamierivers',
          stats: const [],
          clips: const [],
          rankingLabel: 'My 10 most-liked videos',
          periodLabel: 'Jan 1 – Dec 31',
          clipsUnavailableLabel: 'Some videos were unavailable and left out.',
          onOmittedClips: omissions.add,
          textDirection: TextDirection.rtl,
        );
        final clip = YearInReviewRenderClip(
          url: Uri.https('media.example.com', '/1.mp4'),
          title: '#1',
          includeAudio: true,
        );

        final copy = original.withClips([clip]);
        copy.onOmittedClips?.call(2);

        expect(copy.clips, equals([clip]));
        expect(copy.rankingLabel, equals(original.rankingLabel));
        expect(copy.periodLabel, equals(original.periodLabel));
        expect(
          copy.clipsUnavailableLabel,
          equals(original.clipsUnavailableLabel),
        );
        expect(omissions, equals([2]));
        expect(copy.textDirection, equals(TextDirection.rtl));
      });
    });
  });
}

/// A downloader whose one download writes a partial file and then waits until
/// it is cancelled.
class _StalledDownloader implements CancellableDownloader {
  final started = Completer<void>();
  _StalledDownload? _active;

  @override
  CancellableDownload download({
    required String url,
    required File targetFile,
    Map<String, String>? headers,
  }) {
    targetFile.writeAsBytesSync([0, 1, 2]);
    started.complete();
    return _active = _StalledDownload();
  }

  @override
  void cancelActiveDownloads() => _active?.cancel();

  @override
  Future<void> close() async => _active?.cancel();
}

class _StalledDownload extends CancellableDownload {
  final _result = Completer<CancellableDownloadResult>();

  @override
  Future<CancellableDownloadResult> get result => _result.future;

  @override
  Stream<int> get progressBytes => const Stream.empty();

  @override
  bool get isCancelled => _result.isCompleted;

  @override
  void cancel() {
    if (!_result.isCompleted) {
      _result.complete(const CancellableDownloadResult(file: null));
    }
  }
}

class _RecordingEditor extends ProVideoEditor {
  final cards = <StopMotionRenderData>[];
  final tasks = <VideoRenderData>[];
  final sourceContents = <String>[];
  final started = Completer<void>();
  final cancelled = Completer<void>();
  bool holdRender = false;
  Duration sourceDuration = const Duration(seconds: 6);
  final sourceSizes = <String, Size>{};
  int soundtrackBytes = 0;
  ({String file, String code})? metadataFailure;

  @override
  Stream<dynamic> initializeStream() => const Stream.empty();

  @override
  Future<VideoMetadata> getMetadata(
    EditorVideo value, {
    bool checkStreamingOptimization = false,
    NativeLogLevel? nativeLogLevel,
  }) async {
    final name = p.basename(value.file!.path);
    if (metadataFailure case (:final file, :final code) when file == name) {
      throw PlatformException(code: code);
    }
    return VideoMetadata(
      duration: switch (name) {
        'intro.mp4' => const Duration(seconds: 15),
        'outro.mp4' => const Duration(seconds: 4),
        _ => sourceDuration,
      },
      extension: 'mp4',
      fileSize: 1,
      resolution: sourceSizes[name] ?? const Size(720, 1280),
      rotation: 0,
      bitrate: 1,
    );
  }

  @override
  Future<String> renderStopMotionToFile(
    String outputPath,
    StopMotionRenderData data, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    cards.add(data);
    await File(outputPath).writeAsString('cards');
    return outputPath;
  }

  @override
  Future<String> renderVideoToFile(
    String outputPath,
    VideoRenderData renderData, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    tasks.add(renderData);
    if (renderData.audioTracks case [final track]) {
      soundtrackBytes = await File(track.path).length();
    }
    final segments = renderData.composition!.layers.last.clips;
    for (final segment in segments.skip(1).take(segments.length - 2)) {
      sourceContents.add(await File(segment.video.file!.path).readAsString());
    }
    await File(outputPath).writeAsString('result');
    started.complete();
    if (holdRender) {
      await cancelled.future;
      throw const RenderCanceledException();
    }
    return outputPath;
  }

  @override
  Future<void> cancel(String taskId) async {
    if (holdRender && taskId == tasks.last.id && !cancelled.isCompleted) {
      cancelled.complete();
    }
  }
}
