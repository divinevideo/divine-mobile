import 'dart:async';
import 'dart:isolate';

import 'package:concord_protocol/concord_protocol.dart';
import 'package:concord_repository/concord_repository.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:openvine/features/chat/concord_session.dart';
import 'package:openvine/features/chat/room_catalog_provider.dart';
import 'package:unified_logger/unified_logger.dart';

class _Signer extends Fake implements NostrSigner {
  _Signer(this.failure);
  final String failure;
  @override
  Future<Event?> signEvent(Event event) async => throw StateError(failure);
}

class _Membership extends Fake implements ConcordCommunitySession {
  @override
  ConcordInviteBundle? bundle;
}

class _ObservedMembership extends Fake implements ConcordCommunitySession {
  @override
  bool ready = true;
  @override
  Object? failure;
  @override
  final control = ConcordControlState(communityId: '11' * 32, owner: '22' * 32)
    ..name = 'Observed community';
  @override
  ConcordInviteBundle? bundle;
  @override
  String? communityName = 'Observed community';
  final events = StreamController<void>();
  @override
  Stream<void> get changes => events.stream;
}

class _OpeningMembership extends _ObservedMembership {
  _OpeningMembership(this.opening);
  final Future<void> Function() opening;
  @override
  Future<void> start() => opening();
}

