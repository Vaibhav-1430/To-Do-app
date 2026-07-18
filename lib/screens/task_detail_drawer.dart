import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/honey_checkbox.dart';
import '../widgets/progress_ring.dart';
import 'add_task_screen.dart';

/// A beautiful side panel that slides in from the right when a task is tapped.
/// Shows description, subtasks, notes, reminder timeline and activity.
class TaskDetailDrawer extends StatefulWidget {
  final String taskId;

  const TaskDetailDrawer({super.key, required this.taskId});

  /// Presents the drawer as a right-hand side sheet with a scrim.
  static Future<void> show(BuildContext context, Task task) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Task detail',
      barrierColor: Colors.black.withOpacity(0.55),
      transitionDuration: AppMotion.base,
      pageBuilder: (context, anim, secondaryAnim) =>
          TaskDetailDrawer(taskId: task.id!),
      transitionBuilder: (context, anim, secondaryAnim, child) {
        final curved =
            CurvedAnimation(parent: anim, curve: AppMotion.emphasized);
        return SlideTransition(
          position: Tween(begin: const Offset(1, 0), end: Offset.zero)
              .animate(curved),
          child: child,
        );
      },
    );
  }

  @override
  State<TaskDetailDrawer> createState() => _TaskDetailDrawerState();
}

class _TaskDetailDrawerState extends State<TaskDetailDrawer> {
  final _subtaskController = TextEditingController();
  final _notesController = TextEditingController();
  bool _notesInit = false;

