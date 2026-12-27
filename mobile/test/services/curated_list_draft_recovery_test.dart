// ABOUTME: Exercises saved draft reconciliation and explicit conflict recovery.
// ABOUTME: Fresh relay authority and owner boundaries protect every recovery.

import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:openvine/blocs/curated_list_info/curated_list_info_cubit.dart';
import 'package:openvine/blocs/select_list/select_list_cubit.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/curated_lists/curated_list_relay_evidence.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/committed_list_account.dart';
import '../helpers/completed_owned_list_snapshot.dart';
import '../helpers/curated_list_publish_stubs.dart';
import '../helpers/signed_curated_list.dart';

class _Client extends Mock implements NostrClient {}

class _Auth extends Mock implements AuthService {}

class _ControlledDecryptSigner extends LocalNostrSigner {
  _ControlledDecryptSigner() : super('1'.padLeft(64, '0'));
  String? interceptedCiphertext;
  String? decoded;
  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) async =>
      ciphertext == interceptedCiphertext
      ? decoded
      : super.nip44Decrypt(pubkey, ciphertext);
}

enum _RenameOrigin { current, legacyDraft, preDraft }

typedef _Read = ({List<Event> events, bool timedOut, bool noRelays});

void main() {
  final firstVideo = 'a' * 64;
  final remoteVideo = 'b' * 64;
  final addedVideo = 'c' * 64;
  late _Client client;
  late _Auth auth;
  late SharedPreferences prefs;
  late CuratedListService service;
  late CuratedList cached;
  late Event remote;
  late List<Event> published;

  void answer(Future<_Read> Function() read) {
    when(
      () => client.readCurrentVersion(
        kind: 30005,
        pubkey: any(named: 'pubkey'),
        dTag: any(named: 'dTag'),
        timeout: const Duration(seconds: 10),
      ),
    ).thenAnswer((i) async => currentVersionFromRelays(await read(), i));
  }

  List<String> publishedVideos() => published.single.tags
      .where((tag) => tag.isNotEmpty && tag.first == 'e')
      .map((tag) => tag[1])
      .toList();

  void restart() {
    service.dispose();
    service = CuratedListService(
      nostrService: client,
      authService: auth,
      prefs: prefs,
    );
  }

  Future<void> reopen(CuratedList row) async {
    service.dispose();
    await prefs.setString(
      CuratedListService.listsStorageKey,
      jsonEncode([row.toJson()]),
    );
    service = CuratedListService(
      nostrService: client,
      authService: auth,
      prefs: prefs,
    );
  }

  setUpAll(() => registerFallbackValue(<Filter>[]));

  setUp(() async {
    client = _Client();
    auth = _Auth();
    when(() => auth.isAuthenticated).thenReturn(true);
    when(() => auth.currentPublicKeyHex).thenReturn(signedListFixtureOwner);
    stubListPublishing(
      client: client,
      auth: auth,
      pubkey: signedListFixtureOwner,
    );
    published = [];
    when(() => client.publishEvent(any())).thenAnswer((i) async {
      final event = i.positionalArguments.single as Event;
      published.add(event);
      return PublishSuccess(event: event);
    });
    when(() => client.publishEventAwaitOk(any())).thenAnswer((i) async {
      final event = i.positionalArguments.single as Event;
      published.add(event);
      return acceptedOutcome(event);
    });
    final signer = LocalNostrSigner('1'.padLeft(64, '0'));
    when(() => client.signer).thenReturn(signer);
    final now = DateTime.now().toUtc();
    cached = CuratedList(
      id: 'playlist',
      name: 'My videos',
      pubkey: signedListFixtureOwner,
      videoEventIds: [firstVideo],
      createdAt: now.subtract(const Duration(minutes: 3)),
      updatedAt: now.subtract(const Duration(minutes: 2)),
      nostrEventId: 'd' * 64,
    );
    remote = await signedCuratedListFixture(
      cached.copyWith(
        videoEventIds: [firstVideo, remoteVideo],
        updatedAt: now.subtract(const Duration(minutes: 1)),
      ),
      signer,
    );
    SharedPreferences.setMockInitialValues({
      CuratedListService.listsStorageKey: jsonEncode([cached.toJson()]),
    });
    prefs = await SharedPreferences.getInstance();
    await stubCommittedListAccount(auth: auth, preferences: prefs);
    service = CuratedListService(
      nostrService: client,
      authService: auth,
      prefs: prefs,
    );
    answer(() async => (events: [remote], timedOut: false, noRelays: false));
  });

  tearDown(() => service.dispose());

  group('relay reconciliation before list mutations', () {
    test(
      'unpublished permission drafts can restore their local baseline',
      () async {
        final baseline = cached.copyWith(
          clearNostrEventId: true,
          pendingRepublish: true,
        );
        await reopen(baseline);
        answer(
          () async => (events: <Event>[], timedOut: true, noRelays: false),
        );
        expect(
          await service.updateList(
            listId: cached.id,
            isCollaborative: true,
            allowedCollaborators: [addedVideo],
          ),
          isFalse,
        );
        expect(
          service.getListById(cached.id)!.hasPendingPermissionDraft,
          isTrue,
        );
        answer(
          () async => (events: <Event>[], timedOut: false, noRelays: false),
        );

        expect(await service.discardLocalEditsAndAdoptRelay(cached.id), isTrue);

        expect(service.getListById(cached.id), baseline);
        expect(published, isEmpty);
        restart();
        expect(service.getListById(cached.id), baseline);
      },
    );

    test('a queued retry cannot confirm a later permission proposal', () async {
      final entered = Completer<void>();
      final firstRead = Completer<_Read>();
      var reads = 0;
      answer(() {
        if (reads++ == 0) {
          entered.complete();
          return firstRead.future;
        }
        return Future.value((
          events: [remote],
          timedOut: false,
          noRelays: false,
        ));
      });
      final editing = service.updateList(
        listId: cached.id,
        isCollaborative: true,
        allowedCollaborators: [addedVideo],
      );
      await entered.future;
      final retry = service.retryListSync(cached.id);
      firstRead.complete((events: <Event>[], timedOut: true, noRelays: false));
      expect(await editing, isFalse);
      expect(await retry, isFalse);
      expect(published, isEmpty);
      expect(service.getListById(cached.id)!.hasPendingPermissionDraft, isTrue);
      expect(
        service
            .getListById(cached.id)!
            .localEditDraft!
            .desired
            .allowedCollaborators,
        [addedVideo],
      );
    });

    test('offline metadata intent survives restart and preserves remote-only videos', () async {
      answer(() async => (events: <Event>[], timedOut: true, noRelays: false));
      expect(
        await service.updateList(listId: cached.id, name: 'Offline name'),
        isFalse,
      );
      expect(published, isEmpty);
      restart();
      expect(service.getListById(cached.id)!.name, 'Offline name');
      expect(service.getListById(cached.id)!.localEditDraft, isNotNull);
      answer(() async => (events: [remote], timedOut: false, noRelays: false));
      expect(await service.retryListSync(cached.id), isTrue);
      expect(publishedVideos(), [firstVideo, remoteVideo]);
      expect(service.getListById(cached.id)!.name, 'Offline name');
      expect(service.getListById(cached.id)!.localEditDraft, isNull);
    });

    test('offline removal does not remove unseen remote members', () async {
      answer(() async => (events: <Event>[], timedOut: false, noRelays: true));
      expect(await service.removeVideoFromList(cached.id, firstVideo), isFalse);
      restart();
      expect(service.getListById(cached.id)!.videoEventIds, isEmpty);
      answer(() async => (events: [remote], timedOut: false, noRelays: false));
      expect(await service.retryListSync(cached.id), isTrue);
      expect(publishedVideos(), [remoteVideo]);
    });

    test(
      'offline reorder replays without dropping a newly synced member',
      () async {
        cached = cached.copyWith(videoEventIds: [firstVideo, addedVideo]);
        await reopen(cached);
        remote = await signedCuratedListFixture(
          cached.copyWith(
            videoEventIds: [firstVideo, remoteVideo, addedVideo],
            updatedAt: DateTime.now().subtract(const Duration(seconds: 30)),
          ),
          LocalNostrSigner('1'.padLeft(64, '0')),
        );
        answer(
          () async => (events: <Event>[], timedOut: true, noRelays: false),
        );
        expect(
          await service.reorderVideos(cached.id, [addedVideo, firstVideo]),
          isFalse,
        );
        restart();
        answer(
          () async => (events: [remote], timedOut: false, noRelays: false),
        );
        expect(await service.retryListSync(cached.id), isTrue);
        expect(publishedVideos(), [addedVideo, firstVideo, remoteVideo]);
      },
    );

    test(
      'offline collaborator edits retain intent until explicit sync',
      () async {
        cached = cached.copyWith(
          isCollaborative: true,
          allowedCollaborators: [firstVideo],
        );
        await reopen(cached);
        remote = await signedCuratedListFixture(
          cached.copyWith(
            allowedCollaborators: [firstVideo, remoteVideo],
            updatedAt: DateTime.now().subtract(const Duration(seconds: 30)),
          ),
          LocalNostrSigner('1'.padLeft(64, '0')),
        );
        answer(
          () async => (events: <Event>[], timedOut: true, noRelays: false),
        );
        expect(await service.addCollaborator(cached.id, addedVideo), isFalse);
        expect(service.getListById(cached.id)!.allowedCollaborators, [
          firstVideo,
        ]);
        restart();
        expect(
          service
              .getListById(cached.id)!
              .localEditDraft!
              .desired
              .allowedCollaborators,
          [firstVideo, addedVideo],
        );
        answer(
          () async => (events: [remote], timedOut: false, noRelays: false),
        );
        expect(await service.retryListSync(cached.id), isTrue);
        expect(service.getListById(cached.id)!.allowedCollaborators, [
          firstVideo,
          remoteVideo,
          addedVideo,
        ]);
      },
    );

    test(
      'unrelated edits cannot implicitly publish saved offline permissions',
      () async {
        cached = cached.copyWith(
          isCollaborative: true,
          allowedCollaborators: [firstVideo],
        );
        await reopen(cached);
        answer(
          () async => (events: <Event>[], timedOut: true, noRelays: false),
        );
        expect(await service.addCollaborator(cached.id, addedVideo), isFalse);
        final pending = service.getListById(cached.id)!;
        expect(pending.hasPendingPermissionDraft, isTrue);
        answer(
          () async => (events: <Event>[], timedOut: false, noRelays: false),
        );
        expect(await service.addVideoToList(cached.id, remoteVideo), isFalse);
        expect(published, isEmpty);
        expect(service.getListById(cached.id)!.videoEventIds, [firstVideo]);
        expect(
          service
              .getListById(cached.id)!
              .localEditDraft!
              .desired
              .allowedCollaborators,
          [firstVideo, addedVideo],
        );
      },
    );

    test(
      'a competing rename stays intact until explicitly adopting the relay',
      () async {
        answer(
          () async => (events: <Event>[], timedOut: true, noRelays: false),
        );
        expect(
          await service.updateList(listId: cached.id, name: 'Local name'),
          isFalse,
        );
        remote = await signedCuratedListFixture(
          cached.copyWith(
            name: 'Remote name',
            videoEventIds: [firstVideo, remoteVideo],
            updatedAt: DateTime.now().subtract(const Duration(seconds: 20)),
          ),
          LocalNostrSigner('1'.padLeft(64, '0')),
        );
        answer(
          () async => (events: [remote], timedOut: false, noRelays: false),
        );
        expect(await service.retryListSync(cached.id), isFalse);
        expect(service.getListById(cached.id)!.name, 'Local name');
        expect(service.getListById(cached.id)!.hasRelayConflict, isTrue);
        restart();
        expect(service.getListById(cached.id)!.hasRelayConflict, isTrue);
        expect(await service.discardLocalEditsAndAdoptRelay(cached.id), isTrue);
        expect(published, isEmpty);
        expect(service.getListById(cached.id)!.name, 'Remote name');
        expect(service.getListById(cached.id)!.localEditDraft, isNull);
        expect(service.getListById(cached.id)!.hasRelayConflict, isFalse);
        expect(await service.addVideoToList(cached.id, addedVideo), isTrue);
        expect(publishedVideos(), [firstVideo, remoteVideo, addedVideo]);
      },
    );

    test('legacy conflicting copies can explicitly adopt the relay and resume syncing', () async {
      await reopen(
        cached.copyWith(name: 'Legacy local edit', pendingRepublish: true),
      );
      expect(await service.retryListSync(cached.id), isFalse);
      expect(service.getListById(cached.id)!.hasRelayConflict, isTrue);
      expect(await service.discardLocalEditsAndAdoptRelay(cached.id), isTrue);
      expect(service.getListById(cached.id)!.nostrEventId, remote.id);
      expect(service.getListById(cached.id)!.videoEventIds, [
        firstVideo,
        remoteVideo,
      ]);
      expect(await service.retryListSync(cached.id), isTrue);
    });

    group('a relay answering with a revision older than the one held', () {
      late Event older;

      setUp(() async {
        older = await signedCuratedListFixture(
          cached.copyWith(
            videoEventIds: const [],
            updatedAt: cached.updatedAt.subtract(const Duration(minutes: 3)),
          ),
          LocalNostrSigner('1'.padLeft(64, '0')),
        );
        answer(() async => (events: [older], timedOut: false, noRelays: false));
      });

      test('keeps the list editable', () async {
        expect(await service.addVideoToList(cached.id, addedVideo), isTrue);

        expect(service.getListById(cached.id)!.hasRelayConflict, isFalse);
        expect(publishedVideos(), [firstVideo, addedVideo]);
      });

      test('clears a conflict it raised before', () async {
        await reopen(cached.copyWith(hasRelayConflict: true));

        expect(await service.addVideoToList(cached.id, addedVideo), isTrue);

        expect(service.getListById(cached.id)!.hasRelayConflict, isFalse);
        expect(publishedVideos(), [firstVideo, addedVideo]);
      });

      test('does not replay a draft onto it', () async {
        final desired = cached.copyWith(
          videoEventIds: [firstVideo, addedVideo],
        );
        await reopen(
          desired.copyWith(
            pendingRepublish: true,
            localEditDraft: CuratedListEditDraft(
              baseline: cached,
              desired: desired,
            ),
          ),
        );

        expect(await service.retryListSync(cached.id), isTrue);

        expect(publishedVideos(), [firstVideo, addedVideo]);
      });
    });

    group('a relay still answering with the revision this device replaced', () {
      late Event replaced;

      List<String> lastPublishedVideos() => published.last.tags
          .where((tag) => tag.isNotEmpty && tag.first == 'e')
          .map((tag) => tag[1])
          .toList();

      setUp(() async {
        final held = cached.copyWith(
          videoEventIds: [firstVideo, remoteVideo, addedVideo],
        );
        replaced = await signedCuratedListFixture(
          held,
          LocalNostrSigner('1'.padLeft(64, '0')),
        );
        await reopen(held.copyWith(nostrEventId: replaced.id));
        // A relay serves the previous revision for a moment after accepting
        // its replacement.
        answer(
          () async => (events: [replaced], timedOut: false, noRelays: false),
        );
      });

      test('lets the next edit build on the replacement', () async {
        expect(
          await service.removeVideoFromList(cached.id, addedVideo),
          isTrue,
        );
        expect(lastPublishedVideos(), [firstVideo, remoteVideo]);

        expect(
          await service.removeVideoFromList(cached.id, remoteVideo),
          isTrue,
        );

        expect(service.getListById(cached.id)!.hasRelayConflict, isFalse);
        expect(published, hasLength(2));
        expect(lastPublishedVideos(), [firstVideo]);

        expect(
          await service.removeVideoFromList(cached.id, firstVideo),
          isTrue,
        );
        expect(service.getListById(cached.id)!.hasRelayConflict, isFalse);
        expect(published, hasLength(3));
        expect(lastPublishedVideos(), isEmpty);
      });

      test(
        'detects an unseen conflicting revision during the grace period',
        () async {
          expect(
            await service.removeVideoFromList(cached.id, addedVideo),
            isTrue,
          );
          final competing = await signedCuratedListFixture(
            cached.copyWith(
              name: 'Edited elsewhere',
              videoEventIds: [firstVideo, remoteVideo, addedVideo],
              updatedAt: replaced.createdAtDateTime.add(
                const Duration(seconds: 1),
              ),
            ),
            LocalNostrSigner('1'.padLeft(64, '0')),
          );
          answer(
            () async => (events: [competing], timedOut: false, noRelays: false),
          );

          expect(
            await service.removeVideoFromList(cached.id, remoteVideo),
            isFalse,
          );

          expect(service.getListById(cached.id)!.hasRelayConflict, isTrue);
          expect(published, hasLength(1));
          expect(lastPublishedVideos(), [firstVideo, remoteVideo]);
        },
      );

      test('treats it as a conflict once the replacement is no longer '
          'recent', () async {
        var now = clock.now();
        await withClock(Clock(() => now), () async {
          expect(
            await service.removeVideoFromList(cached.id, addedVideo),
            isTrue,
          );
          expect(published, hasLength(1));

          // A relay still serving the replaced revision this long after may
          // have refused the replacement.
          now = now.add(
            CuratedListRelayEvidence.replacedRevisionGrace +
                const Duration(seconds: 1),
          );

          expect(
            await service.removeVideoFromList(cached.id, remoteVideo),
            isFalse,
          );
          expect(service.getListById(cached.id)!.hasRelayConflict, isTrue);
          expect(published, hasLength(1));
        });
      });
    });

    test('an incomplete recovery read keeps both conflicting copies', () async {
      await reopen(cached.copyWith(name: 'Local edit', pendingRepublish: true));
      expect(await service.retryListSync(cached.id), isFalse);
      final retained = prefs.getString(CuratedListService.listsStorageKey);
      answer(() async => (events: [remote], timedOut: true, noRelays: false));
      expect(await service.discardLocalEditsAndAdoptRelay(cached.id), isFalse);
      expect(prefs.getString(CuratedListService.listsStorageKey), retained);
      expect(service.getListById(cached.id)!.name, 'Local edit');
      expect(published, isEmpty);
    });

    test(
      'retiring the session during recovery cannot discard the saved draft',
      () async {
        await reopen(
          cached.copyWith(name: 'Local edit', pendingRepublish: true),
        );
        expect(await service.retryListSync(cached.id), isFalse);
        final retained = prefs.getString(CuratedListService.listsStorageKey);
        final started = Completer<void>();
        final read = Completer<_Read>();
        answer(() {
          started.complete();
          return read.future;
        });
        final recovery = service.discardLocalEditsAndAdoptRelay(cached.id);
        await started.future;
        service.dispose();
        read.complete((events: [remote], timedOut: false, noRelays: false));
        expect(await recovery, isFalse);
        expect(prefs.getString(CuratedListService.listsStorageKey), retained);
        expect(published, isEmpty);
      },
    );

    test(
      'another account cannot edit, publish or discard a retained draft',
      () async {
        answer(
          () async => (events: <Event>[], timedOut: true, noRelays: false),
        );
        expect(await service.addVideoToList(cached.id, addedVideo), isFalse);
        final retained = prefs.getString(CuratedListService.listsStorageKey);
        service.dispose();
        when(() => auth.currentPublicKeyHex).thenReturn('e' * 64);
        await stubCommittedListAccount(
          auth: auth,
          preferences: prefs,
          replaceLiveAccount: true,
        );
        restart();
        expect(
          await service.addVideoToList(cached.authorScopedId, remoteVideo),
          isFalse,
        );
        expect(await service.retryListSync(cached.authorScopedId), isFalse);
        expect(
          await service.discardLocalEditsAndAdoptRelay(cached.authorScopedId),
          isFalse,
        );
        expect(prefs.getString(CuratedListService.listsStorageKey), retained);
        expect(published, isEmpty);
      },
    );

    test(
      'private draft intent stays held when relay visibility expands',
      () async {
        cached = cached.copyWith(isPublic: false);
        await reopen(cached);
        answer(
          () async => (events: <Event>[], timedOut: true, noRelays: false),
        );
        expect(await service.addVideoToList(cached.id, addedVideo), isFalse);
        remote = await signedCuratedListFixture(
          cached.copyWith(
            isPublic: true,
            videoEventIds: [firstVideo, remoteVideo],
            updatedAt: DateTime.now().subtract(const Duration(seconds: 20)),
          ),
          LocalNostrSigner('1'.padLeft(64, '0')),
        );
        answer(
          () async => (events: [remote], timedOut: false, noRelays: false),
        );
        expect(await service.retryListSync(cached.id), isFalse);
        expect(published, isEmpty);
        expect(service.getListById(cached.id)!.isPublic, isFalse);
        expect(service.getListById(cached.id)!.videoEventIds, [
          firstVideo,
          addedVideo,
        ]);
        expect(service.getListById(cached.id)!.hasRelayConflict, isTrue);
      },
    );

    test(
      'recovery refuses an invalid private collaborative relay revision',
      () async {
        await reopen(
          cached.copyWith(name: 'Local draft', pendingRepublish: true),
        );
        expect(await service.retryListSync(cached.id), isFalse);
        final retained = service.getListById(cached.id)!;
        remote = await signedCuratedListFixture(
          cached.copyWith(
            isPublic: false,
            isCollaborative: true,
            allowedCollaborators: [firstVideo],
            updatedAt: DateTime.now().subtract(const Duration(seconds: 10)),
          ),
          LocalNostrSigner('1'.padLeft(64, '0')),
        );
        expect(
          await service.discardLocalEditsAndAdoptRelay(cached.id),
          isFalse,
        );
        expect(service.getListById(cached.id), retained);
        expect(published, isEmpty);
      },
    );

    group('pre-draft pending description', () {
      const local = 'Curated video list: Local title';
      const generated = 'Curated video list: My videos';

      Future<void> restorePending(
        String? signed,
        String? queued, {
        List<List<String>> extraTags = const [],
      }) async {
        remote = await signedCuratedListFixture(
          cached.copyWith(description: signed, preservedTags: extraTags),
          LocalNostrSigner('1'.padLeft(64, '0')),
          olderBuildContent: true,
        );
        await reopen(
          CuratedList.fromJson(
            cached
                .copyWith(
                  nostrEventId: remote.id,
                  pendingRepublish: true,
                )
                .toJson()
              ..['description'] = queued,
          ),
        );
        answer(
          () async => (events: <Event>[], timedOut: true, noRelays: false),
        );
      }

      for (final renamed in [false, true]) {
        test('empty signed tag proves the matching body is a local edit '
            '(renamed: $renamed)', () async {
          await restorePending(
            null,
            generated,
            extraTags: const [
              ['description', ''],
            ],
          );
          expect(remote.content, generated);
          expect(remote.tags, contains(equals(['description', ''])));
          if (renamed) {
            await service.updateList(listId: cached.id, name: 'Renamed');
            restart();
          }
          final pending = service.getListById(cached.id)!;
          expect(pending.localEditDraft, renamed ? isNotNull : isNull);
          expect(pending.unresolvedDescription, generated);
          answer(
            () async => (events: [remote], timedOut: false, noRelays: false),
          );
          expect(await service.retryListSync(cached.id), isTrue);
          expect(published.single.content, isEmpty);
          expect(
            published.single.tags,
            contains(equals(['description', generated])),
          );
          restart();
          final accepted = service.getListById(cached.id)!;
          expect(accepted.name, renamed ? 'Renamed' : cached.name);
          expect(accepted.description, generated);
          expect(accepted.unresolvedDescription, isNull);
        });

        test('background refresh keeps a newer empty revision in conflict '
            '(renamed: $renamed)', () async {
          await restorePending('Previous text', local);
          if (renamed) {
            await service.updateList(listId: cached.id, name: 'Renamed');
            restart();
          }
          final pending = service.getListById(cached.id)!;
          expect(pending.unresolvedDescription, local);
          expect(pending.localEditDraft, renamed ? isNotNull : isNull);
          expect(pending.name, renamed ? 'Renamed' : cached.name);
          final newer = await signedCuratedListFixture(
            cached.copyWith(
              updatedAt: DateTime.now().add(const Duration(minutes: 1)),
            ),
            LocalNostrSigner('1'.padLeft(64, '0')),
          );
          when(
            () => client.subscribe(
              any(),
              closeOnEose: true,
              onEose: any(named: 'onEose'),
            ),
          ).thenAnswer((i) => completedOwnedListSnapshot(i, [newer]));
          await service.fetchUserListsFromRelays(force: true);
          restart();
          final conflict = service.getListById(cached.id)!;
          expect(conflict, pending.copyWith(hasRelayConflict: true));
          expect(conflict.needsSync, isTrue);
          expect(published, isEmpty);
        });
      }

      for (final (signed, queued, expected) in <(String?, String?, String?)>[
        ('Previous text', local, local),
        ('Previous text', null, null),
        ('Previous text', 'Plain edit', 'Plain edit'),
        (null, local, local),
        (null, generated, null),
        (generated, generated, generated),
      ]) {
        test('matching revision after offline renames preserves '
            '$queued over $signed', () async {
          await restorePending(signed, queued);
          for (final name in ['Renamed', 'Final name']) {
            expect(
              await service.updateList(listId: cached.id, name: name),
              isFalse,
            );
            restart();
            expect(service.getListById(cached.id)!.name, name);
          }
          expect(published, isEmpty);
          answer(
            () async => (events: [remote], timedOut: false, noRelays: false),
          );
          expect(await service.retryListSync(cached.id), isTrue);
          expect(
            published.single.tags,
            contains(equals(['title', 'Final name'])),
          );
          expect(published.single.content, isEmpty);
          expect(
            published.single.tags.where((tag) => tag.first == 'description'),
            expected == null
                ? isEmpty
                : [
                    ['description', expected],
                  ],
          );
          final accepted = service.getListById(cached.id)!;
          expect(accepted.unresolvedDescription, isNull);
          expect(accepted.description, expected);
        });
      }
    });

    for (final origin in _RenameOrigin.values) {
      for (final tagged in [false, true]) {
        test(
          'empty read keeps a legacy rename pending until the signed '
          'description is known (tagged: $tagged, ${origin.name})',
          () async {
            const text = 'Curated video list: My videos';
            remote = await signedCuratedListFixture(
              cached.copyWith(description: tagged ? text : null),
              LocalNostrSigner('1'.padLeft(64, '0')),
              olderBuildContent: true,
            );
            expect(remote.content, text);
            // Both versions used to produce the same cached description.
            final oldRow = cached.copyWith(nostrEventId: remote.id).toJson()
              ..['description'] = text;
            answer(
              () async => (events: <Event>[], timedOut: false, noRelays: false),
            );
            if (origin != _RenameOrigin.current) {
              final desired = {...oldRow, 'name': 'Renamed'};
              await prefs.setString(
                CuratedListService.listsStorageKey,
                jsonEncode([
                  {
                    ...desired,
                    'pendingRepublish': true,
                    if (origin == _RenameOrigin.legacyDraft)
                      'localEditDraft': {
                        'version': 1,
                        'baseline': oldRow,
                        'desired': desired,
                      },
                  },
                ]),
              );
              restart();
              expect(await service.retryListSync(cached.id), isFalse);
            } else {
              await reopen(CuratedList.fromJson(oldRow));
              expect(service.getListById(cached.id)!.description, isNull);
              final saved = await service.updateList(
                listId: cached.id,
                name: 'Renamed',
              );
              expect(saved, isFalse);
            }
            expect(published, isEmpty);
            restart();
            expect(service.getListById(cached.id)!.name, 'Renamed');
            expect(await service.retryListSync(cached.id), isFalse);
            expect(published, isEmpty);

            answer(
              () async => (events: [remote], timedOut: false, noRelays: false),
            );
            expect(await service.retryListSync(cached.id), isTrue);
            expect(
              published.single.tags,
              contains(equals(['title', 'Renamed'])),
            );
            expect(published.single.content, isEmpty);
            expect(
              published.single.tags.where((tag) => tag.first == 'description'),
              tagged
                  ? [
                      ['description', text],
                    ]
                  : isEmpty,
            );
            expect(service.getListById(cached.id)!.name, 'Renamed');
          },
        );
      }
    }

    for (final olderBuildContent in [false, true]) {
      test(
        'offline description edits accept the original relay echo (older build: $olderBuildContent)',
        () async {
          remote = await signedCuratedListFixture(
            cached,
            LocalNostrSigner('1'.padLeft(64, '0')),
            olderBuildContent: olderBuildContent,
          );
          cached = cached.copyWith(nostrEventId: remote.id);
          await reopen(cached);
          answer(
            () async => (events: <Event>[], timedOut: true, noRelays: false),
          );
          expect(
            await service.updateList(
              listId: cached.id,
              description: 'Owner description',
            ),
            isFalse,
          );
          restart();
          answer(
            () async => (events: [remote], timedOut: false, noRelays: false),
          );
          expect(await service.retryListSync(cached.id), isTrue);
          expect(
            service.getListById(cached.id)!.description,
            'Owner description',
          );
        },
      );
    }

    for (final (initiallyPublic, pending) in [
      (true, false),
      (false, false),
      (true, true),
    ]) {
      test(
        'an outgoing permission echo before ACK stays recoverable '
        '(public=$initiallyPublic, pending=$pending)',
        () async {
          final signer = LocalNostrSigner('1'.padLeft(64, '0'));
          cached = cached.copyWith(isPublic: initiallyPublic);
          remote = await signedCuratedListFixture(cached, signer);
          cached = cached.copyWith(
            nostrEventId: remote.id,
            pendingRepublish: pending,
          );
          await reopen(cached);
          when(
            () => auth.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
              createdAt: any(named: 'createdAt'),
            ),
          ).thenAnswer((i) async {
            final event = Event(
              signedListFixtureOwner,
              i.namedArguments[#kind] as int,
              i.namedArguments[#tags] as List<List<String>>,
              i.namedArguments[#content] as String,
              createdAt: i.namedArguments[#createdAt] as int?,
            );
            await signer.signEvent(event);
            return event;
          });
          final sent = Completer<Event>();
          final ack = Completer<void>();
          when(() => client.publishEventAwaitOk(any())).thenAnswer((i) async {
            final event = i.positionalArguments.single as Event;
            if (event.kind == 5) return acceptedOutcome(event);
            if (!sent.isCompleted) {
              sent.complete(event);
              await ack.future;
            }
            return acceptedOutcome(event);
          });
          final saving = service.updateList(
            listId: cached.id,
            isPublic: !initiallyPublic,
          );
          final outgoing = await sent.future;
          expect(outgoing.isSigned, isTrue);
          final observed = Completer<void>();
          when(
            () => client.subscribe(
              any(),
              closeOnEose: true,
              onEose: any(named: 'onEose'),
            ),
          ).thenAnswer((i) async* {
            yield* completedOwnedListSnapshot(i, [outgoing]);
            if (!observed.isCompleted) observed.complete();
          });
          final refresh = service.fetchUserListsFromRelays(force: true);
          await observed.future;
          await pumpEventQueue();
          final conflictedBeforeAck = service
              .getListById(cached.id)!
              .hasRelayConflict;
          ack.complete();
          await saving;
          await refresh;
          expect(conflictedBeforeAck, isFalse);
          restart();
          answer(
            () async => (events: [outgoing], timedOut: false, noRelays: false),
          );
          expect(await service.retryListSync(cached.id), isTrue);
          expect(service.getListById(cached.id)!.isPublic, !initiallyPublic);
          expect(
            service.getListById(cached.id)!.hasPendingPermissionRecovery,
            isFalse,
          );
          expect(service.getListById(cached.id)!.hasRelayConflict, isFalse);
        },
      );
    }

    for (final unreadable in ['failed', 'incomplete', 'unknown']) {
      test(
        'inflight drafts never adopt unreadable conflicting private revisions ($unreadable)',
        () async {
          final signer = _ControlledDecryptSigner();
          when(() => client.signer).thenReturn(signer);
          final incoming = await signedCuratedListFixture(
            cached.copyWith(
              name: 'Remote conflict',
              isPublic: false,
              videoEventIds: [remoteVideo],
              updatedAt: DateTime.now().add(const Duration(seconds: 10)),
            ),
            signer,
          );
          signer.interceptedCiphertext = incoming.content;
          signer.decoded = unreadable == 'failed'
              ? null
              : unreadable == 'incomplete'
              ? jsonEncode([
                  ['e', remoteVideo],
                  17,
                ])
              : jsonEncode([
                  ['e', remoteVideo],
                  ['future', 'item'],
                ]);
          final entered = Completer<void>();
          final release = Completer<void>();
          when(
            () => auth.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
              createdAt: any(named: 'createdAt'),
            ),
          ).thenAnswer((i) async {
            final event = Event(
              signedListFixtureOwner,
              i.namedArguments[#kind] as int,
              i.namedArguments[#tags] as List<List<String>>,
              i.namedArguments[#content] as String,
              createdAt: i.namedArguments[#createdAt] as int?,
            );
            await signer.signEvent(event);
            entered.complete();
            await release.future;
            return event;
          });
          final saving = service.updateList(
            listId: cached.id,
            name: 'Draft name',
          );
          await entered.future;
          final before = service.getListById(cached.id)!;
          when(
            () => client.subscribe(
              any(),
              closeOnEose: true,
              onEose: any(named: 'onEose'),
            ),
          ).thenAnswer((i) => completedOwnedListSnapshot(i, [incoming]));
          await service.fetchUserListsFromRelays(force: true);
          final observed = service.getListById(cached.id)!;
          release.complete();
          expect(await saving, isFalse);
          expect(observed, before);
          expect(published, isEmpty);
          restart();
          expect(
            service.getListById(cached.id),
            before.copyWith(pendingRepublish: true),
          );
          expect(
            prefs.getString(
              CuratedListRelayEvidence.storageKey(
                signedListFixtureOwner,
                cached.id,
              ),
            ),
            contains(incoming.id),
          );
        },
      );
    }

    test('adding preserves a video added on another device', () async {
      expect(await service.addVideoToList(cached.id, addedVideo), isTrue);
      expect(publishedVideos(), [firstVideo, remoteVideo, addedVideo]);
    });

    test('removing preserves unrelated relay-only videos', () async {
      expect(await service.removeVideoFromList(cached.id, firstVideo), isTrue);
      expect(publishedVideos(), [remoteVideo]);
    });

    test('metadata edits preserve relay-only videos', () async {
      expect(
        await service.updateList(listId: cached.id, name: 'New name'),
        isTrue,
      );
      expect(publishedVideos(), [firstVideo, remoteVideo]);
    });

    for (final isPublic in [true, false]) {
      test(
        'renaming a cached ${isPublic ? 'public' : 'private'} list '
        'recovers tags from the same relay revision',
        () async {
          final signer = LocalNostrSigner('1'.padLeft(64, '0'));
          const marker = ['series', 'true'];
          final person = ['p', 'e' * 64];
          final legacy = cached.copyWith(isPublic: isPublic);
          remote = await signedCuratedListFixture(
            legacy.copyWith(
              preservedTags: [marker],
              preservedPrivateTags: [if (!isPublic) person],
            ),
            signer,
          );
          await reopen(legacy.copyWith(nostrEventId: remote.id));

          expect(
            await service.updateList(listId: cached.id, name: 'New name'),
            isTrue,
          );

          final event = published.single;
          expect(event.tags, anyElement(equals(marker)));
          if (!isPublic) {
            expect(event.tags, isNot(anyElement(equals(person))));
            final sealed = await signer.nip44Decrypt(
              signedListFixtureOwner,
              event.content,
            );
            expect(jsonDecode(sealed!), anyElement(equals(person)));
          }
        },
      );
    }

    group('picker selections made before a list becomes a series', () {
      late SelectListCubit picker;

      setUp(() async {
        remote = await signedCuratedListFixture(
          cached.copyWith(
            updatedAt: cached.updatedAt.add(const Duration(seconds: 10)),
            preservedTags: const [
              ['series', 'true'],
            ],
          ),
          LocalNostrSigner('1'.padLeft(64, '0')),
        );
        picker = SelectListCubit(
          service: service,
          videoEventId: addedVideo,
          currentOwnerPubkey: () => signedListFixtureOwner,
        );
        addTearDown(picker.close);
        expect(picker.state.lists.map((list) => list.id), contains(cached.id));
        picker.toggled(cached.id);
        expect(picker.state.listIdsToAdd, contains(cached.id));
      });

      test(
        'a fresh series revision prevents the add from publishing',
        () async {
          expect(await picker.submitted(), SelectListStatus.failure);
          expect(service.getListById(cached.id)!.isSeries, isTrue);
          expect(published, isEmpty);
        },
      );

      test(
        'retry holds an offline add when the list became a series',
        () async {
          answer(
            () async => (events: <Event>[], timedOut: true, noRelays: false),
          );

          await picker.submitted();

          final draft = service.getListById(cached.id)!;
          expect(
            draft.localEditDraft?.desired.videoEventIds,
            contains(addedVideo),
          );
          expect(published, isEmpty);
          answer(
            () async => (events: [remote], timedOut: false, noRelays: false),
          );

          expect(await service.retryListSync(cached.id), isFalse);
          expect(service.getListById(cached.id)!.hasRelayConflict, isTrue);
          expect(published, isEmpty);
        },
      );
    });

    test(
      'a removal through Add to list is refused once the list is a series',
      () async {
        remote = await signedCuratedListFixture(
          cached.copyWith(
            updatedAt: cached.updatedAt.add(const Duration(seconds: 10)),
            preservedTags: const [
              ['series', 'true'],
            ],
          ),
          LocalNostrSigner('1'.padLeft(64, '0')),
        );

        expect(
          await service.removeVideoFromList(
            cached.id,
            firstVideo,
            allowSeries: false,
          ),
          isFalse,
        );
        expect(service.getListById(cached.id)!.videoEventIds, [firstVideo]);
        expect(published, isEmpty);
      },
    );

    group('a list whose d tag is empty', () {
      setUp(() async {
        await reopen(cached.copyWith(id: ''));
        // As the real client does: readCurrentVersion refuses an empty d tag.
        when(
          () => client.readCurrentVersion(
            kind: 30005,
            pubkey: any(named: 'pubkey'),
            dTag: '',
            timeout: any(named: 'timeout'),
          ),
        ).thenThrow(ArgumentError.value('', 'dTag'));
      });

      test(
        'retains its saved draft without stopping other startup backups',
        () async {
          final baseline = cached.copyWith(id: '');
          final edited = baseline.copyWith(name: 'Saved edit');
          final pending = edited.copyWith(
            pendingRepublish: true,
            localEditDraft: CuratedListEditDraft(
              baseline: baseline,
              desired: edited,
            ),
          );
          final unpublished = cached.copyWith(clearNostrEventId: true);
          await prefs.setString(
            CuratedListService.listsStorageKey,
            jsonEncode([pending.toJson(), unpublished.toJson()]),
          );
          restart();
          when(
            () => client.subscribe(
              any(),
              closeOnEose: true,
              onEose: any(named: 'onEose'),
            ),
          ).thenAnswer((i) => completedOwnedListSnapshot(i, []));
          answer(
            () async => (events: <Event>[], timedOut: false, noRelays: false),
          );

          await service.fetchUserListsFromRelays(force: true);

          expect(
            published.single.tags,
            contains(equals(['d', unpublished.id])),
          );
          expect(service.getListById(baseline.authorScopedId), pending);
        },
      );

      test('an edit is refused before the read and keeps no draft', () async {
        expect(await service.addVideoToList('', addedVideo), isFalse);

        final row = service.getListById('')!;
        expect(row.videoEventIds, [firstVideo]);
        expect(row.localEditDraft, isNull);
        expect(published, isEmpty);
        verifyNever(
          () => client.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: '',
            timeout: any(named: 'timeout'),
          ),
        );
      });
    });

    group('tags only the relay copy has', () {
      const preserved = [
        ['series', 'true'],
        ['L', 'video.divine'],
        ['l', 'series', 'video.divine'],
      ];
      final person = 'e' * 64;

      setUp(() async {
        remote = await signedCuratedListFixture(
          cached.copyWith(
            videoEventIds: [firstVideo, remoteVideo],
            updatedAt: cached.updatedAt.add(const Duration(seconds: 10)),
            preservedTags: [
              ...preserved,
              ['p', person],
            ],
          ),
          LocalNostrSigner('1'.padLeft(64, '0')),
        );
      });

      final edits = <String, Future<bool> Function(CuratedListService)>{
        'renaming': (service) =>
            service.updateList(listId: 'playlist', name: 'New name'),
        'describing': (service) =>
            service.updateList(listId: 'playlist', description: 'Episodes'),
        'adding': (service) => service.addVideoToList('playlist', addedVideo),
        'removing': (service) =>
            service.removeVideoFromList('playlist', firstVideo),
        'reordering': (service) =>
            service.reorderVideos('playlist', [remoteVideo, firstVideo]),
      };
      for (final MapEntry(key: name, value: edit) in edits.entries) {
        test('survive $name', () async {
          expect(await edit(service), isTrue);

          final tags = published.single.tags;
          expect(
            tags,
            containsAllInOrder([
              ...preserved,
              ['p', person],
            ]),
          );
          expect(tags.where((tag) => tag.first == 'series'), hasLength(1));
          expect(
            tags.indexWhere((tag) => tag.first == 'series'),
            greaterThan(tags.indexWhere((tag) => tag.first == 'playorder')),
          );
        });
      }

      test(
        'stay public when the list is made private, people sealed',
        () async {
          expect(
            await service.updateList(listId: cached.id, isPublic: false),
            isTrue,
          );

          final event = published.firstWhere((event) => event.kind == 30005);
          expect(event.tags, containsAllInOrder(preserved));
          expect(event.tags.any((tag) => tag.first == 'p'), isFalse);
          final sealed = await LocalNostrSigner(
            '1'.padLeft(64, '0'),
          ).nip44Decrypt(signedListFixtureOwner, event.content);
          expect(jsonDecode(sealed!), [
            ['e', firstVideo],
            ['e', remoteVideo],
            ['p', person],
          ]);
        },
      );
    });

    test(
      'collaborator edits preserve people added on another device',
      () async {
        cached = cached.copyWith(
          isCollaborative: true,
          allowedCollaborators: [firstVideo],
        );
        remote = await signedCuratedListFixture(
          cached.copyWith(
            allowedCollaborators: [firstVideo, remoteVideo],
            updatedAt: cached.updatedAt.add(const Duration(seconds: 10)),
          ),
          LocalNostrSigner('1'.padLeft(64, '0')),
        );
        await reopen(cached);
        expect(
          await service.updateList(
            listId: cached.id,
            isCollaborative: true,
            allowedCollaborators: [firstVideo, addedVideo],
          ),
          isTrue,
        );
        expect(
          published.single.tags
              .where((tag) => tag.first == 'collaborator')
              .map((tag) => tag[1]),
          [firstVideo, remoteVideo, addedVideo],
        );
      },
    );

    test(
      'collaborator draft keeps its baseline across a background refresh',
      () async {
        cached = cached.copyWith(
          isCollaborative: true,
          allowedCollaborators: [firstVideo],
        );
        remote = await signedCuratedListFixture(
          cached.copyWith(
            allowedCollaborators: [firstVideo, remoteVideo],
            updatedAt: cached.updatedAt.add(const Duration(seconds: 10)),
          ),
          LocalNostrSigner('1'.padLeft(64, '0')),
        );
        await reopen(cached);
        final cubit = CuratedListInfoCubit(
          resolveService: () => service,
          currentOwnerPubkey: () => signedListFixtureOwner,
          existingList: cached,
        );
        addTearDown(cubit.close);
        cubit.collaboratorsPicked(
          offered: {firstVideo, addedVideo},
          picked: {firstVideo, addedVideo},
        );
        when(
          () => client.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((i) => completedOwnedListSnapshot(i, [remote]));
        await service.fetchUserListsFromRelays(force: true);
        cubit.refreshRecoveryReadOnly();
        await cubit.submitted();
        expect(cubit.state.status, CuratedListInfoStatus.saved);
        expect(
          service.getListById(cached.id)!.allowedCollaborators,
          [firstVideo, remoteVideo, addedVideo],
        );
      },
    );

    test(
      'equal-second relay winner supplies the members before editing',
      () async {
        cached = cached.copyWith(
          updatedAt: remote.createdAtDateTime,
          nostrEventId: 'f' * 64,
        );
        service.dispose();
        await prefs.setString(
          CuratedListService.listsStorageKey,
          jsonEncode([cached.toJson()]),
        );
        service = CuratedListService(
          nostrService: client,
          authService: auth,
          prefs: prefs,
        );
        expect(await service.addVideoToList(cached.id, addedVideo), isTrue);
        expect(publishedVideos(), [firstVideo, remoteVideo, addedVideo]);
      },
    );

    test('a stale reorder cannot remove a relay-only video', () async {
      expect(await service.reorderVideos(cached.id, [firstVideo]), isFalse);
      expect(published, isEmpty);
      expect(service.getListById(cached.id)!.videoEventIds, [
        firstVideo,
        remoteVideo,
      ]);
    });

    for (final result in <_Read>[
      (events: <Event>[], timedOut: true, noRelays: false),
      (events: <Event>[], timedOut: false, noRelays: true),
    ]) {
      test(
        'inconclusive relay read retains a durable draft: $result',
        () async {
          answer(() async => result);
          expect(await service.addVideoToList(cached.id, addedVideo), isFalse);
          expect(published, isEmpty);
          expect(service.getListById(cached.id)!.videoEventIds, [
            firstVideo,
            addedVideo,
          ]);
          expect(service.getListById(cached.id)!.needsSync, isTrue);
          restart();
          expect(service.getListById(cached.id)!.videoEventIds, [
            firstVideo,
            addedVideo,
          ]);
          answer(
            () async => (events: [remote], timedOut: false, noRelays: false),
          );
          expect(await service.retryListSync(cached.id), isTrue);
          expect(publishedVideos(), [firstVideo, remoteVideo, addedVideo]);
        },
      );
    }

    test('partial events do not authorize replacement', () async {
      answer(() async => (events: [remote], timedOut: true, noRelays: false));
      expect(
        await service.updateList(listId: cached.id, name: 'New name'),
        isFalse,
      );
      expect(published, isEmpty);
      expect(service.getListById(cached.id)!.name, 'New name');
      expect(service.getListById(cached.id)!.needsSync, isTrue);
    });

    test(
      'edit waits for the relay before changing local or remote state',
      () async {
        final readStarted = Completer<void>();
        final read = Completer<_Read>();
        answer(() {
          readStarted.complete();
          return read.future;
        });
        final saving = service.addVideoToList(cached.id, addedVideo);
        await readStarted.future.timeout(const Duration(seconds: 2));
        expect(published, isEmpty);
        expect(service.getListById(cached.id), cached);
        read.complete((events: [remote], timedOut: false, noRelays: false));
        expect(await saving, isTrue);
        expect(publishedVideos(), [firstVideo, remoteVideo, addedVideo]);
      },
    );

    test('retiring the session during a relay read cancels the edit', () async {
      final readStarted = Completer<void>();
      final read = Completer<_Read>();
      answer(() {
        readStarted.complete();
        return read.future;
      });
      final saving = service.addVideoToList(cached.id, addedVideo);
      await readStarted.future.timeout(const Duration(seconds: 2));
      service.dispose();
      read.complete((events: [remote], timedOut: false, noRelays: false));
      expect(await saving, isFalse);
      expect(published, isEmpty);
    });

    for (final localVideos in <List<String>>[
      [firstVideo, addedVideo],
      [],
    ]) {
      test(
        'pending edit retains both copies on relay conflict: $localVideos',
        () async {
          final pending = cached.copyWith(
            videoEventIds: localVideos,
            pendingRepublish: true,
            updatedAt: DateTime.now().toUtc(),
          );
          await reopen(pending);
          expect(await service.retryListSync(cached.id), isFalse);
          expect(published, isEmpty);
          expect(
            service.getListById(cached.id),
            pending.copyWith(hasRelayConflict: true),
          );
        },
      );
    }

    test(
      'background refresh preserves a conflicting pending local edit',
      () async {
        final pending = cached.copyWith(
          videoEventIds: [firstVideo, addedVideo],
          pendingRepublish: true,
          updatedAt: DateTime.now().toUtc(),
        );
        await reopen(pending);
        when(
          () => client.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((i) => completedOwnedListSnapshot(i, [remote]));
        await service.fetchUserListsFromRelays(force: true);
        expect(published, isEmpty);
        expect(
          service.getListById(cached.id),
          pending.copyWith(hasRelayConflict: true),
        );
      },
    );

    test(
      'a matching relay echo permits retry after acknowledgement was lost',
      () async {
        final pending = cached.copyWith(
          videoEventIds: [firstVideo, remoteVideo],
          pendingRepublish: true,
          updatedAt: DateTime.now().toUtc(),
        );
        await reopen(pending);
        expect(await service.retryListSync(cached.id), isTrue);
        expect(publishedVideos(), [firstVideo, remoteVideo]);
      },
    );

    test(
      'a local clock ahead of an unseen relay revision cannot authorize a write',
      () async {
        await reopen(cached.copyWith(updatedAt: DateTime.now().toUtc()));
        expect(await service.addVideoToList(cached.id, addedVideo), isFalse);
        expect(published, isEmpty);
      },
    );

    for (final remoteAheadOfDraft in [false, true]) {
      test(
        'a relay change during signing prevents a stale send (ahead=$remoteAheadOfDraft)',
        () async {
          final signer = LocalNostrSigner('1'.padLeft(64, '0'));
          final base = await signedCuratedListFixture(cached, signer);
          await reopen(cached.copyWith(nostrEventId: base.id));
          answer(
            () async => (events: [base], timedOut: false, noRelays: false),
          );
          if (remoteAheadOfDraft) {
            remote = await signedCuratedListFixture(
              cached.copyWith(
                videoEventIds: [firstVideo, remoteVideo],
                updatedAt: DateTime.now().add(const Duration(seconds: 10)),
              ),
              signer,
            );
          }
          final entered = Completer<void>();
          final release = Completer<void>();
          when(
            () => auth.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
              createdAt: any(named: 'createdAt'),
            ),
          ).thenAnswer((i) async {
            entered.complete();
            await release.future;
            final event = Event(
              signedListFixtureOwner,
              i.namedArguments[#kind] as int,
              i.namedArguments[#tags] as List<List<String>>,
              i.namedArguments[#content] as String,
              createdAt: i.namedArguments[#createdAt] as int?,
            );
            await signer.signEvent(event);
            return event;
          });
          final saving = service.updateList(
            listId: cached.id,
            name: 'Draft name',
          );
          await entered.future;
          final observed = Completer<void>();
          when(
            () => client.subscribe(
              any(),
              closeOnEose: true,
              onEose: any(named: 'onEose'),
            ),
          ).thenAnswer((i) async* {
            yield* completedOwnedListSnapshot(i, [remote]);
            if (!observed.isCompleted) observed.complete();
          });
          final refresh = service.fetchUserListsFromRelays(force: true);
          await observed.future;
          await pumpEventQueue();
          release.complete();
          expect(await saving, isFalse);
          await refresh;
          expect(published, isEmpty);
          expect(service.getListById(cached.id)!.name, 'Draft name');
          expect(
            service.getListById(cached.id)!.localEditDraft!.desired.name,
            'Draft name',
          );
          restart();
          expect(service.getListById(cached.id)!.name, 'Draft name');
          expect(
            service.getListById(cached.id)!.localEditDraft!.desired.name,
            'Draft name',
          );
        },
      );
    }
  });
  group('a series cover picked offline and replayed by a retry', () {
    late String first;
    late String second;
    late CuratedList series;
    late LocalNostrSigner signer;

    setUp(() async {
      first = '34236:$signedListFixtureOwner:first';
      second = '34236:$signedListFixtureOwner:second';
      signer = LocalNostrSigner('1'.padLeft(64, '0'));
      series = cached.copyWith(
        videoEventIds: [first, second],
        preservedTags: const [
          ['series', 'true'],
        ],
      );
      await reopen(series);
      answer(() async => (events: <Event>[], timedOut: true, noRelays: false));
      expect(
        await service.updateList(
          listId: series.id,
          thumbnailEventId: second,
          imageUrl: '',
        ),
        isFalse,
      );
      expect(service.getListById(series.id)!.thumbnailEventId, second);
      expect(published, isEmpty);
    });

    Future<void> retryAgainst(CuratedList remoteSeries) async {
      final event = await signedCuratedListFixture(
        remoteSeries.copyWith(updatedAt: remote.createdAtDateTime),
        signer,
      );
      answer(() async => (events: [event], timedOut: false, noRelays: false));
      expect(await service.retryListSync(series.id), isTrue);
    }

    test('drops it when another copy removed its episode', () async {
      await retryAgainst(series.copyWith(videoEventIds: [first]));

      expect(
        published.single.tags.where((tag) => tag.first == 'thumbnail'),
        isEmpty,
      );
      final saved = service.getListById(series.id)!;
      expect(saved.videoEventIds, [first]);
      expect(saved.thumbnailEventId, isNull);
      expect(saved.localEditDraft, isNull);
    });

    test('drops it when another copy made the series private', () async {
      await retryAgainst(series.copyWith(isPublic: false));

      final saved = service.getListById(series.id)!;
      expect(saved.isPublic, isFalse);
      expect(saved.thumbnailEventId, isNull);
      expect(saved.localEditDraft?.desired.thumbnailEventId, isNull);
    });

    test('keeps it when its episode is still in the series', () async {
      await retryAgainst(series.copyWith(name: 'Renamed elsewhere'));

      expect(
        published.single.tags.where((tag) => tag.first == 'thumbnail'),
        [
          ['thumbnail', second],
        ],
      );
      expect(service.getListById(series.id)!.thumbnailEventId, second);
    });
  });
}
