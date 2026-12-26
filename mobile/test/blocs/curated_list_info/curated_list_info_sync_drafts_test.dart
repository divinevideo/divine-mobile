// ABOUTME: Verifies saved sync updates preserve unsaved list editor values.
// ABOUTME: Covers permission baselines, account fences and replaced services.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/curated_list_info/curated_list_info_cubit.dart';
import 'package:openvine/services/curated_list_service.dart';

class _Service extends Mock implements CuratedListService {
  @override
  bool recoveryNeedsRepair = false;
}

void main() {
  final owner = 'a' * 64;
  final bob = 'b' * 64;
  final carol = 'c' * 64;

  CuratedList list({
    bool isPublic = true,
    List<String> collaborators = const [],
    bool pending = true,
  }) => CuratedList(
    id: 'sync-drafts',
    name: 'Original',
    description: 'Saved description',
    pubkey: owner,
    videoEventIds: const [],
    createdAt: DateTime.utc(2026),
    updatedAt: DateTime.utc(2026),
    isPublic: isPublic,
    isCollaborative: collaborators.isNotEmpty,
    allowedCollaborators: collaborators,
    pendingRepublish: pending,
  );

  CuratedListInfoCubit editor(_Service service, CuratedList existing) =>
      CuratedListInfoCubit(
        resolveService: () => service,
        currentOwnerPubkey: () => owner,
        existingList: existing,
      );

  group('explicit conflict recovery', () {
    test(
      'an unconfirmed permission draft can be explicitly discarded',
      () async {
        final service = _Service();
        final baseline = list(isPublic: false, pending: false);
        var current = baseline.copyWith(
          localEditDraft: CuratedListEditDraft(
            baseline: baseline,
            desired: baseline.copyWith(isPublic: true),
          ),
        );
        when(() => service.getListById(any())).thenAnswer((_) => current);
        when(
          () => service.discardLocalEditsAndAdoptRelay(baseline.authorScopedId),
        ).thenAnswer((_) async {
          current = baseline;
          return true;
        });
        final cubit = editor(service, current);
        addTearDown(cubit.close);
        expect(cubit.state.permissionDraftPending, isTrue);
        expect(cubit.state.hasRelayConflict, isFalse);
        cubit.requestDiscardDraft();
        expect(cubit.state.confirmDiscardDraft, isTrue);
        await cubit.discardDraftAndAdoptRelay();
        expect(cubit.state.permissionDraftPending, isFalse);
        expect(cubit.state.isPublic, isFalse);
        expect(cubit.state.canEdit, isTrue);
        verifyNever(() => service.retryListSync(any()));
      },
    );

    test(
      'adoption clears collaborator intent before a metadata-only save',
      () async {
        final service = _Service();
        final opening = list(collaborators: [bob], pending: false);
        var current = opening;
        when(() => service.getListById(any())).thenAnswer((_) => current);
        when(
          () => service.discardLocalEditsAndAdoptRelay(opening.authorScopedId),
        ).thenAnswer((_) async {
          current = list(collaborators: [carol], pending: false);
          return true;
        });
        final writes = <Invocation>[];
        when(
          () => service.updateListWithResult(
            listId: any(named: 'listId'),
            name: any(named: 'name'),
            description: any(named: 'description'),
            isPublic: any(named: 'isPublic'),
            isCollaborative: any(named: 'isCollaborative'),
            allowedCollaborators: any(named: 'allowedCollaborators'),
            previousAllowedCollaborators: any(
              named: 'previousAllowedCollaborators',
            ),
            onLocalSaved: any(named: 'onLocalSaved'),
            onPublicationUnconfirmed: any(named: 'onPublicationUnconfirmed'),
          ),
        ).thenAnswer((invocation) async {
          writes.add(invocation);
          return const CuratedListUpdateResult.saved();
        });
        final cubit = editor(service, opening);
        addTearDown(cubit.close);
        cubit.collaboratorsPicked(offered: {bob, carol}, picked: {carol});
        current = opening.copyWith(hasRelayConflict: true);
        cubit.requestDiscardDraft();
        expect(cubit.state.confirmDiscardDraft, isTrue);
        await cubit.discardDraftAndAdoptRelay();
        expect(cubit.state.canEdit, isTrue);
        expect(cubit.state.collaboratorPubkeys, [carol]);
        expect(cubit.state.collaboratorsEdited, isFalse);

        cubit.nameChanged('Metadata only');
        await cubit.submitted();

        expect(writes, hasLength(1));
        expect(writes.single.namedArguments[#allowedCollaborators], isNull);
        expect(
          writes.single.namedArguments[#previousAllowedCollaborators],
          isNull,
        );
        expect(writes.single.namedArguments[#isCollaborative], isNull);
      },
    );

    test(
      'a tag edit after adoption is compared with the adopted tags',
      () async {
        final service = _Service();
        CuratedList series(List<String> tags) => list(pending: false).copyWith(
          tags: tags,
          preservedTags: const [
            ['series', 'true'],
          ],
        );
        final opening = series(const ['cooking']);
        var current = opening;
        when(() => service.getListById(any())).thenAnswer((_) => current);
        when(
          () => service.discardLocalEditsAndAdoptRelay(opening.authorScopedId),
        ).thenAnswer((_) async {
          current = series(const ['travel']);
          return true;
        });
        final writes = <Invocation>[];
        when(
          () => service.updateListWithResult(
            listId: any(named: 'listId'),
            name: any(named: 'name'),
            description: any(named: 'description'),
            tags: any(named: 'tags'),
            onLocalSaved: any(named: 'onLocalSaved'),
            onPublicationUnconfirmed: any(named: 'onPublicationUnconfirmed'),
          ),
        ).thenAnswer((invocation) async {
          writes.add(invocation);
          return const CuratedListUpdateResult.saved();
        });
        final cubit = editor(service, opening);
        addTearDown(cubit.close);
        current = opening.copyWith(hasRelayConflict: true);
        cubit.requestDiscardDraft();
        await cubit.discardDraftAndAdoptRelay();
        expect(cubit.state.episodeTags, ['travel']);

        // Back to the tags the sheet opened with: still an edit, since the
        // series now holds others.
        cubit.episodeTagsChanged(const ['cooking']);
        await cubit.submitted();

        expect(writes, hasLength(1));
        expect(writes.single.namedArguments[#tags], ['cooking']);
      },
    );

    for (final nameEdited in [true, false]) {
      test(
        'unchanged draft metadata follows accepted remote fields through Sync and Save (nameEdited=$nameEdited)',
        () async {
          final service = _Service();
          final baseline = list();
          final desired = baseline.copyWith(
            name: nameEdited ? 'Local name' : baseline.name,
            description: nameEdited
                ? baseline.description
                : 'Local description',
          );
          var current = baseline.copyWith(
            name: nameEdited ? baseline.name : 'Remote name',
            description: nameEdited
                ? 'Remote description'
                : baseline.description,
            hasRelayConflict: true,
            localEditDraft: CuratedListEditDraft(
              baseline: baseline,
              desired: desired,
            ),
          );
          when(() => service.getListById(current.authorScopedId))
              .thenAnswer((_) => current);
          when(() => service.retryListSync(current.authorScopedId))
              .thenAnswer((_) async {
                current = current.copyWith(
                  name: nameEdited ? desired.name : current.name,
                  description: nameEdited
                      ? current.description
                      : desired.description,
                  clearLocalEditDraft: true,
                  hasRelayConflict: false,
                  pendingRepublish: false,
                );
                return true;
              });
          String? savedName;
          String? savedDescription;
          when(
            () => service.updateListWithResult(
              listId: any(named: 'listId'),
              name: any(named: 'name'),
              description: any(named: 'description'),
              isPublic: any(named: 'isPublic'),
              isCollaborative: any(named: 'isCollaborative'),
              allowedCollaborators: any(named: 'allowedCollaborators'),
              previousAllowedCollaborators: any(
                named: 'previousAllowedCollaborators',
              ),
              onLocalSaved: any(named: 'onLocalSaved'),
              onPublicationUnconfirmed: any(named: 'onPublicationUnconfirmed'),
            ),
          ).thenAnswer((i) async {
            savedName = i.namedArguments[#name] as String?;
            savedDescription = i.namedArguments[#description] as String?;
            return const CuratedListUpdateResult.saved();
          });
          final cubit = editor(service, current);
          addTearDown(cubit.close);
          final expectedName = nameEdited ? 'Local name' : 'Remote name';
          final expectedDescription = nameEdited
              ? 'Remote description'
              : 'Local description';
          expect(cubit.state.name, expectedName);
          expect(cubit.state.description, expectedDescription);
          await cubit.retrySync();
          expect(cubit.state.name, expectedName);
          expect(cubit.state.description, expectedDescription);
          await cubit.submitted();
          expect(savedName, expectedName);
          // Keep the remote text visible without resubmitting it on a rename.
          expect(savedDescription, nameEdited ? null : expectedDescription);
        },
      );
    }

    test(
      'conflicting remote metadata does not hide a saved description clear',
      () {
        final service = _Service();
        final baseline = list();
        final current = baseline.copyWith(
          name: 'Remote name',
          description: 'Remote description',
          hasRelayConflict: true,
          localEditDraft: CuratedListEditDraft(
            baseline: baseline,
            desired: baseline.copyWith(
              name: 'Local name',
              clearDescription: true,
            ),
          ),
        );
        final cubit = editor(service, current);
        addTearDown(cubit.close);
        expect(cubit.state.name, 'Local name');
        expect(cubit.state.description, isEmpty);
        expect(cubit.state.hasRelayConflict, isTrue);
      },
    );
    test('confirmation is required and cancel preserves the draft', () async {
      final service = _Service();
      final pending = list().copyWith(hasRelayConflict: true);
      when(() => service.getListById(pending.authorScopedId))
          .thenReturn(pending);
      final cubit = editor(service, pending);
      addTearDown(cubit.close);
      expect(cubit.state.canEdit, isFalse);
      await cubit.discardDraftAndAdoptRelay();
      verifyNever(() => service.discardLocalEditsAndAdoptRelay(any()));
      cubit.requestDiscardDraft();
      expect(cubit.state.confirmDiscardDraft, isTrue);
      cubit.cancelDiscardDraft();
      expect(cubit.state.confirmDiscardDraft, isFalse);
      expect(cubit.state.name, 'Original');
      expect(cubit.state.hasRelayConflict, isTrue);
    });

    test(
      'failed adoption retains the draft and confirmation for retry',
      () async {
        final service = _Service();
        final pending = list().copyWith(hasRelayConflict: true);
        when(() => service.getListById(pending.authorScopedId))
            .thenReturn(pending);
        when(
          () => service.discardLocalEditsAndAdoptRelay(pending.authorScopedId),
        ).thenAnswer((_) async => false);
        final cubit = editor(service, pending);
        addTearDown(cubit.close);
        cubit.requestDiscardDraft();
        await cubit.discardDraftAndAdoptRelay();
        expect(cubit.state.status, CuratedListInfoStatus.failure);
        expect(cubit.state.name, 'Original');
        expect(cubit.state.hasRelayConflict, isTrue);
        expect(cubit.state.confirmDiscardDraft, isTrue);
      },
    );

    test(
      'session change while adopting cannot replace another account form',
      () async {
        final service = _Service();
        final pending = list().copyWith(hasRelayConflict: true);
        final completer = Completer<bool>();
        var activeOwner = owner;
        when(() => service.getListById(pending.authorScopedId))
            .thenReturn(pending);
        when(
          () => service.discardLocalEditsAndAdoptRelay(pending.authorScopedId),
        ).thenAnswer((_) => completer.future);
        final cubit = CuratedListInfoCubit(
          resolveService: () => service,
          currentOwnerPubkey: () => activeOwner,
          existingList: pending,
        );
        addTearDown(cubit.close);
        cubit.requestDiscardDraft();
        final adopting = cubit.discardDraftAndAdoptRelay();
        activeOwner = bob;
        completer.complete(true);
        await adopting;
        expect(cubit.state.name, 'Original');
        expect(cubit.state.hasRelayConflict, isTrue);
        expect(cubit.isSessionCurrent, isFalse);
      },
    );
  });

  group('submitted private conversion', () {
    test(
      'private conversion rejection preserves every draft and saved baseline',
      () async {
        final service = _Service();
        final saved = list(collaborators: [bob], pending: false);
        when(() => service.getListById(saved.authorScopedId)).thenReturn(saved);
        when(
          () => service.updateListWithResult(
            listId: saved.authorScopedId,
            name: any(named: 'name'),
            description: any(named: 'description'),
            isPublic: any(named: 'isPublic'),
            isCollaborative: any(named: 'isCollaborative'),
            allowedCollaborators: any(named: 'allowedCollaborators'),
            onLocalSaved: any(named: 'onLocalSaved'),
            onPublicationUnconfirmed: any(named: 'onPublicationUnconfirmed'),
            previousAllowedCollaborators: any(
              named: 'previousAllowedCollaborators',
            ),
          ),
        ).thenAnswer(
          (_) async => const CuratedListUpdateResult.privateListFull(),
        );
        final cubit = editor(service, saved);
        addTearDown(cubit.close);
        cubit
          ..nameChanged('Unsaved name')
          ..descriptionChanged('Unsaved description')
          ..collaboratorsPicked(offered: {bob, carol}, picked: {carol})
          ..visibilityChanged(isPublic: false);
        await cubit.submitted();
        expect(cubit.state.status, CuratedListInfoStatus.privateListFull);
        expect(cubit.state.canClose, isFalse);
        expect(cubit.state.canEdit, isTrue);
        expect(cubit.state.needsSync, isFalse);
        expect(cubit.state.permissionRecoveryPending, isFalse);
        expect(cubit.state.name, 'Unsaved name');
        expect(cubit.state.description, 'Unsaved description');
        expect(cubit.state.isPublic, isFalse);
        expect(cubit.state.collaboratorPubkeys, [carol]);
        expect(cubit.state.wasPublic, isTrue);
        cubit.refreshRecoveryReadOnly();
        expect(cubit.state.status, CuratedListInfoStatus.privateListFull);
        expect(cubit.state.isPublic, isFalse);
        expect(cubit.state.collaboratorPubkeys, [carol]);
        expect(service.getListById(saved.authorScopedId), same(saved));
        verifyNever(() => service.retryListSync(any()));
      },
    );
  });

  group('syncRequested saved work', () {
    test(
      'Sync retries saved work without saving or dropping draft fields',
      () async {
        final service = _Service();
        final saved = list(collaborators: [bob]);
        var current = saved;
        when(() => service.getListById(saved.authorScopedId))
            .thenAnswer((_) => current);
        when(() => service.retryListSync(saved.authorScopedId))
            .thenAnswer((_) async {
              current = saved.copyWith(pendingRepublish: false);
              return true;
            });
        final cubit = editor(service, saved);
        addTearDown(cubit.close);
        cubit
          ..nameChanged('Draft name')
          ..descriptionChanged('Draft description')
          ..visibilityChanged(isPublic: false)
          ..collaboratorsPicked(offered: {bob, carol}, picked: {carol});

        await cubit.retrySync();

        expect(cubit.state.name, 'Draft name');
        expect(cubit.state.description, 'Draft description');
        expect(cubit.state.isPublic, isFalse);
        expect(cubit.state.collaboratorPubkeys, [carol]);
        expect(cubit.state.visibilityWillChange, isTrue);
        expect(cubit.state.wasPublic, isTrue);
        expect(cubit.state.needsSync, isFalse);
        expect(cubit.state.status, CuratedListInfoStatus.editing);
        verify(() => service.retryListSync(saved.authorScopedId)).called(1);
        verifyNever(() => service.createList(name: any(named: 'name')));
        verifyNever(
          () => service.updateListWithResult(listId: any(named: 'listId')),
        );
      },
    );

    test(
      'failed Sync preserves draft collaborators and its saved baseline',
      () async {
        final service = _Service();
        final saved = list(collaborators: [bob]);
        when(() => service.getListById(saved.authorScopedId)).thenReturn(saved);
        when(() => service.retryListSync(saved.authorScopedId))
            .thenAnswer((_) async => false);
        when(
          () => service.updateListWithResult(
            listId: saved.authorScopedId,
            name: any(named: 'name'),
            description: any(named: 'description'),
            isPublic: any(named: 'isPublic'),
            isCollaborative: any(named: 'isCollaborative'),
            allowedCollaborators: any(named: 'allowedCollaborators'),
            onLocalSaved: any(named: 'onLocalSaved'),
            onPublicationUnconfirmed: any(named: 'onPublicationUnconfirmed'),
            previousAllowedCollaborators: any(
              named: 'previousAllowedCollaborators',
            ),
          ),
        ).thenAnswer((_) async => const CuratedListUpdateResult.saved());
        final cubit = editor(service, saved);
        addTearDown(cubit.close);
        cubit.collaboratorsPicked(offered: {bob, carol}, picked: {carol});

        await cubit.retrySync();

        expect(cubit.state.collaboratorPubkeys, [carol]);
        expect(cubit.state.status, CuratedListInfoStatus.failure);
        expect(cubit.state.needsSync, isTrue);
        verifyNever(
          () => service.updateListWithResult(listId: any(named: 'listId')),
        );
        await cubit.submitted();
        verify(
          () => service.updateListWithResult(
            listId: saved.authorScopedId,
            name: saved.name,
            isCollaborative: true,
            allowedCollaborators: [carol],
            onPublicationUnconfirmed: any(named: 'onPublicationUnconfirmed'),
            previousAllowedCollaborators: any(
              named: 'previousAllowedCollaborators',
            ),
          ),
        ).called(1);
      },
    );
  });

  group('refreshRecoveryReadOnly saved permissions', () {
    test(
      'background delivery clears pending status without resetting drafts',
      () {
        final service = _Service();
        final saved = list(collaborators: [bob]);
        var current = saved;
        when(() => service.getListById(saved.authorScopedId))
            .thenAnswer((_) => current);
        final cubit = editor(service, saved);
        addTearDown(cubit.close);
        cubit
          ..nameChanged('Draft')
          ..descriptionChanged('Draft description')
          ..visibilityChanged(isPublic: false)
          ..collaboratorsPicked(offered: {bob, carol}, picked: {carol});
        current = saved.copyWith(pendingRepublish: false);

        cubit.refreshRecoveryReadOnly();

        expect(cubit.state.needsSync, isFalse);
        expect(cubit.state.name, 'Draft');
        expect(cubit.state.description, 'Draft description');
        expect(cubit.state.isPublic, isFalse);
        expect(cubit.state.visibilityWillChange, isTrue);
        expect(cubit.state.collaboratorPubkeys, [carol]);
      },
    );

    test(
      'untouched permissions follow background changes without a later rollback',
      () async {
        final service = _Service();
        final saved = list(collaborators: [bob]);
        var current = saved;
        when(() => service.getListById(any())).thenAnswer((_) => current);
        when(
          () => service.updateListWithResult(
            listId: any(named: 'listId'),
            name: any(named: 'name'),
            description: any(named: 'description'),
            isPublic: any(named: 'isPublic'),
            isCollaborative: any(named: 'isCollaborative'),
            allowedCollaborators: any(named: 'allowedCollaborators'),
            onLocalSaved: any(named: 'onLocalSaved'),
            onPublicationUnconfirmed: any(named: 'onPublicationUnconfirmed'),
            previousAllowedCollaborators: any(
              named: 'previousAllowedCollaborators',
            ),
          ),
        ).thenAnswer((_) async => const CuratedListUpdateResult.saved());
        final cubit = editor(service, saved);
        addTearDown(cubit.close);
        cubit.nameChanged('Draft name');
        current = list(isPublic: false, pending: false);

        cubit.refreshRecoveryReadOnly();

        expect(cubit.state.isPublic, isFalse);
        expect(cubit.state.wasPublic, isFalse);
        expect(cubit.state.visibilityWillChange, isFalse);
        expect(cubit.state.collaboratorPubkeys, isEmpty);
        expect(cubit.state.name, 'Draft name');
        await cubit.submitted();
        verify(
          () => service.updateListWithResult(
            listId: saved.authorScopedId,
            name: 'Draft name',
            onLocalSaved: any(named: 'onLocalSaved'),
          ),
        ).called(1);
      },
    );

    test(
      'settled permission recovery refreshes the saved target and enables drafts',
      () {
        final service = _Service();
        final pending = list(isPublic: false).copyWith(
          pendingVisibility: CuratedListVisibility(
            isPublic: true,
            isCollaborative: true,
            allowedCollaborators: [bob],
            relayAccepted: true,
          ),
        );
        var current = pending;
        when(() => service.getListById(pending.authorScopedId))
            .thenAnswer((_) => current);
        final cubit = editor(service, pending);
        addTearDown(cubit.close);
        expect(cubit.state.canEdit, isFalse);
        current = list(collaborators: [bob], pending: false);

        cubit.refreshRecoveryReadOnly();

        expect(cubit.state.permissionRecoveryPending, isFalse);
        expect(cubit.state.needsSync, isFalse);
        expect(cubit.state.wasPublic, isTrue);
        expect(cubit.state.isPublic, isTrue);
        expect(cubit.state.collaboratorPubkeys, [bob]);
        expect(cubit.state.canEdit, isTrue);
      },
    );
  });

  group('syncRequested account and session fences', () {
    test('a foreign record cannot change the baseline or be retried', () async {
      final service = _Service();
      final saved = list();
      when(() => service.getListById(saved.authorScopedId))
          .thenReturn(saved.copyWith(pubkey: bob, isPublic: false));
      final cubit = editor(service, saved);
      addTearDown(cubit.close);
      cubit.nameChanged('Draft');

      cubit.refreshRecoveryReadOnly();
      await cubit.retrySync();

      expect(cubit.state.name, 'Draft');
      expect(cubit.state.isPublic, isTrue);
      expect(cubit.state.wasPublic, isTrue);
      expect(cubit.state.needsSync, isTrue);
      expect(cubit.state.status, CuratedListInfoStatus.failure);
      verifyNever(() => service.retryListSync(any()));
    });

    test('a replaced service rejects the old Sync answer and refreshes current status', () async {
      final original = _Service();
      final replacement = _Service();
      CuratedListService active = original;
      final saved = list();
      final answer = Completer<bool>();
      when(() => original.getListById(saved.authorScopedId)).thenReturn(saved);
      when(() => replacement.getListById(saved.authorScopedId))
          .thenReturn(list(isPublic: false));
      when(() => original.retryListSync(saved.authorScopedId))
          .thenAnswer((_) => answer.future);
      final cubit = CuratedListInfoCubit(
        resolveService: () => active,
        currentOwnerPubkey: () => owner,
        existingList: saved,
      );
      addTearDown(cubit.close);
      cubit.nameChanged('Draft');
      final retry = cubit.retrySync();
      active = replacement;
      answer.complete(true);
      await retry;

      expect(cubit.state.name, 'Draft');
      expect(cubit.state.isPublic, isFalse);
      expect(cubit.state.wasPublic, isFalse);
      expect(cubit.state.needsSync, isTrue);
      expect(cubit.state.status, CuratedListInfoStatus.failure);
      verifyNever(() => replacement.retryListSync(any()));
    });

    test('a late Sync answer cannot refresh another account', () async {
      final service = _Service();
      final saved = list();
      var activeOwner = owner;
      final answer = Completer<bool>();
      when(() => service.getListById(saved.authorScopedId)).thenReturn(saved);
      when(() => service.retryListSync(saved.authorScopedId))
          .thenAnswer((_) => answer.future);
      final cubit = CuratedListInfoCubit(
        resolveService: () => service,
        currentOwnerPubkey: () => activeOwner,
        existingList: saved,
      );
      addTearDown(cubit.close);
      final retry = cubit.retrySync();
      final before = cubit.state;
      activeOwner = bob;
      answer.complete(true);
      await retry;
      cubit.refreshRecoveryReadOnly();

      expect(cubit.isSessionCurrent, isFalse);
      expect(cubit.state, before);
    });

    test(
      'a thrown permission retry retains recovery guards and failure status',
      () async {
        final service = _Service();
        final pending = list(isPublic: false).copyWith(
          pendingVisibility: const CuratedListVisibility(
            isPublic: true,
            isCollaborative: false,
            allowedCollaborators: [],
            relayAccepted: true,
          ),
        );
        when(() => service.getListById(pending.authorScopedId))
            .thenReturn(pending);
        when(() => service.retryListSync(pending.authorScopedId))
            .thenThrow(StateError('Stored retry refused'));
        final cubit = editor(service, pending);
        addTearDown(cubit.close);

        await cubit.retrySync();

        expect(cubit.state.status, CuratedListInfoStatus.failure);
        expect(cubit.state.permissionRecoveryPending, isTrue);
        expect(cubit.state.needsSync, isTrue);
        expect(cubit.state.isPublic, isTrue);
        expect(cubit.state.canEdit, isFalse);
        expect(cubit.state.canSubmit, isFalse);
        verifyNever(
          () => service.updateListWithResult(listId: any(named: 'listId')),
        );
      },
    );

    test(
      'a repair hold arriving during Sync preserves the draft and stays blocked',
      () async {
        final service = _Service();
        final saved = list(collaborators: [bob]);
        when(() => service.getListById(saved.authorScopedId)).thenReturn(saved);
        when(() => service.retryListSync(saved.authorScopedId))
            .thenAnswer((_) async {
              service.recoveryNeedsRepair = true;
              return false;
            });
        final cubit = editor(service, saved);
        addTearDown(cubit.close);
        cubit
          ..nameChanged('Draft')
          ..visibilityChanged(isPublic: false)
          ..collaboratorsPicked(offered: {bob, carol}, picked: {carol});

        await cubit.retrySync();

        expect(cubit.state.name, 'Draft');
        expect(cubit.state.isPublic, isFalse);
        expect(cubit.state.collaboratorPubkeys, [carol]);
        expect(cubit.state.status, CuratedListInfoStatus.failure);
        expect(cubit.state.recoveryReadOnly, isTrue);
        expect(cubit.state.canSubmit, isFalse);
      },
    );

    test(
      'a retry completing after the editor closes cannot emit or read storage',
      () async {
        final service = _Service();
        final saved = list();
        final answer = Completer<bool>();
        when(() => service.getListById(saved.authorScopedId)).thenReturn(saved);
        when(() => service.retryListSync(saved.authorScopedId))
            .thenAnswer((_) => answer.future);
        final cubit = editor(service, saved);
        final retry = cubit.retrySync();
        await cubit.close();
        clearInteractions(service);
        answer.complete(true);

        await retry;
        cubit.refreshRecoveryReadOnly();

        verifyZeroInteractions(service);
      },
    );
  });

  group('refreshRecoveryReadOnly failure status', () {
    test('background delivery settles only the failed Sync status', () async {
      final service = _Service();
      final saved = list();
      var current = saved;
      when(() => service.getListById(saved.authorScopedId))
          .thenAnswer((_) => current);
      when(() => service.retryListSync(saved.authorScopedId))
          .thenAnswer((_) async => false);
      final cubit = editor(service, saved);
      addTearDown(cubit.close);
      cubit.nameChanged('Unsaved name');
      await cubit.retrySync();
      expect(cubit.state.status, CuratedListInfoStatus.failure);
      current = saved.copyWith(pendingRepublish: false);

      cubit.refreshRecoveryReadOnly();

      expect(cubit.state.status, CuratedListInfoStatus.editing);
      expect(cubit.state.needsSync, isFalse);
      expect(cubit.state.name, 'Unsaved name');
      verifyNever(
        () => service.updateListWithResult(listId: any(named: 'listId')),
      );
    });

    test('background delivery cannot hide an unrelated Save failure', () async {
      final service = _Service();
      final saved = list();
      var current = saved;
      when(() => service.getListById(any())).thenAnswer((_) => current);
      when(
        () => service.updateListWithResult(
          listId: any(named: 'listId'),
          name: any(named: 'name'),
          description: any(named: 'description'),
          isPublic: any(named: 'isPublic'),
          isCollaborative: any(named: 'isCollaborative'),
          allowedCollaborators: any(named: 'allowedCollaborators'),
          onLocalSaved: any(named: 'onLocalSaved'),
          onPublicationUnconfirmed: any(named: 'onPublicationUnconfirmed'),
          previousAllowedCollaborators: any(
            named: 'previousAllowedCollaborators',
          ),
        ),
      ).thenAnswer((_) async => const CuratedListUpdateResult.failed());
      final cubit = editor(service, saved);
      addTearDown(cubit.close);
      cubit.nameChanged('Unsaved name');
      await cubit.submitted();
      expect(cubit.state.status, CuratedListInfoStatus.failure);
      current = saved.copyWith(pendingRepublish: false);

      cubit.refreshRecoveryReadOnly();

      expect(cubit.state.status, CuratedListInfoStatus.failure);
      expect(cubit.state.needsSync, isFalse);
      expect(cubit.state.name, 'Unsaved name');
    });
  });

  group('visibilityChanged and collaboratorsPicked draft intent', () {
    test('a privacy draft survives matching intermediate saved visibility', () {
      final service = _Service();
      final saved = list();
      var current = saved;
      when(() => service.getListById(saved.authorScopedId))
          .thenAnswer((_) => current);
      final cubit = editor(service, saved);
      addTearDown(cubit.close);
      cubit.visibilityChanged(isPublic: false);
      current = list(isPublic: false);
      cubit.refreshRecoveryReadOnly();
      expect(cubit.state.isPublic, isFalse);
      expect(cubit.state.visibilityWillChange, isFalse);
      current = list();

      cubit.refreshRecoveryReadOnly();

      expect(cubit.state.isPublic, isFalse);
      expect(cubit.state.wasPublic, isTrue);
      expect(cubit.state.visibilityWillChange, isTrue);
      verifyNever(
        () => service.updateListWithResult(listId: any(named: 'listId')),
      );
    });

    test(
      'a collaborator draft survives matching intermediate saved choices',
      () {
        final service = _Service();
        final saved = list(collaborators: [bob]);
        var current = saved;
        when(() => service.getListById(saved.authorScopedId))
            .thenAnswer((_) => current);
        final cubit = editor(service, saved);
        addTearDown(cubit.close);
        cubit.collaboratorsPicked(offered: {bob, carol}, picked: {carol});
        current = list(collaborators: [carol]);
        cubit.refreshRecoveryReadOnly();
        expect(cubit.state.collaboratorPubkeys, [carol]);
        current = list(collaborators: [bob]);

        cubit.refreshRecoveryReadOnly();

        expect(cubit.state.collaboratorPubkeys, [carol]);
        verifyNever(
          () => service.updateListWithResult(listId: any(named: 'listId')),
        );
      },
    );

    test(
      'an explicit return to the opening privacy choice remains a draft',
      () {
        final service = _Service();
        final saved = list();
        var current = saved;
        when(() => service.getListById(saved.authorScopedId))
            .thenAnswer((_) => current);
        final cubit = editor(service, saved);
        addTearDown(cubit.close);
        cubit
          ..visibilityChanged(isPublic: false)
          ..visibilityChanged(isPublic: true);
        current = list(isPublic: false);

        cubit.refreshRecoveryReadOnly();

        expect(cubit.state.isPublic, isTrue);
        expect(cubit.state.wasPublic, isFalse);
        expect(cubit.state.visibilityWillChange, isTrue);
      },
    );

    test(
      'explicitly keeping the opening collaborator choice survives later saves',
      () {
        final service = _Service();
        final saved = list(collaborators: [bob]);
        var current = saved;
        when(() => service.getListById(saved.authorScopedId))
            .thenAnswer((_) => current);
        final cubit = editor(service, saved);
        addTearDown(cubit.close);
        cubit.collaboratorsPicked(offered: {bob, carol}, picked: {bob});
        current = list(collaborators: [carol]);

        cubit.refreshRecoveryReadOnly();

        expect(cubit.state.collaboratorPubkeys, [bob]);
      },
    );
  });

  group('submitted draft acceptance', () {
    for (final accepted in [false, true]) {
      test(
        accepted
            ? 'an accepted Save consumes explicit permission draft intent'
            : 'a rejected Save preserves explicit permission draft intent',
        () async {
          final service = _Service();
          final saved = list(collaborators: [bob]);
          var current = saved;
          when(() => service.getListById(any())).thenAnswer((_) => current);
          when(
            () => service.updateListWithResult(
              listId: any(named: 'listId'),
              name: any(named: 'name'),
              description: any(named: 'description'),
              isPublic: any(named: 'isPublic'),
              isCollaborative: any(named: 'isCollaborative'),
              allowedCollaborators: any(named: 'allowedCollaborators'),
              onLocalSaved: any(named: 'onLocalSaved'),
              onPublicationUnconfirmed: any(named: 'onPublicationUnconfirmed'),
              previousAllowedCollaborators: any(
                named: 'previousAllowedCollaborators',
              ),
            ),
          ).thenAnswer((_) async {
            if (accepted) current = list(isPublic: false, pending: false);
            return accepted
                ? const CuratedListUpdateResult.saved()
                : const CuratedListUpdateResult.failed();
          });
          final cubit = editor(service, saved);
          addTearDown(cubit.close);
          cubit
            ..visibilityChanged(isPublic: false)
            ..collaboratorsPicked(offered: {bob, carol}, picked: {carol});
          await cubit.submitted();
          expect(
            cubit.state.status,
            accepted
                ? CuratedListInfoStatus.saved
                : CuratedListInfoStatus.failure,
          );
          current = list(isPublic: false);
          cubit.refreshRecoveryReadOnly();
          current = saved;

          cubit.refreshRecoveryReadOnly();

          expect(cubit.state.isPublic, accepted);
          expect(cubit.state.collaboratorPubkeys, accepted ? [bob] : [carol]);
        },
      );
    }
  });
}
