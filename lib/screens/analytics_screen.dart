import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/progress_ring.dart';

/// Analytics: completed / pending, productivity score, streak, weekly
/// completions bar chart, and a contribution heatmap.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, 120),
      children: [
        FadeSlideIn(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Analytics',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              SizedBox(height: 4),
              Text('Your productivity, visualised.',
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 14.5)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        FadeSlideIn(
          delay: const Duration(milliseconds: 60),
          child: _scoreCard(provider),
        ),
        const SizedBox(height: AppSpacing.lg),
        FadeSlideIn(
          delay: const Duration(milliseconds: 120),
          child: _statGrid(provider),
        ),
        const SizedBox(height: AppSpacing.xxl),
        FadeSlideIn(
          delay: const Duration(milliseconds: 180),
          child: const SectionHeader(
            title: 'This week',
            subtitle: 'Tasks completed per day',
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FadeSlideIn(
          delay: const Duration(milliseconds: 220),
          child: _weeklyChart(provider),
        ),
        const SizedBox(height: AppSpacing.xxl),
        FadeSlideIn(
          delay: const Duration(milliseconds: 260),
          child: const SectionHeader(
            title: 'Activity',
            subtitle: 'Last 13 weeks',
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FadeSlideIn(
          delay: const Duration(milliseconds: 300),
          child: _heatmap(provider),
        ),
      ],
    );
  }

  Widget _scoreCard(TaskProvider provider) {
    final score = provider.productivityScore;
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
            progress: score / 100,
            size: 110,
            strokeWidth: 12,
            center: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$score',
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1)),
                const Text('score',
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
                const Text('Productivity score',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 6),
                Text(
                  _scoreLabel(score),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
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
                    Text('${provider.currentStreak} day streak',
                        style: const TextStyle(
                            color: AppColors.honey,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _scoreLabel(int score) {
    if (score >= 85) return 'On fire 🔥';
    if (score >= 60) return 'Strong momentum';
    if (score >= 35) return 'Getting there';
    if (score > 0) return 'Just warming up';
    return 'Add some tasks';
  }

  Widget _statGrid(TaskProvider provider) {
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            icon: Icons.check_circle_rounded,
            value: '${provider.completedTasks}',
            label: 'Completed',
            color: AppColors.success,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _StatTile(
            icon: Icons.pending_actions_rounded,
            value: '${provider.pendingCount}',
            label: 'Pending',
            color: AppColors.info,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _StatTile(
            icon: Icons.local_fire_department_rounded,
            value: '${provider.currentStreak}',
            label: 'Streak',
            color: AppColors.honey,
          ),
        ),
      ],
    );
  }

  Widget _weeklyChart(TaskProvider provider) {
    final data = provider.weeklyCompletions;
    final maxVal = (data.isEmpty ? 0 : data.reduce((a, b) => a > b ? a : b));
    final now = DateTime.now();
    final labels = List.generate(7, (i) {
      final day = now.subtract(Duration(days: 6 - i));
      return DateFormat.E().format(day)[0];
    });

    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: SizedBox(
        height: 150,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(7, (i) {
            final value = data[i];
            final fraction = maxVal == 0 ? 0.0 : value / maxVal;
            final isToday = i == 6;
            return Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    value > 0 ? '$value' : '',
                    style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  // Single-series magnitude → one honey hue, rounded top,
                  // anchored to the baseline. Animates up on build.
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: fraction),
                    duration: AppMotion.slow,
                    curve: AppMotion.emphasized,
                    builder: (context, t, _) => Container(
                      height: 8 + t * 96,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        gradient: value == 0
                            ? null
                            : (isToday
                                ? AppGradients.honeyGlow
                                : AppGradients.honey),
                        color: value == 0 ? AppColors.surfaceHigh : null,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    labels[i],
                    style: TextStyle(
                      color: isToday
                          ? AppColors.honey
                          : AppColors.textTertiary,
                      fontSize: 11,
                      fontWeight:
                          isToday ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _heatmap(TaskProvider provider) {
    final map = provider.completionHeatmap(days: 91);
    final entries = map.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final maxVal = entries.fold<int>(
        1, (m, e) => e.value > m ? e.value : m);

    // Build 13 week-columns of 7 days.
    final weeks = <List<MapEntry<DateTime, int>>>[];
    for (var i = 0; i < entries.length; i += 7) {
      weeks.add(entries.sublist(i, (i + 7).clamp(0, entries.length)));
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: weeks.map((week) {
                return Column(
                  children: List.generate(7, (d) {
                    if (d >= week.length) {
                      return const SizedBox(width: 16, height: 16);
                    }
                    final count = week[d].value;
                    return _HeatCell(intensity: count / maxVal, count: count);
                  }),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text('Less',
                  style: TextStyle(
                      color: AppColors.textTertiary, fontSize: 11)),
              const SizedBox(width: 6),
              ...[0.0, 0.3, 0.6, 1.0].map((i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: _HeatCell(intensity: i, count: 0, showTip: false),
                  )),
              const SizedBox(width: 6),
              const Text('More',
                  style: TextStyle(
                      color: AppColors.textTertiary, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

/// A single heatmap cell. Sequential honey ramp: empty → deep honey.
class _HeatCell extends StatelessWidget {
  final double intensity; // 0..1
  final int count;
  final bool showTip;

  const _HeatCell({
    required this.intensity,
    required this.count,
    this.showTip = true,
  });

  @override
  Widget build(BuildContext context) {
    // One hue, light→dark by magnitude (sequential encoding).
    final Color color;
    if (intensity <= 0) {
      color = AppColors.surfaceHigh;
    } else {
      color = Color.lerp(
        AppColors.honey.withOpacity(0.22),
        AppColors.honey,
        intensity,
      )!;
    }

    final cell = Container(
      width: 16,
      height: 16,
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
    );

    if (!showTip) return cell;
    return Tooltip(
      message: count == 0 ? 'No tasks' : '$count completed',
      child: cell,
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatTile({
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
          Text(value,
              style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textTertiary, fontSize: 11.5)),
        ],
      ),
    );
  }
}
