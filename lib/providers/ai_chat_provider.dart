import 'dart:async';

import 'package:flutter/foundation.dart';

import '../ai/ai_core.dart';
import '../ai/ai_service.dart';
import '../ai/models/ai_response.dart';
import '../ai/models/chat_message.dart';
import '../ai/parsing/conversation_memory.dart';

/// State for the AI chat assistant screen.
///
/// Owns the conversation, sends grounded turns through [AIService], keeps
/// short-term [ConversationMemory], and debounces rapid sends. No prompt,
/// HTTP or parsing logic lives here — it all sits behind AIService.
class AiChatProvider with ChangeNotifier {
  final AIService _service;
  final ConversationMemory _memory = ConversationMemory();

  bool _sending = false;
  Timer? _debounce;

  AiChatProvider({AIService? service})
      : _service = service ?? AiCore.instance.service;

  List<ChatMessage> get messages => _memory.messages;
  bool get sending => _sending;
  bool get isLive => _service.isLive;
  String get providerName => _service.providerName;

  /// Quick-action suggestions shown when the conversation is empty.
  static const suggestions = <String>[
    'Plan my day',
    'Summarize my progress',
    'What should I focus on?',
    'Give me a weekly review',
  ];

  int _counter = 0;
  String _nextId() => 'm${DateTime.now().millisecondsSinceEpoch}_${_counter++}';

  /// Debounced send — guards against double-taps / rapid submits.
  void sendDebounced(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () => send(text));
  }

  Future<void> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _sending) return;

    _memory.add(ChatMessage(
      id: _nextId(),
      author: ChatAuthor.user,
      text: trimmed,
      at: DateTime.now(),
    ));

    final pending = ChatMessage(
      id: _nextId(),
      author: ChatAuthor.assistant,
      text: '',
      at: DateTime.now(),
      status: ChatMessageStatus.sending,
    );
    _memory.add(pending);
    _sending = true;
    notifyListeners();

    try {
      final AIResponse<String> response =
          await _service.chat(trimmed, _memory.historyExcludingLast());
      _replace(
        pending.id,
        ChatMessage(
          id: pending.id,
          author: ChatAuthor.assistant,
          text: response.data,
          at: DateTime.now(),
          status: ChatMessageStatus.complete,
          fromFallback: response.source == AiSource.fallback,
        ),
      );
    } catch (e) {
      _replace(
        pending.id,
        ChatMessage(
          id: pending.id,
          author: ChatAuthor.assistant,
          text: 'Something went wrong reaching the AI. Please try again.',
          at: DateTime.now(),
          status: ChatMessageStatus.failed,
        ),
      );
    } finally {
      _sending = false;
      notifyListeners();
    }
  }

  void _replace(String id, ChatMessage message) {
    final list = _memory.messages;
    final idx = list.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    // ConversationMemory is append-bounded; rebuild via clear+add is overkill,
    // so mutate through a fresh add sequence.
    final all = List<ChatMessage>.from(list);
    all[idx] = message;
    _memory.clear();
    for (final m in all) {
      _memory.add(m);
    }
  }

  void clearConversation() {
    _memory.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
