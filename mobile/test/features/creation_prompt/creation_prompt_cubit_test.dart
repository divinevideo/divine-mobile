// ABOUTME: Checks the first-clip offer and the optional local draft reminder.
// ABOUTME: The clock and playback signals are controlled, with no push service.
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/features/creation_prompt/creation_prompt_cubit.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/creation_prompt_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const owner =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const other =
      'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
  late SharedPreferences preferences;
  late ClassicsWarmup warmup;
  late CreationPromptStore store;
  late StreamController<bool> draft;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    store = CreationPromptStore(preferences, owner);
    warmup = ClassicsWarmup(preferences, owner);
    draft = StreamController<bool>.broadcast(sync: true);
    addTearDown(warmup.close);
    addTearDown(draft.close);
  });

  CreationPromptCubit start() {
    final cubit = CreationPromptCubit(
      preferences: preferences,
      owner: owner,
      progress: warmup.progress,
      watchDraft: (id) {
        expect(id, 'draft-1');
        return draft.stream;
      },
    );
    addTearDown(cubit.close);
    return cubit;
  }

  group('warmup progress', () {
    test(
      'only three distinct qualified views trigger the offer once',
      () async {
        await ClassicsWarmup.enroll(preferences, owner);
        final cubit = start();
        await warmup.recordView('a');
        await warmup.recordView('a');
        await warmup.recordView('b');
        expect(cubit.state, CreationOffer.none);
        final shown = cubit.stream.first;
        await warmup.recordView('c');
        expect(await shown, CreationOffer.prompt);
        await cubit.dismiss();
        expect(cubit.state, CreationOffer.none);
        expect(start().state, CreationOffer.none);
        expect(CreationPromptStore(preferences, other).dismissed, isFalse);
      },
    );

    test('existing accounts outside the warmup do not see an offer', () async {
      final cubit = start();
      for (final id in ['a', 'b', 'c']) {
        await warmup.recordView(id);
      }
      expect(cubit.state, CreationOffer.none);
    });
  });

  group('refreshReminder', () {
    test(
      'a requested reminder is local, owner-bound and cancellable',
      () async {
        final now = DateTime(2026, 12, 31, 23, 58);
        await withClock(Clock.fixed(now), () async {
          await store.schedule('draft-1');
          expect(store.reminder?.at, DateTime(2027));
          expect(CreationPromptStore(preferences, other).reminder, isNull);
          final cubit = start();
          draft.add(true);
          expect(cubit.state, CreationOffer.none);
          await store.cancel('draft-1');
          cubit.refreshReminder();
          expect(store.reminder, isNull);
          expect(draft.hasListener, isFalse);
        });
      },
    );

    test(
      'due reminders require a live editable draft and stop on removal',
      () async {
        await withClock(
          Clock.fixed(DateTime(2026)),
          () => store.schedule('draft-1'),
        );
        withClock(Clock.fixed(DateTime(2026, 1, 2)), () {
          final cubit = start();
          expect(cubit.state, CreationOffer.none);
          draft.add(true);
          expect(cubit.state, CreationOffer.draft);
          draft.add(false);
          expect(cubit.state, CreationOffer.none);
          expect(store.reminder, isNull);
        });
      },
    );
  });
}
