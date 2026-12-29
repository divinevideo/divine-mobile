// ABOUTME: Names the relays whose missing answer holds a profile save back,
// ABOUTME: so a screen can say which relay it is and what to do about it.

import 'package:equatable/equatable.dart';

/// The relays that did not answer in full when the current profile was read.
///
/// One of them may hold a newer profile than the others, so nothing is
/// published until each answers or is removed from the user's list. Divine's
/// own relay can be one of them without being on that list.
class UnansweredProfileRelays extends Equatable {
  /// Creates a set of relays that did not answer.
  const UnansweredProfileRelays(this.urls, {this.includesDefaultRelay = false});

  /// Reconstructs the relays from their [toJson] map.
  factory UnansweredProfileRelays.fromJson(Map<String, dynamic> json) =>
      UnansweredProfileRelays(
        (json['urls'] as List<dynamic>).cast<String>(),
        includesDefaultRelay: json['includesDefaultRelay'] as bool? ?? false,
      );

  /// The addresses, without a login, query or fragment. The repository reports
  /// at least one.
  final List<String> urls;

  /// Whether Divine's own relay is one of them. The user is not asked to remove
  /// that one, so the message only suggests trying again.
  final bool includesDefaultRelay;

  /// Serializes the relays to a JSON-encodable map.
  Map<String, dynamic> toJson() => {
    'urls': urls,
    if (includesDefaultRelay) 'includesDefaultRelay': true,
  };

  @override
  List<Object?> get props => [urls, includesDefaultRelay];
}