void main() {
  group('Concord relay configuration', () {
    test('configured missing relay fails closed', () {
      if (concordInviteUrl.isNotEmpty &&
          const String.fromEnvironment('CONCORD_RELAY_URL').isEmpty) {
        expect(() => concordRelayUrl, throwsStateError);
      }
    });
    test('configured relay contract uses the supplied relay', () {
      if (concordInviteUrl.isNotEmpty) {
        expect(
          concordRelayUrl,
          const String.fromEnvironment('CONCORD_RELAY_URL'),
        );
        expect(concordRelayUrl, isNotEmpty);
      }
    });
  });
  group('ConcordRoomCatalog', () {
    test('catalog does not retry a terminal relay failure', () {
      final retry =
          concordRoomCatalogProvider.retry ?? ProviderContainer.defaultRetry;
      expect(retry(0, const RelayConnectionException('offline')), isNull);
      expect(retry(0, const RelayRejectedException('closed')), isNull);
      final other = TimeoutException('history timeout');
      expect(retry(0, other), ProviderContainer.defaultRetry(0, other));
    });

    test('configured catalog failure never resolves to the POC catalog', () {
      final result = resolveConcordCatalog(
        AsyncError<ConcordRoomCatalog>(
          StateError('synthetic membership failure'),
          StackTrace.current,
        ),
      );
      if (concordInviteUrl.isNotEmpty) {
        expect(result, isNull);
      } else {
        expect(result!.isReal, isFalse);
      }
    });

    test(
      'catalog observation survives transient authority incompleteness',
      () async {
        final session = _ObservedMembership();
        final values = watchConcordCatalog(session)
            .take(3)
            .map((catalog) => catalog.ready)
            .toList();
        final result = expectLater(values, completion([true, false, true]));
        await pumpEventQueue();
        session.ready = false;
        session.events.add(null);
        await pumpEventQueue();
        session.ready = true;
        session.events.add(null);
        await result;
        await session.events.close();
      },
    );
    test('catalog shows the name the session resolved', () async {
      final owner = '11' * 32;
      final salt = '22' * 32;
      final session = _ObservedMembership()
        ..communityName = 'Invite name'
        ..bundle = ConcordInviteBundle.fromJson({
          'community_id': deriveCommunityId(owner, salt),
          'owner': owner,
          'owner_salt': salt,
          'community_root': '33' * 32,
          'root_epoch': 0,
        }, nowMs: 0);
      session.control!.name = null;
      final names = watchConcordCatalog(session)
          .take(2)
          .map((catalog) => catalog.communities.single.name)
          .toList();
      final result = expectLater(
        names,
        completion(['Invite name', 'Signed name']),
      );
      await pumpEventQueue();
      session.communityName = 'Signed name';
      session.events.add(null);
      await result;
      await session.events.close();
    });
    test('real channel persistence scope stays stable across root epochs', () {
      final owner = '11' * 32;
      final salt = '22' * 32;
      ConcordInviteBundle bundle(int epoch, String root) =>
          ConcordInviteBundle.fromJson({
            'community_id': deriveCommunityId(owner, salt),
            'owner': owner,
            'owner_salt': salt,
            'community_root': root,
            'root_epoch': epoch,
            'channels': <dynamic>[],
            'relays': <String>[],
          }, nowMs: 0);
      final membership = _Membership()..bundle = bundle(0, '33' * 32);
      final catalog = ConcordRoomCatalog.real(membership);
      final oldScope = catalog.scope;
      membership.bundle = bundle(1, '44' * 32);
      expect(catalog.scope, oldScope);
      expect(catalog.epoch, 1);
    });
  });
  group('openConcordCatalog', () {
    late LogCaptureService logCapture;

    setUp(() async {
      logCapture = LogCaptureService();
      await logCapture.clearAllLogs();
    });

    tearDown(() async {
      await logCapture.clearAllLogs();
    });

    Iterable<LogEntry> logged() => logCapture.getRecentLogs().where(
      (entry) => entry.name == 'ConcordCommunity',
    );

    Stream<ConcordRoomCatalog> refused(Object error, [StackTrace? trace]) =>
        openConcordCatalog(
          _OpeningMembership(() => Future.error(error, trace)),
        );

    test('shows the catalog once the session has started', () async {
      final session = _OpeningMembership(() async {});
      final catalog = await openConcordCatalog(session).first;
      expect(catalog.session, same(session));
      expect(logged(), isEmpty);
    });

    test('logs the reason the session or its relay gave', () async {
      for (final error in <Object>[
        StateError('synthetic reason'),
        TimeoutException('synthetic reason'),
        const RelayConnectionException('synthetic reason'),
        const RelayRejectedException('synthetic reason'),
      ]) {
        await logCapture.clearAllLogs();
        await expectLater(
          refused(error),
          emitsInOrder([emitsError(same(error)), emitsDone]),
        );
        expect(logged().single.level, LogLevel.warning, reason: '$error');
        expect(
          logged().single.message,
          'Rooms could not open: synthetic reason',
          reason: '$error',
        );
      }
    });

    test('keeps the decrypted invitation out of the log', () async {
      for (final (error, reason) in <(Object, String)>[
        // Browsers quote the text they could not parse in the message, and
        // start the stack trace with that message.
        (
          const FormatException(
            'JSON Parse error: Unexpected identifier "syntheticRoot"',
          ),
          'Community invitation or saved data is invalid',
        ),
        (ArgumentError.value('syntheticRoot'), 'ArgumentError'),
      ]) {
        await logCapture.clearAllLogs();
        await expectLater(
          refused(error, StackTrace.fromString('$error\n    at parse')),
          emitsError(same(error)),
        );
        expect(logged().single.message, 'Rooms could not open: $reason');
        expect(
          '${logged().single.toJson()}',
          isNot(contains('syntheticRoot')),
        );
      }
    });

    test('ends quietly when Rooms is left while it loads', () async {
      final opening = Completer<void>();
      final catalogs = openConcordCatalog(
        _OpeningMembership(() => opening.future),
      ).listen((_) {});
      await pumpEventQueue();
      final left = catalogs.cancel();
      opening.completeError(StateError('Relay subscription is cancelled'));
      // The provider never looks at this future, so an error in it would be
      // reported as uncaught.
      await expectLater(left, completes);
      expect(logged(), isEmpty);
    });
  });
  group('Concord relay resolution', () {
    test('configured invitation requires an explicit secure relay', () {
      expect(
        () => resolveConcordRelay(invite: 'configured', relay: ''),
        throwsStateError,
      );
      expect(
        () => resolveConcordRelay(
          invite: 'configured',
          relay: 'https://synthetic.divine.video',
        ),
        throwsStateError,
      );
      expect(
        resolveConcordRelay(
          invite: 'configured',
          relay: 'wss://synthetic.divine.video/relay',
        ),
        'wss://synthetic.divine.video/relay',
      );
      expect(
        resolveConcordRelay(invite: '', relay: ''),
        'wss://relay.staging.dvines.org',
      );
    });
  });
  group('buildConcordRepository', () {
    test('native room verification runs outside the UI isolate', () async {
      final repository = buildConcordRepository(
        pubkey: '01' * 32,
        signer: _Signer('unexpected signing'),
        store: InMemoryConcordStore('01' * 32),
      );
      addTearDown(repository.close);
      if (!kIsWeb) {
        final worker = await repository.sealedTransport!.runWork(
          () async => Isolate.current.controlPort,
        );
        expect(worker, isNot(Isolate.current.controlPort));
      }
      final key = pocStreamKeyFor('general');
      await expectLater(
        repository.openSealedIncoming(
          wrap: const {},
          expectedChannelId: pocChannelIdFor('general'),
          expectedEpoch: 0,
          streamSeedHex: key.seedHex,
          streamPubkey: key.pubkey,
        ),
        throwsFormatException,
      );
    });

    test(
      'shared room uses the current signer after same-account recovery',
      () async {
        final restored = _Signer('restored signer cannot sign');
        NostrSigner? active = restored;
        final repository = buildConcordRepository(
          pubkey: '01' * 32,
          signer: restored,
          signerForSend: () => active,
          store: InMemoryConcordStore('01' * 32),
        );
        addTearDown(repository.close);
        active = _Signer('replacement signer reached');
        final template = <String, dynamic>{
          'kind': 20013,
          'tags': <List<String>>[],
          'content': '',
          'created_at': 1,
        };
        await expectLater(
          repository.sealedTransport!.signer(template),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              'replacement signer reached',
            ),
          ),
        );
        active = null;
        await expectLater(
          repository.sealedTransport!.signer(template),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              'chat session is no longer active',
            ),
          ),
        );
      },
    );
  });
}
