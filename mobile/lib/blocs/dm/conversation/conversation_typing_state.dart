// ABOUTME: State for ConversationTypingBloc.

part of 'conversation_typing_bloc.dart';

class ConversationTypingState extends Equatable {
  const ConversationTypingState({required this.isTyping});

  /// Whether the "Typing…" indicator shows.
  final bool isTyping;

  @override
  List<Object?> get props => [isTyping];
}
