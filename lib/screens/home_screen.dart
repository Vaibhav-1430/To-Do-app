import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../providers/task_provider.dart';
import 'add_task_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  @override
  void initState() {
    super.initState();

    // 🔥 Fetch tasks from Firebase when screen loads
    Future.microtask(() =>
        Provider.of<TaskProvider>(context, listen: false).fetchTasks());
  }

  @override
  Widget build(BuildContext context) {
    final taskData = context.watch<TaskProvider>();
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text("HoneyDo ⭐ ${taskData.stars}"),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.person),
            onSelected: (value) async {
              if (value == "logout") {
                await FirebaseAuth.instance.signOut();
              }
            },
            itemBuilder: (context) => [

              // 📧 Email
              PopupMenuItem(
                enabled: false,
                child: Text(user?.email ?? "No User"),
              ),

              // 🏅 Badges
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Badges 🏅",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),

                    taskData.badges.isEmpty
                        ? const Text("installed and still useless 💀")
                        : Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: taskData.badges.map((badge) {
                        return Chip(
                          label: Text(
                            badge,
                            style: const TextStyle(fontSize: 12),
                          ),
                          backgroundColor: Colors.amber.shade100,
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              // 🚪 Logout
              const PopupMenuItem(
                value: "logout",
                child: Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 10),
                    Text("Logout"),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),

      body: SafeArea(
        child: taskData.tasks.isEmpty
            ? const Center(
          child: Text(
            "installed and still useless 💀",
            style: TextStyle(fontSize: 18),
          ),
        )
            : ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 80),
          itemCount: taskData.tasks.length,
          itemBuilder: (context, index) {
            final task = taskData.tasks[index];

            return Card(
              margin: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 6),
              child: ListTile(

                // ✅ Checkbox + Badge Logic
                leading: Checkbox(
                  value: task.isCompleted,
                  onChanged: (_) async {
                    await taskData.toggleTask(index);

                    final badge =
                    taskData.badgeMap[taskData.completedTasks];

                    if (badge != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("🏅 $badge"),
                          backgroundColor: Colors.deepPurple,
                        ),
                      );
                    }
                  },
                ),

                // 📝 Title
                title: Text(
                  task.title,
                  style: TextStyle(
                    decoration: task.isCompleted
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),

                // 📄 Description
                subtitle: Text(task.description),

                // ✏️ Edit + 🗑️ Delete
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddTaskScreen(
                              isEdit: true,
                              index: index,
                              task: task,
                            ),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete,
                          color: Colors.red),
                      onPressed: () {
                        _showDeleteDialog(context, taskData, index);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AddTaskScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  // 🧼 Delete Dialog
  void _showDeleteDialog(
      BuildContext context, TaskProvider taskData, int index) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Task"),
        content: const Text(
            "Are you sure you want to delete this task?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              await taskData.deleteTask(index);
              Navigator.pop(context);
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }
}