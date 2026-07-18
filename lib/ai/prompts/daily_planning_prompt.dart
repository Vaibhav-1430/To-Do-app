import '../../services/llm/llm_client.dart';
import 'prompts.dart';

/// Daily Planning Prompt — "Plan my day": prioritize, estimate, build a
/// timeline, insert breaks, optimize.
class DailyPlanningPrompt {
  DailyPlanningPrompt._();

  static List<LlmMessage> build({required String contextBlock}) {
    return [
      const LlmMessage.system(PromptCommon.persona),
      LlmMessage.user('''
Plan the user's day. Prioritize today's (and overdue) tasks by due date,
priority, estimated duration and their productivity patterns. Build a
realistic timeline starting from the current time, insert short breaks,
and optimize for their most productive hours.

$contextBlock

Return JSON:
{
  "headline": "<one-line summary of the plan>",
  "blocks": [
    {"startTime": "HH:MM", "endTime": "HH:MM", "title": "...",
     "taskId": "<id or null>", "isBreak": false, "note": "<optional>"}
  ],
  "coachingNote": "<one short paragraph of encouragement + strategy>"
}
Reference real task ids from the context. ${PromptCommon.jsonOnly}'''),
    ];
  }
}
