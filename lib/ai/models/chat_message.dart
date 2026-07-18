/// Chat models for the AI assistant.
library;

enum ChatAuthor { user, assistant }

enum ChatMessageStatus { sending, complete, failed }

class ChatMessage {
  final String id;
  final ChatAuthor author;
  final String text;
  final DateTime at;
  final ChatMessageStatus status;

  /// True when produced by the offline fallback rather than the real model.
  final bool fromFallback;

  const ChatMessage({
    required this.id,
    required this.author,
    required this.text,
    required this.at,
    this.status = ChatMessageStatus.complete,
    this.fromFallback = false,
  });

  ChatMessage copyWith({String? text, ChatMessageStatus? status}) =>
      ChatMessage(
        id: id,
        author: author,
        text: text ?? this.text,
        at: at,
        status: status ?? this.status,
        fromFallback: fromFallback,
      );

  bool get isUser => author == ChatAuthor.user;
}

/// An ongoing conversation — an ordered list of messages with a title.
class Conversation {
  final String id;
  String title;
  final List<ChatMessage> messages;
  final DateTime startedAt;

  Conversation({
    required this.id,
    this.title = 'New chat',
    List<ChatMessage>? messages,
    DateTime? startedAt,
  })  : messages = messages ?? [],
        startedAt = startedAt ?? DateTime.now();
}
