import '../../services/llm/llm_client.dart';
import 'prompts.dart';

/// Prompts that generate the real *output content* produced during execution
/// (as opposed to analysis/planning). Kept isolated so each agent's
/// generation prompt lives in one place.
class ExecutionPrompts {
  ExecutionPrompts._();

  static List<LlmMessage> message(String task, String? recipient) => [
        const LlmMessage.system(PromptCommon.persona),
        LlmMessage.user('''
Draft a short, natural message for this task. Match a friendly personal tone.
Task: "$task"
${recipient != null ? 'Recipient: $recipient' : ''}
Return ONLY the message text — no preamble, no quotes.'''),
      ];

  static List<LlmMessage> email(String task) => [
        const LlmMessage.system(PromptCommon.persona),
        LlmMessage.user('''
Write a professional email for this task. Infer a suitable subject and tone.
Task: "$task"
Return JSON: {"subject": "...", "body": "..."}
${PromptCommon.jsonOnly}'''),
      ];

  static List<LlmMessage> code(String task) => [
        const LlmMessage.system(PromptCommon.persona),
        LlmMessage.user('''
Solve this coding task. Provide a clear explanation of the approach and a
clean, optimized solution.
Task: "$task"
Return JSON:
{"language": "<e.g. python/dart>", "explanation": "<approach + complexity>",
 "code": "<the full solution as plain code, no markdown fences>"}
${PromptCommon.jsonOnly}'''),
      ];

  static List<LlmMessage> study(String subject) => [
        const LlmMessage.system(PromptCommon.persona),
        LlmMessage.user('''
Create a study package for: "$subject".
Return JSON:
{"roadmap": ["step", "..."],
 "subtasks": ["chapter/unit", "..."],
 "revisionPlan": "<spaced schedule as markdown>",
 "quiz": [{"q": "...", "a": "..."}]}
${PromptCommon.jsonOnly}'''),
      ];

  static List<LlmMessage> research(String topic) => [
        const LlmMessage.system(PromptCommon.persona),
        LlmMessage.user('''
Research this topic and produce structured notes.
Topic: "$topic"
Return JSON:
{"summary": "<3-5 sentence overview>",
 "keyPoints": ["...", "..."],
 "notes": "<detailed notes as markdown>"}
${PromptCommon.jsonOnly}'''),
      ];

  static List<LlmMessage> document(String task) => [
        const LlmMessage.system(PromptCommon.persona),
        LlmMessage.user('''
Draft a document for this task (resume, application, meeting notes, etc.).
Choose the right structure automatically.
Task: "$task"
Return well-structured markdown, ready to export. No JSON, no code fences.'''),
      ];
}
