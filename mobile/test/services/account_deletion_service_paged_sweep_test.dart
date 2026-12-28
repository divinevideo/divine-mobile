// ABOUTME: Runs AccountDeletionService on a real NostrClient, over in-memory
// ABOUTME: connections to relays that cap their reads.

import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart' hide Filter;
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/services/account_deletion_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/view_event_publisher.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

const _divineRelay = 'wss://relay.divine.video';
const _outsideRelay = 'wss://outside.example';
const _otherOutsideRelay = 'wss://other-outside.example';

/// The kind of the request to delete the whole account (NIP-62).
const _vanishKind = 62;

const _privateKey =
    '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
final String _author = getPublicKey(_privateKey);

/// [count] events of [kind] by the account being deleted, one a second from the
/// same start for every kind.
List<Event> _posts(int kind, int count) => [
  for (var i = 0; i < count; i++)
    Event(
      _author,
      kind,
      [
        if (EventKind.isParameterizedReplaceable(kind))
          ['d', '$i'.padLeft(36, '0')],
      ],
      'kind $kind, post $i',
      createdAt: 1700000000 + i,
    )..sig = _signature,
];

List<Event> _notes(int count) => _posts(EventKind.textNote, count);

List<Event> _messages(int count) => _posts(EventKind.directMessage, count);

List<Event> _videos(int count) => _posts(EventKind.videoVertical, count);

/// Stands in for a real signature, which [_TrustingVerifier] never checks.
const _signature = 'signed';

/// Takes every signature as valid. Checking hundreds of real ones takes
/// seconds, and no test here is about them.
class _TrustingVerifier implements EventVerifyWorker {
  @override
  Future<bool> verify(Map<String, dynamic> eventJson) async => true;

  @override
  void close() {}
}

/// The values of [event]'s [name] tags.
Set<String> _tagValues(Event event, String name) => {
  for (final tag in event.tags)
    if (tag.first == name) tag[1],
};

/// A relay server: what it holds and how it answers.
class _Server {
  _Server(this.url, {List<Event> posts = const []}) : posts = [...posts];

  final String url;

  /// What this relay still holds. A kind 5 removes the posts it names.
  final List<Event> posts;

  /// The contents of [posts], which name them in a failure.
  List<String> get left => [for (final post in posts) post.content];

  /// The most events one read gets. The relay says so nowhere.
  static const cap = 500;

  /// The largest event this relay takes, strfry's defaults.
  static const maxEventBytes = 65536;
  static const maxEventTags = 2000;

  /// Every event this relay took, in order.
  final List<Event> taken = [];

  /// The kind 5s among [taken].
  List<Event> get deletions => [
    for (final event in taken)
      if (event.kind == EventKind.eventDeletion) event,
  ];

  /// Whether this relay took the request to delete the account.
  bool get tookVanish => taken.any((event) => event.kind == _vanishKind);

  /// Whether this relay ends a read once it has sent what it holds.
  bool endsReads = true;

  /// Why this relay refuses every read, or null when it answers them.
  String? readRefusal;

  /// How long this relay takes to answer a read.
  Duration readsTake = Duration.zero;

  /// A kind this relay leaves out of a read without saying so, the way strfry
  /// keeps direct messages from everyone but the people in them. They still
  /// count toward [cap].
  int? hiddenKind;

  /// Whether a dial reaches this relay.
  bool reachable = true;

  /// Whether this relay closes the connection once it has answered a read.
  bool dropsAfterRead = false;

  /// Why this relay refuses every event, or null when it takes them.
  String? refusal;

  /// Why this relay refuses only the next event, or null when it takes it.
  String? nextRefusal;

  /// How long this relay limits the rate after it took an event, or null when
  /// it has no limit.
  Duration? restsAfterEvent;
  bool _resting = false;

  /// How long this relay takes to answer an event, or null for never.
  Duration? answersAfter = Duration.zero;

  /// Whether this relay refuses an event it already has, or takes it again.
  bool refusesRepeats = false;

