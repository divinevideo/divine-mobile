import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/providers/recent_user_profiles_provider.dart';

UserProfile _profile(String pubkey, String name) => UserProfile(
  pubkey: pubkey,
  name: name,
  rawData: const {},
  createdAt: DateTime(2026),
  eventId: 'f' * 64,
);

void main() {
  group(RecentUserProfiles, () {
    final first = 'a' * 64;
    final second = 'd' * 64;
    final third = 'e' * 64;

    group('remember', () {
      test('keeps the newest profile for a pubkey', () {
        final recent = RecentUserProfiles()
          ..remember(first, _profile(first, 'old'))
          ..remember(first, _profile(first, 'new'));

        expect(recent.profileOf(first)?.name, 'new');
      });

      test('forgets a pubkey whose profile is gone', () {
        final recent = RecentUserProfiles()
          ..remember(first, _profile(first, 'name'))
          ..remember(first, null);

        expect(recent.profileOf(first), isNull);
      });

      test('drops the oldest profile beyond its capacity', () {
        final recent = RecentUserProfiles(capacity: 2)
          ..remember(first, _profile(first, 'first'))
          ..remember(second, _profile(second, 'second'))
          // Remembering it again makes it the newest.
          ..remember(first, _profile(first, 'first'))
          ..remember(third, _profile(third, 'third'));

        expect(recent.profileOf(second), isNull);
        expect(recent.profileOf(first)?.name, 'first');
        expect(recent.profileOf(third)?.name, 'third');
      });
    });
  });
}
