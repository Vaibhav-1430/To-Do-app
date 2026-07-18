import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ai/model_manager.dart';
import '../core/export/data_export_service.dart';
import '../integrations/integration.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// The Settings hub (new screen — nothing existing is restructured). Surfaces
/// AI model, connected services, data export, privacy, and account actions.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Settings',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, 60),
        children: [
          FadeSlideIn(child: _aiModelSection(context, settings)),
          const SizedBox(height: AppSpacing.xl),
          FadeSlideIn(
            delay: const Duration(milliseconds: 60),
            child: _connectedServices(context, settings),
          ),
          const SizedBox(height: AppSpacing.xl),
          FadeSlideIn(
            delay: const Duration(milliseconds: 120),
            child: _dataExport(context, settings),
          ),
          const SizedBox(height: AppSpacing.xl),
          FadeSlideIn(
            delay: const Duration(milliseconds: 180),
            child: _accountSection(context, settings),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: child,
      );

  Widget _aiModelSection(BuildContext context, SettingsProvider s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
            title: 'AI model', subtitle: 'Choose your AI provider'),
        const SizedBox(height: AppSpacing.md),
        _card(
          child: Column(
            children: s.providers.map((p) {
              final selected = p.kind == s.selectedProvider;
              return GestureDetector(
                onTap: p.available
                    ? () {
                        final needsRestart = s.selectProvider(p.kind);
                        if (needsRestart) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Provider set — restart to apply.')),
                          );
                        }
                      }
                    : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Icon(
                        selected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        size: 20,
                        color: selected
                            ? AppColors.honey
                            : AppColors.textTertiary,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.kind.label,
                                style: TextStyle(
                                    color: p.available
                                        ? AppColors.textPrimary
                                        : AppColors.textTertiary,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600)),
                            Text(p.detail,
                                style: const TextStyle(
                                    color: AppColors.textTertiary,
                                    fontSize: 11.5)),
                          ],
                        ),
                      ),
                      if (!p.available)
                        const Text('Soon',
                            style: TextStyle(
                                color: AppColors.textTertiary, fontSize: 11)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _connectedServices(BuildContext context, SettingsProvider s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
            title: 'Connected services',
            subtitle: 'External integrations & MCP'),
        const SizedBox(height: AppSpacing.md),
        _card(
          child: FutureBuilder<List<IntegrationStatus>>(
            future: s.integrationStatuses(),
            builder: (context, snap) {
              final items = snap.data ?? const [];
              if (items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Loading…',
                      style: TextStyle(color: AppColors.textTertiary)),
                );
              }
              return Column(
                children: [
                  ...items.map((i) => _serviceRow(context, s, i)),
                  const Divider(color: AppColors.border, height: 20),
                  Row(
                    children: [
                      const Icon(Icons.extension_rounded,
                          size: 18, color: AppColors.textTertiary),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'MCP servers: ${s.mcpAvailableCount} active / '
                          '${s.mcpServerCount} registered',
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _serviceRow(
      BuildContext context, SettingsProvider s, IntegrationStatus i) {
    final (color, label) = switch (i.state) {
      IntegrationState.connected => (AppColors.success, 'Connected'),
      IntegrationState.needsCredentials => (AppColors.honey, 'Needs setup'),
      IntegrationState.error => (AppColors.danger, 'Error'),
      IntegrationState.disconnected => (AppColors.textTertiary, 'Off'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(i.providerName,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
                Text(i.detail,
                    style: const TextStyle(
                        color: AppColors.textTertiary, fontSize: 11.5)),
              ],
            ),
          ),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _dataExport(BuildContext context, SettingsProvider s) {
    Future<void> export(ExportFormat f) async {
      final msg = await s.exportTasks(f);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg)));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
            title: 'Data export', subtitle: 'Your tasks, your data'),
        const SizedBox(height: AppSpacing.md),
        _card(
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: ExportFormat.values.map((f) {
              return GestureDetector(
                onTap: () => export(f),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.download_rounded,
                          size: 14, color: AppColors.honey),
                      const SizedBox(width: 6),
                      Text(f.label,
                          style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _accountSection(BuildContext context, SettingsProvider s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Account & privacy'),
        const SizedBox(height: AppSpacing.md),
        _card(
          child: Column(
            children: [
              _row(Icons.badge_outlined, 'Plan', s.roleLabel),
              const Divider(color: AppColors.border, height: 20),
              _row(
                  s.aiIsLive
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_off_rounded,
                  'AI provider',
                  s.aiProviderName),
              const Divider(color: AppColors.border, height: 20),
              _actionRow(
                Icons.delete_sweep_rounded,
                'Clear local data',
                'Wipes cached tasks & stored tokens',
                AppColors.textSecondary,
                () async {
                  await s.clearLocalData();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Local data cleared.')),
                    );
                  }
                },
              ),
              const Divider(color: AppColors.border, height: 20),
              _actionRow(
                Icons.logout_rounded,
                'Sign out',
                'End this session',
                AppColors.danger,
                () async {
                  await s.clearLocalData();
                  await FirebaseAuth.instance.signOut();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textTertiary),
        const SizedBox(width: AppSpacing.md),
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 13.5)),
        const Spacer(),
        Text(value,
            style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _actionRow(IconData icon, String title, String subtitle, Color color,
      VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        color: color,
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppColors.textTertiary, fontSize: 11.5)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.textTertiary, size: 20),
        ],
      ),
    );
  }
}
