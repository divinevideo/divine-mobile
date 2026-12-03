// ABOUTME: Exercises writable relay recovery during extended background.

import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';
import 'package:test/test.dart';

class _Relay extends Relay {
  _Relay(String address) : super(address, RelayStatus(address));

  @override
  Future<bool> doConnect() async {
    relayStatus.connected = ClientConnected.connected;
    (relayStatusCallback as void Function()?)?.call();
    return true;
  }

  @override
  Future<void> disconnect() async {
    relayStatus.connected = ClientConnected.disconnect;
    (relayStatusCallback as void Function()?)?.call();
  }

  @override
  Future<bool> send(
    List<dynamic> message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async => relayStatus.connected == ClientConnected.connected;
}

void main() {
  group('RelayManager extended background', () {
    test(
      'recovers a writable custom relay without a foreground transition',
      () async {
        const standard = 'wss://default.example.com';
        const custom = 'wss://custom.example.com';
        const readOnly = 'wss://read-only.example.com';
        final nostr = Nostr(
          LocalNostrSigner('01'.padLeft(64, '0')),
          [],
          _Relay.new,
        );
        addTearDown(nostr.close);
        final pool = nostr.relayPool;
        final manager = RelayManager(
          config: const RelayManagerConfig(defaultRelayUrl: standard),
          relayPool: pool,
          relayFactory: (url) =>
              _Relay(url)..relayStatus.writeAccess = url != readOnly,
        );
        addTearDown(manager.dispose);
        await manager.initialize();
        expect(await manager.addRelay(readOnly), isTrue);
        expect(await manager.addRelay(custom), isTrue);
        expect(
          await manager.removeRelay(standard, source: RelayRemoveSource.user),
          isTrue,
        );
        expect(manager.connectedRelays, [readOnly, custom]);
        await pool.getRelay(custom)!.disconnect();
        await pumpEventQueue();
        expect(manager.connectedRelays, [readOnly]);

        manager.suspendIdleRelayConnections();
        await manager.retryDisconnectedRelays();
        await pumpEventQueue();

        expect(manager.connectedRelays, [custom]);
        expect(manager.configuredRelays, [readOnly, custom]);
      },
    );
  });
}
