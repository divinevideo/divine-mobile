// ABOUTME: Exercises native refresh against account credential mutations.
// ABOUTME: Preserves rotations across separate OAuth and store instances.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/services/auth/account_storage_exception.dart';
import 'package:openvine/services/auth/signer_secure_store.dart';

class _Storage extends Mock implements FlutterSecureStorage {}

const _owner =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _active =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _config = OAuthConfig(
  serverUrl: 'https://keycast.example.invalid',
  clientId: 'synthetic-client',
  redirectUri: 'test://callback',
);
KeycastSession _session(String refresh) => KeycastSession(
  bunkerUrl: 'https://keycast.example.invalid',
  accessToken: 'synthetic-access',
  userPubkey: _owner,
  refreshToken: refresh,
  authorizationHandle: 'synthetic-handle',
);
http.Response _rotation() => http.Response(
  jsonEncode({
    'bunker_url': 'https://keycast.example.invalid',
    'access_token': 'synthetic-new-access',
    'refresh_token': 'synthetic-new-refresh',
    'authorization_handle': 'synthetic-handle',
    'expires_in': 3600,
  }),
  200,
);

class _Harness {
  _Harness() {
    final old = _session('synthetic-old-refresh');
    values.addAll({
      'keycast_session': jsonEncode(old.toJson()),
      'keycast_refresh_token': old.refreshToken!,
      'keycast_auth_handle': old.authorizationHandle!,
      'keycast_session_$_owner': jsonEncode(old.toJson()),
    });
    when(() => storage.read(key: any(named: 'key')))
        .thenAnswer((call) async => values[call.namedArguments[#key]]);
    when(
      () => storage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((call) async {
      final key = call.namedArguments[#key] as String;
      if (!dropArchiveWrite || key != 'keycast_session_$_owner') {
        values[key] = call.namedArguments[#value] as String;
      }
      await onWrite?.call(key);
    });
    when(() => storage.delete(key: any(named: 'key'))).thenAnswer((call) async {
      final key = call.namedArguments[#key] as String;
      if (failRefreshDelete && key == 'keycast_refresh_token') {
        failRefreshDelete = false;
        throw StateError('synthetic native delete failure');
      }
      values.remove(key);
    });
  }
  final storage = _Storage();
  final values = <String, String>{};
  Future<void> Function(String key)? onWrite;
  bool dropArchiveWrite = false;
  bool failRefreshDelete = false;
  SignerSecureStore get store => SignerSecureStore(storage);
  KeycastOAuth oauth(Future<http.Response> Function(http.Request) send) =>
      KeycastOAuth(
        config: _config,
        storage: SecureKeycastStorage(storage),
        httpClient: MockClient(send),
      );
  Future<void> move({void Function()? ensureCurrent}) =>
      store.returnForeignLogins(
        activeOwner: _active,
        ensureCurrent: ensureCurrent,
      );
  String? get archivedRefresh =>
      jsonDecode(values['keycast_session_$_owner']!)['refresh_token']
          as String?;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('native credential coordination', () {
    test(
      'recovery preserves a rotation completing during its archive write',
      () async {
        final h = _Harness();
        final response = Completer<http.Response>();
        final requested = Completer<void>();
        final refresh = h
            .oauth((_) {
              requested.complete();
              return response.future;
            })
            .refreshSession(userPubkey: _owner);
        await requested.future;
        h.onWrite = (key) async {
          if (key == 'keycast_session_$_owner' && !response.isCompleted) {
            // The regression reaches this write before refresh settles. Complete the
            // real refresh save before recovery continues with its captured snapshot.
            response.complete(_rotation());
            expect((await refresh)!.refreshToken, 'synthetic-new-refresh');
          }
        };
        final moved = h.move();
        // Let the unfenced callback run. Coordinated recovery waits instead, so
        // release its pending response from this independent event turn.
        await Future<void>(() {});
        if (!response.isCompleted) response.complete(_rotation());
        await refresh;
        await moved;
        expect(h.archivedRefresh, 'synthetic-new-refresh');
        expect(h.values['keycast_session'], isNull);
        expect(h.values['keycast_refresh_token'], isNull);
      },
    );
    test(
      'a second OAuth client cannot refresh slots recovery is removing',
      () async {
        final h = _Harness();
        final archiving = Completer<void>();
        final release = Completer<void>();
        h.onWrite = (key) async {
          if (key == 'keycast_session_$_owner') {
            archiving.complete();
            await release.future;
          }
        };
        final moved = h.move();
        await archiving.future;
        var requests = 0;
        final refresh = h
            .oauth((_) async {
              requests++;
              return _rotation();
            })
            .refreshSession(userPubkey: _owner);
        await Future<void>(() {});
        expect(requests, 0);
        release.complete();
        await moved;
        expect(await refresh, isNull);
        expect(requests, 0);
        expect(h.archivedRefresh, 'synthetic-old-refresh');
      },
    );
    test(
      'switch archives pending rotation before restoring local slots',
      () async {
        final h = _Harness();
        final response = Completer<http.Response>();
        final requested = Completer<void>();
        final refresh = h
            .oauth((_) {
              requested.complete();
              return response.future;
            })
            .refreshSession(userPubkey: _owner);
        await requested.future;
        final archived = h.store.archive(
          _owner,
          AuthenticationSource.divineOAuth,
          throwOnFailure: true,
        );
        final restored = h.store.restoreActiveKeys(
          _active,
          AuthenticationSource.importedKeys,
        );
        response.complete(_rotation());
        await refresh;
        await archived;
        await restored;
        expect(h.archivedRefresh, 'synthetic-new-refresh');
        expect(h.values['keycast_session'], isNull);
      },
    );
    test(
      'native logout from another client waits for pending refresh',
      () async {
        final h = _Harness();
        final response = Completer<http.Response>();
        final requested = Completer<void>();
        final refresh = h
            .oauth((_) {
              requested.complete();
              return response.future;
            })
            .refreshSession(userPubkey: _owner);
        await requested.future;
        var finished = false;
        final logout = h.oauth((_) async => http.Response('', 204)).logout();
        unawaited(logout.then((_) => finished = true));
        await Future<void>(() {});
        expect(finished, isFalse);
        response.complete(_rotation());
        expect(await refresh, isNotNull);
        await logout;
        expect(h.values['keycast_session'], isNull);
        expect(h.values['keycast_refresh_token'], isNull);
        expect(h.values['keycast_auth_handle'], isNull);
      },
    );
    test('failed refresh releases recovery without discarding input', () async {
      final h = _Harness();
      final refresh = h
          .oauth((_) async {
            throw TimeoutException('synthetic request timeout');
          })
          .refreshSession(userPubkey: _owner);
      final moved = h.move();
      await expectLater(refresh, throwsA(isA<OAuthNetworkException>()));
      await moved;
      expect(h.archivedRefresh, 'synthetic-old-refresh');
    });
    test(
      'archive readback failure retains globals and releases transaction',
      () async {
        final h = _Harness()..dropArchiveWrite = true;
        h.values.remove('keycast_session_$_owner');
        final before = Map<String, String>.of(h.values);
        await expectLater(h.move(), throwsA(isA<AccountStorageException>()));
        expect(h.values, before);
        expect(await h.oauth((_) async => _rotation()).getSession(), isNotNull);
      },
    );
    test('partial deletion retains owner evidence and retries', () async {
      final h = _Harness()..failRefreshDelete = true;
      await expectLater(h.move(), throwsStateError);
      expect(h.values['keycast_session'], isNotNull);
      expect(h.values['keycast_session_$_owner'], h.values['keycast_session']);
      await h.move();
      expect(h.values['keycast_session'], isNull);
    });
    test(
      'retired recovery waiting for refresh leaves new session intact',
      () async {
        final h = _Harness();
        final requested = Completer<void>();
        final response = Completer<http.Response>();
        final refresh = h
            .oauth((_) {
              requested.complete();
              return response.future;
            })
            .refreshSession(userPubkey: _owner);
        await requested.future;
        var current = true;
        final moved = h.move(
          ensureCurrent: () {
            if (!current) throw StateError('synthetic retired activation');
          },
        );
        final failure = expectLater(moved, throwsStateError);
        current = false;
        response.complete(_rotation());
        await refresh;
        await failure;
        expect(h.values['keycast_refresh_token'], 'synthetic-new-refresh');
        expect(h.archivedRefresh, 'synthetic-old-refresh');
      },
    );
    test('switch admission drains rotation and prevents a refresh in the archive/restore gap', () async {
      final h = _Harness();
      final response = Completer<http.Response>();
      final requested = Completer<void>();
      final refresh = h
          .oauth((_) {
            requested.complete();
            return response.future;
          })
          .refreshSession(userPubkey: _owner);
      await requested.future;
      var paused = false;
      final pendingPause = SecureKeycastStorage.pauseRefreshFor(_owner);
      unawaited(pendingPause.then((_) => paused = true));
      await Future<void>(() {});
      expect(paused, isFalse);
      response.complete(_rotation());
      await refresh;
      final pause = await pendingPause;
      try {
        await h.store.archive(
          _owner,
          AuthenticationSource.divineOAuth,
          throwOnFailure: true,
        );
        var lateRequests = 0;
        final late = h
            .oauth((_) async {
              lateRequests++;
              return _rotation();
            })
            .refreshSession(userPubkey: _owner);
        await Future<void>(() {});
        expect(lateRequests, 0);
        await h.store.restoreActiveKeys(
          _active,
          AuthenticationSource.importedKeys,
        );
        await pause.resume();
        expect(await late, isNull);
        expect(lateRequests, 0);
        expect(h.archivedRefresh, 'synthetic-new-refresh');
        expect(h.values['keycast_session'], isNull);
      } finally {
        await pause.resume();
      }
    });

    test(
      'concurrent pause leases resume only after every owner releases',
      () async {
        final h = _Harness();
        final first = await SecureKeycastStorage.pauseRefreshFor(_owner);
        final second = await SecureKeycastStorage.pauseRefreshFor(_owner);
        var requests = 0;
        final refresh = h
            .oauth((_) async {
              requests++;
              return _rotation();
            })
            .refreshSession(userPubkey: _owner);
        try {
          await first.resume();
          await first.resume();
          await Future<void>(() {});
          expect(requests, 0);
          await second.resume();
          expect(await refresh, isNotNull);
          expect(requests, 1);
        } finally {
          await first.resume();
          await second.resume();
        }
      },
    );

    test(
      'incoming OAuth owner can progress while outgoing owner is paused',
      () async {
        final h = _Harness();
        final pause = await SecureKeycastStorage.pauseRefreshFor(_owner);
        var outgoingRequests = 0;
        final outgoing = h
            .oauth((_) async {
              outgoingRequests++;
              return _rotation();
            })
            .refreshSession(userPubkey: _owner);
        try {
          await h.store.saveKeycastSession(
            _session('synthetic-target-refresh').copyWith(userPubkey: _active),
            ensureCurrent: () {},
          );
          var incomingRequests = 0;
          final incoming = await h
              .oauth((request) async {
                incomingRequests++;
                expect(
                  jsonDecode(request.body)['refresh_token'],
                  'synthetic-target-refresh',
                );
                return _rotation();
              })
              .refreshSession(userPubkey: _active);
          expect(incoming!.userPubkey, _active);
          expect(incomingRequests, 1);
          await pause.resume();
          expect(await outgoing, isNull);
          expect(outgoingRequests, 0);
          expect(h.values['keycast_refresh_token'], 'synthetic-new-refresh');
        } finally {
          await pause.resume();
        }
      },
    );

    test('nested paused refresh fails temporarily instead of waiting on its own lease', () async {
      final h = _Harness();
      final pause = await SecureKeycastStorage.pauseRefreshFor(_owner);
      try {
        await expectLater(
          h.store.runCredentialTransaction(
            () => h
                .oauth((_) async => _rotation())
                .refreshSession(userPubkey: _owner),
          ),
          throwsA(isA<OAuthNetworkException>()),
        );
      } finally {
        await pause.resume();
      }
      expect(
        await h
            .oauth((_) async => _rotation())
            .refreshSession(userPubkey: _owner),
        isNotNull,
      );
    });

    test(
      'bound owner or token mismatch refuses before spending at server',
      () async {
        final h = _Harness();
        var requests = 0;
        final oauth = h.oauth((_) async {
          requests++;
          return _rotation();
        });
        expect(await oauth.refreshSession(userPubkey: _active), isNull);
        h.values['keycast_refresh_token'] = 'synthetic-unattributed-token';
        expect(await oauth.refreshSession(userPubkey: _owner), isNull);
        expect(requests, 0);
        expect(
          h.values['keycast_refresh_token'],
          'synthetic-unattributed-token',
        );
      },
    );
  });
}
