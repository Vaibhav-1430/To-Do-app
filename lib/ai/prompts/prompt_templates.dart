/// Prompt templates for the future LLM integration.
///
/// Nothing here calls a model today. When an LLM provider is added, the
/// LLM-backed classifier / planner / agents render these templates and the
/// rest of the architecture stays untouched.
library;

class PromptTemplate {
  final String id;
  final String template;

  const PromptTemplate({required this.id, required this.template});

  /// Substitute `{{name}}` placeholders.
  String render(Map<String, String> vars) {
    var out = template;
    vars.forEach((k, v) => out = out.replaceAll('{{$k}}', v));
    return out;
  }
}

class PromptLibrary {
  PromptLibrary._();

  static const classifyTask = PromptTemplate(
    id: 'classify_task.v1',
    template: '''
You are the task classifier of HoneyDo, a personal execution platform.
Classify the task into exactly one category:
messaging, email, coding, research, document, study, planning, calendar,
shopping, travel, health, workout, general.

Task title: {{title}}
Task description: {{description}}

Respond as JSON: {"category": "...", "confidence": 0.0-1.0, "signals": ["..."]}
''',
  );

  static const detectIntent = PromptTemplate(
    id: 'detect_intent.v1',
    template: '''
Determine the user's underlying intent for this task. One of:
communicate, produce, solve, learn, acquire, schedule, maintain, organize.

Task: {{title}} — {{description}}
Category: {{category}}

Respond as JSON: {"intent": "..."}
''',
  );

  static const planExecution = PromptTemplate(
    id: 'plan_execution.v1',
    template: '''
You are {{agentName}}, a specialist agent. Create a step-by-step execution
plan for the task below. Steps must be concrete and verifiable. Mark any
step that requires user approval.

Task: {{title}} — {{description}}
Due: {{dueDate}}
User's preferred working hours: {{preferredHours}}

Respond as JSON: {"steps": [{"title": "...", "detail": "...",
"type": "preparation|action|verification|report", "estimatedMinutes": 0}],
"requiresApproval": true|false}
''',
  );

  static const summarizeExecution = PromptTemplate(
    id: 'summarize_execution.v1',
    template: '''
Summarize this execution result for the user in two sentences, plain
language, honest about anything that failed.

Agent: {{agentName}}
Task: {{title}}
Outcome: {{outcome}}
Errors: {{errors}}
''',
  );

  static const weeklyInsight = PromptTemplate(
    id: 'weekly_insight.v1',
    template: '''
Given this productivity memory snapshot, produce 3 specific, actionable
recommendations. Avoid generic advice.

Snapshot: {{memoryJson}}
''',
  );
}
