import '../../services/llm/llm_client.dart';
import '../models/chat_message.dart';
import 'prompts.dart';

/// Chat Prompt — the general assistant turn. Always grounded in context and
/// prior conversation. Handles: plan my day, explain a task, summarize
/// progress, study plans, coding help, research, coaching, weekly/monthly
/// review — all as one context-aware assistant, never a generic chatbot.
class ChatPrompt {
  ChatPrompt._();

  static List<LlmMessage> build({
    required String contextBlock,
    required List<ChatMessage> history,
    required String userMessage,
  }) {
    final messages = <LlmMessage>[
      LlmMessage.system('''
${PromptCommon.persona}

You have live access to the user's productivity context below. Use it in
every answer. If they ask to "plan my day", produce a concrete timeline. If
they ask about "this task" or a specific one, reference the real task. For
"weekly/monthly review", summarize their streak, completion rate and
categories. Never claim data you don't have.

$contextBlock'''),
    ];

    // Replay recent turns so the model has conversational memory.
    for (final m in history) {
      messages.add(m.isUser
          ? LlmMessage.user(m.text)
          : LlmMessage.assistant(m.text));
    }
    messages.add(LlmMessage.user(userMessage));
    return messages;
  }
}
