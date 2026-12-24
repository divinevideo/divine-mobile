// ABOUTME: Derives the id of a video feed's relay subscription.
// ABOUTME: Equal parameters give equal ids, so a repeated request is recognised.

import 'package:openvine/services/video_event_service.dart';

/// Returns the same id for the same subscription parameters, in any order.
String videoEventSubscriptionId({
  required SubscriptionType subscriptionType,
  List<String>? authors,
  List<String>? hashtags,
  int? until,
  int? limit,
  bool includeReposts = false,
}) {
  // Create a unique string representation of the subscription parameters
  final parts = <String>['type:${subscriptionType.name}'];

  // Add sorted authors to ensure consistent ordering
  if (authors != null && authors.isNotEmpty) {
    final sortedAuthors = List<String>.from(authors)..sort();
    parts.add('authors:${sortedAuthors.join(",")}');
  }

  // Add sorted hashtags to ensure consistent ordering
  if (hashtags != null && hashtags.isNotEmpty) {
    final sortedHashtags = List<String>.from(hashtags)..sort();
    parts.add('hashtags:${sortedHashtags.join(",")}');
  }

  // Add other parameters
  if (until != null) parts.add('until:$until');
  if (limit != null) parts.add('limit:$limit');
  parts.add('reposts:$includeReposts');

  // Create a hash of the combined parameters
  final paramString = parts.join('|');
  var hash = 0;
  for (var i = 0; i < paramString.length; i++) {
    hash = ((hash << 5) - hash) + paramString.codeUnitAt(i);
    hash = hash & 0xFFFFFFFF; // Keep it 32-bit
  }

  // Return subscription ID with type prefix for readability
  final hashStr = hash.abs().toString();
  return '${subscriptionType.name}_$hashStr';
}
