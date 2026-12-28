// ABOUTME: Keeps how the video editor was last used on this device: its view
// ABOUTME: and the tool last picked from its Add sheet.

import 'package:openvine/models/video_editor/video_editor_tool.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How the creator last used the video editor, for the next time it opens.
///
/// It describes how the person holding the phone edits, not the account they
/// post from, so its keys are declared in [deviceScopedPrefsKeys] and stay
/// across an account switch.
class EditorViewRepository {
  /// Creates a repository over [prefs].
  EditorViewRepository(SharedPreferences prefs) : _prefs = prefs;

  /// The name of the [VideoEditorTool].
  static const String lastToolKey = 'video_editor_last_tool';

  /// Whether the timeline was open.
  static const String timelineOpenKey = 'video_editor_timeline_open';

  /// Device-scoped, not account data. Declared beside the keys so the
  /// preference-key guard can classify them.
  static const List<String> deviceScopedPrefsKeys = [
    lastToolKey,
    timelineOpenKey,
  ];

  /// What stands in until a tool was picked: sound is laid out on the
  /// timeline, and nothing else over it leads there.
  static const VideoEditorTool defaultTool = VideoEditorTool.audio;

  final SharedPreferences _prefs;

  /// The tool picked last, or [defaultTool] before the first one and for a
  /// name this build does not know.
  VideoEditorTool get lastTool =>
      VideoEditorTool.values.asNameMap()[_prefs.getString(lastToolKey)] ??
      defaultTool;

  /// Remembers [tool] as the one picked last.
  Future<void> saveLastTool(VideoEditorTool tool) =>
      _prefs.setString(lastToolKey, tool.name);

  /// Whether the timeline was open when the editor was last used.
  bool get wasTimelineOpen => _prefs.getBool(timelineOpenKey) ?? false;

  /// Remembers whether the timeline is open.
  Future<void> saveTimelineOpen({required bool isOpen}) =>
      _prefs.setBool(timelineOpenKey, isOpen);
}
