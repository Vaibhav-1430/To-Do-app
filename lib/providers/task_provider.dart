import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

  List<Task> get tasks => _tasks;

  // 🔥 FIREBASE REFERENCE
  final user = FirebaseAuth.instance.currentUser;

  CollectionReference get taskRef => FirebaseFirestore.instance
      .collection('users')
      .doc(user!.uid)
      .collection('tasks');

  // ============================
  // 🔄 FETCH TASKS FROM FIREBASE
  // ============================
  Future<void> fetchTasks() async {
    final snapshot = await taskRef.get();

    _tasks.clear();
    stars = 0;
    completedTasks = 0;

    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;

      final task = Task(
        id: doc.id,
        title: data['title'] ?? "",
        description: data['description'] ?? "",
        isCompleted: data['isCompleted'] ?? false, dateTime: null,
      );

      _tasks.add(task);

      // 🔁 Recalculate stats
      if (task.isCompleted) {
        stars++;
        completedTasks++;
      }
    }

    _recalculateBadges();
    notifyListeners();
  }

  // ============================
  // ➕ ADD TASK
  // ============================
  Future<void> addTask(Task task) async {
    final doc = await taskRef.add({
      'title': task.title,
      'description': task.description,
      'isCompleted': false,
    });

    task.id = doc.id;
    _tasks.add(task);

    notifyListeners();
  }

  // ============================
  // ✅ TOGGLE TASK
  // ============================
  Future<void> toggleTask(int index) async {
    final task = _tasks[index];
    task.isCompleted = !task.isCompleted;

    await taskRef.doc(task.id).update({
      'isCompleted': task.isCompleted,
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

    } else {
      stars--;
      completedTasks--;
    }

    notifyListeners();
  }

  // ============================
  // ✏️ UPDATE TASK
  // ============================
  Future<void> updateTask(int index, String newTitle, String newDesc) async {
    final task = _tasks[index];

    task.title = newTitle;
    task.description = newDesc;

    await taskRef.doc(task.id).update({
      'title': newTitle,
      'description': newDesc,
    });

    notifyListeners();
  }

  // ============================
  // ❌ DELETE TASK
  // ============================
  Future<void> deleteTask(int index) async {
    final task = _tasks[index];

    await taskRef.doc(task.id).delete();

    _tasks.removeAt(index);
    notifyListeners();
  }

  // ============================
  // 🧠 RECALCULATE BADGES
  // ============================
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