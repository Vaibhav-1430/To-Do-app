import '../../models/task.dart';
import 'execution_report.dart';

/// Persistence contract used by the execution/reminder engines to save AI
/// state without knowing about Firestore (repository pattern).
abstract class AiTaskStore {
  /// Persist the task's `ai` metadata (and permission) fields.
  Future<void> saveTaskAi(Task task);

  /// Persist an execution report.
  Future<void> saveReport(ExecutionReport report);
}

/// In-memory implementation for tests and logged-out sessions.
class InMemoryAiTaskStore implements AiTaskStore {
  final List<Task> savedTasks = [];
  final List<ExecutionReport> reports = [];

  @override
  Future<void> saveTaskAi(Task task) async => savedTasks.add(task);

  @override
  Future<void> saveReport(ExecutionReport report) async => reports.add(report);
}
