// ABOUTME: Tests the detector for publicKey reads off nostrServiceProvider.
// ABOUTME: Pins which values count as the client so unrelated keys stay allowed.

import 'package:flutter_test/flutter_test.dart';

// ignore: avoid_relative_lib_imports, scripts are outside the application library.
import '../../scripts/lib/nostr_client_public_key_read_detector.dart';

void main() {
  group('findNostrClientPublicKeyReadSitesInSource', () {
    group('reports', () {
      test('a publicKey read on ref.watch(nostrServiceProvider)', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
Widget build(BuildContext context, WidgetRef ref) {
  final mine = ref.watch(nostrServiceProvider).publicKey;
  return Text(mine);
}
''');

        expect(sites, hasLength(1));
        expect(sites.single.line, equals(2));
        expect(
          sites.single.snippet,
          equals('final mine = ref.watch(nostrServiceProvider).publicKey;'),
        );
      });

      test('a publicKey read on ref.read(nostrServiceProvider)', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
void initState() {
  _cached = ref.read(nostrServiceProvider).publicKey;
}
''');

        expect(sites, hasLength(1));
      });

      test('a select whose parameter reads publicKey', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
Widget build(BuildContext context, WidgetRef ref) {
  final mine = ref.watch(
    nostrServiceProvider.select((s) => s.publicKey),
  );
  return Text(mine);
}
''');

        expect(sites, hasLength(1));
        expect(sites.single.line, equals(3));
      });

      test('a select with any parameter name and a block body', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
String provider(Ref ref) {
  return ref.watch(
    nostrServiceProvider.select((client) {
      return client.publicKey;
    }),
  );
}
''');

        expect(sites, hasLength(1));
      });

      test('a local bound to ref.watch(nostrServiceProvider)', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
Widget build(BuildContext context, WidgetRef ref) {
  final nostrService = ref.watch(nostrServiceProvider);
  final isMine = pubkey == nostrService.publicKey;
  return Text(isMine.toString());
}
''');

        expect(sites, hasLength(1));
        expect(sites.single.line, equals(3));
      });

      test('a local bound to ref.read and read inside a closure', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
Service provider(Ref ref) {
  final client = ref.read(nostrServiceProvider);
  return Service(currentUser: () => client.publicKey);
}
''');

        expect(sites, hasLength(1));
      });

      test('a provider closure local captured by nested functions', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
final callProvider = Provider.autoDispose.family<Call, Id>((ref, id) {
  final client = ref.watch(nostrServiceProvider);
  void syncPeers(Room? room) {
    if (room == null || client.publicKey != id.me) return;
  }
  rooms.forEach((room) {
    if (client.publicKey == room.owner) syncPeers(room);
  });
  return Call(onRoom: syncPeers);
});
''');

        expect(sites.map((site) => site.line), equals([4, 7]));
      });

      test('a read through ProviderScope.containerOf', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
Widget build(BuildContext context, GoRouterState state) {
  final mine = ProviderScope.containerOf(context, listen: false)
      .read(nostrServiceProvider)
      .publicKey;
  return Text(mine);
}
''');

        expect(sites, hasLength(1));
      });

      test('a read through a ProviderContainer', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
void route(ProviderContainer container) {
  final mine = container.read(nostrServiceProvider).publicKey;
  print(mine);
}
''');

        expect(sites, hasLength(1));
      });

      test('a null-asserted, parenthesized or null-aware read', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
void check(WidgetRef ref) {
  final a = (ref.read(nostrServiceProvider)).publicKey;
  final b = ref.read(nostrServiceProvider)!.publicKey;
  NostrClient? client = ref.read(nostrServiceProvider);
  final c = client?.publicKey;
}
''');

        expect(sites, hasLength(3));
      });

      test('a field assigned in initState and read in build', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
class _State extends ConsumerState<Screen> {
  late NostrClient _client;

  @override
  void initState() {
    super.initState();
    _client = ref.read(nostrServiceProvider);
  }

  @override
  Widget build(BuildContext context) => Text(this._client.publicKey);
}
''');

        expect(sites, hasLength(1));
      });

      test('a field initialized from the provider', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
class _State extends ConsumerState<Screen> {
  late final _client = ref.read(nostrServiceProvider);

  @override
  Widget build(BuildContext context) => Text(_client.publicKey);
}
''');

        expect(sites, hasLength(1));
      });

      test('a getter that returns the provider read', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
class _State extends ConsumerState<Screen> {
  NostrClient get _client => ref.read(nostrServiceProvider);

  bool get _isMine => _client.publicKey == widget.pubkey;
}
''');

        expect(sites, hasLength(1));
      });

      test('both values a listen callback receives', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
Widget build(BuildContext context, WidgetRef ref) {
  ref.listen(nostrServiceProvider, (previous, next) {
    if (previous?.publicKey != next.publicKey) refresh();
  });
  return const SizedBox();
}
''');

        expect(sites, hasLength(2));
      });

      test('the provider through an import prefix', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
String provider(Ref ref) =>
    ref.watch(providers.nostrServiceProvider).publicKey;
''');

        expect(sites, hasLength(1));
      });
    });

    group('does not report', () {
      test('a mention in a comment', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
// Do not read ref.watch(nostrServiceProvider).publicKey here.
/// Unlike `ref.read(nostrServiceProvider).publicKey`, this is live.
String provider(Ref ref) => ref.watch(sessionProvider).pubkey;
''');

        expect(sites, isEmpty);
      });

      test('a mention in a string literal', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
void log(WidgetRef ref) {
  Log.info('ref.watch(nostrServiceProvider).publicKey was empty');
}
''');

        expect(sites, isEmpty);
      });

      test('publicKey on a key container', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
void sign(WidgetRef ref, KeyContainer keyContainer) {
  final client = ref.read(nostrServiceProvider);
  client.sign(keyContainer.publicKey);
}
''');

        expect(sites, isEmpty);
      });

      test('publicKey on a model field or a result', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
Future<void> load(WidgetRef ref, Profile profile) async {
  final result = await ref.read(nostrServiceProvider).fetch();
  print(profile.publicKey);
  print(result.publicKey);
}
''');

        expect(sites, isEmpty);
      });

      test('hasKeys on the client', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
bool ready(WidgetRef ref) {
  final client = ref.watch(nostrServiceProvider);
  return client.hasKeys && ref.read(nostrServiceProvider).hasKeys;
}
''');

        expect(sites, isEmpty);
      });

      test('resolvePublicKey and the session pubkey that replace the read', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
Future<void> load(WidgetRef ref) async {
  final owner = await ref.read(nostrServiceProvider).resolvePublicKey();
  final mine = ref.watch(
    nostrSessionProvider.select((s) => s.signedInPubkey),
  );
}
''');

        expect(sites, isEmpty);
      });

      test('publicKey on another provider', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
String provider(Ref ref) {
  final keys = ref.watch(nostrServiceProvider).hasKeys;
  final a = ref.watch(keyContainerProvider).publicKey;
  return ref.watch(otherProvider.select((s) => s.publicKey));
}
''');

        expect(sites, isEmpty);
      });

      test('a same-named local in another function', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
void first(WidgetRef ref) {
  final client = ref.read(nostrServiceProvider);
  client.connect();
}

void second(Account client) {
  print(client.publicKey);
}
''');

        expect(sites, isEmpty);
      });

      test('a parameter that shadows a client field', () {
        final sites = findNostrClientPublicKeyReadSitesInSource('''
class _State extends ConsumerState<Screen> {
  late final _client = ref.read(nostrServiceProvider);

  void show(Account _client) => print(_client.publicKey);
}
''');

        expect(sites, isEmpty);
      });

      test('a read in the provider owner file', () {
        const source = '''
bool ready(Ref ref) => ref.read(nostrServiceProvider).publicKey == pubkey;
''';

        expect(findNostrClientPublicKeyReadSitesInSource(source), hasLength(1));
        expect(
          findNostrClientPublicKeyReadSitesInSource(
            source,
            path: 'lib/providers/nostr_client_provider.dart',
          ),
          isEmpty,
        );
      });
    });
  });

  group('isExemptPath', () {
    test('matches the owner file relative to mobile/', () {
      expect(isExemptPath('lib/providers/nostr_client_provider.dart'), isTrue);
      expect(
        isExemptPath('./lib/providers/nostr_client_provider.dart'),
        isTrue,
      );
      expect(
        isExemptPath('/repo/mobile/lib/providers/nostr_client_provider.dart'),
        isTrue,
      );
    });

    test('does not match another file', () {
      expect(isExemptPath('lib/providers/repository_providers.dart'), isFalse);
      expect(
        isExemptPath(
          'packages/foo/lib/providers/nostr_client_provider.dart',
        ),
        isFalse,
      );
    });
  });
}