  @override
  void dispose() {
    _subtaskController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final task = provider.tasks.firstWhere(
      (t) => t.id == widget.taskId,
      orElse: () => Task(title: ''),
    );

    // Task was deleted while open.
    if (task.id == null) {
      return const SizedBox.shrink();
    }

    if (!_notesInit) {
      _notesController.text = task.notes;
      _notesInit = true;
    }

    final width = MediaQuery.of(context).size.width;
    final panelWidth = width > 520 ? 460.0 : width * 0.92;

    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: panelWidth,
          height: double.infinity,
          decoration: const BoxDecoration(
            color: AppColors.background,
            border: Border(left: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _header(context, task, provider),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0,
                        AppSpacing.xl, AppSpacing.xxl),
                    children: [
                      _statusRow(task),
                      const SizedBox(height: AppSpacing.xl),
                      _metaGrid(task),
                      const SizedBox(height: AppSpacing.xl),
                      if (task.description.isNotEmpty) ...[
                        _sectionTitle('Description'),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          task.description,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                      ],
                      _subtasksSection(task, provider),
                      const SizedBox(height: AppSpacing.xl),
                      _notesSection(task, provider),
                      const SizedBox(height: AppSpacing.xl),
                      if (task.tags.isNotEmpty) ...[
                        _sectionTitle('Tags'),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children:
                              task.tags.map((t) => TagChip(t)).toList(),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                      ],
                      _activitySection(task),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, Task task, TaskProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, AppSpacing.lg, AppSpacing.md, AppSpacing.lg),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          _iconButton(Icons.close_rounded, () => Navigator.pop(context)),
          const Spacer(),
          _iconButton(Icons.edit_outlined, () {
            Navigator.pop(context);
            AddTaskSheet.show(context, task: task);
          }),
          const SizedBox(width: AppSpacing.sm),
          _iconButton(Icons.delete_outline_rounded, () async {
            final confirmed = await _confirmDelete(context);
            if (confirmed == true) {
              await provider.deleteTask(task.id!);
              if (context.mounted) Navigator.pop(context);
            }
          }, danger: true),
        ],
      ),
    );
  }

  Widget _statusRow(Task task) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HoneyCheckbox(
            value: task.isCompleted,
            size: 30,
            onChanged: (_) =>
                context.read<TaskProvider>().toggleTaskById(task.id!),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              task.title,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                height: 1.25,
                decoration: task.isCompleted
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
                decorationColor: AppColors.textTertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metaGrid(Task task) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _metaLine(Icons.flag_rounded, 'Priority',
              child: PriorityChip(priority: task.priority)),
          _divider(),
          _metaLine(
            Icons.event_rounded,
            'Due date',
            value: DateFormat('EEE, MMM d • h:mm a').format(task.dateTime),
            valueColor: task.isOverdue ? AppColors.danger : null,
          ),
          _divider(),
          _metaLine(Icons.timer_outlined, 'Estimated',
              value: '${task.estimatedMinutes} minutes'),
          if (task.reminder != null) ...[
            _divider(),
            _metaLine(Icons.notifications_active_rounded, 'Reminder',
                value: DateFormat('MMM d • h:mm a').format(task.reminder!)),
          ],
        ],
      ),
    );
  }

  Widget _metaLine(IconData icon, String label,
      {String? value, Color? valueColor, Widget? child}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.textTertiary),
          const SizedBox(width: AppSpacing.md),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13.5)),
          const Spacer(),
          if (child != null)
            child
          else
            Text(
              value ?? '',
              style: TextStyle(
                color: valueColor ?? AppColors.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }

  Widget _subtasksSection(Task task, TaskProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _sectionTitle('Subtasks'),
            const Spacer(),
            if (task.subtasks.isNotEmpty)
              SizedBox(
                width: 34,
                height: 34,
                child: ProgressRing(
                  progress: task.subtaskProgress,
                  size: 34,
                  strokeWidth: 4,
                  center: Text(
                    '${(task.subtaskProgress * 100).round()}',
                    style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 9,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ...task.subtasks.asMap().entries.map((entry) {
          final i = entry.key;
          final sub = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                HoneyCheckbox(
                  value: sub.isDone,
                  size: 20,
                  onChanged: (v) {
                    setState(() => sub.isDone = v);
                    provider.updateSubtasks(task);
                  },
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    sub.title,
                    style: TextStyle(
                      color: sub.isDone
                          ? AppColors.textTertiary
                          : AppColors.textPrimary,
                      fontSize: 14,
                      decoration: sub.isDone
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      decorationColor: AppColors.textTertiary,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() => task.subtasks.removeAt(i));
                    provider.updateSubtasks(task);
                  },
                  child: const Icon(Icons.close_rounded,
                      size: 16, color: AppColors.textTertiary),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _subtaskController,
                onSubmitted: (_) => _addSubtask(task, provider),
                style: const TextStyle(
                    color: AppColors.textPrimary, fontSize: 14),
                cursorColor: AppColors.honey,
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: 'Add a subtask',
                  hintStyle: TextStyle(
                      color: AppColors.textTertiary, fontSize: 14),
                  prefixIcon: Icon(Icons.add_rounded,
                      size: 18, color: AppColors.textTertiary),
                  border: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _addSubtask(Task task, TaskProvider provider) {
    final text = _subtaskController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      task.subtasks.add(Subtask(title: text));
      _subtaskController.clear();
    });
    provider.updateSubtasks(task);
  }

  Widget _notesSection(Task task, TaskProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Notes'),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: TextField(
            controller: _notesController,
            maxLines: 4,
            style: const TextStyle(
                color: AppColors.textPrimary, fontSize: 14, height: 1.5),
            cursorColor: AppColors.honey,
            onChanged: (v) => task.notes = v,
            onEditingComplete: () {
              task.notes = _notesController.text;
              provider.updateTask(task);
            },
            decoration: const InputDecoration(
              hintText: 'Jot down anything…',
              hintStyle: TextStyle(color: AppColors.textTertiary),
              contentPadding: EdgeInsets.all(AppSpacing.lg),
              border: InputBorder.none,
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {
              task.notes = _notesController.text;
              provider.updateTask(task);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Notes saved')),
              );
            },
            child: const Text('Save notes',
                style: TextStyle(color: AppColors.honey)),
          ),
        ),
      ],
    );
  }

  Widget _activitySection(Task task) {
    final events = <_Activity>[
      _Activity(Icons.add_circle_outline_rounded, 'Task created',
          task.createdAt),
      if (task.reminder != null)
        _Activity(Icons.notifications_active_rounded, 'Reminder set',
            task.reminder!),
      if (task.completedAt != null)
        _Activity(Icons.check_circle_outline_rounded, 'Completed',
            task.completedAt!),
    ]..sort((a, b) => a.time.compareTo(b.time));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Activity'),
        const SizedBox(height: AppSpacing.md),
        ...events.asMap().entries.map((e) {
          final isLast = e.key == events.length - 1;
          return _timelineTile(e.value, isLast);
        }),
      ],
    );
  }

  Widget _timelineTile(_Activity a, bool isLast) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(a.icon, size: 15, color: AppColors.honey),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.5,
                    color: AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.only(top: 5, bottom: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.label,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(DateFormat('MMM d, y • h:mm a').format(a.time),
                    style: const TextStyle(
                        color: AppColors.textTertiary, fontSize: 11.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- small helpers ----

  Widget _sectionTitle(String text) => Text(
        text,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      );

  Widget _divider() => const Divider(color: AppColors.border, height: 1);

  Widget _iconButton(IconData icon, VoidCallback onTap,
      {bool danger = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon,
            size: 18,
            color: danger ? AppColors.danger : AppColors.textSecondary),
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        title: const Text('Delete task?',
            style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('This can\'t be undone.',
            style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}

class _Activity {
  final IconData icon;
  final String label;
  final DateTime time;
  _Activity(this.icon, this.label, this.time);
}
