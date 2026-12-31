import 'package:account_state_repository/account_state_repository.dart';
import 'package:badge_repository/badge_repository.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Relays reduced to what a definition write meets: one strict read, and a
/// send they confirm or not.
class _FakeNostrClient extends Fake implements NostrClient {
  CurrentVersionRead current = const CurrentVersionAbsent();
  void Function()? whileReading;
  bool confirms = true;

  final reads =
      <({int kind, String pubkey, String? dTag, List<String> extraRelays})>[];
  final sent = <Event>[];

  @override
  Future<CurrentVersionRead> readCurrentVersion({
    required int kind,
    required String pubkey,
    String? dTag,
    List<String> extraRelays = const [],
    Duration timeout = const Duration(seconds: 5),
  }) async {
    reads.add((
      kind: kind,
      pubkey: pubkey,
      dTag: dTag,
      extraRelays: extraRelays,
    ));
    whileReading?.call();
    return current;
  }

  @override
  Future<PublishOutcome> publishEventAwaitOk(
    Event event, {
    List<String>? targetRelays,
    Duration timeout = const Duration(seconds: 15),
    String? diagnosticTag,
    bool Function()? canPublish,
  }) async {
    sent.add(event);
    return PublishOutcome(
      eventId: event.id,
      acceptedBy: [if (confirms) _divineRelay],
      rejectedBy: const {},
      noResponseFrom: [if (!confirms) _divineRelay],
    );
  }
}

