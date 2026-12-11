// ABOUTME: Events for ConversationTypingBloc.

part of 'conversation_typing_bloc.dart';

sealed class ConversationTypingEvent extends Equatable {
  const ConversationTypingEvent();

  @override
  List<Object?> get props => [];
}

/// Start listening for the peer's typing signals and messages.
class ConversationTypingStarted extends ConversationTypingEvent {
  const ConversationTypingStarted();
}
