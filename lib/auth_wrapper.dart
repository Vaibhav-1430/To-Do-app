import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _SplashLoader();
        }

        if (snapshot.hasData) {
          return const HomeScreen(); // logged in
        } else {
          return const LoginScreen(); // not logged in
        }
      },
    );
  }
}

/// Branded loading screen shown while auth state resolves.
class _SplashLoader extends StatelessWidget {
  const _SplashLoader();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: AppGradients.honeyGlow,
                borderRadius: BorderRadius.circular(18),
                boxShadow: AppShadows.glow(AppColors.honey, opacity: 0.4),
              ),
              child: const Icon(Icons.hive_rounded,
                  color: AppColors.textOnHoney, size: 34),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                valueColor: AlwaysStoppedAnimation(AppColors.honey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
