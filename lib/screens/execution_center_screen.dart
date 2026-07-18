import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../ai/executor/execution_report.dart';
import '../providers/execution_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// The Execution Center dashboard: active agents, queue, and executions
/// grouped as recent / completed / failed / awaiting confirmation, each with
/// its verifiable Execution Report. New screen — no existing screen changed.
class ExecutionCenterScreen extends StatelessWidget {
  const ExecutionCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final exec = context.watch<ExecutionProvider>();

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
              child: const Icon(Icons.bolt_rounded,
                  color: AppColors.textOnHoney, size: 18),
            ),
            const SizedBox(width: 10),
            const Text('Execution Center',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, 60),
        children: [
          FadeSlideIn(child: _statsRow(exec)),
          const SizedBox(height: AppSpacing.xl),
          if (exec.queue.isNotEmpty) ...[
            const SectionHeader(
                title: 'Queue', subtitle: 'Awaiting approval / running'),
            const SizedBox(height: AppSpacing.md),
            ...exec.queue.map(_queueTile),
            const SizedBox(height: AppSpacing.xl),
          ],
          if (exec.awaitingConfirmation.isNotEmpty) ...[
            const SectionHeader(
                title: 'Needs your confirmation',
                subtitle: 'Confirm the real-world action completed'),
            const SizedBox(height: AppSpacing.md),
            ...exec.awaitingConfirmation
                .map((r) => _reportTile(context, r, confirmable: true)),
            const SizedBox(height: AppSpacing.xl),
          ],
          SectionHeader(
            title: 'Recent executions',
            subtitle: exec.recent.isEmpty
                ? 'No executions yet'
                : '${exec.recent.length} recent',
          ),
          const SizedBox(height: AppSpacing.md),
          if (exec.recent.isEmpty)
            _empty()
          else
            ...exec.recent.map((r) => _reportTile(context, r)),
        ],
      ),
    );
  }

  Widget _statsRow(ExecutionProvider exec) {
    return Row(
      children: [
        Expanded(
          child: _stat('${exec.active.length + exec.queue.length}', 'Active',
              Icons.pending_actions_rounded, AppColors.info),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _stat('${exec.successCount}', 'Completed',
              Icons.check_circle_rounded, AppColors.success),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _stat('${exec.failureCount}', 'Failed',
              Icons.error_outline_rounded, AppColors.danger),
        ),
      ],
    );
  }

  Widget _stat(String value, String label, IconData icon, Color color) {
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
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5)),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textTertiary, fontSize: 11.5)),
        ],
      ),
    );
  }

  Widget _queueTile(ActiveExecution a) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.honey.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(AppColors.honey)),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.taskTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
                Text(a.agentName,
                    style: const TextStyle(
                        color: AppColors.textTertiary, fontSize: 11.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportTile(BuildContext context, ExecutionReport r,
      {bool confirmable = false}) {
    final color = _statusColor(r.result);
    return GestureDetector(
      onTap: () => _showReport(context, r),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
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
                Container(
                  width: 8,
                  height: 8,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(_agentName(r.agentUsed),
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
                ),
                Text(DateFormat('MMM d, h:mm a').format(r.executionTime),
                    style: const TextStyle(
                        color: AppColors.textTertiary, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 6),
            Text(r.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.4)),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                MetaPill(
                    icon: Icons.timer_outlined,
                    label: '${(r.durationMs / 1000).toStringAsFixed(1)}s'),
                const SizedBox(width: AppSpacing.md),
                if (r.retryCount > 0)
                  MetaPill(
                      icon: Icons.refresh_rounded,
                      label: '${r.retryCount} retries'),
                const Spacer(),
                if (confirmable)
                  GestureDetector(
                    onTap: () =>
                        context.read<ExecutionProvider>().confirm(r.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: AppGradients.honey,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: const Text('Mark done',
                          style: TextStyle(
                              color: AppColors.textOnHoney,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ),
                  )
                else if (r.userConfirmation)
                  const Icon(Icons.verified_rounded,
                      size: 16, color: AppColors.success),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showReport(BuildContext context, ExecutionReport r) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.md),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Execution Report',
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.close_rounded,
                        color: AppColors.textTertiary),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _reportRow('Agent', _agentName(r.agentUsed)),
                    _reportRow('Status', r.result.key),
                    _reportRow('Started',
                        DateFormat('MMM d, h:mm:ss a').format(r.startedAt)),
                    _reportRow('Finished',
                        DateFormat('MMM d, h:mm:ss a').format(r.finishedAt)),
                    _reportRow('Duration',
                        '${(r.durationMs / 1000).toStringAsFixed(2)}s'),
                    _reportRow('Retries', '${r.retryCount}'),
                    _reportRow('Confirmed',
                        r.userConfirmation ? 'Yes' : 'Not yet'),
                    if (r.errors.isNotEmpty)
                      _reportRow('Errors', r.errors.join('; ')),
                    const SizedBox(height: AppSpacing.lg),
                    const Text('Summary',
                        style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(r.summary,
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            height: 1.5)),
                    if (r.output != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      const Text('Output',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: SelectableText(
                          r.output!.content,
                          style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                              height: 1.5,
                              fontFamily: 'monospace'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reportRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label,
                style: const TextStyle(
                    color: AppColors.textTertiary, fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _empty() {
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
            decoration: const BoxDecoration(
                color: AppColors.honeySoft, shape: BoxShape.circle),
            child: const Icon(Icons.bolt_rounded,
                color: AppColors.honey, size: 28),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text('No executions yet',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text(
            'When agents run, their reports appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textTertiary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Color _statusColor(ExecutionResultStatus s) {
    switch (s) {
      case ExecutionResultStatus.success:
        return AppColors.success;
      case ExecutionResultStatus.failed:
        return AppColors.danger;
      case ExecutionResultStatus.denied:
      case ExecutionResultStatus.blocked:
        return AppColors.textTertiary;
      case ExecutionResultStatus.awaitingApproval:
        return AppColors.honey;
    }
  }

  String _agentName(String id) {
    final map = {
      'agent.messaging': 'Messaging Agent',
      'agent.email': 'Email Agent',
      'agent.coding': 'Coding Agent',
      'agent.study': 'Study Agent',
      'agent.research': 'Research Agent',
      'agent.document': 'Document Agent',
      'agent.planner': 'Planner Agent',
    };
    return map[id] ?? id;
  }
}