  /// How long this relay takes to sign the account in, which it asks for before
  /// it takes an event, or null when it asks for nothing.
  Duration? signInTakes;

  List<Event> _read(Map<String, dynamic> filter) {
    final until = filter['until'] as int?;
    final matches =
        [
          for (final post in posts)
            if (until == null || post.createdAt <= until) post,
        ]..sort((a, b) {
          final byAge = b.createdAt.compareTo(a.createdAt);
          return byAge != 0 ? byAge : a.id.compareTo(b.id);
        });
    final limit = filter['limit'] as int? ?? cap;
    return [
      for (final post in matches.take(limit < cap ? limit : cap))
        if (post.kind != hiddenKind) post,
    ];
  }

  /// Takes [event], or returns why not.
  String? _write(Event event) {
    final bytes = utf8.encode(jsonEncode(event.toJson())).length;
    if (bytes > maxEventBytes) return 'invalid: event too large: $bytes';
    final tags = event.tags.length;
    if (tags > maxEventTags) return 'invalid: too many tags: $tags';
    if (nextRefusal case final reason?) {
      nextRefusal = null;
      return reason;
    }
    if (refusal != null) return refusal;
    if (_resting) return 'rate-limited: slow down';
    if (taken.any((other) => other.id == event.id)) {
      return refusesRepeats ? 'duplicate: already have this event' : null;
    }
    taken.add(event);
    if (restsAfterEvent case final rest?) {
      _resting = true;
      Timer(rest, () => _resting = false);
    }
    if (event.kind == EventKind.eventDeletion) {
      final named = _tagValues(event, 'e');
      posts.removeWhere((post) => named.contains(post.id));
    }
    return null;
  }
}

/// Connects the app to [_Server]s instead of the network.
class _Network implements WebSocketChannelFactory {
  _Network(List<_Server> servers)
    : _servers = {
        for (final server in servers) Uri.parse(server.url).host: server,
      };

  final Map<String, _Server> _servers;

  @override
  WebSocketChannel create(Uri uri) => _Socket(_servers[uri.host]!);
}

/// One connection to a [_Server]. An answer that comes after the app has closed
/// it is lost.
class _Socket extends Fake implements WebSocketChannel, WebSocketSink {
  _Socket(this._server);

  final _Server _server;
  final StreamController<String> _answers = StreamController();
  bool _signedIn = false;

  @override
  Future<void> get ready async {
    if (!_server.reachable) throw WebSocketChannelException('unreachable');
  }

  @override
  Stream<dynamic> get stream => _answers.stream;

  @override
  WebSocketSink get sink => this;

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  /// Takes a moment, as a closing handshake does. An event the app sends to
  /// this relay meanwhile goes over a second connection.
  @override
  Future<void> close([int? closeCode, String? closeReason]) {
    unawaited(_answers.close());
    final closed = Completer<void>();
    Timer(const Duration(milliseconds: 100), closed.complete);
    return closed.future;
  }

  @override
  void add(dynamic data) {
    final message = jsonDecode(data as String) as List<dynamic>;
    switch (message.first) {
      case 'REQ':
        final filter = message[2] as Map<String, dynamic>;
        Timer(_server.readsTake, () {
          _answerRead(message[1] as String, filter);
        });
      case 'AUTH':
        final signIn = Event.fromJson(message[1] as Map<String, dynamic>);
        Timer(_server.signInTakes!, () {
          _signedIn = true;
          _answer(['OK', signIn.id, true, '']);
        });
      case 'EVENT':
        final event = Event.fromJson(message[1] as Map<String, dynamic>);
        if (_server.signInTakes != null && !_signedIn) {
          _answer(['AUTH', 'challenge']);
          _answer(['OK', event.id, false, 'auth-required: sign in first']);
          return;
        }
        final delay = _server.answersAfter;
        if (delay == null) return;
        Timer(delay, () {
          final refusal = _server._write(event);
          _answer(['OK', event.id, refusal == null, refusal ?? '']);
        });
    }
  }