void main() {
  group('BadgeRepository', () {
    late _FakeNostrClient client;
    late SharedPreferences preferences;
    late String? account;
    late List<Event> signed;
    late BadgeRepository repository;

    BadgeRepository buildRepository({BadgeEventSigner? signEvent}) =>
        BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: client,
          sharedPreferences: preferences,
          currentPubkey: () => account,
          signer: () => LocalNostrSigner(_ownerKey),
          definitionRelayUrl: _divineRelay,
          signEvent:
              signEvent ??
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async {
                final event = Event(
                  _owner,
                  kind,
                  tags,
                  content,
                  createdAt: createdAt,
                )..sign(_ownerKey);
                signed.add(event);
                return event;
              },
        );

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      client = _FakeNostrClient();
      account = _owner;
      signed = [];
      repository = buildRepository();
    });

    /// Presses Publish on a new badge, [after] the start of the test.
    Future<Nip58BadgeDefinition> create({
      String identifier = 'scene-stealer',
      String name = 'Scene Stealer',
      String imageUrl = _artwork,
      Duration after = Duration.zero,
    }) => withClock(
      Clock.fixed(_start.add(after)),
      () => repository.createDefinition(
        identifier: identifier,
        draft: BadgeDefinitionDraft(name: name, imageUrl: imageUrl),
      ),
    );

    /// Presses Publish on a form filled from [opened], with the given fields
    /// retyped.
    Future<Nip58BadgeDefinition> update(
      Event opened, {
      String? name,
      String? description,
      String? imageUrl,
      Duration after = Duration.zero,
    }) {
      final definition = Nip58BadgeParser.parseDefinition(opened)!;
      return withClock(
        Clock.fixed(_start.add(after)),
        () => repository.updateDefinition(
          opened: definition,
          draft: BadgeDefinitionDraft(
            name: name ?? definition.name ?? '',
            description: description ?? definition.description ?? '',
            imageUrl: imageUrl ?? definition.imageUrl ?? '',
          ),
        ),
      );
    }

    final writes =
        <
          String,
          Future<Nip58BadgeDefinition> Function({
            String name,
            String imageUrl,
          })
        >{
          'createDefinition': create,
          'updateDefinition': ({name = 'Scene Boss', imageUrl = _artwork}) =>
              update(_version(), name: name, imageUrl: imageUrl),
        };

    for (final MapEntry(key: method, value: write) in writes.entries) {
      group('$method publishes nothing', () {
        tearDown(() {
          expect(client.sent, isEmpty);
          expect(signed, isEmpty);
        });

        test('while a relay has not answered, and names it', () async {
          client.current = const CurrentVersionFailed(
            noRelay: false,
            answeredRelays: [_divineRelay],
            unansweredRelays: ['wss://nos.lol', 'wss://relay.damus.io'],
          );

          await expectLater(
            write(),
            throwsA(
              isA<BadgeRelaysUnansweredException>().having(
                (refusal) => refusal.relays,
                'relays',
                ['wss://nos.lol', 'wss://relay.damus.io'],
              ),
            ),
          );
        });

        test("while Divine's relay has not answered, whatever else "
            'is silent', () async {
          client.current = const CurrentVersionFailed(
            noRelay: false,
            answeredRelays: ['wss://relay.damus.io'],
            // As a list restored from another client may spell it.
            unansweredRelays: ['wss://nos.lol', '$_divineRelay/'],
          );

          await expectLater(
            write(),
            throwsA(isA<BadgePrimaryRelayUnansweredException>()),
          );
        });

        test('when a relay answers but reports withholding events', () async {
          client.current = const CurrentVersionFailed(
            noRelay: false,
            answeredRelays: [_divineRelay, 'wss://nos.lol'],
            incompleteRelays: ['wss://nos.lol'],
          );

          await expectLater(
            write(),
            throwsA(
              isA<BadgeRelaysUnansweredException>().having(
                (refusal) => refusal.relays,
                'relays',
                ['wss://nos.lol'],
              ),
            ),
          );
        });

        test('when Divine answers but reports withholding events', () async {
          client.current = const CurrentVersionFailed(
            noRelay: false,
            answeredRelays: [_divineRelay],
            incompleteRelays: [_divineRelay],
          );

          await expectLater(
            write(),
            throwsA(isA<BadgePrimaryRelayUnansweredException>()),
          );
        });

        test('when no relay answers', () async {
          client.current = const CurrentVersionFailed(
            noRelay: false,
            unansweredRelays: [_divineRelay, 'wss://nos.lol'],
          );

          await expectLater(
            write(),
            throwsA(isA<BadgeRelaysUnreachableException>()),
          );
        });

        test('when no relay takes the read', () async {
          client.current = const CurrentVersionFailed(noRelay: true);

          await expectLater(
            write(),
            throwsA(isA<BadgeRelaysUnreachableException>()),
          );
        });

        test('when every relay answered but the read ran out of time, '
            'and blames none', () async {
          client.current = const CurrentVersionFailed(
            noRelay: false,
            answeredRelays: [_divineRelay, 'wss://nos.lol'],
          );

          await expectLater(
            write(),
            throwsA(
              allOf(
                isA<BadgeWriteRefusedException>(),
                isNot(isA<BadgeDefinitionRefusedException>()),
              ),
            ),
          );
        });

        test('when the account changes during the read', () async {
          if (method == 'updateDefinition') {
            client.current = CurrentVersionFound(_version());
          }
          client.whileReading = () => account = _other;

          await expectLater(
            write(),
            throwsA(
              allOf(
                isA<BadgeWriteRefusedException>(),
                isNot(isA<BadgeDefinitionRefusedException>()),
              ),
            ),
          );
        });

        test('without a signed-in account', () async {
          account = null;

          await expectLater(
            write(),
            throwsA(isA<BadgeAccountUnavailableException>()),
          );
        });

        test('without a name or without artwork', () async {
          await expectLater(write(name: '  '), throwsArgumentError);
          await expectLater(write(imageUrl: '  '), throwsArgumentError);
          expect(client.reads, isEmpty);
        });
      });
    }

    group('createDefinition', () {
      test('publishes the filled-in fields as a new badge', () async {
        final definition = await create(identifier: ' scene-stealer ');

        expect(client.sent.single.kind, EventKind.badgeDefinition);
        expect(client.sent.single.tags, [
          ['d', 'scene-stealer'],
          ['name', 'Scene Stealer'],
          ['image', _artwork],
        ]);
        expect(definition.coordinate, '30009:$_owner:scene-stealer');
      });

      test("asks every relay for the identifier, and Divine's too", () async {
        await create(identifier: ' scene-stealer ');

        final read = client.reads.single;
        expect(read.kind, EventKind.badgeDefinition);
        expect(read.pubkey, _owner);
        expect(read.dTag, 'scene-stealer');
        expect(read.extraRelays, [_divineRelay]);
      });

      test('rejects an empty identifier', () async {
        await expectLater(create(identifier: '  '), throwsArgumentError);
        expect(client.reads, isEmpty);
      });

      test('refuses an identifier a relay already holds', () async {
        client.current = CurrentVersionFound(_version());

        await expectLater(create(), throwsA(_isTaken));
        expect(client.sent, isEmpty);
      });

      test('refuses an identifier published moments ago, before the relays '
          'serve it', () async {
        await create();

        await expectLater(
          create(after: const Duration(minutes: 4)),
          throwsA(_isTaken),
        );
        expect(client.sent, hasLength(1));
      });

      test(
        'reuses an identifier whose badge every relay has dropped',
        () async {
          await create();

          await create(after: const Duration(minutes: 6));

          expect(client.sent, hasLength(2));
        },
      );

      test(
        'a retry replaces its own attempt that no relay confirmed',
        () async {
          client.confirms = false;
          await expectLater(create(), throwsA(isA<BadgePublishException>()));

          // Only the confirmation was lost.
          client
            ..confirms = true
            ..current = CurrentVersionFound(client.sent.single);
          await create(name: 'Scene Boss');

          expect(client.sent.last.tagValue('name'), 'Scene Boss');
          expect(
            client.sent.last.createdAt,
            greaterThan(client.sent.first.createdAt),
          );
        },
      );

      test('refuses the identifier of a badge whose edit no relay '
          'confirmed', () async {
        client
          ..current = CurrentVersionFound(_version())
          ..confirms = false;
        await expectLater(
          update(_version(), name: 'Scene Boss'),
          throwsA(isA<BadgePublishException>()),
        );

        client.current = CurrentVersionFound(client.sent.single);
        await expectLater(create(), throwsA(_isTaken));
      });

      test('refuses an identifier once a retry was confirmed, even if a relay '
          'still serves the first attempt', () async {
        client.confirms = false;
        await expectLater(create(), throwsA(isA<BadgePublishException>()));
        client.confirms = true;
        await create();

        client.current = CurrentVersionFound(client.sent.first);
        await expectLater(create(), throwsA(_isTaken));
      });

      test('throws a BadgeSigningException when signing fails', () async {
        repository = buildRepository(
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
        );

        await expectLater(
          create(),
          throwsA(
            isA<BadgeSigningException>().having(
              (error) => error.message,
              'message',
              'Could not sign badge definition event',
            ),
          ),
        );
      });

      test('throws a StateError when the signer drops the tags', () async {
        repository = buildRepository(
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async =>
                  Event(_owner, kind, [], content, createdAt: createdAt)
                    ..sign(_ownerKey),
        );

        await expectLater(create(), throwsStateError);
      });
    });

    group('updateDefinition', () {
      test('changes only the edited field of the version the relays '
          'hold', () async {
        final held = _version(
          tags: [
            ['d', 'scene-stealer'],
            ['name', 'Scene Stealer'],
            ['description', 'Steals the scroll.'],
            ['image', _artwork, '1024x1024'],
            ['thumb', 'https://media.divine.video/scene-512.png', '512x512'],
            ['thumb', 'https://media.divine.video/scene-256.png', '256x256'],
            ['t', 'comedy'],
            ['r', 'https://example.com/rules'],
          ],
          content: 'Given out every Friday.',
        );
        client.current = CurrentVersionFound(held);

        await update(held, description: 'Steals every scene.');

        expect(client.sent.single.tags, [
          ['d', 'scene-stealer'],
          ['name', 'Scene Stealer'],
          ['description', 'Steals every scene.'],
          ['image', _artwork, '1024x1024'],
          ['thumb', 'https://media.divine.video/scene-512.png', '512x512'],
          ['thumb', 'https://media.divine.video/scene-256.png', '256x256'],
          ['t', 'comedy'],
          ['r', 'https://example.com/rules'],
        ]);
        expect(client.sent.single.content, 'Given out every Friday.');
      });

      test('keeps what another app changed since the form opened', () async {
        client.current = CurrentVersionFound(
          _version(name: 'Scene Thief', createdAt: _seconds - 60),
        );

        await update(_version(), description: 'Mine.');

        expect(client.sent.single.tagValue('name'), 'Scene Thief');
        expect(client.sent.single.tagValue('description'), 'Mine.');
      });

      test('keeps an identifier exactly as it was published', () async {
        final held = _version(identifier: 'scene stealer ');
        client.current = CurrentVersionFound(held);

        await update(held, name: 'Scene Boss');

        expect(client.reads.single.dTag, 'scene stealer ');
        expect(client.sent.single.tags.first, ['d', 'scene stealer ']);
      });

      test('builds on its own last edit while the relays still serve the '
          'version before it', () async {
        final held = _version();
        client.current = CurrentVersionFound(held);
        await update(held, name: 'Scene Boss');

        await update(held, description: 'Mine.');

        expect(client.sent.last.tagValue('name'), 'Scene Boss');
        expect(client.sent.last.tagValue('description'), 'Mine.');
      });

      test('builds on the opened version when the relays serve an older '
          'one', () async {
        client.current = CurrentVersionFound(_version());

        await update(
          _version(name: 'Scene Thief', createdAt: _seconds - 60),
          description: 'Mine.',
        );

        expect(client.sent.single.tagValue('name'), 'Scene Thief');
      });

      test('is stamped after the version it replaces', () async {
        client.current = CurrentVersionFound(
          _version(createdAt: _seconds + 10),
        );

        await update(_version(), name: 'Scene Boss');

        expect(client.sent.single.createdAt, _seconds + 11);
      });

      test('is stamped after an attempt no relay confirmed', () async {
        client
          ..current = CurrentVersionFound(_version())
          ..confirms = false;
        await expectLater(
          update(_version(), name: 'Scene Boss'),
          throwsA(isA<BadgePublishException>()),
        );

        client.confirms = true;
        await update(_version(), name: 'Scene Boss');

        expect(
          client.sent.last.createdAt,
          greaterThan(client.sent.first.createdAt),
        );
      });

      test('a retry publishes what the form shows, not what an unconfirmed '
          'attempt left on a relay', () async {
        client
          ..current = CurrentVersionFound(_version())
          ..confirms = false;
        await expectLater(
          update(_version(), name: 'Scene Boss'),
          throwsA(isA<BadgePublishException>()),
        );

        // The attempt did land, and the user has put the name back.
        client
          ..current = CurrentVersionFound(client.sent.single)
          ..confirms = true;
        await update(_version(), description: 'Mine.');

        expect(client.sent.last.tagValue('name'), 'Scene Stealer');
        expect(client.sent.last.tagValue('description'), 'Mine.');
        expect(
          client.sent.last.createdAt,
          greaterThan(client.sent.first.createdAt),
        );
      });

      test('a form filled from an unconfirmed attempt keeps what it '
          'says', () async {
        client.confirms = false;
        await expectLater(create(), throwsA(isA<BadgePublishException>()));
        final reopened = client.sent.single;
        client.current = CurrentVersionFound(reopened);
        await expectLater(
          update(reopened, name: 'Scene Thief'),
          throwsA(isA<BadgePublishException>()),
        );

        client
          ..current = CurrentVersionFound(client.sent.last)
          ..confirms = true;
        await update(reopened, description: 'Mine.');

        expect(client.sent.last.tagValue('name'), 'Scene Stealer');
        expect(client.sent.last.tagValue('description'), 'Mine.');
      });

      test('edits a badge whose creation no relay confirmed, even when a '
          'second attempt has landed since', () async {
        client.confirms = false;
        await expectLater(create(), throwsA(isA<BadgePublishException>()));
        await expectLater(
          create(name: 'Scene Boss'),
          throwsA(isA<BadgePublishException>()),
        );

        client
          ..current = CurrentVersionFound(client.sent.last)
          ..confirms = true;
        await update(client.sent.first, description: 'Mine.');

        expect(client.sent.last.tagValue('name'), 'Scene Stealer');
        expect(client.sent.last.tagValue('description'), 'Mine.');
      });

      test(
        'refuses to follow a version stamped past the clock window',
        () async {
          client.current = CurrentVersionFound(
            _version(createdAt: _seconds + 60),
          );

          await expectLater(
            update(_version(), name: 'Scene Boss'),
            throwsA(isA<BadgeWriteRefusedException>()),
          );
          expect(signed, isEmpty);
        },
      );

      test('refuses a badge no relay holds any more', () async {
        await expectLater(
          update(_version(), name: 'Scene Boss'),
          throwsA(isA<BadgeDefinitionMissingException>()),
        );
        expect(client.sent, isEmpty);
      });

      test('edits a badge published moments ago, before the relays serve '
          'it', () async {
        final created = await create();

        await update(
          created.event,
          name: 'Scene Boss',
          after: const Duration(minutes: 4),
        );

        expect(client.sent.last.tagValue('name'), 'Scene Boss');
      });

      test('refuses a badge published here that every relay has since '
          'dropped', () async {
        final created = await create();

        await expectLater(
          update(
            created.event,
            name: 'Scene Boss',
            after: const Duration(minutes: 6),
          ),
          throwsA(isA<BadgeDefinitionMissingException>()),
        );
      });

      test("refuses someone else's badge without asking a relay", () async {
        account = _other;

        await expectLater(
          update(_version(), name: 'Scene Boss'),
          throwsStateError,
        );
        expect(client.reads, isEmpty);
        expect(signed, isEmpty);
      });

      test('leaves attribution to the signer', () async {
        final held = _version(
          tags: [
            ['d', 'scene-stealer'],
            ['name', 'Scene Stealer'],
            ['image', _artwork],
            ['client', 'Another App'],
          ],
        );
        client.current = CurrentVersionFound(held);

        await update(held, name: 'Scene Boss');

        expect(client.sent.single.tagValue('client'), isNull);
      });
    });
  });
}

final _start = DateTime.utc(2026, 12, 22, 12);
final int _seconds = _start.millisecondsSinceEpoch ~/ 1000;

const _divineRelay = 'wss://relay.divine.video';
const _artwork = 'https://media.divine.video/scene.png';

const _ownerKey =
    '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
final String _owner = getPublicKey(_ownerKey);
final String _other = getPublicKey('3' * 64);

final Matcher _isTaken = isA<BadgeIdentifierTakenException>().having(
  (refusal) => refusal.identifier,
  'identifier',
  'scene-stealer',
);

/// A version of the owner's badge as a relay holds it, an hour old unless
/// [createdAt] says otherwise.
Event _version({
  String identifier = 'scene-stealer',
  String name = 'Scene Stealer',
  List<List<String>>? tags,
  String content = '',
  int? createdAt,
}) => Event(
  _owner,
  EventKind.badgeDefinition,
  tags ??
      [
        ['d', identifier],
        ['name', name],
        ['image', _artwork],
      ],
  content,
  createdAt: createdAt ?? _seconds - 3600,
)..sign(_ownerKey);

extension on Event {
  String? tagValue(String name) =>
      tags.where((tag) => tag.first == name).firstOrNull?.elementAtOrNull(1);
}
