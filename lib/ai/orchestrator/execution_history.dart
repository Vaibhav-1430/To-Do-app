/// A complete, auditable record of one AI execution — richer than the
/// per-task [ExecutionReport], capturing provider + token usage for cost and
/// performance analysis.
library;

class ExecutionHistoryEntry {
  final String id;
  final String taskId;
  final String taskTitle;
  final String agentId;
  final String provider; // "Groq" / "Offline"
  final String input; // what the agent was asked to do
  final String output; // short output preview
  final String status; // success / failed / denied / …
  final int durationMs;
  final int retries;
  final int? tokensUsed;
  final DateTime timestamp;

  const ExecutionHistoryEntry({
    required this.id,
    required this.taskId,
    required this.taskTitle,
    required this.agentId,
    required this.provider,
    required this.input,
    required this.output,
    required this.status,
    required this.durationMs,
    required this.retries,
    this.tokensUsed,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'taskId': taskId,
        'taskTitle': taskTitle,
        'agentId': agentId,
        'provider': provider,
        'input': input,
        'output': output,
        'status': status,
        'durationMs': durationMs,
        'retries': retries,
        'tokensUsed': tokensUsed,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ExecutionHistoryEntry.fromMap(Map<String, dynamic> m) =>
      ExecutionHistoryEntry(
        id: m['id']?.toString() ?? '',
        taskId: m['taskId']?.toString() ?? '',
        taskTitle: m['taskTitle']?.toString() ?? '',
        agentId: m['agentId']?.toString() ?? '',
        provider: m['provider']?.toString() ?? '',
        input: m['input']?.toString() ?? '',
        output: m['output']?.toString() ?? '',
        status: m['status']?.toString() ?? '',
        durationMs: (m['durationMs'] as num?)?.toInt() ?? 0,
        retries: (m['retries'] as num?)?.toInt() ?? 0,
        tokensUsed: (m['tokensUsed'] as num?)?.toInt(),
        timestamp:
            DateTime.tryParse(m['timestamp']?.toString() ?? '') ??
                DateTime.now(),
      );
}

/// Persistence contract for execution history (repository pattern).
abstract class ExecutionHistoryRepository {
  Future<void> append(ExecutionHistoryEntry entry);
  Future<List<ExecutionHistoryEntry>> recent({int limit = 100});
}

/// In-memory implementation for tests / logged-out sessions.
class InMemoryExecutionHistoryRepository
    implements ExecutionHistoryRepository {
  final List<ExecutionHistoryEntry> entries = [];

  @override
  Future<void> append(ExecutionHistoryEntry entry) async =>
      entries.insert(0, entry);

  @override
  Future<List<ExecutionHistoryEntry>> recent({int limit = 100}) async =>
      entries.take(limit).toList();
}
