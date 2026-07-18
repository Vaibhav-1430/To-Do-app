import '../../services/llm/llm_client.dart';
import 'prompts.dart';

/// Reminder Prompt — turns a bare reminder into an intelligent, motivating
/// nudge that references why the task matters now.
class ReminderPrompt {
  ReminderPrompt._();

  static List<LlmMessage> build({
    required String title,
    required int stage,
    required String dueIso,
    required String contextBlock,
  }) {
    return [
      const LlmMessage.system(PromptCommon.persona),
      LlmMessage.user('''
Write a short, intelligent reminder (max 2 sentences) for this task.
It should feel personal and reference why finishing now helps — not a
generic "reminder". Reminder stage: $stage of 3 (later = more urgent).

$contextBlock

Task: "$title"
Due: $dueIso

Return plain text only — no JSON, no quotes.'''),
    ];
  }
}
