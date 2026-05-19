import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'auth_wrapper.dart';
import 'firebase_options.dart';
import 'providers/task_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TaskProvider(),

      // 🔥 IMPORTANT: Consumer for dynamic theme
      child: Consumer<TaskProvider>(
        builder: (context, taskData, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'HoneyDo',

            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: taskData.specialThemeUnlocked
                    ? const Color(0xFF660033) // 😏 special theme at 69
                    :  const Color(0xFF3E2723), // normal theme
              ),
              useMaterial3: true,
            ),

            home: const AuthWrapper(),
          );
        },
      ),
    );
  }
}