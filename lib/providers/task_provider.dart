import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../ai/ai_core.dart';
import '../ai/workflow/workflow.dart';
import '../models/task.dart';

class TaskProvider with ChangeNotifier {
  // 🏅 BADGE SYSTEM
  final Map<int, String> badgeMap = {
    0: "installed and still useless 💀",
    10: "First Slay 💅",
    20: "Getting Real",
    30: "Not Lazy?? 😭",
    40: "Lowkey Productive",
    50: "Half-Century Babe ✨",
    60: "Momentum Mode 🔥",
    69: "Nice 😏",
    70: "Task Machine 🤖",
    80: "No Excuses",
    90: "Almost Elite",
    100: "100??? who hurt you 💀",
    110: "Still Going?? 😳",
    120: "Built Different",
    130: "Focus Freak 🧠",
    140: "Discipline Era 💼",
    150: "Main Character Arc 🎬",
    160: "Productivity Demon 😈",
    170: "Unstoppable 🚀",
    180: "God Tier Grinding ⚡",
    190: "Limit Who? 🤨",
    200: "Call karu bachha?"
  };

  // 📊 STATE
  final List<Task> _tasks = [];
  int stars = 0;
  int completedTasks = 0;
  List<String> badges = [];
  bool specialThemeUnlocked = false;
  bool isLoading = false;

  /// Display name, set once the profile loads. Used by the AI context so the
  /// assistant can address the user by name.
  String displayName = 'there';
  void setDisplayName(String name) {
    if (name.isNotEmpty && name != displayName) {
      displayName = name;
      notifyListeners();
    }
  }

  List<Task> get tasks => _tasks;

  // 🔥 FIREBASE REFERENCE
  // Getter (not a field): the provider is constructed before login, so a
  // captured field would stay null after sign-in.
  User? get user => FirebaseAuth.instance.currentUser;

  CollectionReference get taskRef => FirebaseFirestore.instance
      .collection('users')
      .doc(user!.uid)
      .collection('tasks');

  // ============================
  // 🔄 FETCH TASKS FROM FIREBASE
  // ============================
  Future<void> fetchTasks() async {
    isLoading = true;
    notifyListeners();

    final snapshot = await taskRef.get();

    _tasks.clear();
    stars = 0;
    completedTasks = 0;

    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final task = Task.fromMap(doc.id, data);
      _tasks.add(task);

      // 🔁 Recalculate stats
      if (task.isCompleted) {
        stars++;
        completedTasks++;
      }
    }

    _sortTasks();
    _recalculateBadges();
    isLoading = false;
    notifyListeners();

