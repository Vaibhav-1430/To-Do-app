import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../theme/app_theme.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/common.dart';
import '../widgets/honey_button.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _toast('Enter your email and password');
      return;
    }

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      // AuthWrapper reacts to the auth state change and routes onward.
    } on FirebaseAuthException catch (e) {
      _toast(_friendlyError(e));
    } catch (e) {
      _toast(e.toString());
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  String _friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password';
      case 'invalid-email':
        return 'That email doesn\'t look right';
      case 'too-many-requests':
        return 'Too many attempts — try again shortly';
      default:
        return e.message ?? 'Something went wrong';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FadeSlideIn(child: HoneyLogo()),
          const SizedBox(height: AppSpacing.xxl),
          const FadeSlideIn(
            delay: Duration(milliseconds: 60),
            child: Text(
              'Welcome back',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const FadeSlideIn(
            delay: Duration(milliseconds: 100),
            child: Text(
              'Sign in to keep the momentum going.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          FadeSlideIn(
            delay: const Duration(milliseconds: 160),
            child: HoneyTextField(
              controller: emailController,
              label: 'Email',
              hint: 'you@example.com',
              icon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.emailAddress,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FadeSlideIn(
            delay: const Duration(milliseconds: 220),
            child: HoneyTextField(
              controller: passwordController,
              label: 'Password',
              hint: '••••••••',
              icon: Icons.lock_outline_rounded,
              obscure: true,
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          FadeSlideIn(
            delay: const Duration(milliseconds: 280),
            child: HoneyButton(
              label: 'Sign in',
              icon: Icons.arrow_forward_rounded,
              onPressed: _login,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FadeSlideIn(
            delay: const Duration(milliseconds: 340),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "New here? ",
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SignupScreen()),
                    ),
                    child: const Text(
                      'Create an account',
                      style: TextStyle(
                        color: AppColors.honey,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
