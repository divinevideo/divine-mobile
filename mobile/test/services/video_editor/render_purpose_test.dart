// ABOUTME: Proves that a running render's marker names the feature it runs for,
// ABOUTME: through the shared helpers that several features call

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/video_editor/interrupted_render_monitor.dart';
import 'package:openvine/services/video_editor/render_cancellation_registry.dart';
import 'package:openvine/services/video_editor/render_purpose.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

class _FakePathProviderPlatform extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  _FakePathProviderPlatform(this.root);

  final String root;

  @override
  Future<String?> getTemporaryPath() async => root;

  @override
  Future<String?> getApplicationCachePath() async => root;

  @override
  Future<String?> getApplicationDocumentsPath() async => root;
}

/// Reads the marker of each render while the native side would be running it.
class _MarkerReadingProVideoEditor extends ProVideoEditor {
  _MarkerReadingProVideoEditor(this.markers);

  final Directory markers;
  final purposes = <Object?>[];

  @override
  Stream<dynamic> initializeStream() => const Stream.empty();

  @override
  Future<VideoMetadata> getMetadata(
    EditorVideo value, {
    bool checkStreamingOptimization = false,
    NativeLogLevel? nativeLogLevel,
  }) async => VideoMetadata(
    duration: const Duration(seconds: 3),
    extension: 'mp4',
    fileSize: 1024,
    // Already vertical, so an export renders the clip in one pass.
    resolution: const Size(1080, 1920),
    rotation: 0,
    bitrate: 1000,
  );

  @override
  Future<String> renderVideoToFile(
    String filePath,
    VideoRenderData value, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    final marker = jsonDecode(
      markers.listSync().whereType<File>().single.readAsStringSync(),
    ) as Map<String, Object?>;
    purposes.add((marker['details']! as Map<String, Object?>)['purpose']);
    File(filePath).createSync(recursive: true);
    return filePath;
  }

  @override
  Future<void> cancel(String taskId) async {}
}

void main() {
  group(RenderPurpose, () {
    late Directory tempDir;
    late Directory markers;
    late PathProviderPlatform originalPathProvider;
    late ProVideoEditor originalProVideoEditor;
    late _MarkerReadingProVideoEditor plugin;
    final originalMarkerDirectory = InterruptedRenderMonitor.markerDirectory;
    final originalFootprint = InterruptedRenderMonitor.readFootprintBytes;

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      tempDir = Directory.systemTemp.createTempSync('openvine_purpose_');
      markers = Directory('${tempDir.path}/markers')..createSync();
      originalPathProvider = PathProviderPlatform.instance;
      originalProVideoEditor = ProVideoEditor.instance;
      PathProviderPlatform.instance = _FakePathProviderPlatform(tempDir.path);
      plugin = _MarkerReadingProVideoEditor(markers);
      ProVideoEditor.instance = plugin;
      InterruptedRenderMonitor.resetForTesting();
      InterruptedRenderMonitor.markerDirectory = () async => markers;
      InterruptedRenderMonitor.readFootprintBytes = () async => null;
      await InterruptedRenderMonitor.initialize();
    });

    tearDown(() {
      InterruptedRenderMonitor.resetForTesting();
      InterruptedRenderMonitor.markerDirectory = originalMarkerDirectory;
      InterruptedRenderMonitor.readFootprintBytes = originalFootprint;
      PathProviderPlatform.instance = originalPathProvider;
      ProVideoEditor.instance = originalProVideoEditor;
      RenderCancellationRegistry.reset();
      VideoEditorRenderService.resetActiveNativeTaskIdsForTesting();
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    DivineVideoClip clip() => DivineVideoClip(
      id: 'clip-a',
      video: EditorVideo.file('${tempDir.path}/clip-a.mp4'),
      duration: const Duration(seconds: 3),
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
    );

    test('is the export unless the caller says otherwise', () async {
      await VideoEditorRenderService.renderVideo(
        clips: [clip()],
        aspectRatio: model.AspectRatio.vertical,
        taskId: 'export',
      );

      expect(plugin.purposes, equals(['export']));
    });

    test('is what the caller of the shared render names', () async {
      await VideoEditorRenderService.renderVideo(
        clips: [clip()],
        aspectRatio: model.AspectRatio.vertical,
        taskId: 'seam',
        purpose: .transitionPreview,
      );

      expect(plugin.purposes, equals(['transitionPreview']));
    });
  });
}
