// ABOUTME: Riverpod providers for route redirect guards
// ABOUTME: Checks following cache for redirect logic

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:unified_logger/unified_logger.dart';

/// Checks if the current user has any following in cache.
///
/// This provider can be used in redirect logic without
/// needing async operations.
final hasFollowingInCacheProvider = Provider<bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final currentUserPubkey = prefs.getString('current_user_pubkey_hex');

  Log.debug(
    'Current user pubkey from prefs: ${pubkeyForLogs(currentUserPubkey)}',
    name: 'RedirectGuards',
    category: LogCategory.ui,
  );

  if (currentUserPubkey == null || currentUserPubkey.isEmpty) {
    Log.debug(
      'No current user pubkey stored, treating as no following',
      name: 'RedirectGuards',
      category: LogCategory.ui,
    );
    return false;
  }

  final key = FollowingCacheRecord.storageKey(currentUserPubkey);
  final value = prefs.getString(key);

  if (value == null || value.isEmpty) {
    Log.debug(
      'No following list cache for current user',
      name: 'RedirectGuards',
      category: LogCategory.ui,
    );
    return false;
  }

  try {
    final record = FollowingCacheRecord.decode(value);
    Log.debug(
      'Current user following list has ${record.pubkeys.length} entries',
      name: 'RedirectGuards',
      category: LogCategory.ui,
    );
    return record.pubkeys.isNotEmpty;
  } catch (e) {
    Log.debug(
      'Current user following list has invalid JSON: $e',
      name: 'RedirectGuards',
      category: LogCategory.ui,
    );
    return false;
  }
});

/// Check if we should redirect to explore because user has no following list.
///
/// Returns the Popular Explore tab path or null if no redirect is needed.
/// This is a family provider that takes the current location as a parameter.
final ProviderFamily<String?, String> checkEmptyFollowingRedirectProvider =
    Provider.family<String?, String>((ref, location) {
      // Only redirect to explore when coming from WelcomeScreen if user follows
      // nobody. After that, let users navigate to home freely (they'll see a
      // message to follow people)
      if (!location.startsWith(RoutePaths.welcome)) return null;

      final hasFollowing = ref.watch(hasFollowingInCacheProvider);

      Log.debug(
        'Empty contacts check: hasFollowing=$hasFollowing, '
        'redirecting=${!hasFollowing}',
        name: 'AppRouter',
        category: LogCategory.ui,
      );

      if (!hasFollowing) {
        const target = RoutePaths.explorePopular;
        Log.debug(
          'Redirecting to $target because no following list found',
          name: 'AppRouter',
          category: LogCategory.ui,
        );
        return target;
      }

      return null;
    });
