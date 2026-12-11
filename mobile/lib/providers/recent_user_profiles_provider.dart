// ABOUTME: Keeps the profiles that rows drew last in memory, so a row that
// ABOUTME: comes back on screen draws them before the database answers.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart';
import 'package:openvine/providers/user_profile_providers.dart';

/// The profiles rows drew most recently, newest last.
///
/// [userProfileReactiveProvider] disposes when the last row watching it
/// leaves the screen, for example because a search filtered the row out. A
/// row that comes back reads the profile from the database again, which takes
/// a few frames; until then it drew the account's generated figure and a name
/// skeleton, even though it had shown the real profile a moment before.
///
/// Profiles are public, so this holds no account's state.
class RecentUserProfiles {
  /// Creates an empty memory that keeps at most [capacity] profiles.
  RecentUserProfiles({this.capacity = defaultCapacity});

  /// How many profiles are kept unless a capacity is given.
  static const defaultCapacity = 500;

  /// The most profiles kept; adding one more drops the oldest.
  final int capacity;

  // A map literal keeps insertion order, which is the age order here.
  final _profiles = <String, UserProfile>{};

  /// The profile last remembered for [pubkey], if it is still kept.
  UserProfile? profileOf(String pubkey) => _profiles[pubkey];

  /// Remembers [profile] as the newest one for [pubkey], or forgets [pubkey]
  /// when [profile] is null.
  void remember(String pubkey, UserProfile? profile) {
    _profiles.remove(pubkey);
    if (profile == null) return;
    _profiles[pubkey] = profile;
    if (_profiles.length > capacity) _profiles.remove(_profiles.keys.first);
  }
}

/// The app's [RecentUserProfiles].
final recentUserProfilesProvider = Provider<RecentUserProfiles>(
  (ref) => RecentUserProfiles(),
);

/// Reads a profile the way a row draws it.
extension RecentUserProfileWatch on WidgetRef {
  /// The profile [userProfileReactiveProvider] holds for [pubkey], or, while
  /// that provider is still reading it, the one this method returned last.
  UserProfile? watchUserProfileOrRecent(String pubkey) {
    final recent = read(recentUserProfilesProvider);
    final profile = watch(userProfileReactiveProvider(pubkey));
    if (!profile.hasValue) return recent.profileOf(pubkey);
    recent.remember(pubkey, profile.value);
    return profile.value;
  }
}
