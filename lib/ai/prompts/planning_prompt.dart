import '../../services/llm/llm_client.dart';
import 'prompts.dart';

/// Planning Prompt — for a single task, generate steps, timing, dependencies,
/// best time, risks and a success probability.
class PlanningPrompt {
  PlanningPrompt._();

  static List<LlmMessage> build({
    required String title,
    required String description,
    required String dueIso,
    required String contextBlock,
  }) {
    return [
      const LlmMessage.system(PromptCommon.persona),
      LlmMessage.user('''
Create an execution plan for this task, grounded in the user's context.

$contextBlock

Task: "$title"
Details: "$description"
Due: $dueIso

Return JSON:
{
  "steps": [{"title": "...", "detail": "...", "estimatedMinutes": <int>}],
  "totalEstimatedMinutes": <int>,
  "dependencies": ["..."],
  "bestTime": "<when to do it, referencing their schedule>",
  "risks": ["..."],
  "successProbability": <0.0-1.0>
}
${PromptCommon.jsonOnly}'''),
    ];
  }
}
