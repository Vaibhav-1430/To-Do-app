import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/task_provider.dart';

class AddTaskScreen extends StatefulWidget {
  final bool isEdit;
  final int? index;
  final Task? task;

  const AddTaskScreen({
    super.key,
    this.isEdit = false,
    this.index,
    this.task,
  });

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final titleController = TextEditingController();
  final descController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // 🔥 Set initial values (only once)
    if (widget.isEdit && widget.task != null) {
      titleController.text = widget.task!.title;
      descController.text = widget.task!.description;
    }
  }

  @override
  Widget build(BuildContext context) {
    final taskData = Provider.of<TaskProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? "Edit Task" : "Add Task"),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          children: [

            // 📝 Title
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: "Title",
              ),
            ),

            // 📄 Description
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: "Description",
              ),
            ),

            const SizedBox(height: 20),

            // 🔥 Button
            ElevatedButton(
              onPressed: () async {
                final title = titleController.text.trim();
                final desc = descController.text.trim();

                // 🚫 Prevent empty title
                if (title.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        "Task title cannot be empty",
                        style: TextStyle(color: Colors.deepPurple),
                      ),
                      backgroundColor: Colors.yellow,
                    ),
                  );
                  return;
                }

                // Optional: prevent both empty
                if (title.isEmpty && desc.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Enter at least something 😅"),
                    ),
                  );
                  return;
                }

                if (widget.isEdit) {
                  await taskData.updateTask(
                    widget.index!,
                    title,
                    desc,
                  );
                } else {
                  await taskData.addTask(
                    Task(
                      title: title,
                      description: desc,
                      dateTime: DateTime.now(),
                    ),
                  );
                }

                Navigator.pop(context);
              },
              child: Text(widget.isEdit ? "Update" : "Add"),
            ),
          ],
        ),
      ),
    );
  }
}