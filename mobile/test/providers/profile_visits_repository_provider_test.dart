import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/profile_visits_repository_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';

import '../helpers/test_pubkeys.dart';

void main() {
  group('playback personalization', () {
    test(
      'only accesses history while the active viewer is confirmed',
      () async {
        final viewer = testPubkeyFromSeed(1);
        final author = testPubkeyFromSeed(2);
        final database = AppDatabase.test(NativeDatabase.memory());
        addTearDown(database.close);
        var confirmed = false;
        final container = ProviderContainer.test(
          overrides: [
            databaseProvider.overrideWithValue(database),
            nostrSessionProvider.overrideWithBuild(
              (ref, notifier) =>
                  NostrSessionReadiness.identityKnown(pubkey: viewer),
            ),
            confirmedNotProtectedMinorProvider.overrideWith((_) => confirmed),
          ],
        );
        final video = VideoEvent(
          id: '1' * 64,
          pubkey: author,
          createdAt: 1,
          timestamp: DateTime(2026),
          content: '',
        );
        final disabled = container.read(newProfileVideosRepositoryProvider);
        await disabled.recordPlayback(video);
        expect(disabled.accepts(author), isFalse);
        expect(
          await database.profileVisitsDao.playbacks(viewer, [author]),
          isEmpty,
        );

        confirmed = true;
        container.invalidate(confirmedNotProtectedMinorProvider);
        final enabled = container.read(newProfileVideosRepositoryProvider);
        await enabled.recordPlayback(video);
        expect(enabled.accepts(author), isTrue);
        expect(
          await database.profileVisitsDao.playbacks(viewer, [author]),
          hasLength(1),
        );

        confirmed = false;
        container.invalidate(confirmedNotProtectedMinorProvider);
        final closed = container.read(newProfileVideosRepositoryProvider);
        expect(enabled.accepts(author), isFalse);
        expect(await closed.watch(author).first, isEmpty);
        expect(
          await container.read(profileVisitsRepositoryProvider).playbacks([
            author,
          ]),
          isEmpty,
        );
      },
    );
  });
}