    // 🧠 Backfill AI metadata for legacy/unanalyzed tasks (best-effort,
    // capped per fetch so cold starts stay cheap).
    final unanalyzed =
        _tasks.where((t) => t.ai == null && !t.isCompleted).take(10).toList();
    for (final t in unanalyzed) {
      unawaited(analyzeTask(t));
    }
  }

  // ============================
  // ➕ ADD TASK
  // ============================
  Future<void> addTask(Task task) async {
    final doc = await taskRef.add(task.toMap());
    task.id = doc.id;
    _tasks.add(task);
    _sortTasks();
    notifyListeners();

    // 🧠 Every new task passes through the understanding pipeline.
    // Fire-and-forget: the UI never waits on AI.
    unawaited(analyzeTask(task));
  }

  // ============================
  // 🧠 AI UNDERSTANDING
  // ============================
  Future<void> analyzeTask(Task task) async {
    try {
      final meta = await AiCore.instance.understand(task);
      task.ai = meta;
      if (task.id != null) {
        await taskRef.doc(task.id).update({'ai': meta.toMap()});
      }
      notifyListeners();
    } catch (_) {
      // Analysis is best-effort; the task works fine without it.
    }
  }

  // ============================
  // ✅ TOGGLE TASK
  // ============================
  Future<void> toggleTask(int index) async {
    final task = _tasks[index];
    task.isCompleted = !task.isCompleted;
    task.completedAt = task.isCompleted ? DateTime.now() : null;

    await taskRef.doc(task.id).update({
      'isCompleted': task.isCompleted,
      'completedAt': task.completedAt != null
          ? Timestamp.fromDate(task.completedAt!)
          : null,
    });

    if (task.isCompleted) {
      stars++;
      completedTasks++;

      if (badgeMap.containsKey(completedTasks)) {
        final badge = badgeMap[completedTasks]!;
        if (!badges.contains(badge)) {
          badges.add(badge);
        }
      }

      if (completedTasks == 69) {
        specialThemeUnlocked = true;
      }

      // 🧠 Feed the AI memory so recommendations improve over time.
      unawaited(AiCore.instance.memory.recordTaskCompleted(task));

      // 🤖 Phase 5: run autonomous follow-ups on completion.
      unawaited(_onTaskCompleted(task));
    } else {
      stars--;
      completedTasks--;
    }

    notifyListeners();
  }

  /// Phase-5 completion side effects: auto-unlock dependents, regenerate the
  /// next recurring instance, and fire the completion workflow. Best-effort —
  /// failures never block task completion.
  Future<void> _onTaskCompleted(Task task) async {
    final core = AiCore.instance;
    try {
      // 1. Auto-unlock any tasks that were waiting on this one.
      final unlocked = core.dependencies.unlockedBy(task, _tasks);
      for (final t in unlocked) {
        await taskRef.doc(t.id).update({'isLocked': false});
      }

      // 2. Regenerate the next instance of a recurring task.
      final next = core.recurrence.nextInstance(task);
      if (next != null) {
        await addTask(next);
      }

      // 3. Fire the "on task completion" workflow (summary → archive →
      //    notify → analytics).
      await core.orchestrator.fireWorkflows(
        WorkflowTrigger.taskCompleted,
        WorkflowContext(task: task),
      );

      if (unlocked.isNotEmpty) notifyListeners();
    } catch (_) {
      // Non-fatal.
    }
  }

  /// Phase-5: break a large task into AI-generated subtasks, persist them as
  /// linked child tasks (chained by dependency so they unlock in order).
  Future<List<Task>> breakDownTask(Task parent) async {
    final core = AiCore.instance;
    final steps = await core.breakdown.plan(parent);
    final children = core.breakdown.toChildTasks(parent, steps);
    String? prevId;
    final created = <Task>[];
    for (final child in children) {
      if (prevId != null) child.dependsOn = [prevId];
      await addTask(child);
      prevId = child.id;
      created.add(child);
    }
    notifyListeners();
    return created;
  }

  /// Toggle by task reference (safer than index when lists are filtered).
  Future<void> toggleTaskById(String id) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index != -1) await toggleTask(index);
  }

  // ============================
  // ✏️ UPDATE TASK (full)
  // ============================
  Future<void> updateTask(Task task) async {
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index == -1) return;
    _tasks[index] = task;
    await taskRef.doc(task.id).update(task.toMap());
    _sortTasks();
    notifyListeners();

    // 🧠 Title/description may have changed — re-run understanding.
    unawaited(analyzeTask(task));
  }

  /// Persist only the subtask list for a task (used by the detail drawer).
  Future<void> updateSubtasks(Task task) async {
    await taskRef.doc(task.id).update({
      'subtasks': task.subtasks.map((s) => s.toMap()).toList(),
    });
    notifyListeners();
  }

  // ============================
  // ❌ DELETE TASK
  // ============================
  Future<void> deleteTask(String id) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index == -1) return;
    final task = _tasks[index];
    await taskRef.doc(task.id).delete();

    if (task.isCompleted) {
      stars--;
      completedTasks--;
    }
    _tasks.removeAt(index);
    notifyListeners();
  }

  // ============================
  // 🔎 DERIVED / FILTERED VIEWS
  // ============================
  List<Task> get pendingTasks =>
      _tasks.where((t) => !t.isCompleted).toList();

  List<Task> get completedList =>
      _tasks.where((t) => t.isCompleted).toList();

  List<Task> get todayTasks {
    final now = DateTime.now();
    return _tasks
        .where((t) => !t.isCompleted && _isSameDay(t.dateTime, now))
        .toList();
  }

  List<Task> get upcomingTasks {
    final now = DateTime.now();
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return _tasks
        .where((t) => !t.isCompleted && t.dateTime.isAfter(endOfToday))
        .toList();
  }

  List<Task> tasksOn(DateTime day) =>
      _tasks.where((t) => _isSameDay(t.dateTime, day)).toList();

  // ============================
  // 📈 ANALYTICS
  // ============================

  /// Percentage of today's tasks that are done (0..1).
  double get todayProgress {
    final total = _tasks.where((t) => _isSameDay(t.dateTime, DateTime.now()));
    if (total.isEmpty) return 0;
    final done = total.where((t) => t.isCompleted).length;
    return done / total.length;
  }

  int get pendingCount => pendingTasks.length;

  /// A 0–100 blend of completion rate and momentum.
  int get productivityScore {
    if (_tasks.isEmpty) return 0;
    final rate = completedList.length / _tasks.length;
    final streakBonus = (currentStreak * 3).clamp(0, 30);
    return ((rate * 70) + streakBonus).round().clamp(0, 100);
  }

  /// Consecutive days (ending today or yesterday) with ≥1 completed task.
  int get currentStreak {
    final days = _completionDays();
    if (days.isEmpty) return 0;

    var streak = 0;
    var cursor = DateTime.now();
    // Allow the streak to still count if nothing done yet *today*.
    if (!days.contains(_dayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (days.contains(_dayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Completed-task counts keyed by day for the last [days] days (heatmap).
  Map<DateTime, int> completionHeatmap({int days = 91}) {
    final map = <DateTime, int>{};
    final today = DateTime.now();
    for (var i = 0; i < days; i++) {
      final d = DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: i));
      map[d] = 0;
    }
    for (final t in _tasks) {
      if (t.isCompleted && t.completedAt != null) {
        final d = DateTime(t.completedAt!.year, t.completedAt!.month,
            t.completedAt!.day);
        if (map.containsKey(d)) map[d] = map[d]! + 1;
      }
    }
    return map;
  }

  /// Completed counts for the last 7 days (Mon..Sun order not enforced),
  /// oldest → newest, for the weekly bar chart.
  List<int> get weeklyCompletions {
    final result = <int>[];
    final today = DateTime.now();
    for (var i = 6; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      final count = _tasks
          .where((t) =>
              t.isCompleted &&
              t.completedAt != null &&
              _isSameDay(t.completedAt!, day))
          .length;
      result.add(count);
    }
    return result;
  }

  /// Total estimated focus hours across pending tasks.
  double get focusHours {
    final mins =
        pendingTasks.fold<int>(0, (acc, t) => acc + t.estimatedMinutes);
    return mins / 60;
  }

  // ============================
  // 🧠 HELPERS
  // ============================
  void _sortTasks() {
    _tasks.sort((a, b) {
      // Pending before completed, then by due date, then priority.
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      final byDate = a.dateTime.compareTo(b.dateTime);
      if (byDate != 0) return byDate;
      return b.priority.index.compareTo(a.priority.index);
    });
  }

  Set<String> _completionDays() {
    return _tasks
        .where((t) => t.isCompleted && t.completedAt != null)
        .map((t) => _dayKey(t.completedAt!))
        .toSet();
  }

  String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _recalculateBadges() {
    badges.clear();
    for (var entry in badgeMap.entries) {
      if (completedTasks >= entry.key) {
        badges.add(entry.value);
      }
    }
    if (completedTasks >= 69) {
      specialThemeUnlocked = true;
    }
  }
}
