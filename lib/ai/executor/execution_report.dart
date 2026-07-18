/// Structured record of a single execution attempt (or refusal).
library;

import '../execution/execution_output.dart';

enum ExecutionResultStatus {
  success,
  failed,
  denied,
  awaitingApproval,
  blocked,
}

extension ExecutionResultStatusX on ExecutionResultStatus {
  String get key => name;

  static ExecutionResultStatus fromKey(String? key) =>
      ExecutionResultStatus.values.firstWhere(
        (s) => s.name == key,
        orElse: () => ExecutionResultStatus.failed,
      );
}

enum CompletionMethod {
  manualByUser,
  aiAutomatic,
  aiWithApproval,
  reminderEscalation,
}

extension CompletionMethodX on CompletionMethod {
  String get key => name;

  static CompletionMethod fromKey(String? key) =>
      CompletionMethod.values.firstWhere(
        (m) => m.name == key,
        orElse: () => CompletionMethod.manualByUser,
      );
}

class ExecutionReport {
  final String id;
  final String taskId;
  final String agentUsed;
  final DateTime executionTime;

  /// Precise start/finish timestamps (Phase 4). Default to executionTime for
  /// legacy reports that predate these fields.
  final DateTime startedAt;
  final DateTime finishedAt;
  final int durationMs;
  final ExecutionResultStatus result;
  final String summary;
  final List<String> errors;
  final int retryCount;
  final CompletionMethod completionMethod;

  /// Whether the user has confirmed the real-world action (e.g. "I sent it").
  final bool userConfirmation;

  /// The artifact this execution produced, if any.
  final ExecutionOutput? output;

  ExecutionReport({
    required this.id,
    required this.taskId,
    required this.agentUsed,
    required this.executionTime,
    DateTime? startedAt,
    DateTime? finishedAt,
    required this.durationMs,
    required this.result,
    required this.summary,
    this.errors = const [],
    this.retryCount = 0,
    required this.completionMethod,
    this.userConfirmation = false,
    this.output,
  })  : startedAt = startedAt ?? executionTime,
        finishedAt = finishedAt ?? executionTime;

  ExecutionReport copyWith({
    ExecutionResultStatus? result,
    String? summary,
    bool? userConfirmation,
    ExecutionOutput? output,
  }) =>
      ExecutionReport(
        id: id,
        taskId: taskId,
        agentUsed: agentUsed,
        executionTime: executionTime,
        startedAt: startedAt,
        finishedAt: finishedAt,
        durationMs: durationMs,
        result: result ?? this.result,
        summary: summary ?? this.summary,
        errors: errors,
        retryCount: retryCount,
        completionMethod: completionMethod,
        userConfirmation: userConfirmation ?? this.userConfirmation,
        output: output ?? this.output,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'taskId': taskId,
        'agentUsed': agentUsed,
        'executionTime': executionTime.toIso8601String(),
        'startedAt': startedAt.toIso8601String(),
        'finishedAt': finishedAt.toIso8601String(),
        'durationMs': durationMs,
        'result': result.key,
        'summary': summary,
        'errors': errors,
        'retryCount': retryCount,
        'completionMethod': completionMethod.key,
        'userConfirmation': userConfirmation,
        'output': output?.toMap(),
      };

  factory ExecutionReport.fromMap(Map<String, dynamic> map) => ExecutionReport(
        id: map['id'] ?? '',
        taskId: map['taskId'] ?? '',
        agentUsed: map['agentUsed'] ?? '',
        executionTime:
            DateTime.tryParse(map['executionTime'] ?? '') ?? DateTime.now(),
        startedAt: DateTime.tryParse(map['startedAt'] ?? ''),
        finishedAt: DateTime.tryParse(map['finishedAt'] ?? ''),
        durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
        result: ExecutionResultStatusX.fromKey(map['result'] as String?),
        summary: map['summary'] ?? '',
        errors:
            (map['errors'] as List?)?.map((e) => e.toString()).toList() ?? [],
        retryCount: (map['retryCount'] as num?)?.toInt() ?? 0,
        completionMethod:
            CompletionMethodX.fromKey(map['completionMethod'] as String?),
        userConfirmation: map['userConfirmation'] == true,
        output: map['output'] != null
            ? ExecutionOutput.fromMap(
                Map<String, dynamic>.from(map['output']))
            : null,
      );
}
