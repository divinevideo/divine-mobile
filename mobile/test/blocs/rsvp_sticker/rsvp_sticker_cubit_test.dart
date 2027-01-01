// ABOUTME: Tests the RSVP sticker cubit: reading who is coming, and saying the
// ABOUTME: viewer comes or no longer does, with the reminder that follows.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/rsvp_sticker/rsvp_sticker_cubit.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/notification_service.dart';
import 'package:rsvp_repository/rsvp_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockRsvpRepository extends Mock implements RsvpRepository {}

class _MockNotificationService extends Mock implements NotificationService {}

final String _host = testPubkeyFromSeed(1);
final String _viewer = testPubkeyFromSeed(2);
final String _friend = testPubkeyFromSeed(3);
final String _address = '31923:$_host:skate-1';
const _gap = RelaysUnanswered(['wss://silent.example']);
final _future = DateTime.utc(2099, 6, 1, 14);
final _past = DateTime.utc(2020, 6, 1, 14);

void main() {
  group(RsvpStickerCubit, () {
    late _MockRsvpRepository repository;
    late _MockNotificationService notifications;
    late bool restricted;
    late Set<String> hidden;

    setUpAll(() {
      registerFallbackValue(RsvpStatus.accepted);
      registerFallbackValue(DateTime(2000));
      registerFallbackValue(const RsvpAttendance());
    });

    setUp(() {
      repository = _MockRsvpRepository();
      notifications = _MockNotificationService();
      restricted = false;
      hidden = {};
      when(() => repository.isRestricted).thenAnswer((_) => restricted);
      // As the repository does: the blocks in force when asked, the viewer
      // always kept.
      when(() => repository.visible(any())).thenAnswer((invocation) {
        final everyone = invocation.positionalArguments.first as RsvpAttendance;
        return RsvpAttendance(
          going: [
            for (final pubkey in everyone.going)
              if (pubkey == _viewer || !hidden.contains(pubkey)) pubkey,
          ],
          countIsAtLeast: everyone.countIsAtLeast,
          ownStatus: everyone.ownStatus,
        );
      });
    });

    RsvpStickerCubit build({DateTime? start, String? viewer}) =>
        RsvpStickerCubit(
          repository: repository,
          notifications: notifications,
          address: _address,
          start: start ?? _future,
          viewer: viewer ?? _viewer,
          videoId: 'd' * 64,
        );

    /// Read, with [attendance] both everyone and who the viewer sees.
    RsvpStickerState ready(
      RsvpAttendance attendance, {
      RsvpResponseStatus response = RsvpResponseStatus.none,
      RsvpReminderStatus? reminder,
      RelayGap? relayGap,
    }) => RsvpStickerState(
      status: RsvpStickerStatus.ready,
      everyone: attendance,
      attendance: attendance,
      response: response,
      reminder: reminder,
      relayGap: relayGap,
    );

    void attendanceIs(RsvpAttendance attendance) => when(
      () => repository.fetchAttendance(_address),
    ).thenAnswer((_) async => attendance);

    void respondSucceeds() => when(
      () => repository.respond(any(), status: any(named: 'status')),
    ).thenAnswer((_) async {});

    void reminderAnswers(ReminderToggle result) => when(
      () => notifications.setReminder(
        id: any(named: 'id'),
        enabled: any(named: 'enabled'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        at: any(named: 'at'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async => result);

    Future<void> toggle(RsvpStickerCubit cubit) => cubit.toggled(
      reminderTitle: 'Skate session',
      reminderBody: 'It is starting',
    );

    group('reminderIdFor', () {
      test('tells events apart by their address', () {
        final id = RsvpStickerCubit.reminderIdFor(_address, _viewer);

        expect(id, equals(RsvpStickerCubit.reminderIdFor(_address, _viewer)));
        expect(
          id,
          isNot(RsvpStickerCubit.reminderIdFor('31923:$_host:other', _viewer)),
        );
        expect(id, inInclusiveRange(0, 0x7fffffff));
      });

      test('tells accounts on the phone apart', () {
        expect(
          RsvpStickerCubit.reminderIdFor(_address, _viewer),
          isNot(RsvpStickerCubit.reminderIdFor(_address, _friend)),
        );
      });
    });

    group('load', () {
      final attendance = RsvpAttendance(going: [_friend]);

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'shows who is coming',
        setUp: () => attendanceIs(attendance),
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [ready(attendance)],
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'keeps everyone read, and shows those the viewer can see',
        setUp: () {
          hidden = {_friend};
          attendanceIs(RsvpAttendance(going: [_friend, _host]));
        },
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [
          RsvpStickerState(
            status: RsvpStickerStatus.ready,
            everyone: RsvpAttendance(going: [_friend, _host]),
            attendance: RsvpAttendance(going: [_host]),
          ),
        ],
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'stays as the frames show it when the read throws',
        setUp: () => when(
          () => repository.fetchAttendance(_address),
        ).thenThrow(StateError('broken')),
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [
          const RsvpStickerState(status: RsvpStickerStatus.unavailable),
        ],
        errors: () => [isA<StateError>()],
      );
    });

    group('toggled', () {
      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'says the viewer comes at once, then sets the reminder for the start',
        setUp: () {
          attendanceIs(RsvpAttendance(going: [_friend]));
          respondSucceeds();
          reminderAnswers(ReminderToggle.scheduled);
        },
        build: build,
        act: (cubit) async {
          await cubit.load();
          await toggle(cubit);
        },
        skip: 1,
        expect: () {
          final going = RsvpAttendance(
            going: [_viewer, _friend],
            ownStatus: RsvpStatus.accepted,
          );
          return [
            ready(going, response: RsvpResponseStatus.sending),
            ready(
              going,
              response: RsvpResponseStatus.joined,
              reminder: RsvpReminderStatus.set,
            ),
          ];
        },
        verify: (_) {
          verify(
            () => repository.respond(_address, status: RsvpStatus.accepted),
          ).called(1);
          verify(
            () => notifications.setReminder(
              id: RsvpStickerCubit.reminderIdFor(_address, _viewer),
              enabled: true,
              title: 'Skate session',
              body: 'It is starting',
              at: _future,
              payload: '{"referencedEventId":"${'d' * 64}"}',
            ),
          ).called(1);
        },
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'takes it back for a viewer who said they come, and their reminder',
        setUp: () {
          attendanceIs(
            RsvpAttendance(
              going: [_viewer, _friend],
              ownStatus: RsvpStatus.accepted,
            ),
          );
          respondSucceeds();
          reminderAnswers(ReminderToggle.cancelled);
        },
        build: build,
        act: (cubit) async {
          await cubit.load();
          await toggle(cubit);
        },
        skip: 2,
        expect: () => [
          ready(
            RsvpAttendance(going: [_friend], ownStatus: RsvpStatus.declined),
            response: RsvpResponseStatus.left,
            reminder: RsvpReminderStatus.removed,
          ),
        ],
        verify: (_) {
          verify(
            () => repository.respond(_address, status: RsvpStatus.declined),
          ).called(1);
          verify(
            () => notifications.setReminder(
              id: any(named: 'id'),
              enabled: false,
              title: any(named: 'title'),
              body: any(named: 'body'),
              at: any(named: 'at'),
              payload: any(named: 'payload'),
            ),
          ).called(1);
        },
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'sets no reminder for an event that already started',
        setUp: () {
          attendanceIs(const RsvpAttendance());
          respondSucceeds();
        },
        build: () => build(start: _past),
        act: (cubit) async {
          await cubit.load();
          await toggle(cubit);
        },
        skip: 2,
        expect: () => [
          ready(
            RsvpAttendance(going: [_viewer], ownStatus: RsvpStatus.accepted),
            response: RsvpResponseStatus.joined,
          ),
        ],
        verify: (_) => verifyZeroInteractions(notifications),
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'takes the answer back when it cannot be sent',
        setUp: () {
          attendanceIs(RsvpAttendance(going: [_friend]));
          when(
            () => repository.respond(any(), status: any(named: 'status')),
          ).thenThrow(const RsvpException('no relay'));
        },
        build: build,
        act: (cubit) async {
          await cubit.load();
          await toggle(cubit);
        },
        skip: 2,
        expect: () => [
          ready(
            RsvpAttendance(going: [_friend]),
            response: RsvpResponseStatus.failed,
          ),
        ],
        errors: () => [isA<RsvpException>()],
        verify: (_) => verifyZeroInteractions(notifications),
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'knows which relay kept the answer from being sent, until the next '
        'answer',
        setUp: () {
          attendanceIs(RsvpAttendance(going: [_friend]));
          when(
            () => repository.respond(any(), status: any(named: 'status')),
          ).thenThrow(const RsvpException('silent relay', gap: _gap));
        },
        build: build,
        act: (cubit) async {
          await cubit.load();
          await toggle(cubit);
          await toggle(cubit);
        },
        skip: 2,
        expect: () => [
          ready(
            RsvpAttendance(going: [_friend]),
            response: RsvpResponseStatus.failed,
            relayGap: _gap,
          ),
          isA<RsvpStickerState>()
              .having(
                (state) => state.response,
                'response',
                RsvpResponseStatus.sending,
              )
              .having((state) => state.relayGap, 'relayGap', isNull),
          ready(
            RsvpAttendance(going: [_friend]),
            response: RsvpResponseStatus.failed,
            relayGap: _gap,
          ),
        ],
        errors: () => [isA<RsvpException>(), isA<RsvpException>()],
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'reports an unexpected failure, and takes the answer back',
        setUp: () {
          attendanceIs(const RsvpAttendance());
          when(
            () => repository.respond(any(), status: any(named: 'status')),
          ).thenThrow(StateError('broken'));
        },
        build: build,
        act: (cubit) async {
          await cubit.load();
          await toggle(cubit);
        },
        skip: 2,
        expect: () => [
          ready(const RsvpAttendance(), response: RsvpResponseStatus.failed),
        ],
        errors: () => [
          isA<Reportable<Object>>().having(
            (r) => r.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        ],
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'takes the answer back, saying why, when the account may no longer '
        'join while it is sent',
        setUp: () {
          attendanceIs(RsvpAttendance(going: [_friend]));
          when(
            () => repository.respond(any(), status: any(named: 'status')),
          ).thenThrow(const RsvpRestrictedException('may not join'));
        },
        build: build,
        act: (cubit) async {
          await cubit.load();
          await toggle(cubit);
        },
        skip: 2,
        expect: () => [
          ready(
            RsvpAttendance(going: [_friend]),
            response: RsvpResponseStatus.refused,
          ),
        ],
        errors: () => [isA<RsvpRestrictedException>()],
        verify: (_) => verifyZeroInteractions(notifications),
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'does nothing for a protected minor who has not said they come',
        setUp: () {
          restricted = true;
          attendanceIs(RsvpAttendance(going: [_friend]));
        },
        build: build,
        act: (cubit) async {
          await cubit.load();
          expect(cubit.mayAnswer, isFalse);
          await toggle(cubit);
        },
        skip: 1,
        expect: () => const <RsvpStickerState>[],
        verify: (_) => verifyNever(
          () => repository.respond(any(), status: any(named: 'status')),
        ),
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'lets a protected minor take back an answer given before',
        setUp: () {
          restricted = true;
          attendanceIs(
            RsvpAttendance(
              going: [_viewer, _friend],
              ownStatus: RsvpStatus.accepted,
            ),
          );
          respondSucceeds();
          reminderAnswers(ReminderToggle.cancelled);
        },
        build: build,
        act: (cubit) async {
          await cubit.load();
          expect(cubit.mayAnswer, isTrue);
          await toggle(cubit);
        },
        verify: (_) => verify(
          () => repository.respond(_address, status: RsvpStatus.declined),
        ).called(1),
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'asks whether the viewer may answer when they tap, not when the card '
        'was made',
        setUp: () => attendanceIs(RsvpAttendance(going: [_friend])),
        build: build,
        act: (cubit) async {
          await cubit.load();
          restricted = true;
          await toggle(cubit);
        },
        skip: 1,
        expect: () => const <RsvpStickerState>[],
        verify: (_) => verifyNever(
          () => repository.respond(any(), status: any(named: 'status')),
        ),
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'does nothing before who is coming is read',
        build: build,
        act: toggle,
        expect: () => const <RsvpStickerState>[],
        verify: (_) => verifyNever(
          () => repository.respond(any(), status: any(named: 'status')),
        ),
      );
    });

    group('blocksChanged', () {
      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'shows who is coming under the new blocks without reading again',
        setUp: () => attendanceIs(RsvpAttendance(going: [_friend, _host])),
        build: build,
        act: (cubit) async {
          await cubit.load();
          hidden = {_friend};
          cubit.blocksChanged();
        },
        skip: 1,
        expect: () => [
          RsvpStickerState(
            status: RsvpStickerStatus.ready,
            everyone: RsvpAttendance(going: [_friend, _host]),
            attendance: RsvpAttendance(going: [_host]),
          ),
        ],
        verify: (_) =>
            verify(() => repository.fetchAttendance(_address)).called(1),
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'keeps an answer on its way, and sends it once',
        setUp: () {
          attendanceIs(RsvpAttendance(going: [_friend]));
          reminderAnswers(ReminderToggle.scheduled);
        },
        build: build,
        act: (cubit) async {
          final sent = Completer<void>();
          when(
            () => repository.respond(any(), status: any(named: 'status')),
          ).thenAnswer((_) => sent.future);
          await cubit.load();
          final answer = toggle(cubit);
          hidden = {_friend};
          cubit.blocksChanged();
          // A second tap while the first answer is on its way does nothing.
          await toggle(cubit);
          sent.complete();
          await answer;
        },
        skip: 2,
        expect: () {
          final everyone = RsvpAttendance(
            going: [_viewer, _friend],
            ownStatus: RsvpStatus.accepted,
          );
          final shown = RsvpAttendance(
            going: [_viewer],
            ownStatus: RsvpStatus.accepted,
          );
          return [
            RsvpStickerState(
              status: RsvpStickerStatus.ready,
              everyone: everyone,
              attendance: shown,
              response: RsvpResponseStatus.sending,
            ),
            RsvpStickerState(
              status: RsvpStickerStatus.ready,
              everyone: everyone,
              attendance: shown,
              response: RsvpResponseStatus.joined,
              reminder: RsvpReminderStatus.set,
            ),
          ];
        },
        verify: (_) => verify(
          () => repository.respond(_address, status: RsvpStatus.accepted),
        ).called(1),
      );

      blocTest<RsvpStickerCubit, RsvpStickerState>(
        'does nothing before who is coming is read',
        build: build,
        act: (cubit) => cubit.blocksChanged(),
        expect: () => const <RsvpStickerState>[],
        verify: (_) => verifyNever(() => repository.visible(any())),
      );
    });
  });
}
