import '../../services/llm/llm_client.dart';
import 'prompts.dart';

/// Natural-Language Task Creation Prompt — turns free text like
/// "Study OS for 2 hours tomorrow evening" into structured task fields, and
/// detects recurrence ("every Monday").
class NlTaskPrompt {
  NlTaskPrompt._();

  static List<LlmMessage> build({
    required String input,
    required String nowIso,
  }) {
    return [
      const LlmMessage.system(PromptCommon.persona),
      LlmMessage.user('''
Convert this natural-language request into a structured task.
Resolve relative dates/times against the current time.

Request: "$input"
Current time: $nowIso

Categories: ${PromptCommon.categories}
Priorities: ${PromptCommon.priorities}

Return JSON:
{
  "title": "<concise imperative title>",
  "description": "<optional detail>",
  "category": "<one category>",
  "priority": "<one priority>",
  "dueDateIso": "<ISO 8601 or null>",
  "reminderIso": "<ISO 8601 or null>",
  "estimatedMinutes": <int>,
  "aiNotes": "<one line on how you interpreted it>",
  "tags": ["..."],
  "isRecurring": <true|false>,
  "recurrenceNote": "<e.g. 'every Monday' or null>"
}
${PromptCommon.jsonOnly}'''),
    ];
  }
}
