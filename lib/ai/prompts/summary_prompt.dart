import '../../services/llm/llm_client.dart';
import 'prompts.dart';

/// Summary Prompt — the Task Summarizer's five-part output.
class SummaryPrompt {
  SummaryPrompt._();

  static List<LlmMessage> build({
    required String title,
    required String description,
    required String status,
    required String contextBlock,
  }) {
    return [
      const LlmMessage.system(PromptCommon.persona),
      LlmMessage.user('''
Summarize this task for the user.

$contextBlock

Task: "$title"
Details: "$description"
Status: $status

Return JSON:
{
  "oneLine": "<single sentence>",
  "detailed": "<2-3 sentences>",
  "executionRecommendation": "<how best to tackle it>",
  "motivation": "<one motivating line, specific to them>",
  "nextAction": "<the immediate next step>"
}
${PromptCommon.jsonOnly}'''),
    ];
  }
}
