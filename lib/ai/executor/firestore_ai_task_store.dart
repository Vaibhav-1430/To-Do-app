import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/task.dart';
import '../permissions/execution_permission.dart';
import 'ai_task_store.dart';
import 'execution_report.dart';

/// Firestore-backed store:
///  - task AI metadata → users/{uid}/tasks/{taskId}.ai
///  - execution reports → users/{uid}/ai_reports/{reportId}
/// Best-effort: persistence failures never break the AI flow.
class FirestoreAiTaskStore implements AiTaskStore {
  final String? Function() uid;

  FirestoreAiTaskStore({required this.uid});

  CollectionReference<Map<String, dynamic>>? _users() {
    final id = uid();
    if (id == null) return null;
    return FirebaseFirestore.instance.collection('users');
  }

  @override
  Future<void> saveTaskAi(Task task) async {
    try {
      final users = _users();
      final id = uid();
      if (users == null || id == null || task.id == null) return;
      await users.doc(id).collection('tasks').doc(task.id).update({
        'ai': task.ai?.toMap(),
        'executionPermission': task.executionPermission.key,
      });
    } catch (_) {
      // Best-effort persistence.
    }
  }

  @override
  Future<void> saveReport(ExecutionReport report) async {
    try {
      final users = _users();
      final id = uid();
      if (users == null || id == null) return;
      await users
          .doc(id)
          .collection('ai_reports')
          .doc(report.id)
          .set(report.toMap());
    } catch (_) {
      // Best-effort persistence.
    }
  }
}
