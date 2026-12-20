// ABOUTME: Collects draft descriptions and visible overlay text for mention resolution.

import 'package:openvine/models/divine_video_draft.dart';

/// The draft description and text overlays in its current editor state.
String videoPublishMentionResolutionText(DivineVideoDraft draft) {
  return [
    draft.description,
    ..._extractVideoPublishTextOverlayStrings(draft.editorStateHistory),
  ].where((text) => text.trim().isNotEmpty).join('\n');
}

List<String> _extractVideoPublishTextOverlayStrings(
  Map<String, dynamic> editorStateHistory,
) {
  final overlays = <String>{};
  if (editorStateHistory.isEmpty) return const [];

  final references = _mapReferences(editorStateHistory['references']);
  final history = editorStateHistory['history'];
  if (history is! Iterable) return const [];

  final historyItems = history.toList();
  final position = editorStateHistory['position'];
  if (position == -1) return const [];

  final currentIndex =
      position is int && position >= 0 && position < historyItems.length
      ? position
      : historyItems.length - 1;
  if (currentIndex < 0) return const [];

  final currentHistoryItem = historyItems[currentIndex];
  if (currentHistoryItem is! Map) return const [];

  final layers = currentHistoryItem['layers'];
  if (layers is! Iterable) return const [];

  for (final rawLayer in layers) {
    if (rawLayer is! Map) continue;
    final layer = Map<String, dynamic>.from(rawLayer);
    final id = layer['id'];
    final mergedLayer = id is String
        ? <String, dynamic>{...?references[id], ...layer}
        : layer;

    final type = mergedLayer['type'];
    final text = mergedLayer['text'];
    if ((type == null || type == 'text') &&
        text is String &&
        text.trim().isNotEmpty) {
      overlays.add(text);
    }
  }

  return overlays.toList();
}

Map<String, Map<String, dynamic>> _mapReferences(Object? rawReferences) {
  if (rawReferences is! Map) return const {};

  final references = <String, Map<String, dynamic>>{};
  for (final entry in rawReferences.entries) {
    final key = entry.key;
    final value = entry.value;
    if (key is String && value is Map) {
      references[key] = Map<String, dynamic>.from(value);
    }
  }
  return references;
}
