// ABOUTME: Takes the software keyboard down, also when iOS left it up with no
// ABOUTME: text field behind it.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Unfocuses the active text field and takes the software keyboard down.
///
/// `unfocus()` alone is not enough: when iOS tears down the text-input
/// session during a background/resume cycle, the framework nulls its side of
/// the connection without any outbound `TextInput.hide`, while iOS
/// re-presents the keyboard for the stale first responder on resume. In that
/// split-brain state `unfocus()` produces zero text-input channel traffic, so
/// an explicit `TextInput.hide` — which resigns the first responder
/// engine-side regardless of framework connection state — is sent as well.
///
/// `TextInput.hide` alone is still not enough (#6007): the engine's
/// `hideTextInput` resigns the first responder but never zeroes
/// `_textInputClient`, and in the split-brain state the framework never sends
/// its own `TextInput.clearClient` either. That leaves an in-hierarchy
/// `FlutterTextInputView` whose `canBecomeFirstResponder` is still `YES` — a
/// session iOS 26 re-presents on its own (observed in #5959 on resume, and
/// stranded over the feed in #6007 with no resume at all). An explicit
/// `TextInput.clearClient` is therefore sent before the hide — the engine's
/// own reset order — so it always ends with client 0, first responder
/// resigned, and the input view removed: nothing left for UIKit to
/// re-present. In the healthy case both raw messages are no-ops racing the
/// framework's identical `clearClient` + scheduled hide, and the resign
/// delegate reports client 0, which the framework's client-id guard drops.
void dismissKeyboard() {
  FocusManager.instance.primaryFocus?.unfocus();
  unawaited(
    SystemChannels.textInput.invokeMethod<void>('TextInput.clearClient'),
  );
  unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
}
