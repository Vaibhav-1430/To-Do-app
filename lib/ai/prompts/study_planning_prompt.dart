import '../../services/llm/llm_client.dart';
import 'prompts.dart';

/// Study Planning Prompt — builds a focused revision plan for a subject.
class StudyPlanningPrompt {
  StudyPlanningPrompt._();

  static List<LlmMessage> build({
    required String subject,
    required String contextBlock,
  }) {
    return [
      const LlmMessage.system(PromptCommon.persona),
      LlmMessage.user('''
Build a study/revision plan for: "$subject".
Break the subject into units, order them by dependency and difficulty, add
spaced recall checkpoints, and suggest session lengths with breaks. Ground
timing in the user's schedule and productive hours.

$contextBlock

Respond in clear, well-structured markdown (headings + bullets). Be specific
and actionable; no filler.'''),
    ];
  }
}
