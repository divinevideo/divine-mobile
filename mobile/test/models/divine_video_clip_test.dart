import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flash_detector/flash_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/clip_gallery_backup.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_boomerang.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/models/video_editor/clip_placeholder_fill.dart';
import 'package:openvine/models/video_editor/clip_stabilization.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/models/video_recorder/secondary_camera_take.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show LayerMask, LayerMaskShape;
import 'package:pro_video_editor/pro_video_editor.dart' as editor;

void main() {
  DivineVideoClip ratioClip(double? v, {double? orig = 9 / 16}) =>
      DivineVideoClip(
        id: 'c',
        video: editor.EditorVideo.file(File('/tmp/x.mp4')),
        duration: const Duration(seconds: 5),
        recordedAt: DateTime(2024),
        targetAspectRatio: model.AspectRatio.square,
        originalAspectRatio: orig,
        videoAspectRatio: v,
      );

  DivineVideoClip clip(String videoPath) => DivineVideoClip(
    id: 'c1',
    video: editor.EditorVideo.file(File(videoPath)),
    duration: const Duration(seconds: 5),
    recordedAt: DateTime(2024),
    targetAspectRatio: model.AspectRatio.square,
    originalAspectRatio: 1,
  );

  DivineVideoClip stopMotionClip(List<String> framePaths) => DivineVideoClip(
    id: 'sm1',
    stopMotionFrames: [
      for (final path in framePaths)
        StopMotionClipFrame(
          path: path,
          duration: const Duration(milliseconds: 83),
        ),
    ],
    duration: Duration(milliseconds: 83 * framePaths.length),
    recordedAt: DateTime(2024),
    targetAspectRatio: model.AspectRatio.vertical,
    originalAspectRatio: 9 / 16,
  );

  group('DivineVideoClip.hasResolvableVideoFile', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('divine_video_clip_test');
    });

    tearDown(() async {
      if (tempDir.existsSync()) await tempDir.delete(recursive: true);
    });

    test('is true when the source video file exists on disk', () async {
      final path = '${tempDir.path}/clip.mp4';
      await File(path).writeAsBytes(const [0]);

      expect(clip(path).hasResolvableVideoFile, isTrue);
    });

    test('is false when the source video file is missing', () {
      expect(
        clip('${tempDir.path}/deleted.mp4').hasResolvableVideoFile,
        isFalse,
      );
    });

    test('is true for a stop-motion clip whose stills all exist', () async {
      final a = '${tempDir.path}/f0.jpg';
      final b = '${tempDir.path}/f1.jpg';
      await File(a).writeAsBytes(const [0]);
      await File(b).writeAsBytes(const [0]);

      expect(stopMotionClip([a, b]).hasResolvableVideoFile, isTrue);
    });

    test('is false for a stop-motion clip with a missing still', () async {
      final a = '${tempDir.path}/f0.jpg';
      await File(a).writeAsBytes(const [0]);

      expect(
        stopMotionClip([a, '${tempDir.path}/gone.jpg']).hasResolvableVideoFile,
        isFalse,
      );
    });

    test(
      'resolves a materialized clip against its mp4, not its cleaned stills',
      () async {
        final path = '${tempDir.path}/rendered.mp4';
        await File(path).writeAsBytes(const [0]);

        // A materialized clip carries a rendered mp4 and may still carry its
        // now-deleted stills. It must resolve against the mp4 that exists, not
        // be dropped as orphaned for the missing stills.
        final materialized = stopMotionClip([
          '${tempDir.path}/gone.jpg',
        ]).copyWith(video: editor.EditorVideo.file(File(path)));

        expect(materialized.hasResolvableVideoFile, isTrue);
      },
    );
  });

  group('DivineVideoClip.isStopMotion (video-first)', () {
    test('is true for a frames-only clip', () {
      expect(stopMotionClip(['/a.jpg']).isStopMotion, isTrue);
    });

    test('is false once a video is present, even if stills remain', () {
      final materialized = stopMotionClip([
        '/a.jpg',
      ]).copyWith(video: editor.EditorVideo.file(File('/rendered.mp4')));

      expect(materialized.isStopMotion, isFalse);
    });

    test('is false for a normal video clip', () {
      expect(clip('/v.mp4').isStopMotion, isFalse);
    });
  });

  group('DivineVideoClip.copyWith clearStopMotionFrames', () {
    test('drops the stills so the result is a plain video clip', () {
      final materialized = stopMotionClip(['/a.jpg', '/b.jpg']).copyWith(
        video: editor.EditorVideo.file(File('/rendered.mp4')),
        clearStopMotionFrames: true,
      );

      expect(materialized.stopMotionFrames, isNull);
      expect(materialized.isStopMotion, isFalse);
    });

    test('keeps the stills when the flag is not set', () {
      final copy = stopMotionClip([
        '/a.jpg',
      ]).copyWith(video: editor.EditorVideo.file(File('/rendered.mp4')));

      expect(copy.stopMotionFrames, hasLength(1));
    });
  });

  group('DivineVideoClip.secondaryCamera', () {
    SecondaryCameraTake take() => SecondaryCameraTake(
      clip: clip('/videos/clip_second.mp4').copyWith(id: 'c1_second'),
      pipCenter: const Offset(0.3, 0.6),
    );

    test('round-trips through JSON and is absent without one', () {
      final withTake = clip('/videos/clip.mp4').copyWith(
        secondaryCamera: take(),
      );

      final restored = DivineVideoClip.fromJson(withTake.toJson(), '/videos');

      expect(restored.secondaryCamera?.clip.id, equals('c1_second'));
      expect(
        restored.secondaryCamera?.clip.video?.file?.path,
        equals('/videos/clip_second.mp4'),
      );
      expect(restored.secondaryCamera?.pipCenter, const Offset(0.3, 0.6));
      expect(
        clip('/videos/clip.mp4').toJson().containsKey('secondaryCamera'),
        isFalse,
      );
    });

    test('galleries show the take with both cameras once it has that', () {
      final withThumbnail = clip(
        '/videos/clip.mp4',
      ).copyWith(thumbnailPath: '/videos/clip.jpg');

      expect(withThumbnail.galleryThumbnailPath, '/videos/clip.jpg');
      expect(
        withThumbnail.copyWith(secondaryCamera: take()).galleryThumbnailPath,
        '/videos/clip.jpg',
        reason: 'no composite yet',
      );
      expect(
        withThumbnail
            .copyWith(
              secondaryCamera: take().copyWith(
                compositeThumbnailPath: '/videos/clip_dual.jpg',
              ),
            )
            .galleryThumbnailPath,
        '/videos/clip_dual.jpg',
      );
    });

    test('owns the second camera file while it waits for the editor', () {
      final withTake = clip('/videos/clip.mp4').copyWith(
        secondaryCamera: take(),
      );

      expect(withTake.ownedFilePaths, contains('/videos/clip_second.mp4'));
    });

    test('is dropped by a split or duplicate', () {
      final withTake = clip('/videos/clip.mp4').copyWith(
        secondaryCamera: take(),
      );

      expect(withTake.copyWith(volume: 0.5).secondaryCamera, isNotNull);
      expect(withTake.copyWith(id: 'c2').secondaryCamera, isNull);
    });
  });

  group('DivineVideoClip.sourceStartOffset', () {
    test('defaults to zero and survives copyWith', () {
      final original = clip('/videos/clip.mp4');
      expect(original.sourceStartOffset, equals(Duration.zero));

      final shifted = original.copyWith(
        sourceStartOffset: const Duration(seconds: 3),
      );
      expect(shifted.sourceStartOffset, equals(const Duration(seconds: 3)));

      // Unrelated copyWith calls (e.g. the render swapping the video file)
      // must not reset the offset — losing it re-anchors the timeline
      // thumbnail raster and visibly shifts the strip.
      final trimmed = shifted.copyWith(trimStart: const Duration(seconds: 1));
      expect(trimmed.sourceStartOffset, equals(const Duration(seconds: 3)));
    });

    test('round-trips through JSON and defaults to zero when absent', () {
      final shifted = clip(
        '/videos/clip.mp4',
      ).copyWith(sourceStartOffset: const Duration(milliseconds: 3210));

      final restored = DivineVideoClip.fromJson(shifted.toJson(), '/videos');
      expect(
        restored.sourceStartOffset,
        equals(const Duration(milliseconds: 3210)),
      );

      // Old drafts/history entries have no key — must default to zero.
      final legacy = DivineVideoClip.fromJson(
        clip('/videos/clip.mp4').toJson(),
        '/videos',
      );
      expect(legacy.sourceStartOffset, equals(Duration.zero));
    });
  });

  group('DivineVideoClip.equalizer', () {
    test('round-trips through JSON and is absent while flat', () {
      final flat = clip('/videos/clip.mp4');
      final equalized = flat.copyWith(
        equalizer: const model.EqualizerSettings([
          0,
          -6,
          0,
          4,
          0,
          0,
          0,
          0,
          0,
          0,
        ]),
      );

      expect(flat.toJson(), isNot(contains('equalizer')));
      expect(
        DivineVideoClip.fromJson(equalized.toJson(), '/videos').equalizer,
        const model.EqualizerSettings([0, -6, 0, 4, 0, 0, 0, 0, 0, 0]),
      );
      expect(
        DivineVideoClip.fromJson(flat.toJson(), '/videos').equalizer,
        model.EqualizerSettings.none,
      );
    });

    test('survives an unrelated copyWith, such as a split', () {
      final equalized =
          clip(
            '/videos/clip.mp4',
          ).copyWith(
            equalizer: const model.EqualizerSettings([
              0,
              0,
              0,
              2,
              0,
              0,
              0,
              0,
              0,
              0,
            ]),
          );

      expect(
        equalized.copyWith(trimStart: const Duration(seconds: 1)).equalizer,
        const model.EqualizerSettings([0, 0, 0, 2, 0, 0, 0, 0, 0, 0]),
      );
    });
  });

  group('DivineVideoClip.speedRamp', () {
    // Fast for the first 40 %, slow motion for the rest.
    const ramp = editor.VideoSpeedRamp([
      editor.VideoSpeedRampPoint(position: 0, speed: 2),
      editor.VideoSpeedRampPoint(position: 0.4, speed: 2),
      editor.VideoSpeedRampPoint(position: 0.6, speed: 0.5),
      editor.VideoSpeedRampPoint(position: 1, speed: 0.5),
    ]);
    // 5 s source trimmed to 1 s – 4 s.
    final ramped = clip('/videos/clip.mp4').copyWith(
      trimStart: const Duration(seconds: 1),
      trimEnd: const Duration(seconds: 1),
      speedRamp: ramp,
    );

    test('round-trips through stored JSON and is absent without one', () {
      final stored = jsonDecode(jsonEncode(ramped.toJson()));

      expect(
        DivineVideoClip.fromJson(
          stored as Map<String, dynamic>,
          '/videos',
        ).speedRamp,
        ramp,
      );
      expect(clip('/videos/clip.mp4').toJson(), isNot(contains('speedRamp')));
    });

    test('plays for the time the ramp gives its trimmed source', () {
      expect(
        ramped.playbackDuration,
        ramp.outputDuration(const Duration(seconds: 3)),
      );
      expect(ramped.averagePlaybackSpeed, ramp.averageSpeed);
      expect(ramped.changesSpeed, isTrue);
    });

    test('maps a position through the ramp and back', () {
      final playback = ramped.sourceOffsetToPlaybackOffset(
        const Duration(seconds: 2),
      );

      expect(
        playback,
        ramp.sourceToOutput(
          const Duration(seconds: 2),
          sourceDuration: const Duration(seconds: 3),
        ),
      );
      expect(
        (ramped.playbackOffsetToSourceOffset(playback) -
                const Duration(seconds: 2))
            .inMicroseconds
            .abs(),
        lessThanOrEqualTo(2),
      );
    });

    test('measures a head and a tail where they sit', () {
      const span = Duration(milliseconds: 300);

      // The fast head shows 0.6 s of source in 0.3 s, the slow tail 0.15 s.
      expect(
        ramped.headSourceSpan(span).inMilliseconds,
        closeTo(600, 1),
      );
      expect(
        ramped.tailSourceSpan(span).inMilliseconds,
        closeTo(150, 1),
      );
    });

    test('cuts the ramp with the clip so the parts keep their speeds', () {
      const split = Duration(milliseconds: 1500);
      final head = ramped.speedRampBetween(Duration.zero, split)!;
      final tail = ramped.speedRampBetween(split, ramped.trimmedDuration)!;

      expect(head.points.first.speed, 2);
      expect(tail.points.last.speed, 0.5);
      final parts =
          head.outputDuration(split) +
          tail.outputDuration(ramped.trimmedDuration - split);
      expect(
        (parts - ramped.playbackDuration).inMilliseconds.abs(),
        lessThan(ramped.playbackDuration.inMilliseconds * 0.05),
      );
    });
  });

  group('DivineVideoClip.smoothSlowMotion', () {
    test('round-trips through stored JSON and is absent when off', () {
      final smooth = clip(
        '/videos/clip.mp4',
      ).copyWith(playbackSpeed: 0.5, smoothSlowMotion: true);
      final stored = jsonDecode(jsonEncode(smooth.toJson()));

      expect(
        DivineVideoClip.fromJson(
          stored as Map<String, dynamic>,
          '/videos',
        ).smoothSlowMotion,
        isTrue,
      );
      expect(
        clip('/videos/clip.mp4').toJson(),
        isNot(contains('smoothSlowMotion')),
      );
    });

    test('blends frames only where the clip slows down', () {
      final smooth = clip(
        '/videos/clip.mp4',
      ).copyWith(smoothSlowMotion: true);
      const fastRamp = editor.VideoSpeedRamp([
        editor.VideoSpeedRampPoint(position: 0, speed: 1),
        editor.VideoSpeedRampPoint(position: 1, speed: 2),
      ]);
      const dippingRamp = editor.VideoSpeedRamp([
        editor.VideoSpeedRampPoint(position: 0, speed: 2),
        editor.VideoSpeedRampPoint(position: 0.5, speed: 0.3),
        editor.VideoSpeedRampPoint(position: 1, speed: 2),
      ]);

      expect(smooth.copyWith(playbackSpeed: 0.5).blendsFrames, isTrue);
      expect(smooth.copyWith(speedRamp: dippingRamp).blendsFrames, isTrue);
      expect(smooth.blendsFrames, isFalse);
      expect(smooth.copyWith(playbackSpeed: 2).blendsFrames, isFalse);
      expect(smooth.copyWith(speedRamp: fastRamp).blendsFrames, isFalse);
      expect(
        smooth
            .copyWith(playbackSpeed: 0.5, smoothSlowMotion: false)
            .blendsFrames,
        isFalse,
      );
    });
  });

  group('DivineVideoClip.mask', () {
    const mask = LayerMask(
      shape: LayerMaskShape.heart,
      center: Offset(0.4, 0.6),
      feather: 0.1,
    );

    test('round-trips through JSON and is absent without one', () {
      final plain = clip('/videos/clip.mp4');
      final masked = plain.copyWith(mask: mask);

      expect(plain.toJson(), isNot(contains('mask')));
      expect(DivineVideoClip.fromJson(masked.toJson(), '/videos').mask, mask);
      expect(DivineVideoClip.fromJson(plain.toJson(), '/videos').mask, isNull);
    });

    test('survives a split or duplicate, and clearMask removes it', () {
      final masked = clip('/videos/clip.mp4').copyWith(mask: mask);

      expect(masked.copyWith(id: 'c2').mask, mask);
      expect(masked.copyWith(clearMask: true).mask, isNull);
    });

    test('keeps its background color through JSON and loses it with the '
        'mask', () {
      const pink = Color(0xFFFF7FAF);
      final colored = clip(
        '/videos/clip.mp4',
      ).copyWith(mask: mask, maskBackgroundColor: pink);

      expect(
        DivineVideoClip.fromJson(
          colored.toJson(),
          '/videos',
        ).maskBackgroundColor,
        pink,
      );
      expect(colored.copyWith(clearMask: true).maskBackgroundColor, isNull);
    });
  });

  group('DivineVideoClip.keyframes', () {
    const keyframes = [
      editor.SegmentKeyframe(
        time: Duration(milliseconds: 400),
        curve: editor.AnimationCurve.easeInOut,
      ),
      editor.SegmentKeyframe(
        time: Duration(seconds: 2),
        offset: Offset(0.1, -0.05),
        scale: 1.6,
        rotation: 0.2,
      ),
    ];

    test('round-trip through JSON and are absent without any', () {
      final plain = clip('/videos/clip.mp4');
      final moving = plain.copyWith(keyframes: keyframes);

      expect(plain.toJson(), isNot(contains('keyframes')));
      expect(
        DivineVideoClip.fromJson(moving.toJson(), '/videos').keyframes,
        keyframes,
      );
    });

    test('survive a split or duplicate', () {
      final moving = clip('/videos/clip.mp4').copyWith(keyframes: keyframes);

      expect(moving.copyWith(id: 'c2').keyframes, keyframes);
    });

    test('leave the clip still when they do not parse', () {
      final json = clip('/videos/clip.mp4').toJson()
        ..['keyframes'] = [
          {'timeUs': 0},
          'not a keyframe',
        ];

      expect(DivineVideoClip.fromJson(json, '/videos').keyframes, isEmpty);
    });
  });

  group('DivineVideoClip timing JSON', () {
    test('round-trips a sub-millisecond length and trims exactly', () {
      // A 30 fps recording trimmed by dragging a handle.
      final trimmed = clip('/videos/clip.mp4').copyWith(
        duration: const Duration(microseconds: 1966667),
        trimStart: const Duration(microseconds: 212345),
        trimEnd: const Duration(microseconds: 98765),
      );

      final restored = DivineVideoClip.fromJson(trimmed.toJson(), '/videos');

      expect(restored.duration, trimmed.duration);
      expect(restored.trimStart, trimmed.trimStart);
      expect(restored.trimEnd, trimmed.trimEnd);
      expect(restored.playbackDuration, trimmed.playbackDuration);
    });

    test('writes no microsecond fields for whole milliseconds', () {
      final json = clip('/videos/clip.mp4')
          .copyWith(trimStart: const Duration(milliseconds: 250))
          .toJson();

      expect(json.containsKey('durationUs'), isFalse);
      expect(json.containsKey('trimStartUs'), isFalse);
      expect(json.containsKey('trimEndUs'), isFalse);
    });

    test('reads drafts written before the microsecond fields', () {
      final legacy = clip('/videos/clip.mp4').toJson()
        ..['durationMs'] = 1966
        ..['trimStartMs'] = 212
        ..['trimEndMs'] = 98;

      final restored = DivineVideoClip.fromJson(legacy, '/videos');

      expect(restored.duration, const Duration(milliseconds: 1966));
      expect(restored.trimStart, const Duration(milliseconds: 212));
      expect(restored.trimEnd, const Duration(milliseconds: 98));
    });
  });

  group('DivineVideoClip.minTrimStart', () {
    test('defaults to zero and survives copyWith', () {
      final original = clip('/videos/clip.mp4');
      expect(original.minTrimStart, equals(Duration.zero));

      final floored = original.copyWith(
        minTrimStart: const Duration(seconds: 2),
      );
      expect(floored.minTrimStart, equals(const Duration(seconds: 2)));

      // An unrelated copyWith (e.g. a later trim) must keep the floor.
      final trimmed = floored.copyWith(trimStart: const Duration(seconds: 3));
      expect(trimmed.minTrimStart, equals(const Duration(seconds: 2)));
    });

    test('round-trips through JSON and defaults to zero when absent', () {
      final floored = clip(
        '/videos/clip.mp4',
      ).copyWith(minTrimStart: const Duration(milliseconds: 2500));

      final restored = DivineVideoClip.fromJson(floored.toJson(), '/videos');
      expect(restored.minTrimStart, equals(const Duration(milliseconds: 2500)));

      // Old drafts/history entries have no key — must default to zero.
      final legacy = DivineVideoClip.fromJson(
        clip('/videos/clip.mp4').toJson(),
        '/videos',
      );
      expect(legacy.minTrimStart, equals(Duration.zero));
    });
  });

  group('DivineVideoClip.videoAspectRatio', () {
    test("is the recording's ratio until a bake reshapes the file", () {
      final recorded = clip('/videos/clip.mp4').copyWith(
        originalAspectRatio: 9 / 16,
      );

      expect(recorded.videoAspectRatio, 9 / 16);
      expect(recorded.toJson().containsKey('videoAspectRatio'), isFalse);
    });

    test('round-trips through JSON without touching originalAspectRatio', () {
      // A square crop of a 9:16 recording: the file is 1:1, the canvas the
      // session's layers were authored on stays 9:16.
      final transformed = clip(
        '/videos/clip.mp4',
      ).copyWith(originalAspectRatio: 9 / 16, videoAspectRatio: 1);

      final restored = DivineVideoClip.fromJson(
        transformed.toJson(),
        '/videos',
      );

      expect(restored.videoAspectRatio, 1);
      expect(restored.originalAspectRatio, 9 / 16);
    });

    test('survives an unrelated copyWith', () {
      final transformed = clip('/videos/clip.mp4').copyWith(
        originalAspectRatio: 9 / 16,
        videoAspectRatio: 1,
      );

      // A split or a reverse re-renders the same frames, so both halves keep
      // the shape the transform gave them.
      expect(transformed.copyWith(volume: 0.5).videoAspectRatio, 1);
    });
  });

  group('DivineVideoClip.chromaKey', () {
    const key = ClipChromaKey(key: editor.ChromaKey.greenScreen());

    test('round-trips with its source path through JSON', () {
      final keyed = clip('/videos/clip.mp4').copyWith(
        chromaKey: key,
        chromaKeySourcePath: '/videos/original.mp4',
      );

      final restored = DivineVideoClip.fromJson(keyed.toJson(), '/videos');

      expect(restored.chromaKey, key);
      expect(restored.chromaKeySourcePath, '/videos/original.mp4');
    });

    test('is absent from JSON and null on legacy drafts', () {
      final json = clip('/videos/clip.mp4').toJson();
      expect(json.containsKey('chromaKey'), isFalse);
      expect(json.containsKey('chromaKeySourcePath'), isFalse);

      final restored = DivineVideoClip.fromJson(json, '/videos');
      expect(restored.chromaKey, isNull);
      expect(restored.chromaKeySourcePath, isNull);
    });

    test('survives an unrelated copyWith but can be cleared', () {
      final keyed = clip('/videos/clip.mp4').copyWith(
        chromaKey: key,
        chromaKeySourcePath: '/videos/original.mp4',
      );

      expect(keyed.copyWith(volume: 0.5).chromaKey, isNotNull);

      // Re-rendering the clip (transform, reverse) makes the recorded source
      // stop describing the video, so both are dropped together.
      final cleared = keyed.copyWith(clearChromaKey: true);
      expect(cleared.chromaKey, isNull);
      expect(cleared.chromaKeySourcePath, isNull);
    });

    test('does not follow the clip into a new logical clip', () {
      final keyed = clip('/videos/clip.mp4').copyWith(
        chromaKey: key,
        chromaKeySourcePath: '/videos/original.mp4',
      );

      // A split or duplicate makes a different clip; re-keying it from the
      // original's source would restore footage this clip never had.
      final split = keyed.copyWith(id: 'c2');
      expect(split.chromaKey, isNull);
      expect(split.chromaKeySourcePath, isNull);
    });

    test('drops an unparseable key instead of failing the whole clip', () {
      final json = clip('/videos/clip.mp4').toJson()
        ..['chromaKey'] = 'not-a-map';

      final restored = DivineVideoClip.fromJson(json, '/videos');

      expect(restored.chromaKey, isNull);
      expect(restored.id, 'c1');
    });
  });

  group('DivineVideoClip.galleryBackup', () {
    const backup = ClipGalleryBackup(
      status: ClipGalleryBackupStatus.pending,
      recordingPath: '/videos/raw.mp4',
    );

    test('round-trips through JSON, resolving its recording', () {
      final json = clip('/videos/clip.mp4')
          .copyWith(galleryBackup: backup)
          .toJson();

      final restored = DivineVideoClip.fromJson(json, '/documents');

      expect(
        restored.galleryBackup,
        const ClipGalleryBackup(
          status: ClipGalleryBackupStatus.pending,
          recordingPath: '/documents/raw.mp4',
        ),
      );
    });

    test('does not follow the clip into a new logical clip', () {
      // A split or an import of a backed-up take is footage of its own; it
      // must not show the take's backup or be backed up a second time.
      final split = clip(
        '/videos/clip.mp4',
      ).copyWith(galleryBackup: backup).copyWith(id: 'c2');

      expect(split.galleryBackup, isNull);
    });

    test('drops an unreadable state instead of failing the whole clip', () {
      final json = clip('/videos/clip.mp4').toJson()
        ..['galleryBackup'] = {'status': 'unknown', 'recording': 'raw.mp4'};

      final restored = DivineVideoClip.fromJson(json, '/videos');

      expect(restored.galleryBackup, isNull);
      expect(restored.id, 'c1');
    });
  });

  group('DivineVideoClip.captureChromaKey', () {
    final key = ClipChromaKey(
      key: const editor.ChromaKey.greenScreen().copyWith(
        backgroundImage: editor.EditorLayerImage.file('/videos/wall.png'),
      ),
    );

    test('round-trips through JSON, backdrop image included', () {
      final recorded = clip('/videos/clip.mp4').copyWith(captureChromaKey: key);

      final restored = DivineVideoClip.fromJson(recorded.toJson(), '/videos');

      expect(restored.captureChromaKey, key);
      expect(
        restored.captureChromaKey?.backgroundImagePath,
        '/videos/wall.png',
      );
      // An intent, not a bake: nothing claims the key is in the footage.
      expect(restored.chromaKey, isNull);
    });

    test('is absent from JSON and null on legacy drafts', () {
      final json = clip('/videos/clip.mp4').toJson();
      expect(json.containsKey('captureChromaKey'), isFalse);

      final restored = DivineVideoClip.fromJson(json, '/videos');
      expect(restored.captureChromaKey, isNull);
    });

    test('follows a split, since it describes the take and not a file', () {
      final recorded = clip('/videos/clip.mp4').copyWith(captureChromaKey: key);

      expect(recorded.copyWith(id: 'c2').captureChromaKey, key);
    });

    test('can be cleared once it has been baked', () {
      final recorded = clip('/videos/clip.mp4').copyWith(captureChromaKey: key);

      expect(
        recorded.copyWith(clearCaptureChromaKey: true).captureChromaKey,
        isNull,
      );
    });

    test('is pending only until a key has been baked', () {
      final recorded = clip('/videos/clip.mp4').copyWith(captureChromaKey: key);
      expect(recorded.hasPendingCaptureChromaKey, isTrue);

      final baked = recorded.copyWith(
        chromaKey: key,
        chromaKeySourcePath: '/videos/raw.mp4',
      );
      expect(baked.hasPendingCaptureChromaKey, isFalse);
    });

    test('owns its backdrop image', () {
      final recorded = clip('/videos/clip.mp4').copyWith(captureChromaKey: key);

      expect(recorded.ownedFilePaths, contains('/videos/wall.png'));
    });

    test('drops an unparseable intent instead of failing the whole clip', () {
      final json = clip('/videos/clip.mp4').toJson()
        ..['captureChromaKey'] = 'not-a-map';

      final restored = DivineVideoClip.fromJson(json, '/videos');

      expect(restored.captureChromaKey, isNull);
      expect(restored.id, 'c1');
    });
  });

  group('DivineVideoClip.captureLook', () {
    const look = CaptureLook(contrast: 0.1, saturation: -0.2, sharpness: 0.3);

    test('round-trips through JSON and is absent without one', () {
      final recorded = clip('/videos/clip.mp4').copyWith(captureLook: look);

      final restored = DivineVideoClip.fromJson(recorded.toJson(), '/videos');

      expect(restored.captureLook, look);
      expect(
        clip('/videos/clip.mp4').toJson().containsKey('captureLook'),
        isFalse,
      );
    });

    test('is dropped by a split or duplicate', () {
      final recorded = clip('/videos/clip.mp4').copyWith(captureLook: look);

      expect(recorded.copyWith(volume: 0.5).captureLook, look);
      expect(recorded.copyWith(id: 'c2').captureLook, isNull);
    });
  });

  group('DivineVideoClip.placeholderFill', () {
    test('round-trips a colour through JSON', () {
      final filled = clip('/videos/clip.mp4').copyWith(
        isPlaceholder: true,
        placeholderFill: const ClipPlaceholderColorFill(Color(0xFF112233)),
      );

      final restored = DivineVideoClip.fromJson(filled.toJson(), '/videos');

      // The rendered mp4 answers neither question, so losing this is losing
      // the ability to change the backdrop at all.
      expect(restored.isPlaceholder, isTrue);
      expect(
        restored.placeholderFill,
        const ClipPlaceholderColorFill(Color(0xFF112233)),
      );
    });

    test('re-anchors an image fill under the documents path', () {
      final filled = clip('/videos/clip.mp4').copyWith(
        isPlaceholder: true,
        placeholderFill: const ClipPlaceholderImageFill('/old/still.png'),
      );

      final restored = DivineVideoClip.fromJson(filled.toJson(), '/videos');

      // iOS rewrites the container path on app update, so the stored basename
      // is re-joined onto wherever the documents directory is now.
      expect(
        restored.placeholderFill,
        const ClipPlaceholderImageFill('/videos/still.png'),
      );
    });

    test('is absent from JSON and null on legacy drafts', () {
      final json = clip('/videos/clip.mp4').toJson();
      expect(json.containsKey('placeholderFill'), isFalse);

      final restored = DivineVideoClip.fromJson(json, '/videos');
      expect(restored.placeholderFill, isNull);
    });

    test('follows a duplicate of the slot', () {
      final filled = clip('/videos/clip.mp4').copyWith(
        isPlaceholder: true,
        placeholderFill: const ClipPlaceholderColorFill(Color(0xFF112233)),
      );

      // A duplicated placeholder shows the same backdrop, so the copy has to
      // stay editable too — unlike a chroma key, which describes footage the
      // copy no longer shares.
      expect(filled.copyWith(id: 'c2').placeholderFill, isNotNull);
    });

    test('drops an unparseable fill instead of failing the whole clip', () {
      final json = clip('/videos/clip.mp4').toJson()
        ..['isPlaceholder'] = true
        ..['placeholderFill'] = {'type': 'hologram'};

      final restored = DivineVideoClip.fromJson(json, '/videos');

      // A draft loads every clip through fromJson; one unreadable field must
      // not take the draft down with it.
      expect(restored.placeholderFill, isNull);
      expect(restored.isPlaceholder, isTrue);
      expect(restored.id, 'c1');
    });
  });

  group('DivineVideoClip source provenance', () {
    test('round-trips through JSON when populated', () {
      final source = clip('/videos/clip.mp4').copyWith(
        sourceCredits: const [
          model.ClipSourceCredit(
            authorPubkey: 'source-author-pubkey',
            eventId: 'source-event-id',
            addressableId: '34236:source-author-pubkey:source-d-tag',
            relayUrl: 'wss://relay.divine.video',
          ),
        ],
      );

      final json = source.toJson();
      expect(json['sourceAuthorPubkey'], 'source-author-pubkey');
      expect(json['sourceEventId'], 'source-event-id');
      expect(
        json['sourceAddressableId'],
        '34236:source-author-pubkey:source-d-tag',
      );
      expect(json['sourceRelayHint'], 'wss://relay.divine.video');

      final restored = DivineVideoClip.fromJson(json, '/videos');
      expect(restored.sourceCredits, hasLength(1));
      expect(restored.sourceAuthorPubkey, source.sourceAuthorPubkey);
      expect(restored.sourceEventId, source.sourceEventId);
      expect(restored.sourceAddressableId, source.sourceAddressableId);
      expect(restored.sourceRelayHint, source.sourceRelayHint);
    });

    test(
      'stores multiple source credits with scalar first-credit fallback',
      () {
        final source = clip('/videos/clip.mp4').copyWith(
          sourceCredits: const [
            model.ClipSourceCredit(
              authorPubkey: 'source-author-a',
              eventId: 'source-event-a',
              addressableId: '34236:source-author-a:source-a',
              relayUrl: 'wss://relay-a.divine.video',
            ),
            model.ClipSourceCredit(
              authorPubkey: 'source-author-b',
              eventId: 'source-event-b',
              relayUrl: 'wss://relay-b.divine.video',
            ),
          ],
        );

        final restored = DivineVideoClip.fromJson(source.toJson(), '/videos');

        expect(restored.sourceCredits, hasLength(2));
        expect(restored.sourceAuthorPubkey, 'source-author-a');
        expect(restored.sourceEventId, 'source-event-a');
        expect(restored.sourceAddressableId, '34236:source-author-a:source-a');
        expect(restored.sourceRelayHint, 'wss://relay-a.divine.video');
        expect(restored.sourceCredits[1].authorPubkey, 'source-author-b');
        expect(restored.sourceCredits[1].eventId, 'source-event-b');
        expect(
          restored.sourceCredits[1].relayUrl,
          'wss://relay-b.divine.video',
        );
      },
    );

    test(
      'drops malformed source credit entries instead of failing restore',
      () {
        final json = clip('/videos/clip.mp4').toJson()
          ..['sourceCredits'] = [
            {
              'eventId': 'missing-author',
              'addressableId': '34236:source-author-a:source-a',
            },
            {
              'authorPubkey': 'source-author-b',
              'eventId': 'source-event-b',
              'addressableId': '34236:source-author-b:source-b',
              'relayUrl': 'wss://relay-b.divine.video',
            },
          ];

        final restored = DivineVideoClip.fromJson(json, '/videos');

        expect(restored.sourceCredits, hasLength(1));
        expect(restored.sourceCredits.single.authorPubkey, 'source-author-b');
      },
    );

    test('defaults to null for legacy JSON and omits empty keys', () {
      final json = clip('/videos/clip.mp4').toJson();
      expect(json.containsKey('sourceAuthorPubkey'), isFalse);
      expect(json.containsKey('sourceEventId'), isFalse);
      expect(json.containsKey('sourceAddressableId'), isFalse);
      expect(json.containsKey('sourceRelayHint'), isFalse);

      final restored = DivineVideoClip.fromJson(json, '/videos');
      expect(restored.sourceAuthorPubkey, isNull);
      expect(restored.sourceEventId, isNull);
      expect(restored.sourceAddressableId, isNull);
      expect(restored.sourceRelayHint, isNull);
      expect(restored.sourceCredits, isEmpty);
    });

    test('survives copyWith and can be cleared explicitly', () {
      final source = clip('/videos/clip.mp4').copyWith(
        sourceCredits: const [
          model.ClipSourceCredit(
            authorPubkey: 'source-author-pubkey',
            eventId: 'source-event-id',
            addressableId: '34236:source-author-pubkey:source-d-tag',
            relayUrl: 'wss://relay.divine.video',
          ),
        ],
      );

      final copied = source.copyWith(duration: const Duration(seconds: 6));
      expect(copied.sourceCredits, source.sourceCredits);
      expect(copied.sourceAuthorPubkey, source.sourceAuthorPubkey);
      expect(copied.sourceEventId, source.sourceEventId);
      expect(copied.sourceAddressableId, source.sourceAddressableId);
      expect(copied.sourceRelayHint, source.sourceRelayHint);

      final cleared = copied.copyWith(clearSourceCredits: true);
      expect(cleared.sourceAuthorPubkey, isNull);
      expect(cleared.sourceEventId, isNull);
      expect(cleared.sourceAddressableId, isNull);
      expect(cleared.sourceRelayHint, isNull);
      expect(cleared.sourceCredits, isEmpty);
    });

    test('carries every credit onto a split or duplicated clip', () {
      final merged = clip('/videos/clip.mp4').copyWith(
        sourceCredits: const [
          model.ClipSourceCredit(
            authorPubkey: 'source-author-a',
            addressableId: '34236:source-author-a:source-a',
            relayUrl: 'wss://relay-a.divine.video',
          ),
          model.ClipSourceCredit(
            authorPubkey: 'source-author-b',
            addressableId: '34236:source-author-b:source-b',
          ),
        ],
      );

      // A new id makes this a new logical clip, which resets chroma/transition
      // state. Provenance is a fact about the footage, so it must survive.
      final half = merged.copyWith(
        id: 'c2',
        trimEnd: const Duration(seconds: 1),
      );
      expect(half.sourceCredits, equals(merged.sourceCredits));
    });
  });

  group('DivineVideoClip.budgetDuration', () {
    test('equals duration for a normal clip', () {
      expect(
        clip('/videos/clip.mp4').budgetDuration,
        equals(const Duration(seconds: 5)),
      );
    });

    test('subtracts minTrimStart so a split end half is not double-counted', () {
      // A 5s clip split at 2s: start half [0,2s], end half [2s,5s] on the same
      // file with minTrimStart 2s. Summing budgetDuration must recover the
      // original 5s, not 2s + 5s = 7s.
      final startHalf = clip(
        '/videos/clip.mp4',
      ).copyWith(duration: const Duration(seconds: 2));
      final endHalf = clip('/videos/clip.mp4').copyWith(
        trimStart: const Duration(seconds: 2),
        minTrimStart: const Duration(seconds: 2),
      );
      expect(startHalf.budgetDuration, equals(const Duration(seconds: 2)));
      expect(endHalf.budgetDuration, equals(const Duration(seconds: 3)));
      expect(
        startHalf.budgetDuration + endHalf.budgetDuration,
        equals(const Duration(seconds: 5)),
      );
    });

    test('counts only the part of a freeze frame that plays', () {
      // A freeze is rendered long and trimmed short so its handle can stretch
      // it; the unplayed reserve is not recording time.
      final freeze = clip('/videos/freeze.mp4').copyWith(
        isFreezeFrame: true,
        trimEnd: const Duration(milliseconds: 4500),
      );

      expect(freeze.budgetDuration, const Duration(milliseconds: 500));
    });
  });

  group('DivineVideoClip.isFreezeFrame', () {
    test('round-trips through JSON', () {
      final freeze = clip('/videos/freeze.mp4').copyWith(isFreezeFrame: true);

      final restored = DivineVideoClip.fromJson(freeze.toJson(), '/videos');

      expect(restored.isFreezeFrame, isTrue);
    });

    test('is absent from JSON and false on legacy drafts', () {
      final json = clip('/videos/clip.mp4').toJson();
      expect(json.containsKey('isFreezeFrame'), isFalse);

      expect(DivineVideoClip.fromJson(json, '/videos').isFreezeFrame, isFalse);
    });
  });

  group('DivineVideoClip.ownedFilePaths', () {
    test('yields every file reference a clip can carry', () {
      // Pins the full set, because this getter is what four cleanup paths diff
      // against to decide a file is unreachable. A reference dropped from here
      // stops being protected: the file is queued for deletion while a clip is
      // still playing it.
      final populated = clip('/videos/clip.mp4').copyWith(
        forwardVideoPath: '/videos/forward.mp4',
        reversedVideoPath: '/videos/reversed.mp4',
        stopMotionFrames: const [
          StopMotionClipFrame(
            path: '/stills/frame-0.jpg',
            duration: Duration(milliseconds: 83),
            derivedFrom: [C2paEditSource(path: '/videos/sampled.mp4')],
          ),
        ],
        thumbnailPath: '/thumbs/clip.jpg',
        ghostFramePath: '/ghosts/clip.png',
        chromaKeySourcePath: '/videos/pre-key.mp4',
        chromaKey: ClipChromaKey(
          key: editor.ChromaKey(
            backgroundImage: editor.EditorLayerImage.file(
              '/backdrops/beach.jpg',
            ),
          ),
        ),
        derivedFrom: const [C2paEditSource(path: '/videos/recording.mp4')],
        stabilization: const ClipStabilization(
          rawSourcePath: '/videos/unsteady.mp4',
          windowStart: Duration.zero,
          sourceDuration: Duration(seconds: 3),
          sourceDerivedFrom: [C2paEditSource(path: '/videos/take.mp4')],
        ),
        boomerang: const ClipBoomerang(
          sourcePath: '/videos/before-bounce.mp4',
          sourceDuration: Duration(seconds: 2),
          sourceDerivedFrom: [C2paEditSource(path: '/videos/bounce-take.mp4')],
        ),
      );

      expect(populated.ownedFilePaths.nonNulls, <String>[
        '/videos/clip.mp4',
        '/videos/forward.mp4',
        '/videos/reversed.mp4',
        '/stills/frame-0.jpg',
        '/videos/sampled.mp4',
        '/thumbs/clip.jpg',
        '/ghosts/clip.png',
        '/videos/pre-key.mp4',
        '/videos/unsteady.mp4',
        '/videos/take.mp4',
        '/videos/before-bounce.mp4',
        '/videos/bounce-take.mp4',
        '/backdrops/beach.jpg',
        '/videos/recording.mp4',
      ]);
    });

    test('yields the stills of a frames-only stop-motion clip', () {
      expect(
        stopMotionClip([
          '/stills/a.jpg',
          '/stills/b.jpg',
        ]).ownedFilePaths.nonNulls,
        <String>['/stills/a.jpg', '/stills/b.jpg'],
      );
    });
  });

  group('DivineVideoClip edit provenance', () {
    const recording = C2paEditSource(path: '/videos/recording.mp4');
    const backdrop = C2paEditSource(
      path: '/backdrops/beach.jpg',
      kind: C2paSourceKind.image,
    );
    final beachKey = ClipChromaKey(
      key: editor.ChromaKey(
        backgroundImage: editor.EditorLayerImage.file('/backdrops/beach.jpg'),
      ),
    );

    test('round-trips its sources and recording hash through JSON', () {
      const unsignedRecording = C2paEditSource(
        path: '/videos/recording.mp4',
        recordingSha256: 'def456',
      );
      final edited = clip('/videos/clip.mp4').copyWith(
        derivedFrom: const [unsignedRecording, backdrop],
        recordingSha256: 'abc123',
      );

      final json = edited.toJson();
      // Stored like every clip path, under the key the library counts as a
      // reference, so the files are not reclaimed while the edit needs them.
      expect(json['derivedFrom'], [
        {'path': 'recording.mp4', 'kind': 'video', 'recordingSha256': 'def456'},
        {'path': 'beach.jpg', 'kind': 'image'},
      ]);

      final restored = DivineVideoClip.fromJson(json, '/videos');
      expect(restored.derivedFrom, const [
        unsignedRecording,
        C2paEditSource(path: '/videos/beach.jpg', kind: C2paSourceKind.image),
      ]);
      expect(restored.recordingSha256, 'abc123');
    });

    test('round-trips the tappable stickers of a final render', () {
      const region = model.VideoStickerRegion(
        kind: model.VideoStickerKind.link,
        target: 'https://divine.video/',
        centerX: 0.5,
        centerY: 0.25,
        width: 0.4,
        height: 0.05,
        end: Duration(seconds: 2),
      );
      final rendered = clip(
        '/videos/clip.mp4',
      ).copyWith(stickerRegions: const [region]);

      final restored = DivineVideoClip.fromJson(rendered.toJson(), '/videos');

      expect(restored.stickerRegions, equals([region]));
      expect(
        clip('/videos/clip.mp4').toJson(),
        isNot(contains('stickerRegions')),
      );
    });

    test('signs an unedited clip against its own file', () {
      expect(clip('/videos/clip.mp4').signingSources, const [
        C2paEditSource(path: '/videos/clip.mp4'),
      ]);
    });

    test('passes its recording hash on to clips edited from it', () {
      final unsigned = clip(
        '/videos/recording.mp4',
      ).copyWith(recordingSha256: 'abc123');

      expect(unsigned.signingSources, const [
        C2paEditSource(
          path: '/videos/recording.mp4',
          recordingSha256: 'abc123',
        ),
      ]);
    });

    test('signs an editor intermediate against what it was made from', () {
      final reversed = clip(
        '/videos/reversed.mp4',
      ).copyWith(derivedFrom: const [recording]);

      expect(reversed.signingSources, const [recording]);
    });

    test('names no sources for stills that were never rendered', () {
      expect(stopMotionClip(['/stills/a.jpg']).signingSources, isNull);
    });

    test('adds the backdrop when a key is baked in', () {
      expect(clip('/videos/recording.mp4').sourcesWithChromaKey(beachKey), [
        recording,
        backdrop,
      ]);
    });

    test('replaces the backdrop of the key it re-keys', () {
      final keyed = clip('/videos/keyed.mp4').copyWith(
        chromaKey: beachKey,
        chromaKeySourcePath: '/videos/recording.mp4',
        derivedFrom: const [recording, backdrop],
      );
      const transparent = ClipChromaKey(key: editor.ChromaKey.greenScreen());

      expect(keyed.unkeyedSources, const [recording]);
      expect(keyed.sourcesWithChromaKey(transparent), const [recording]);
    });

    test('keeps footage that is also its own backdrop', () {
      const ownBackdrop = ClipChromaKey(
        key: editor.ChromaKey.greenScreen(),
        backgroundVideoPath: '/videos/recording.mp4',
      );
      final keyed = clip('/videos/keyed.mp4').copyWith(
        chromaKey: ownBackdrop,
        chromaKeySourcePath: '/videos/recording.mp4',
        derivedFrom: const [recording, recording],
      );

      expect(keyed.unkeyedSources, const [recording]);
    });

    test('falls back to the pre-key file for a key baked before sources', () {
      final legacy = clip('/videos/keyed.mp4').copyWith(
        chromaKey: beachKey,
        chromaKeySourcePath: '/videos/recording.mp4',
      );

      expect(legacy.unkeyedSources, const [recording]);
    });

    test('can be cleared', () {
      final edited = clip('/videos/clip.mp4').copyWith(
        derivedFrom: const [recording],
        recordingSha256: 'abc123',
      );

      final cleared = edited.copyWith(
        clearDerivedFrom: true,
        clearRecordingSha256: true,
      );

      expect(cleared.derivedFrom, isNull);
      expect(cleared.recordingSha256, isNull);
    });
  });

  group('DivineVideoClip ratio fallbacks', () {
    test('degenerate measured ratios fall back', () {
      expect(ratioClip(0).videoAspectRatio, 9 / 16);
      expect(ratioClip(double.nan).videoAspectRatio, 9 / 16);
      expect(ratioClip(double.infinity).videoAspectRatio, 9 / 16);
      expect(ratioClip(-1.5).videoAspectRatio, 9 / 16);
      expect(ratioClip(1.0).videoAspectRatio, 1.0);
    });

    test('a degenerate persisted original ratio falls back too', () {
      expect(ratioClip(null, orig: 0).originalAspectRatio, 9 / 16);
      expect(ratioClip(null, orig: double.nan).originalAspectRatio, 9 / 16);
      expect(ratioClip(null, orig: 3 / 4).originalAspectRatio, 3 / 4);
    });
  });

  group('DivineVideoClip.importedSource', () {
    const viewer = 'viewer-pubkey';
    const vineAuthor = 'vine-author-pubkey';

    DivineVideoClip creditedClip({
      required String id,
      bool importedSource = false,
      String? author = vineAuthor,
    }) => DivineVideoClip(
      id: id,
      video: editor.EditorVideo.file(File('/tmp/$id.mp4')),
      duration: const Duration(seconds: 6),
      recordedAt: DateTime(2024),
      targetAspectRatio: model.AspectRatio.square,
      originalAspectRatio: 1,
      importedSource: importedSource,
      sourceCredits: [
        if (author != null)
          model.ClipSourceCredit(authorPubkey: author, eventId: 'vine-event'),
      ],
    );

    test('defaults to false', () {
      expect(creditedClip(id: 'clip_1').importedSource, isFalse);
    });

    test('survives a JSON round trip', () {
      final imported = creditedClip(
        id: 'classic_vine_abc_1',
        importedSource: true,
      );

      final json = imported.toJson();
      final restored = DivineVideoClip.fromJson(json, '/tmp');

      expect(json['importedSource'], isTrue);
      expect(restored.importedSource, isTrue);
      expect(restored.importChecked, isFalse);
      expect(
        DivineVideoClip.fromJson(
          restored.copyWith(importChecked: true).toJson(),
          '/tmp',
        ).importChecked,
        isTrue,
      );
    });

    test('reads false from stored JSON written before the field existed', () {
      final json = creditedClip(id: 'video_abc_1').toJson()
        ..remove('importedSource');

      expect(
        DivineVideoClip.fromJson(json, '/tmp').importedSource,
        isFalse,
      );
    });

    test('is kept by copyWith and can be set by it', () {
      final imported = creditedClip(id: 'video_abc_1', importedSource: true);

      expect(imported.copyWith(volume: 0.5).importedSource, isTrue);
      expect(
        creditedClip(id: 'x').copyWith(importedSource: true).importedSource,
        isTrue,
      );
    });

    group('isFromOthers', () {
      test('is true for a Vine imported from someone else', () {
        final clip = creditedClip(
          id: 'classic_vine_abc_1',
          importedSource: true,
        );

        expect(clip.isFromOthers(viewer), isTrue);
      });

      test('is false for an import credited to the viewer', () {
        final clip = creditedClip(
          id: 'video_abc_1',
          importedSource: true,
          author: viewer,
        );

        expect(clip.isFromOthers(viewer), isFalse);
      });

      test('is false for an import crediting the viewer in another case', () {
        const viewerHex =
            'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
        final clip = creditedClip(
          id: 'video_abc_1',
          importedSource: true,
          author: viewerHex.toUpperCase(),
        );

        expect(clip.sourceAuthorPubkey, isNot(viewerHex));
        expect(clip.isFromOthers(viewerHex), isFalse);
      });

      test('is false for an import that credits nobody', () {
        final clip = creditedClip(
          id: 'dm_clip_abc',
          importedSource: true,
          author: null,
        );

        expect(clip.isFromOthers(viewer), isFalse);
      });

      test('is false for a split-screen render carrying a credit', () {
        final clip = creditedClip(id: 'split_layout_1700000000000');

        expect(clip.isFromOthers(viewer), isFalse);
      });

      test(
        'is false for a derived clip even when it claims to be imported',
        () {
          for (final id in [
            'merged_1',
            'clip_library_1',
            'split_layout_1',
            'clip_1_0',
          ]) {
            final clip = creditedClip(id: id, importedSource: true);

            expect(clip.isFromOthers(viewer), isFalse, reason: id);
          }
        },
      );

      test("is false for the viewer's own recording", () {
        final clip = creditedClip(id: 'clip_1_0', author: null);

        expect(clip.isFromOthers(viewer), isFalse);
      });

      group('for clips stored before importedSource existed', () {
        DivineVideoClip legacy(String id, {String? author = vineAuthor}) {
          final json = creditedClip(id: id, author: author).toJson()
            ..remove('importedSource');
          return DivineVideoClip.fromJson(json, '/tmp');
        }

        test('treats an import id crediting someone else as from others', () {
          expect(legacy('video_abc_1').isFromOthers(viewer), isTrue);
          expect(legacy('classic_vine_abc_1').isFromOthers(viewer), isTrue);
          expect(legacy('dm_clip_abc').isFromOthers(viewer), isTrue);
        });

        test('treats an import id crediting the viewer as own', () {
          expect(
            legacy('video_abc_1', author: viewer).isFromOthers(viewer),
            isFalse,
          );
        });

        test('treats an import id with no credit as own', () {
          expect(
            legacy('dm_clip_abc', author: null).isFromOthers(viewer),
            isFalse,
          );
        });

        test('treats a derived id carrying a credit as own', () {
          expect(legacy('merged_1').isFromOthers(viewer), isFalse);
          expect(legacy('split_layout_1').isFromOthers(viewer), isFalse);
        });

        test('counts an import id as imported', () {
          expect(legacy('classic_vine_abc_1').isImportedClip, isTrue);
          expect(legacy('merged_1').isImportedClip, isFalse);
        });
      });
    });
  });

  group('DivineVideoClip.flashCheck', () {
    const flagged = ClipFlashCheck(kind: FlashKind.general);

    test('survives a JSON round trip', () {
      final measured = clip('/videos/render.mp4').copyWith(flashCheck: flagged);
      final stored = jsonDecode(jsonEncode(measured.toJson()));

      expect(
        DivineVideoClip.fromJson(
          stored as Map<String, dynamic>,
          '/videos',
        ).flashCheck,
        flagged,
      );
    });

    test('is left out of the JSON of an unmeasured clip', () {
      expect(
        clip('/videos/render.mp4').toJson(),
        isNot(contains('flashCheck')),
      );
    });

    test('stays with the render when its cover changes', () {
      final measured = clip('/videos/render.mp4').copyWith(flashCheck: flagged);

      expect(
        measured.copyWith(thumbnailPath: '/videos/cover.jpg').flashCheck,
        flagged,
      );
    });

    test('is dropped with a new video, which has not been measured', () {
      final measured = clip('/videos/render.mp4').copyWith(flashCheck: flagged);

      final replaced = measured.copyWith(
        video: editor.EditorVideo.file(File('/videos/other.mp4')),
      );

      expect(replaced.flashCheck, isNull);
    });

    test('is dropped by clearFlashCheck', () {
      final measured = clip('/videos/render.mp4').copyWith(flashCheck: flagged);

      expect(measured.copyWith(clearFlashCheck: true).flashCheck, isNull);
    });
  });

  group('DivineVideoClip.bakedRemoteEffects', () {
    test('survive a JSON round trip', () {
      final rendered = clip(
        '/videos/saved.mp4',
      ).copyWith(bakedRemoteEffects: {'divine.remoteLook.sunset'});
      final stored = jsonDecode(jsonEncode(rendered.toJson()));

      expect(
        DivineVideoClip.fromJson(
          stored as Map<String, dynamic>,
          '/videos',
        ).copyWith(thumbnailPath: '/videos/cover.jpg').bakedRemoteEffects,
        {'divine.remoteLook.sunset'},
      );
    });

    test('are left out of the JSON of a clip without them', () {
      final json = clip('/videos/saved.mp4').toJson();

      expect(json, isNot(contains('bakedRemoteEffects')));
      expect(
        DivineVideoClip.fromJson(json, '/videos').bakedRemoteEffects,
        isEmpty,
      );
    });
  });

  group('DivineVideoClip.hasBakedFlashingEffects', () {
    test('survives a JSON round trip', () {
      final baked = clip(
        '/videos/saved.mp4',
      ).copyWith(hasBakedFlashingEffects: true);
      final stored = jsonDecode(jsonEncode(baked.toJson()));

      expect(
        DivineVideoClip.fromJson(
          stored as Map<String, dynamic>,
          '/videos',
        ).hasBakedFlashingEffects,
        isTrue,
      );
    });

    test('is left out of the JSON of a clip without them', () {
      final json = clip('/videos/saved.mp4').toJson();

      expect(json, isNot(contains('hasBakedFlashingEffects')));
      expect(
        DivineVideoClip.fromJson(json, '/videos').hasBakedFlashingEffects,
        isFalse,
      );
    });

    test('stays with a new video made from the same frames', () {
      final baked = clip(
        '/videos/saved.mp4',
      ).copyWith(hasBakedFlashingEffects: true);

      final reversed = baked.copyWith(
        video: editor.EditorVideo.file(File('/videos/reversed.mp4')),
      );

      expect(reversed.hasBakedFlashingEffects, isTrue);
    });

    test('stays with both parts of a split', () {
      final baked = clip(
        '/videos/saved.mp4',
      ).copyWith(hasBakedFlashingEffects: true);

      expect(baked.copyWith(id: 'split-b').hasBakedFlashingEffects, isTrue);
    });
  });
}
