import '../../services/llm/llm_client.dart';
import 'prompts.dart';

/// Task Classification Prompt — produces the rich task-understanding metadata
/// (category, intent, priority, duration, difficulty, reminder, agent).
class ClassificationPrompt {
  ClassificationPrompt._();

  static List<LlmMessage> build({
    required String title,
    required String description,
    required String nowIso,
  }) {
    return [
      const LlmMessage.system(PromptCommon.persona),
      LlmMessage.user('''
Analyze this task and return structured understanding.

Title: "$title"
Description: "$description"
Current time: $nowIso

Categories: ${PromptCommon.categories}
Intents: ${PromptCommon.intents}
Priorities: ${PromptCommon.priorities}
Agent ids: ${PromptCommon.agentIds.join(', ')}

Return JSON with exactly these keys:
{
  "category": "<one category>",
  "intent": "<one intent>",
  "priority": "<one priority>",
  "estimatedMinutes": <integer>,
  "estimatedDurationText": "<human phrase e.g. 'about 30 seconds'>",
  "difficulty": "easy|medium|hard",
  "suggestedReminderText": "<e.g. 'Today 8 PM' or 'None'>",
  "suggestedReminderOffsetMinutes": <minutes before due, or null>,
  "suggestedAgentId": "<one agent id>",
  "reasoning": "<one or two sentences>",
  "tags": ["<short>", "..."]
}
${PromptCommon.jsonOnly}'''),
    ];
  }
}
