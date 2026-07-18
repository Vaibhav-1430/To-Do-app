import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/progress_ring.dart';
import '../widgets/skeleton.dart';
import '../widgets/task_card.dart';
import 'add_task_screen.dart';
import 'task_detail_drawer.dart';

/// The main dashboard: greeting, progress ring, focus stats, quick add and
/// today's task timeline.
class DashboardScreen extends StatelessWidget {
  final String username;
  const DashboardScreen({super.key, required this.username});

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();

    return RefreshIndicator(
      color: AppColors.honey,
      backgroundColor: AppColors.surfaceElevated,
      onRefresh: provider.fetchTasks,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, 120),
        children: [
          FadeSlideIn(child: _greetingHeader()),
          const SizedBox(height: AppSpacing.xl),
          if (provider.isLoading)
            _loadingState()
          else ...[
            FadeSlideIn(
                delay: const Duration(milliseconds: 60),
                child: _progressCard(provider)),
            const SizedBox(height: AppSpacing.lg),
            FadeSlideIn(
                delay: const Duration(milliseconds: 120),
                child: _statRow(provider)),
            const SizedBox(height: AppSpacing.xl),
            FadeSlideIn(
              delay: const Duration(milliseconds: 180),
              child: _quickAdd(context),
            ),
            const SizedBox(height: AppSpacing.xxl),
            FadeSlideIn(
              delay: const Duration(milliseconds: 240),
              child: SectionHeader(
                title: "Today's focus",
                subtitle: provider.todayTasks.isEmpty
                    ? 'Nothing due today — enjoy the calm.'
                    : '${provider.todayTasks.length} task${provider.todayTasks.length == 1 ? '' : 's'} lined up',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _todayTimeline(context, provider),
          ],
        ],
      ),
    );
  }

  Widget _greetingHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$_greeting, $username 👋',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          "Here's how your day is shaping up.",
          style: TextStyle(color: AppColors.textSecondary, fontSize: 14.5),
        ),
      ],
    );
  }

  Widget _progressCard(TaskProvider provider) {
    final total = provider.todayTasks.length +
        provider.completedList
            .where((t) =>
                t.completedAt != null &&
                _isToday(t.completedAt!))
            .length;
    final doneToday = provider.completedList
        .where((t) => t.completedAt != null && _isToday(t.completedAt!))
        .length;
    final progress = total == 0 ? 0.0 : doneToday / total;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A160C), Color(0xFF121212)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.honey.withOpacity(0.18)),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          ProgressRing(
            progress: progress,
            size: 104,
            strokeWidth: 11,
            center: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${(progress * 100).round()}%',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const Text('done',
                    style: TextStyle(
                        color: AppColors.textTertiary, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xl),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Today's progress",
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 6),
                Text(
                  total == 0
                      ? 'All clear'
                      : '$doneToday of $total complete',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    const Icon(Icons.local_fire_department_rounded,
                        color: AppColors.honey, size: 16),
                    const SizedBox(width: 5),
                    Text(
                      '${provider.currentStreak} day streak',
                      style: const TextStyle(
                        color: AppColors.honey,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow(TaskProvider provider) {
    return Row(
      children: [
        Expanded(
          child: _MiniStat(
            icon: Icons.bolt_rounded,
            value: '${provider.pendingCount}',
            label: 'Pending',
            color: AppColors.info,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _MiniStat(
            icon: Icons.check_circle_rounded,
            value: '${provider.completedTasks}',
            label: 'Completed',
            color: AppColors.success,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _MiniStat(
            icon: Icons.hourglass_bottom_rounded,
            value: '${provider.focusHours.toStringAsFixed(1)}h',
            label: 'Focus left',
            color: AppColors.honey,
          ),
        ),
      ],
    );
  }

  Widget _quickAdd(BuildContext context) {
    return GestureDetector(
      onTap: () => AddTaskSheet.show(context),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: AppGradients.honey,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const Icon(Icons.add_rounded,
                  color: AppColors.textOnHoney, size: 18),
            ),
            const SizedBox(width: AppSpacing.md),
            const Text(
              'Quick add a task…',
              style:
                  TextStyle(color: AppColors.textTertiary, fontSize: 14.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _todayTimeline(BuildContext context, TaskProvider provider) {
    final tasks = provider.todayTasks;
    if (tasks.isEmpty) {
      return _emptyToday();
    }
    return Column(
      children: tasks
          .asMap()
          .entries
          .map((e) => FadeSlideIn(
                delay: Duration(milliseconds: 280 + e.key * 60),
                child: TaskCard(
                  task: e.value,
                  onTap: () => TaskDetailDrawer.show(context, e.value),
                ),
              ))
          .toList(),
    );
  }

  Widget _emptyToday() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.honeySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.wb_sunny_rounded,
                color: AppColors.honey, size: 28),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text(
            'Nothing on the agenda',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Add a task to plan your day.',
            style: TextStyle(color: AppColors.textTertiary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _loadingState() {
    return Column(
      children: [
        const Skeleton(height: 130, radius: AppRadius.xl),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: const [
            Expanded(child: Skeleton(height: 74, radius: AppRadius.md)),
            SizedBox(width: AppSpacing.md),
            Expanded(child: Skeleton(height: 74, radius: AppRadius.md)),
            SizedBox(width: AppSpacing.md),
            Expanded(child: Skeleton(height: 74, radius: AppRadius.md)),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const TaskCardSkeleton(),
        const TaskCardSkeleton(),
      ],
    );
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _MiniStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.lg, horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: AppSpacing.md),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
                color: AppColors.textTertiary, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}
