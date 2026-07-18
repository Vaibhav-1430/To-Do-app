import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/skeleton.dart';
import '../widgets/task_card.dart';
import 'task_detail_drawer.dart';

enum TaskFilter { all, today, upcoming, completed }

extension on TaskFilter {
  String get label {
    switch (this) {
      case TaskFilter.all:
        return 'All';
      case TaskFilter.today:
        return 'Today';
      case TaskFilter.upcoming:
        return 'Upcoming';
      case TaskFilter.completed:
        return 'Completed';
    }
  }
}

/// The full task list with segmented filters.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  TaskFilter _filter = TaskFilter.all;

  List<Task> _tasksFor(TaskProvider p) {
    switch (_filter) {
      case TaskFilter.all:
        return p.tasks;
      case TaskFilter.today:
        return p.todayTasks;
      case TaskFilter.upcoming:
        return p.upcomingTasks;
      case TaskFilter.completed:
        return p.completedList;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final tasks = _tasksFor(provider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.md),
          child: const Text(
            'Tasks',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),
        ),
        _filterBar(),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: provider.isLoading
              ? ListView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl),
                  children: const [
                    TaskCardSkeleton(),
                    TaskCardSkeleton(),
                    TaskCardSkeleton(),
                    TaskCardSkeleton(),
                  ],
                )
              : tasks.isEmpty
                  ? _empty()
                  : RefreshIndicator(
                      color: AppColors.honey,
                      backgroundColor: AppColors.surfaceElevated,
                      onRefresh: provider.fetchTasks,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics()),
                        padding: const EdgeInsets.fromLTRB(
                            AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, 120),
                        itemCount: tasks.length,
                        itemBuilder: (context, i) {
                          final task = tasks[i];
                          return FadeSlideIn(
                            // Cap the stagger so long lists stay snappy.
                            delay: Duration(milliseconds: (i * 40).clamp(0, 400)),
                            child: TaskCard(
                              task: task,
                              onTap: () =>
                                  TaskDetailDrawer.show(context, task),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _filterBar() {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        physics: const BouncingScrollPhysics(),
        children: TaskFilter.values.map((f) {
          final selected = _filter == f;
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: GestureDetector(
              onTap: () => setState(() => _filter = f),
              child: AnimatedContainer(
                duration: AppMotion.fast,
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg, vertical: 8),
                decoration: BoxDecoration(
                  gradient: selected ? AppGradients.honey : null,
                  color: selected ? null : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: selected
                        ? Colors.transparent
                        : AppColors.border,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  f.label,
                  style: TextStyle(
                    color: selected
                        ? AppColors.textOnHoney
                        : AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _empty() {
    final messages = {
      TaskFilter.all: ('No tasks yet', 'Tap + to create your first one.'),
      TaskFilter.today: ('Nothing due today', 'A rare calm day. Enjoy it.'),
      TaskFilter.upcoming: ('Nothing upcoming', 'Your future self is free.'),
      TaskFilter.completed:
          ('No completed tasks', 'Check something off to see it here.'),
    };
    final (title, subtitle) = messages[_filter]!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: const BoxDecoration(
                color: AppColors.honeySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.inbox_rounded,
                  color: AppColors.honey, size: 30),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(title,
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.textTertiary, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