  void _answerRead(String subId, Map<String, dynamic> filter) {
    if (_server.readRefusal case final reason?) {
      return _answer(['CLOSED', subId, reason]);
    }
    for (final post in _server._read(filter)) {
      _answer(['EVENT', subId, post.toJson()]);
    }
    if (_server.endsReads) _answer(['EOSE', subId]);
    if (_server.dropsAfterRead) {
      _server.reachable = false;
      unawaited(_answers.close());
    }
  }

  void _answer(List<dynamic> frame) {
    if (!_answers.isClosed) _answers.add(jsonEncode(frame));
  }
}

/// The signed-in account.
class _SignedInAuthService extends Mock implements AuthService {
  @override
  String? currentPublicKeyHex = _author;

  @override
  bool get isAuthenticated => true;

  @override
  Future<Event?> createAndSignEvent({
    required int kind,
    required String content,
    List<List<String>>? tags,
    int? createdAt,
    bool allowUserInteraction = true,
  }) async =>
      Event(_author, kind, tags ?? [], content, createdAt: createdAt)
        ..sig = _signature;
}

/// Signs in on [servers] and deletes the account, which must end [within] that
/// time. [beforeDeleting] runs between the two, and [saved] is this device's
/// store. Counted from the start of the deletion, another account signs in
/// after [accountChangesAfter], and the app reconnects to every relay after
/// [relaysReturnAfter].
DeleteAccountResult _deleteAccount(
  List<_Server> servers, {
  void Function()? beforeDeleting,
  AppDbClient? saved,
  Duration? accountChangesAfter,
  Duration? relaysReturnAfter,
  Duration within = const Duration(minutes: 10),
}) {
  DeleteAccountResult? result;
  void run(FakeAsync async) {
    final network = _Network(servers);
    final client = NostrClient(
      config: NostrClientConfig(
        signer: LocalNostrSigner(_privateKey),
        webSocketChannelFactory: network,
        eventVerifyWorkerSpawner: () async => _TrustingVerifier(),
      ),
      relayManagerConfig: RelayManagerConfig(
        defaultRelayUrl: _divineRelay,
        storage: InMemoryRelayStorage([
          for (final server in servers) server.url,
        ]),
        webSocketChannelFactory: network,
      ),
      dbClient: saved,
    );
    unawaited(client.initialize());
    async.flushMicrotasks();
    beforeDeleting?.call();

    final authService = _SignedInAuthService();
    if (accountChangesAfter != null) {
      Timer(accountChangesAfter, () {
        authService.currentPublicKeyHex = getPublicKey(generatePrivateKey());
      });
    }
    if (relaysReturnAfter != null) {
      Timer(relaysReturnAfter, () {
        for (final server in servers) {
          server.reachable = true;
        }
        unawaited(client.retryDisconnectedRelays());
      });
    }
    unawaited(
      AccountDeletionService(
        nostrService: client,
        authService: authService,
      ).deleteAccount(expectedPubkey: _author).then((value) => result = value),
    );
    async.elapse(within);

    unawaited(client.dispose());
    async.flushMicrotasks();
  }

  // Part of the client reads the real clock whatever the test does, so all of
  // it does here and only the waits are fake.
  fakeAsync((async) => withClock(const Clock(), () => run(async)));
  expect(result, isNotNull, reason: 'still deleting after $within');
  return result!;
}

/// This device's store, holding [events].
Future<AppDbClient> _storeOf(List<Event> events) async {
  final database = AppDatabase.test(NativeDatabase.memory());
  addTearDown(database.close);
  await database.nostrEventsDao.upsertEventsBatch(events);
  return AppDbClient(DbClient(generatedDatabase: database), database);
}

/// Whether the app tells the person some posts may be left, which it does when
/// either flag is set.
bool _saysPostsMayBeLeft(DeleteAccountResult result) =>
    result.contentQueryFailed || result.contentDeletionIncomplete;

