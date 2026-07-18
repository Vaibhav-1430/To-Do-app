import '../../models/task.dart';

/// Resolves task dependencies and auto-unlocks tasks whose prerequisites are
/// done. Pure functions over the task list — the provider persists changes.
///
/// A task is *locked* while any task in its `dependsOn` list is incomplete.
/// When the last prerequisite completes, the dependent task unlocks
/// automatically.
class DependencyResolver {
  const DependencyResolver();

  /// Whether [task] should currently be locked given the full [tasks] list.
  bool shouldBeLocked(Task task, List<Task> tasks) {
    if (task.dependsOn.isEmpty) return false;
    final byId = {for (final t in tasks) t.id: t};
    return task.dependsOn.any((depId) {
      final dep = byId[depId];
      // Missing prerequisite is treated as satisfied (it may have been deleted).
      return dep != null && !dep.isCompleted;
    });
  }

  /// Recompute lock state for every task. Returns the tasks whose lock state
  /// actually changed (so the caller can persist just those).
  List<Task> recompute(List<Task> tasks) {
    final changed = <Task>[];
    for (final task in tasks) {
      if (task.isCompleted) continue;
      final locked = shouldBeLocked(task, tasks);
      if (locked != task.isLocked) {
        task.isLocked = locked;
        changed.add(task);
      }
    }
    return changed;
  }

  /// Tasks unlocked *by* completing [completed] (i.e. newly actionable).
  List<Task> unlockedBy(Task completed, List<Task> tasks) {
    final result = <Task>[];
    for (final task in tasks) {
      if (task.isCompleted || task.id == completed.id) continue;
      if (task.dependsOn.contains(completed.id) &&
          !shouldBeLocked(task, tasks)) {
        if (task.isLocked) {
          task.isLocked = false;
          result.add(task);
        }
      }
    }
    return result;
  }

  /// Topological order of [tasks] respecting dependencies (best-effort;
  /// cycles fall back to input order for the offending nodes).
  List<Task> topologicalOrder(List<Task> tasks) {
    final byId = {for (final t in tasks) t.id: t};
    final visited = <String>{};
    final result = <Task>[];

    void visit(Task t, Set<String> stack) {
      final id = t.id;
      if (id == null || visited.contains(id) || stack.contains(id)) return;
      stack.add(id);
      for (final depId in t.dependsOn) {
        final dep = byId[depId];
        if (dep != null) visit(dep, stack);
      }
      stack.remove(id);
      visited.add(id);
      result.add(t);
    }

    for (final t in tasks) {
      visit(t, {});
    }
    return result;
  }
}
