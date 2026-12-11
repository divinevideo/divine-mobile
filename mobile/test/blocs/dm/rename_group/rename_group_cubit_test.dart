// ABOUTME: Tests for RenameGroupCubit: reading the group's name, what Save
// ABOUTME: accepts, and how a send, a queued send and a failure end.

import 'package:bloc_test/bloc_test.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/dm/rename_group/rename_group_cubit.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockDmRepository extends Mock implements DmRepository {}

const _conversationId = 'room';
const _members = ['member-a', 'member-b'];

DmConversation _conversation({String? subject}) => DmConversation(
  id: _conversationId,
  participantPubkeys: const ['me', ..._members],
  isGroup: true,
  createdAt: 1700000000,
  subject: subject,
);

void main() {
  group(RenameGroupCubit, () {
    late _MockDmRepository dmRepository;

    setUp(() {
      dmRepository = _MockDmRepository();
    });

    RenameGroupCubit build({String? currentName}) => RenameGroupCubit(
      dmRepository: dmRepository,
      conversationId: _conversationId,
      currentName: currentName,
    );

    void stubRename(Future<List<NIP17SendResult>> Function() answer) => when(
      () => dmRepository.renameGroup(
        recipientPubkeys: any(named: 'recipientPubkeys'),
        subject: any(named: 'subject'),
        backgroundDelivery: any(named: 'backgroundDelivery'),
      ),
    ).thenAnswer((_) => answer());

    group('load', () {
      blocTest<RenameGroupCubit, RenameGroupState>(
        'starts editing from the name it was opened with, without reading it',
        build: () => build(currentName: 'Pier crew'),
        act: (cubit) => cubit.load(),
        expect: () => const <RenameGroupState>[],
        verify: (cubit) {
          expect(
            cubit.state,
            equals(
              const RenameGroupState(
                status: RenameGroupStatus.editing,
                name: 'Pier crew',
                currentName: 'Pier crew',
              ),
            ),
          );
          verifyNever(() => dmRepository.getConversation(any()));
        },
      );

      blocTest<RenameGroupCubit, RenameGroupState>(
        'reads the name of a group opened from a link',
        setUp: () => when(
          () => dmRepository.getConversation(_conversationId),
        ).thenAnswer((_) async => _conversation(subject: ' Pier crew ')),
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => const [
          RenameGroupState(
            status: RenameGroupStatus.editing,
            name: 'Pier crew',
            currentName: 'Pier crew',
          ),
        ],
      );

      blocTest<RenameGroupCubit, RenameGroupState>(
        'starts empty for an unnamed group',
        setUp: () => when(
          () => dmRepository.getConversation(_conversationId),
        ).thenAnswer((_) async => _conversation()),
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => const [
          RenameGroupState(status: RenameGroupStatus.editing),
        ],
      );

      blocTest<RenameGroupCubit, RenameGroupState>(
        'starts empty when the name cannot be read',
        setUp: () => when(
          () => dmRepository.getConversation(_conversationId),
        ).thenThrow(Exception('database closed')),
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => const [
          RenameGroupState(status: RenameGroupStatus.editing),
        ],
        errors: () => [isA<Exception>()],
      );
    });

    group('canSave', () {
      RenameGroupState editing(String name, {String currentName = 'Old'}) =>
          RenameGroupState(
            status: RenameGroupStatus.editing,
            name: name,
            currentName: currentName,
          );

      test('accepts a new name', () {
        expect(editing('Pier crew').canSave, isTrue);
      });

      test('refuses a blank name: a name cannot be removed', () {
        expect(editing('   ').canSave, isFalse);
      });

      test('refuses the name the group already has', () {
        expect(editing(' Old ').canSave, isFalse);
      });

      test('refuses a name over the limit', () {
        expect(
          editing('a' * (maxDmGroupSubjectLength + 1)).canSave,
          isFalse,
        );
        expect(editing('a' * maxDmGroupSubjectLength).canSave, isTrue);
      });

      test('counts grapheme clusters like the text field', () {
        // 50 emoji are 100 UTF-16 code units, but 50 grapheme clusters.
        expect(editing('🎉' * 50).canSave, isTrue);
        expect(editing('🎉' * maxDmGroupSubjectLength).canSave, isTrue);
        expect(
          editing('🎉' * (maxDmGroupSubjectLength + 1)).canSave,
          isFalse,
        );
      });

      test('refuses while loading or saving, and retries after a failure', () {
        expect(
          editing(
            'Pier crew',
          ).copyWith(status: RenameGroupStatus.loading).canSave,
          isFalse,
        );
        expect(
          editing(
            'Pier crew',
          ).copyWith(status: RenameGroupStatus.saving).canSave,
          isFalse,
        );
        expect(
          editing(
            'Pier crew',
          ).copyWith(status: RenameGroupStatus.failed).canSave,
          isTrue,
        );
      });
    });

    group('save', () {
      blocTest<RenameGroupCubit, RenameGroupState>(
        'sends the typed name to the members and ends saved',
        setUp: () => stubRename(
          () async => [
            NIP17SendResult.success(
              rumorEventId: 'rumor',
              messageEventId: 'wrap',
              recipientPubkey: 'member-a',
            ),
            const NIP17SendResult.failure('offline', retryablePending: true),
          ],
        ),
        build: () => build(currentName: 'Old'),
        act: (cubit) async {
          cubit.nameChanged('Pier crew');
          await cubit.save(_members);
        },
        expect: () => const [
          RenameGroupState(
            status: RenameGroupStatus.editing,
            name: 'Pier crew',
            currentName: 'Old',
          ),
          RenameGroupState(
            status: RenameGroupStatus.saving,
            name: 'Pier crew',
            currentName: 'Old',
          ),
          RenameGroupState(
            status: RenameGroupStatus.saved,
            name: 'Pier crew',
            currentName: 'Old',
          ),
        ],
        verify: (_) => verify(
          () => dmRepository.renameGroup(
            recipientPubkeys: _members,
            subject: 'Pier crew',
            backgroundDelivery: true,
          ),
        ).called(1),
      );

      blocTest<RenameGroupCubit, RenameGroupState>(
        'counts a rename queued for every member as saved',
        setUp: () => stubRename(
          () async => const [
            NIP17SendResult.failure('offline', retryablePending: true),
            NIP17SendResult.failure('offline', retryablePending: true),
          ],
        ),
        build: () => build(currentName: 'Old'),
        seed: () => const RenameGroupState(
          status: RenameGroupStatus.editing,
          name: 'Pier crew',
          currentName: 'Old',
        ),
        act: (cubit) => cubit.save(_members),
        expect: () => [
          isA<RenameGroupState>().having(
            (state) => state.status,
            'status',
            RenameGroupStatus.saving,
          ),
          isA<RenameGroupState>().having(
            (state) => state.status,
            'status',
            RenameGroupStatus.saved,
          ),
        ],
      );

      blocTest<RenameGroupCubit, RenameGroupState>(
        'fails, keeping the typed name, when no member can get it',
        setUp: () => stubRename(
          () async => const [
            NIP17SendResult.failure('rejected'),
            NIP17SendResult.failure('offline', retryablePending: true),
          ],
        ),
        build: () => build(currentName: 'Old'),
        seed: () => const RenameGroupState(
          status: RenameGroupStatus.editing,
          name: 'Pier crew',
          currentName: 'Old',
        ),
        act: (cubit) => cubit.save(_members),
        expect: () => const [
          RenameGroupState(
            status: RenameGroupStatus.saving,
            name: 'Pier crew',
            currentName: 'Old',
          ),
          RenameGroupState(
            status: RenameGroupStatus.failed,
            name: 'Pier crew',
            currentName: 'Old',
          ),
        ],
      );

      blocTest<RenameGroupCubit, RenameGroupState>(
        'fails when the send throws',
        setUp: () => stubRename(() async => throw Exception('no relays')),
        build: () => build(currentName: 'Old'),
        seed: () => const RenameGroupState(
          status: RenameGroupStatus.editing,
          name: 'Pier crew',
          currentName: 'Old',
        ),
        act: (cubit) => cubit.save(_members),
        expect: () => [
          isA<RenameGroupState>().having(
            (state) => state.status,
            'status',
            RenameGroupStatus.saving,
          ),
          isA<RenameGroupState>().having(
            (state) => state.status,
            'status',
            RenameGroupStatus.failed,
          ),
        ],
        errors: () => [isA<Exception>()],
      );

      blocTest<RenameGroupCubit, RenameGroupState>(
        'fails, sending nothing, when no member is known',
        build: () => build(currentName: 'Old'),
        seed: () => const RenameGroupState(
          status: RenameGroupStatus.editing,
          name: 'Pier crew',
          currentName: 'Old',
        ),
        act: (cubit) => cubit.save(const []),
        expect: () => const [
          RenameGroupState(
            status: RenameGroupStatus.failed,
            name: 'Pier crew',
            currentName: 'Old',
          ),
        ],
        verify: (_) => verifyNever(
          () => dmRepository.renameGroup(
            recipientPubkeys: any(named: 'recipientPubkeys'),
            subject: any(named: 'subject'),
            backgroundDelivery: any(named: 'backgroundDelivery'),
          ),
        ),
      );

      // A group is the viewer and at least two others; one is a one-to-one.
      blocTest<RenameGroupCubit, RenameGroupState>(
        'fails, sending nothing, with a single member',
        build: () => build(currentName: 'Old'),
        seed: () => const RenameGroupState(
          status: RenameGroupStatus.editing,
          name: 'Pier crew',
          currentName: 'Old',
        ),
        act: (cubit) => cubit.save(const ['member-a']),
        expect: () => const [
          RenameGroupState(
            status: RenameGroupStatus.failed,
            name: 'Pier crew',
            currentName: 'Old',
          ),
        ],
        verify: (_) => verifyNever(
          () => dmRepository.renameGroup(
            recipientPubkeys: any(named: 'recipientPubkeys'),
            subject: any(named: 'subject'),
            backgroundDelivery: any(named: 'backgroundDelivery'),
          ),
        ),
      );

      blocTest<RenameGroupCubit, RenameGroupState>(
        'logs a rename refused for a single member, naming no one',
        // The capture buffer is process-global and the merged test run
        // shares one isolate, so the line must not outlive this test.
        setUp: () => LogCaptureService().clearAllLogs(),
        tearDown: () => LogCaptureService().clearAllLogs(),
        build: () => build(currentName: 'Old'),
        seed: () => const RenameGroupState(
          status: RenameGroupStatus.editing,
          name: 'Pier crew',
          currentName: 'Old',
        ),
        act: (cubit) => cubit.save(const ['member-a']),
        verify: (_) {
          final warnings = LogCaptureService()
              .getRecentLogs(minLevel: LogLevel.warning)
              .where((entry) => entry.name == 'RenameGroupCubit')
              .toList();
          expect(warnings, hasLength(1));
          expect(warnings.single.category, equals(LogCategory.ui));
          expect(
            warnings.single.message,
            contains('too few members: 1 besides the sender'),
          );
          expect(warnings.single.message, isNot(contains('member-a')));
        },
      );

      blocTest<RenameGroupCubit, RenameGroupState>(
        'sends nothing for a name Save refuses',
        build: () => build(currentName: 'Old'),
        act: (cubit) async {
          cubit.nameChanged('  ');
          await cubit.save(_members);
        },
        expect: () => const [
          RenameGroupState(
            status: RenameGroupStatus.editing,
            name: '  ',
            currentName: 'Old',
          ),
        ],
        verify: (_) => verifyNever(
          () => dmRepository.renameGroup(
            recipientPubkeys: any(named: 'recipientPubkeys'),
            subject: any(named: 'subject'),
            backgroundDelivery: any(named: 'backgroundDelivery'),
          ),
        ),
      );

      blocTest<RenameGroupCubit, RenameGroupState>(
        'ignores typing while the name is being sent',
        build: () => build(currentName: 'Old'),
        seed: () => const RenameGroupState(
          status: RenameGroupStatus.saving,
          name: 'Pier crew',
          currentName: 'Old',
        ),
        act: (cubit) => cubit.nameChanged('Other'),
        expect: () => const <RenameGroupState>[],
      );
    });
  });
}
