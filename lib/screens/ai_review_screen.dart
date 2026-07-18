import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ai/decision_engine/recommendation.dart';
import '../ai/orchestrator/ai_review.dart';
import '../ai/orchestrator/productivity_score.dart';
import '../providers/autonomy_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/progress_ring.dart';

/// Surfaces the Phase-5 autonomy layer: productivity score, proactive
/// recommendations, and the weekly / monthly AI review. New screen — no
/// existing screen is modified.
class AiReviewScreen extends StatelessWidget {
  const AiReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auto = context.watch<AutonomyProvider>();
    final score = auto.score;
    final week = auto.weekly;
    final month = auto.monthly;
    final recs = auto.pendingRecommendations;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                gradient: AppGradients.honey,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.insights_rounded,
                  color: AppColors.textOnHoney, size: 18),
            ),
            const SizedBox(width: 10),
            const Text('AI Review',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.honey,
        backgroundColor: AppColors.surfaceElevated,
        onRefresh: auto.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, 60),
          children: [
            FadeSlideIn(child: _scoreCard(score)),
            const SizedBox(height: AppSpacing.xl),
            if (recs.isNotEmpty) ...[
              const SectionHeader(
                  title: 'Recommendations',
                  subtitle: 'Proactive suggestions from your AI'),
              const SizedBox(height: AppSpacing.md),
              ...recs.map((r) => _recCard(context, auto, r)),
              const SizedBox(height: AppSpacing.xl),
            ],
            const SectionHeader(
                title: 'This week', subtitle: 'Your weekly AI review'),
            const SizedBox(height: AppSpacing.md),
            _weeklyCard(week),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
                title: 'This month', subtitle: 'Trends & category analysis'),
            const SizedBox(height: AppSpacing.md),
            _monthlyCard(month),
          ],
        ),
      ),
    );
  }

  Widget _scoreCard(ProductivityScore score) {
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
      child: Column(
        children: [
          Row(
            children: [
              ProgressRing(
                progress: score.score / 100,
                size: 96,
                strokeWidth: 11,
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${score.score}',
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1)),
                    const Text('score',
                        style: TextStyle(
                            color: AppColors.textTertiary, fontSize: 10)),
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
                    const SizedBox(height: 4),
                    Text(score.headline,
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: AppSpacing.md),
          ...score.factors.map(_factorRow),
        ],
      ),
    );
  }

  Widget _factorRow(ScoreFactor f) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(f.name,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
              ),
              Text('${(f.value * 100).round()}%',
                  style: const TextStyle(
                      color: AppColors.honey,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 4),
          HoneyProgressBar(progress: f.value, height: 5),
          const SizedBox(height: 4),
          Text(f.explanation,
              style: const TextStyle(
                  color: AppColors.textTertiary, fontSize: 11.5)),
        ],
      ),
    );
  }

  Widget _recCard(
      BuildContext context, AutonomyProvider auto, Recommendation r) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.honey.withOpacity(0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded,
                  size: 15, color: AppColors.honey),
              const SizedBox(width: 6),
              Text(r.kind.replaceAll('_', ' '),
                  style: const TextStyle(
                      color: AppColors.honey,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(r.text,
              style: const TextStyle(
                  color: AppColors.textPrimary, fontSize: 14, height: 1.4)),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              GestureDetector(
                onTap: () => auto.accept(r),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    gradient: AppGradients.honey,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: const Text('Helpful',
                      style: TextStyle(
                          color: AppColors.textOnHoney,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              GestureDetector(
                onTap: () => auto.reject(r),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text('Dismiss',
                      style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _weeklyCard(WeeklyReview w) {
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
          Row(
            children: [
              _pill('${w.completed} done', AppColors.success),
              const SizedBox(width: AppSpacing.sm),
              _pill('${w.missed} missed', AppColors.danger),
              if (w.bestDay != null) ...[
                const SizedBox(width: AppSpacing.sm),
                _pill('Best: ${w.bestDay}', AppColors.honey),
              ],
            ],
          ),
          if (w.achievements.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _list('Achievements', w.achievements, Icons.emoji_events_rounded),
          ],
          if (w.focusAreas.isNotEmpty)
            _list('Focus areas', w.focusAreas, Icons.center_focus_strong_rounded),
          if (w.suggestions.isNotEmpty)
            _list('Suggestions', w.suggestions, Icons.lightbulb_outline_rounded),
        ],
      ),
    );
  }

  Widget _monthlyCard(MonthlyReview m) {
    final cats = m.categoryBreakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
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
          Row(
            children: [
              _pill('${m.completed} completed', AppColors.success),
              const SizedBox(width: AppSpacing.sm),
              _pill('Trend: ${m.trend}',
                  m.trend == 'improving' ? AppColors.success : AppColors.info),
            ],
          ),
          if (cats.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            const Text('By category',
                style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: AppSpacing.sm),
            ...cats.take(6).map((e) {
              final max = cats.first.value;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(
                      width: 80,
                      child: Text(e.key,
                          style: const TextStyle(
                              color: AppColors.textPrimary, fontSize: 12)),
                    ),
                    Expanded(
                      child: HoneyProgressBar(
                          progress: max == 0 ? 0 : e.value / max, height: 6),
                    ),
                    const SizedBox(width: 8),
                    Text('${e.value}',
                        style: const TextStyle(
                            color: AppColors.textTertiary, fontSize: 11.5)),
                  ],
                ),
              );
            }),
          ],
          if (m.recommendations.isNotEmpty)
            _list('Recommendations', m.recommendations,
                Icons.tips_and_updates_rounded),
        ],
      ),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
    );
  }

  Widget _list(String title, List<String> items, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          ...items.map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 13, color: AppColors.honey),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(t,
                          style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              height: 1.4)),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
