import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import 'common.dart';
import 'honey_checkbox.dart';

/// The premium task card used in the dashboard and task lists. Contains the
/// animated checkbox, priority, due date, estimated time, reminder count,
/// tags, and subtask progress. Tapping opens the detail drawer.
class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback onTap;

  const TaskCard({super.key, required this.task, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<TaskProvider>();
    final accent = AppTheme.priorityColor(task.priority.key);
    final done = task.isCompleted;

    return _Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.base,
        curve: AppMotion.emphasized,
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: done ? AppColors.surface : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: done ? AppColors.border : AppColors.border,
          ),
          boxShadow: done ? null : AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Priority accent bar.
                Container(
                  width: 3,
                  height: 38,
                  margin: const EdgeInsets.only(right: AppSpacing.md, top: 2),
                  decoration: BoxDecoration(
                    color: done ? AppColors.border : accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                HoneyCheckbox(
                  value: task.isCompleted,
                  onChanged: (_) => _toggle(context, provider),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: AppMotion.fast,
                        style: TextStyle(
                          color: done
                              ? AppColors.textTertiary
                              : AppColors.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          decoration: done
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          decorationColor: AppColors.textTertiary,
                        ),
                        child: Text(
                          task.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (task.description.isNotEmpty && !done) ...[
                        const SizedBox(height: 3),
                        Text(
                          task.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textTertiary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!done) PriorityChip(priority: task.priority),
              ],
            ),
            if (!done) _metaRow(),
            if (!done && task.subtasks.isNotEmpty) _subtaskProgress(),
          ],
        ),
      ),
    );
  }

  Widget _metaRow() {
    final chips = <Widget>[
      MetaPill(
        icon: Icons.event_rounded,
        label: _dueLabel(task.dateTime),
        color: task.isOverdue ? AppColors.danger : AppColors.textTertiary,
      ),
      MetaPill(
        icon: Icons.timer_outlined,
        label: '${task.estimatedMinutes}m',
      ),
      if (task.reminder != null)
        const MetaPill(icon: Icons.notifications_active_rounded, label: '1'),
      ...task.tags.take(2).map((t) => TagChip(t)),
    ];

    return Padding(
      padding: const EdgeInsets.only(left: 42, top: AppSpacing.md),
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: chips,
      ),
    );
  }

  Widget _subtaskProgress() {
    final done = task.subtasks.where((s) => s.isDone).length;
    return Padding(
      padding: const EdgeInsets.only(left: 42, top: AppSpacing.md, right: 4),
      child: Row(
        children: [
          Icon(Icons.checklist_rounded,
              size: 13, color: AppColors.textTertiary),
          const SizedBox(width: 6),
          Text(
            '$done/${task.subtasks.length}',
            style: const TextStyle(
              color: AppColors.textTertiary,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: task.subtaskProgress,
                minHeight: 4,
                backgroundColor: AppColors.surfaceHigh,
                valueColor:
                    const AlwaysStoppedAnimation(AppColors.honey),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggle(BuildContext context, TaskProvider provider) async {
    final messenger = ScaffoldMessenger.of(context);
    await provider.toggleTaskById(task.id!);
    final badge = provider.badgeMap[provider.completedTasks];
    if (badge != null && task.isCompleted) {
      messenger.showSnackBar(
        SnackBar(content: Text('🏅 $badge')),
      );
    }
  }

  String _dueLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return 'Today ${DateFormat.jm().format(d)}';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    if (diff < 0) return DateFormat.MMMd().format(d);
    if (diff < 7) return DateFormat.EEEE().format(d);
    return DateFormat.MMMd().format(d);
  }
}

class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const _Pressable({required this.child, required this.onTap});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.985 : 1,
        duration: AppMotion.fast,
        child: widget.child,
      ),
    );
  }
}
