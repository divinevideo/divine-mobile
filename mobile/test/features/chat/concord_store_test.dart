import 'dart:async';

import 'package:concord_protocol/concord_protocol.dart';
import 'package:concord_repository/concord_repository.dart';
import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/features/chat/concord_store.dart';

import '../../helpers/test_pubkeys.dart';

final String _account = testPubkeyFromSeed(1);

void main() {
  group('legacy expiry on a Drift store', () {
    test('expiry owns the transaction before a late publish receipt', () async {
      final db = AppDatabase.test(NativeDatabase.memory());
      addTearDown(db.close);
      final store = _SlowDeleteStore(db);
      final relay = _PendingPublishRelay();
      final repository = ConcordRepository(
        relay: relay,
        store: store,
        cipher: _LegacyCipher(),
      );
      addTearDown(repository.close);
      final sending = repository.send(
        communityId: 'community',
        channelId: '12' * 32,
        author: _account,
        body: 'Synthetic message',
        createdAt: 1,
        expiresAt: 2,
      );
      await repository.changes.firstWhere(
        (_) => repository.pendingIds.isNotEmpty,
      );
      final id = repository.pendingIds.single;
      final purging = repository.purgeExpired(now: 3);
      await store.deleting.future;
      relay.publication.complete();
      await pumpEventQueue();
      store.finishDeleting.complete();
      await Future.wait<Object?>([purging, sending]);
      expect(await store.get('msg:$id'), isNull);
      expect(await store.get('sent:$id'), isNull);
      expect(repository.pendingIds, isEmpty);
    });
  });

  group('put / get / clearAccount', () {
    test('a failed batch cannot leave an orphaned ciphertext record', () async {
      final db = AppDatabase.test(NativeDatabase.memory());
      addTearDown(db.close);
      final store = DriftConcordStore(
        dao: db.concordStoreDao,
        account: 'a' * 64,
        scope: 'relay/general',
      );
      await store.put('existing', 'keep');
      await db.customStatement('''
        CREATE TRIGGER reject_batch_record BEFORE INSERT ON concord_store_entries
        WHEN NEW.key = 'reject'
        BEGIN SELECT RAISE(ABORT, 'batch test'); END;
      ''');
      await expectLater(
        store.writeBatch(
          {'first': 'ciphertext', 'reject': 'value'},
          remove: ['existing'],
        ),
        throwsA(isA<Exception>()),
      );
      expect(await store.get('first'), isNull);
      expect(await store.get('existing'), 'keep');
    });
    test(
      'store captures the account and room and survives adapter recreation',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        DriftConcordStore store(String account, String scope) =>
            DriftConcordStore(
              dao: db.concordStoreDao,
              account: account,
              scope: scope,
            );
        await store('a' * 64, 'relay/general').put('sealed', 'ciphertext');
        expect(
          await store('a' * 64, 'relay/general').get('sealed'),
          'ciphertext',
        );
        expect(await store('b' * 64, 'relay/general').get('sealed'), isNull);
        expect(
          await store('a' * 64, 'relay/introductions').get('sealed'),
          isNull,
        );
        await store('a' * 64, 'relay/general').remove('sealed');
        expect(await store('a' * 64, 'relay/general').get('sealed'), isNull);
        await store('b' * 64, 'relay/general').put('sealed', 'other');
        await store('a' * 64, 'relay/general').clearAccount();
        expect(await store('b' * 64, 'relay/general').get('sealed'), 'other');
      },
    );
  });
}

class _SlowDeleteStore extends DriftConcordStore {
  _SlowDeleteStore(AppDatabase db)
    : super(dao: db.concordStoreDao, account: _account, scope: 'test');
  final deleting = Completer<void>();
  final finishDeleting = Completer<void>();
  @override
  Future<void> remove(String key) async {
    if (key.startsWith('meta:')) {
      deleting.complete();
      await finishDeleting.future;
    }
    await super.remove(key);
  }
}

class _PendingPublishRelay implements RelayGateway {
  final publication = Completer<void>();
  @override
  Future<void> publish(Map<String, dynamic> event) => publication.future;
  @override
  Stream<Map<String, dynamic>> subscribe(Map<String, dynamic> filter) =>
      const Stream.empty();
}

class _LegacyCipher implements StreamCipher {
  @override
  String open(String ciphertext, String streamId) => ciphertext;
  @override
  String seal(String plaintext, String streamId) => plaintext;
}
