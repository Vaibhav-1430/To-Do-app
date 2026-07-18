import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'ai/ai_core.dart';
import 'ai/ai_service.dart';
import 'auth_wrapper.dart';
import 'core/platform_services.dart';
import 'firebase_options.dart';
import 'providers/ai_chat_provider.dart';
import 'providers/ai_provider.dart';
import 'providers/autonomy_provider.dart';
import 'providers/execution_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/task_provider.dart';
import 'services/ai_env.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load the (git-ignored) .env before anything reads the AI config. Safe if
  // the file is absent — the app simply runs in offline AI mode.
  await AiEnv.load();

  // Offline-first local cache (Hive). Best-effort: a failure here must not
  // block startup — the app falls back to Firestore-only.
  try {
    await Hive.initFlutter();
    await PlatformServices.instance.taskCache.init();
  } catch (_) {}

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Dark, edge-to-edge system chrome to match the app.
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.background,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TaskProvider()),
        // AI state observes AI core events; the proxy hands it a window
        // onto the task list for the reminder ticker AND binds the live
        // context source the AIService uses to ground every response.
        ChangeNotifierProxyProvider<TaskProvider, AiProvider>(
          create: (_) => AiProvider(),
          update: (_, tasks, ai) {
            ai!.bindTaskSource(() => tasks.tasks);
            _bindAiService(tasks);
            _startBackground(tasks);
            return ai;
          },
        ),
        // Chat state for the AI assistant screen.
        ChangeNotifierProvider(create: (_) => AiChatProvider()),
        // Execution Center state.
        ChangeNotifierProvider(create: (_) => ExecutionProvider()),
        // Phase-5 autonomy: recommendations, productivity score, reviews.
        ChangeNotifierProxyProvider<TaskProvider, AutonomyProvider>(
          create: (_) => AutonomyProvider(),
          update: (_, tasks, auto) {
            auto!.bind(
              tasks: () => tasks.tasks,
              streak: () => tasks.currentStreak,
              weeklyCompletions: () => tasks.weeklyCompletions,
            );
            _startObserver(tasks);
            return auto;
          },
        ),
        // Phase-6 settings hub: model manager, integrations, export, privacy.
        ChangeNotifierProxyProvider<TaskProvider, SettingsProvider>(
          create: (_) => SettingsProvider(),
          update: (_, tasks, settings) =>
              settings!..bindTasks(() => tasks.tasks),
        ),
      ],
      child: Consumer<TaskProvider>(
        builder: (context, taskData, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'HoneyDo',
            // 😏 The secret theme still unlocks at 69 completions —
            // it now recolors the honey accent to a bold magenta.
            theme: AppTheme.dark(secret: taskData.specialThemeUnlocked),
            home: const AuthWrapper(),
          );
        },
      ),
    );
  }

  /// Give the AIService a live window onto app state so every AI response is
  /// grounded in the user's real tasks, streak, memory, productivity score
  /// and recent recommendations (Phase 5 context builder).
  void _bindAiService(TaskProvider tasks) {
    final core = AiCore.instance;
    core.service.bindState(AiStateSource(
      userName: () => tasks.displayName,
      allTasks: () => tasks.tasks,
      currentStreak: () => tasks.currentStreak,
      memory: () => core.memory.snapshot,
      productivityScore: () => core.productivity
          .compute(
            tasks: tasks.tasks,
            memory: core.memory.snapshot,
            currentStreak: tasks.currentStreak,
          )
          .score,
      recommendations: () =>
          core.recommendations.all.take(4).map((r) => r.text).toList(),
    ));
  }

  /// Start the Phase-5 background observer (idempotent). It watches tasks and
  /// proactively decides what should happen next.
  void _startObserver(TaskProvider tasks) {
    AiCore.instance.bindTaskSource(() => tasks.tasks);
    AiCore.instance.observer.start();
  }

  /// Bind the task source for the background execution manager and start it
  /// (idempotent). This drives reminders → eligible executions → notifications.
  void _startBackground(TaskProvider tasks) {
    AiCore.instance.bindTaskSource(() => tasks.tasks);
    AiCore.instance.background.start();
  }
}
