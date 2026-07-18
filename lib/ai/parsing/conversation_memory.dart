import '../models/chat_message.dart';

/// Keeps a bounded window of the current conversation so chat turns have
/// short-term memory without unbounded token growth.
class ConversationMemory {
  final int maxTurns;
  final List<ChatMessage> _messages = [];

  ConversationMemory({this.maxTurns = 12});

  List<ChatMessage> get messages => List.unmodifiable(_messages);

  void add(ChatMessage message) {
    _messages.add(message);
    // Keep only the most recent `maxTurns` messages.
    if (_messages.length > maxTurns) {
      _messages.removeRange(0, _messages.length - maxTurns);
    }
  }

  /// The recent history to replay into a prompt, excluding the just-added
  /// user message (the prompt builder appends that separately).
  List<ChatMessage> historyExcludingLast() {
    if (_messages.isEmpty) return const [];
    return _messages.sublist(0, _messages.length - 1);
  }

  void clear() => _messages.clear();
}
