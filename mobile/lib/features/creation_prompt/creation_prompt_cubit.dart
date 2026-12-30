// ABOUTME: Offers one creative prompt after the third qualifying warmup view.
// ABOUTME: A requested, validated in-app draft reminder takes priority.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/services/creation_prompt_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

/// Staff builds only. Independent from challenge discovery and enrollment.
const creationPromptEnabled = bool.fromEnvironment('DIVINE_CREATION_PROMPT');

enum CreationOffer { none, prompt, draft }

class CreationPromptCubit extends Cubit<CreationOffer> {
  CreationPromptCubit({
    required SharedPreferences preferences,
    required String owner,
    required Stream<void> progress,
    required this.watchDraft,
  }) : store = CreationPromptStore(preferences, owner),
       super(CreationOffer.none) {
    _progress = progress.listen((_) => _checkPrompt());
    _checkPrompt();
    refreshReminder();
  }

  final CreationPromptStore store;
  final Stream<bool> Function(String id) watchDraft;
  late final StreamSubscription<void> _progress;
  StreamSubscription<bool>? _draft;
  Timer? _timer;
  int _generation = 0;
  bool _offered = false;

  void _checkPrompt() {
    if (isClosed || state == CreationOffer.draft || _offered) return;
    if (store.shouldOffer) {
      _offered = true;
      emit(CreationOffer.prompt);
    }
  }

  /// The library can change or withdraw the reminder while Home is covered.
  /// Re-read it on return and wait for the owner's live draft before showing.
  void refreshReminder() {
    if (isClosed) return;
    final generation = ++_generation;
    unawaited(_draft?.cancel());
    _draft = null;
    _timer?.cancel();
    if (state == CreationOffer.draft) emit(CreationOffer.none);
    final reminder = store.reminder;
    if (reminder == null) return;
    _draft = watchDraft(reminder.id).listen(
      (editable) {
        if (isClosed || generation != _generation) return;
        _timer?.cancel();
        if (!editable) {
          unawaited(_clearReminder(reminder));
          return;
        }
        final delay = reminder.at.difference(clock.now());
        if (delay > Duration.zero) {
          _timer = Timer(delay, refreshReminder);
        } else if (store.reminder == reminder) {
          emit(CreationOffer.draft);
        }
      },
      onError: (Object error) {
        if (generation != _generation || isClosed) return;
        _timer?.cancel();
        if (state == CreationOffer.draft) emit(CreationOffer.none);
        _reportFailure();
      },
    );
  }

  Future<void> _clearReminder(DraftReminder reminder) async {
    if (store.reminder != reminder) return;
    ++_generation;
    _timer?.cancel();
    unawaited(_draft?.cancel());
    _draft = null;
    if (state == CreationOffer.draft) emit(CreationOffer.none);
    try {
      if (!await store.cancel(reminder.id)) _reportFailure();
    } on Exception {
      _reportFailure();
    }
  }

  Future<void> dismiss() async {
    if (isClosed || state == CreationOffer.none) return;
    if (state == CreationOffer.draft) {
      final reminder = store.reminder;
      if (reminder != null) return _clearReminder(reminder);
      emit(CreationOffer.none);
      return;
    }
    emit(CreationOffer.none);
    try {
      if (!await store.dismiss()) _reportFailure();
    } on Exception {
      _reportFailure();
    }
  }

  void _reportFailure() => Log.warning(
    'Could not update local creation prompt',
    name: 'CreationPromptCubit',
    category: LogCategory.storage,
  );

  @override
  Future<void> close() async {
    ++_generation;
    _timer?.cancel();
    await Future.wait([_progress.cancel(), ?_draft?.cancel()]);
    await super.close();
  }
}
