import '../executor/execution_report.dart';
import '../memory/ai_memory.dart';
import 'ai_task_metadata.dart';

/// Events emitted by the AI core. State layers (providers) subscribe to
/// these — AI classes never touch UI state directly.
sealed class AiEvent {
  final DateTime at;
  AiEvent() : at = DateTime.now();
}

class TaskAnalyzed extends AiEvent {
  final String taskId;
  final AiTaskMetadata metadata;
  TaskAnalyzed(this.taskId, this.metadata);
}

class ApprovalRequested extends AiEvent {
  final String taskId;
  final String taskTitle;
  final String agentName;
  final String rationale;
  ApprovalRequested({
    required this.taskId,
    required this.taskTitle,
    required this.agentName,
    required this.rationale,
  });
}

class ExecutionCompleted extends AiEvent {
  final ExecutionReport report;
  ExecutionCompleted(this.report);
}

class ReminderFired extends AiEvent {
  final String taskId;
  final String taskTitle;
  final int stage;
  ReminderFired({
    required this.taskId,
    required this.taskTitle,
    required this.stage,
  });
}

class MemoryUpdated extends AiEvent {
  final AiMemorySnapshot snapshot;
  MemoryUpdated(this.snapshot);
}
