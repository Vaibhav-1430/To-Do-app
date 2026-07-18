import '../../services/llm/llm_client.dart';
import 'prompts.dart';

/// Coding Assistant Prompt — guidance for a coding task. Coaches approach
/// and complexity; does not just dump a solution unless asked.
class CodingAssistantPrompt {
  CodingAssistantPrompt._();

  static List<LlmMessage> build({
    required String problem,
    required String contextBlock,
  }) {
    return [
      const LlmMessage.system(PromptCommon.persona),
      LlmMessage.user('''
The user needs coding guidance for: "$problem".
Coach them: restate the problem, outline an approach, note edge cases and
target time/space complexity, and suggest test cases. Prefer teaching the
strategy over dumping a full solution unless explicitly asked to.

$contextBlock

Respond in concise, well-structured markdown.'''),
    ];
  }
}