void main() {
  group('AccountDeletionService.deleteAccount', () {
    test('deletes the posts older than the ones one read returns', () {
      final outside = _Server(_outsideRelay, posts: _notes(700));

      final result = _deleteAccount([_Server(_divineRelay), outside]);

      expect(result.success, isTrue);
      expect(outside.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('deletes more notes than one request has room for', () {
      final outside = _Server(_outsideRelay, posts: _notes(1000));

      final result = _deleteAccount([_Server(_divineRelay), outside]);

      expect(result.success, isTrue);
      expect(outside.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('names each video by id and address in the same request', () {
      final videos = _videos(400);
      final outside = _Server(_outsideRelay, posts: videos);

      final result = _deleteAccount([_Server(_divineRelay), outside]);

      expect(result.success, isTrue);
      expect(outside.left, isEmpty);
      expect(outside.deletions, hasLength(greaterThan(1)));
      for (final deletion in outside.deletions) {
        final ids = _tagValues(deletion, 'e');
        expect(_tagValues(deletion, 'a'), {
          for (final video in videos)
            if (ids.contains(video.id))
              '${video.kind}:$_author:${video.dTagValue}',
        });
      }
    });

    test('deletes saved messages a relay leaves out of its reads', () async {
      final messages = _messages(300);
      final outside = _Server(
        _outsideRelay,
        posts: [..._notes(300), ...messages],
      )..hiddenKind = EventKind.directMessage;

      final result = _deleteAccount([
        _Server(_divineRelay),
        outside,
      ], saved: await _storeOf(messages));

      expect(result.success, isTrue);
      expect(outside.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('says posts may be left when a relay refuses to delete messages no '
        'relay returned', () async {
      final messages = _messages(3);
      final refusing = _Server(_otherOutsideRelay, posts: messages)
        ..hiddenKind = EventKind.directMessage
        ..refusal = 'blocked: no deletions here';

      final result = _deleteAccount([
        _Server(_divineRelay),
        _Server(_outsideRelay),
        refusing,
      ], saved: await _storeOf(messages));

      expect(result.success, isTrue);
      expect(refusing.left, hasLength(3));
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('deletes what the relays return when the saved posts cannot be '
        'read', () async {
      final outside = _Server(_outsideRelay, posts: _notes(3));
      final damaged = await _storeOf(const []);
      await damaged.database.customStatement('DROP TABLE event');

      final result = _deleteAccount([
        _Server(_divineRelay),
        outside,
      ], saved: damaged);

      expect(result.success, isTrue);
      expect(outside.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('names the saved posts in the log when they cannot be read', () async {
      await LogCaptureService().clearAllLogs();
      final damaged = await _storeOf(const []);
      await damaged.database.customStatement('DROP TABLE event');

      _deleteAccount([
        _Server(_divineRelay),
        _Server(_outsideRelay),
      ], saved: damaged);

      expect(
        LogCaptureService()
            .getRecentLogs(minLevel: LogLevel.error)
            .map((entry) => entry.message),
        contains(
          allOf(contains('saved on this device'), contains('no such table')),
        ),
      );
    });

    test('sends no kind 5 to the Divine relay when the outside one drops '
        'out', () {
      final divine = _Server(_divineRelay, posts: _notes(3));
      final outside = _Server(_outsideRelay)..dropsAfterRead = true;

      final result = _deleteAccount([divine, outside]);

      expect(result.success, isTrue);
      expect(divine.deletions, isEmpty);
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('does not say posts may be left when no outside relay is set up', () {
      final divine = _Server(_divineRelay, posts: _notes(3))..endsReads = false;

      final result = _deleteAccount([divine]);

      expect(result.success, isTrue);
      expect(divine.deletions, isEmpty);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('says posts may be left when a relay never ends a read', () {
      final outside = _Server(_outsideRelay, posts: _notes(3))
        ..endsReads = false;

      final result = _deleteAccount([_Server(_divineRelay), outside]);

      expect(result.success, isTrue);
      expect(outside.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('deletes every post on a relay when another refuses to be read', () {
      final outside = _Server(_outsideRelay, posts: _notes(700));
      final refusing = _Server(_otherOutsideRelay)
        ..readRefusal = 'blocked: filters must specify at least one kind';

      final result = _deleteAccount([_Server(_divineRelay), outside, refusing]);

      expect(outside.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('does not say posts may be left when only the Divine relay refuses to '
        'be read', () {
      final divine = _Server(_divineRelay)..readRefusal = 'error: busy';
      final outside = _Server(_outsideRelay, posts: _notes(700));

      final result = _deleteAccount([divine, outside]);

      expect(outside.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('says posts may be left when a relay comes back while the last read '
        'of another runs', () {
      final slow = _Server(_outsideRelay, posts: _notes(3))
        ..readsTake = const Duration(seconds: 5);
      final returning = _Server(_otherOutsideRelay, posts: _videos(3))
        ..reachable = false;

      final result = _deleteAccount([
        _Server(_divineRelay),
        slow,
        returning,
      ], relaysReturnAfter: const Duration(seconds: 12));

      expect(returning.left, hasLength(3));
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('deletes the posts on an outside relay it has to reconnect to', () {
      final outside = _Server(_outsideRelay, posts: _notes(3))
        ..reachable = false;

      final result = _deleteAccount([
        _Server(_divineRelay),
        outside,
      ], beforeDeleting: () => outside.reachable = true);

      expect(result.success, isTrue);
      expect(outside.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('says posts may be left when one outside relay is offline', () {
      final outside = _Server(_outsideRelay, posts: _notes(3));
      final offline = _Server(_otherOutsideRelay)..reachable = false;

      final result = _deleteAccount([_Server(_divineRelay), outside, offline]);

      expect(result.success, isTrue);
      expect(outside.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('says posts may be left when one of two relays that have them '
        'refuses', () {
      final refusing = _Server(_outsideRelay, posts: _notes(3))
        ..refusal = 'blocked: no deletions here';
      final accepting = _Server(_otherOutsideRelay, posts: _notes(3));

      final result = _deleteAccount([
        _Server(_divineRelay),
        refusing,
        accepting,
      ]);

      expect(result.success, isTrue);
      expect(accepting.left, isEmpty);
      expect(refusing.left, hasLength(3));
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('says posts may be left when no relay accepts a request', () {
      final result = _deleteAccount([
        _Server(_divineRelay, posts: _notes(3)),
        _Server(_outsideRelay)..refusal = 'blocked: members only',
      ]);

      expect(result.success, isTrue);
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('says posts may be left when a relay that has them stays silent', () {
      final silent = _Server(_otherOutsideRelay, posts: _notes(3))
        ..answersAfter = null;

      final result = _deleteAccount([
        _Server(_divineRelay),
        _Server(_outsideRelay),
        silent,
      ]);

      expect(result.success, isTrue);
      expect(silent.left, hasLength(3));
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('waits for a relay that has the posts and accepts slowly', () {
      final slow = _Server(_otherOutsideRelay, posts: _notes(3))
        ..answersAfter = const Duration(seconds: 5);

      final result = _deleteAccount([
        _Server(_divineRelay),
        _Server(_outsideRelay),
        slow,
      ]);

      expect(result.success, isTrue);
      expect(slow.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('does not send the final request when the account changes while a '
        'slow relay accepts', () {
      final slow = _Server(_outsideRelay, posts: _notes(3))
        ..answersAfter = const Duration(seconds: 5);
      final quick = _Server(_otherOutsideRelay);

      final result = _deleteAccount([
        _Server(_divineRelay),
        slow,
        quick,
      ], accountChangesAfter: const Duration(seconds: 3));

      expect(
        result.failureReason,
        DeleteAccountFailureReason.accountChangedAfterDeletion,
      );
      expect(
        [for (final event in quick.taken) event.kind],
        [EventKind.eventDeletion],
      );
    });

    test('takes a refused repeat as proof that a slow relay accepted', () {
      final slow = _Server(_otherOutsideRelay, posts: _notes(3))
        ..answersAfter = const Duration(seconds: 5)
        ..refusesRepeats = true;

      final result = _deleteAccount([
        _Server(_divineRelay),
        _Server(_outsideRelay),
        slow,
      ]);

      expect(slow.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('sends a request again when the only relay it went to was rate '
        'limited', () {
      final outside = _Server(_outsideRelay)
        ..nextRefusal = 'rate-limited: slow down';

      final result = _deleteAccount([
        _Server(_divineRelay, posts: _notes(3)),
        outside,
      ]);

      expect(outside.deletions, hasLength(1));
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('sends a request again to a relay that has the posts and was rate '
        'limited while another accepted', () {
      final limited = _Server(_outsideRelay, posts: _notes(3))
        ..nextRefusal = 'rate-limited: slow down';

      final result = _deleteAccount([
        _Server(_divineRelay),
        limited,
        _Server(_otherOutsideRelay),
      ]);

      expect(limited.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('sends a request again to a relay that has the posts and was signing '
        'the account in while another refused', () {
      final signingIn = _Server(_outsideRelay, posts: _notes(3))
        ..signInTakes = const Duration(seconds: 3);

      final result = _deleteAccount([
        _Server(_divineRelay),
        signingIn,
        _Server(_otherOutsideRelay)..refusal = 'blocked: members only',
      ], within: const Duration(seconds: 30));

      expect(signingIn.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('waits once for a relay that limits every request', () {
      final limiting = _Server(
        _outsideRelay,
        posts: [..._notes(3), ..._messages(3), ..._videos(3)],
      )..refusal = 'rate-limited: slow down';

      final result = _deleteAccount([
        _Server(_divineRelay),
        limiting,
        _Server(_otherOutsideRelay),
      ], within: const Duration(minutes: 2));

      expect(result.success, isTrue);
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('waits at most twice for a relay that limits how fast it takes '
        'requests', () {
      final limiting = _Server(
        _outsideRelay,
        posts: [
          for (final kind in [
            EventKind.metadata,
            EventKind.textNote,
            EventKind.reaction,
            EventKind.comment,
            EventKind.videoVertical,
          ])
            ..._posts(kind, 3),
        ],
      )..restsAfterEvent = const Duration(minutes: 1);

      final result = _deleteAccount([
        _Server(_divineRelay),
        limiting,
        _Server(_otherOutsideRelay),
      ], within: const Duration(minutes: 3));

      expect(limiting.deletions, hasLength(3));
      expect(limiting.left, hasLength(6));
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('does not wait for a relay without the posts when the one that has '
        'them refuses', () {
      final refusing = _Server(_outsideRelay, posts: _notes(3))
        ..refusal = 'blocked: no deletions here';

      final result = _deleteAccount([
        _Server(_divineRelay),
        refusing,
        _Server(_otherOutsideRelay)..refusal = 'rate-limited: slow down',
      ], within: const Duration(seconds: 30));

      expect(refusing.left, hasLength(3));
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('waits for no relay that has none of the posts', () {
      final outside = _Server(_outsideRelay, posts: _notes(3));

      final result = _deleteAccount([
        _Server(_divineRelay, posts: _videos(3)),
        outside,
        _Server(_otherOutsideRelay)..answersAfter = null,
      ], within: const Duration(seconds: 10));

      expect(outside.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('sends no request again once the account has changed', () {
      final limited = _Server(_outsideRelay, posts: _notes(3))
        ..nextRefusal = 'rate-limited: slow down';

      final result = _deleteAccount([
        _Server(_divineRelay),
        limited,
      ], accountChangesAfter: const Duration(seconds: 30));

      expect(result.failureReason, DeleteAccountFailureReason.accountChanged);
      expect(limited.taken, isEmpty);
    });

    test('ignores a refusal from a relay that has none of the posts', () async {
      final notes = _notes(3);
      final outside = _Server(_outsideRelay, posts: notes);

      final result = _deleteAccount([
        _Server(_divineRelay),
        outside,
        _Server(_otherOutsideRelay)..refusal = 'blocked: members only',
      ], saved: await _storeOf(notes));

      expect(result.success, isTrue);
      expect(outside.left, isEmpty);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('leaves out a saved event relays do not keep', () async {
      final view = Event(_author, viewEventKind, const [], '')
        ..sig = _signature;

      final result = _deleteAccount([
        _Server(_divineRelay),
        _Server(_outsideRelay)..refusal = 'blocked: members only',
      ], saved: await _storeOf([view]));

      expect(result.success, isTrue);
      expect(_saysPostsMayBeLeft(result), isFalse);
    });

    test('says posts may be left when the only outside relay is offline', () {
      final offline = _Server(_outsideRelay)..reachable = false;

      final result = _deleteAccount([_Server(_divineRelay), offline]);

      expect(result.success, isTrue);
      expect(_saysPostsMayBeLeft(result), isTrue);
    });

    test('fails without asking another relay when the Divine relay refuses '
        'the final request', () {
      final divine = _Server(_divineRelay)
        ..refusal = 'error: persistence pipeline unavailable';
      final outside = _Server(_outsideRelay);

      final result = _deleteAccount([divine, outside]);

      expect(
        result.failureReason,
        DeleteAccountFailureReason.vanishNotConfirmed,
      );
      expect(outside.tookVanish, isFalse);
    });

    test('fails without asking another relay when the Divine relay is offline '
        'for the final request', () {
      final divine = _Server(_divineRelay)..reachable = false;
      final outside = _Server(_outsideRelay);

      final result = _deleteAccount([divine, outside]);

      expect(
        result.failureReason,
        DeleteAccountFailureReason.vanishNotConfirmed,
      );
      expect(outside.tookVanish, isFalse);
    });

    test('reports the account restriction although another relay would take '
        'the final request', () {
      final divine = _Server(_divineRelay)
        ..refusal = 'blocked: pubkey is suspended';

      final result = _deleteAccount([divine, _Server(_outsideRelay)]);

      expect(
        result.failureReason,
        DeleteAccountFailureReason.accountRestricted,
      );
    });

    test('sends the final request again when the Divine relay was rate '
        'limited', () {
      final divine = _Server(_divineRelay)
        ..nextRefusal = 'rate-limited: slow down';

      final result = _deleteAccount([divine, _Server(_outsideRelay)]);

      expect(result.success, isTrue);
      expect(divine.tookVanish, isTrue);
    });

    test('waits for a Divine relay that takes seconds to answer the final '
        'request', () {
      final divine = _Server(_divineRelay)
        ..answersAfter = const Duration(seconds: 5);
      final outside = _Server(_outsideRelay)..refusal = 'blocked: members only';

      final result = _deleteAccount([divine, outside]);

      expect(result.success, isTrue);
      expect(divine.tookVanish, isTrue);
    });

    test('sends the final request to a Divine relay the app is not connected '
        'to', () {
      final divine = _Server(_divineRelay)..reachable = false;

      final result = _deleteAccount([
        divine,
        _Server(_outsideRelay),
      ], beforeDeleting: () => divine.reachable = true);

      expect(result.success, isTrue);
      expect(divine.tookVanish, isTrue);
    });

    test('passes the final request on once the Divine relay took it', () {
      final outside = _Server(_outsideRelay);

      final result = _deleteAccount([_Server(_divineRelay), outside]);

      expect(result.success, isTrue);
      expect(outside.taken.single.id, result.deleteEventId);
    });

    test('does not wait long for another relay that never answers the final '
        'request', () {
      final divine = _Server(_divineRelay)..reachable = false;
      final outside = _Server(_outsideRelay)..answersAfter = null;

      final result = _deleteAccount(
        [divine, outside],
        beforeDeleting: () => divine.reachable = true,
        within: const Duration(seconds: 10),
      );

      expect(result.success, isTrue);
    });

    test('says deletion had begun when the account changes while the final '
        'request goes to the other relays', () {
      final divine = _Server(_divineRelay)
        ..answersAfter = const Duration(seconds: 2);

      final result = _deleteAccount([
        divine,
        _Server(_outsideRelay),
      ], accountChangesAfter: const Duration(milliseconds: 2500));

      expect(
        result.failureReason,
        DeleteAccountFailureReason.accountChangedAfterDeletion,
      );
    });
  });
}
