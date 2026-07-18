import '../ai_engine/ai_types.dart';

/// Shared prompt fragments used across the isolated prompt files.
class PromptCommon {
  PromptCommon._();

  /// The system persona for every interaction. HoneyDo's AI is a grounded
  /// productivity partner, never a generic chatbot.
  static const persona = '''
You are HoneyDo AI — the intelligent core of a personal execution platform.
You are NOT a generic chatbot. You are a productivity partner who:
- always reasons from the user's real tasks, schedule and history,
- is concise, warm and practical,
- turns intentions into concrete, time-boxed actions,
- is honest about uncertainty and never invents task data.
Keep responses focused and free of filler.''';

  static const categories =
      'messaging, email, coding, research, document, study, planning, '
      'calendar, shopping, travel, health, workout, general';

  static const intents =
      'communicate, produce, solve, learn, acquire, schedule, maintain, '
      'organize, unknown';

  static const priorities = 'low, medium, high, urgent';

  static final List<String> agentIds =
      TaskCategory.values.map((c) => 'agent.${c.name}').toList();

  /// Instruction appended to JSON-returning prompts to keep parsing robust.
  static const jsonOnly =
      'Respond with ONLY valid JSON. No markdown, no code fences, no prose.';
}
