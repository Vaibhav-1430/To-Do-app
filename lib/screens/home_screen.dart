import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import 'add_task_screen.dart';
import 'ai_chat_screen.dart';
import 'ai_review_screen.dart';
import 'analytics_screen.dart';
import 'dashboard_screen.dart';
import 'execution_center_screen.dart';
import 'settings_screen.dart';
import 'tasks_screen.dart';

/// The app shell: hosts the primary screens behind a premium bottom nav with
/// a center quick-add FAB, plus a profile drawer.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  String _username = 'there';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<TaskProvider>().fetchTasks();
    });
    _loadUsername();
  }

  Future<void> _loadUsername() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final name = doc.data()?['username'] as String?;
      if (name != null && name.isNotEmpty && mounted) {
        setState(() => _username = name);
        // Share the name with the AI context via the task provider.
        context.read<TaskProvider>().setDisplayName(name);
      }
    } catch (_) {
      // Non-fatal — fall back to the default greeting name.
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(username: _username),
      const TasksScreen(),
      const AnalyticsScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: _ProfileDrawer(username: _username),
      appBar: _index == 0 ? _topBar() : null,
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: AppMotion.base,
          switchInCurve: AppMotion.emphasized,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.02),
                end: Offset.zero,
              ).animate(anim),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(_index),
            child: pages[_index],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _fab(),
      bottomNavigationBar: _bottomNav(),
    );
  }

  PreferredSizeWidget _topBar() {
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      leadingWidth: 60,
      leading: Builder(
        builder: (context) => Padding(
          padding: const EdgeInsets.only(left: AppSpacing.xl),
          child: GestureDetector(
            onTap: () => Scaffold.of(context).openDrawer(),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.menu_rounded,
                  color: AppColors.textSecondary, size: 20),
            ),
          ),
        ),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              gradient: AppGradients.honey,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.hive_rounded,
                color: AppColors.textOnHoney, size: 15),
          ),
          const SizedBox(width: 8),
          const Text('HoneyDo',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5)),
        ],
      ),
      centerTitle: true,
      actions: [
        Consumer<TaskProvider>(
          builder: (context, provider, _) => Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xl),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.honeySoft,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: AppColors.honey.withOpacity(0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded,
                      color: AppColors.honey, size: 15),
                  const SizedBox(width: 4),
                  Text('${provider.stars}',
                      style: const TextStyle(
                          color: AppColors.honey,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fab() {
    return GestureDetector(
      onTap: () => AddTaskSheet.show(context),
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          gradient: AppGradients.honeyGlow,
          shape: BoxShape.circle,
          boxShadow: AppShadows.glow(AppColors.honey, opacity: 0.45),
        ),
        child: const Icon(Icons.add_rounded,
            color: AppColors.textOnHoney, size: 28),
      ),
    );
  }

  Widget _bottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              _navItem(0, Icons.grid_view_rounded, 'Home',
                  onTap: () => setState(() => _index = 0)),
              _navItem(1, Icons.checklist_rounded, 'Tasks',
                  onTap: () => setState(() => _index = 1)),
              const SizedBox(width: 58), // FAB notch
              _navItem(2, Icons.insights_rounded, 'Stats',
                  onTap: () => setState(() => _index = 2)),
              // Builder gives a context *below* the Scaffold so openDrawer works.
              Builder(
                builder: (context) => _navItem(
                  -1,
                  Icons.person_rounded,
                  'You',
                  onTap: () => Scaffold.of(context).openDrawer(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label,
      {required VoidCallback onTap}) {
    final selected = _index == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: AppMotion.fast,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: selected ? AppColors.honeySoft : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(
                icon,
                size: 22,
                color: selected
                    ? AppColors.honey
                    : AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color:
                    selected ? AppColors.honey : AppColors.textTertiary,
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Slide-out profile drawer: avatar, stats, badges and logout.
class _ProfileDrawer extends StatelessWidget {
  final String username;
  const _ProfileDrawer({required this.username});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final user = FirebaseAuth.instance.currentUser;

    return Drawer(
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.horizontal(right: Radius.circular(AppRadius.xl)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: AppGradients.honeyGlow,
                      shape: BoxShape.circle,
                      boxShadow: AppShadows.glow(AppColors.honey),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      username.isNotEmpty
                          ? username[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                          color: AppColors.textOnHoney,
                          fontSize: 22,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(username,
                            style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w700)),
                        Text(
                          user?.email ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.textTertiary, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: _drawerStat(
                        '${provider.stars}', 'Stars', Icons.star_rounded),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _drawerStat('${provider.currentStreak}', 'Streak',
                        Icons.local_fire_department_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              _AiAssistantTile(),
              const SizedBox(height: AppSpacing.md),
              _DrawerNavTile(
                icon: Icons.insights_rounded,
                title: 'AI Review',
                subtitle: 'Score, recommendations, reviews',
                builder: (_) => const AiReviewScreen(),
              ),
              const SizedBox(height: AppSpacing.md),
              _ExecutionCenterTile(),
              const SizedBox(height: AppSpacing.md),
              _DrawerNavTile(
                icon: Icons.settings_rounded,
                title: 'Settings',
                subtitle: 'Model, services, export, privacy',
                builder: (_) => const SettingsScreen(),
              ),
              const SizedBox(height: AppSpacing.xl),
              const Text('Badges 🏅',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: provider.badges.isEmpty
                        ? [
                            const Text('installed and still useless 💀',
                                style: TextStyle(
                                    color: AppColors.textTertiary,
                                    fontSize: 13))
                          ]
                        : provider.badges.reversed
                            .map((b) => Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.honeySoft,
                                    borderRadius: BorderRadius.circular(
                                        AppRadius.pill),
                                    border: Border.all(
                                        color: AppColors.honey
                                            .withOpacity(0.25)),
                                  ),
                                  child: Text(b,
                                      style: const TextStyle(
                                          color: AppColors.honey,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600)),
                                ))
                            .toList(),
                  ),
                ),
              ),
              const Divider(color: AppColors.border),
              const SizedBox(height: AppSpacing.sm),
              GestureDetector(
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                },
                child: Row(
                  children: const [
                    Icon(Icons.logout_rounded,
                        color: AppColors.danger, size: 20),
                    SizedBox(width: AppSpacing.md),
                    Text('Log out',
                        style: TextStyle(
                            color: AppColors.danger,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _drawerStat(String value, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.honey, size: 18),
          const SizedBox(height: AppSpacing.sm),
          Text(value,
              style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textTertiary, fontSize: 11.5)),
        ],
      ),
    );
  }
}

/// Drawer entry that opens the AI assistant. New surface — no existing
/// screen is modified.
class _AiAssistantTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context); // close drawer
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AiChatScreen()),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A160C), Color(0xFF141414)],
          ),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.honey.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: AppGradients.honey,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  color: AppColors.textOnHoney, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('AI Assistant',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700)),
                  Text('Plan, summarize, coach',
                      style: TextStyle(
                          color: AppColors.textTertiary, fontSize: 11.5)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: AppColors.textTertiary, size: 14),
          ],
        ),
      ),
    );
  }
}

/// Drawer entry that opens the Execution Center. New surface.
class _ExecutionCenterTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ExecutionCenterScreen()),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.honeySoft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.bolt_rounded,
                  color: AppColors.honey, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Execution Center',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700)),
                  Text('Agents, executions, reports',
                      style: TextStyle(
                          color: AppColors.textTertiary, fontSize: 11.5)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: AppColors.textTertiary, size: 14),
          ],
        ),
      ),
    );
  }
}

/// A generic drawer navigation tile (icon + title + subtitle → screen).
class _DrawerNavTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final WidgetBuilder builder;

  const _DrawerNavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(builder: builder));
      },
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.honeySoft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: AppColors.honey, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700)),
                  Text(subtitle,
                      style: const TextStyle(
                          color: AppColors.textTertiary, fontSize: 11.5)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: AppColors.textTertiary, size: 14),
          ],
        ),
      ),
    );
  }
}
