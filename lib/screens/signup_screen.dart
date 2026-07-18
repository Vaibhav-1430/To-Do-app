import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../theme/app_theme.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/common.dart';
import '../widgets/honey_button.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final usernameController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    usernameController.dispose();
    super.dispose();
  }

  Future<void> _signup() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final username = usernameController.text.trim();

    if (username.isEmpty) {
      _toast('Pick a username');
      return;
    }
    if (email.isEmpty || password.isEmpty) {
      _toast('Email and password are required');
      return;
    }

    try {
      // 🔍 Check if username exists
      final existingUser = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isEqualTo: username)
          .get();

      if (existingUser.docs.isNotEmpty) {
        _toast('Username already taken ❌');
        return;
      }

      // 🔐 Create account
      final userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // 💾 Save username in Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({'username': username, 'email': email});

      if (mounted) Navigator.pop(context);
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
      case 'email-already-in-use':
        return 'That email already has an account';
      case 'weak-password':
        return 'Password should be at least 6 characters';
      case 'invalid-email':
        return 'That email doesn\'t look right';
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
          Row(
            children: [
              _BackButton(onTap: () => Navigator.pop(context)),
              const Spacer(),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const FadeSlideIn(child: HoneyLogo()),
          const SizedBox(height: AppSpacing.xxl),
          const FadeSlideIn(
            delay: Duration(milliseconds: 60),
            child: Text(
              'Create your account',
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
              'Start turning your to-dos into done.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          FadeSlideIn(
            delay: const Duration(milliseconds: 160),
            child: HoneyTextField(
              controller: usernameController,
              label: 'Username',
              hint: 'Vaibhav',
              icon: Icons.person_outline_rounded,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FadeSlideIn(
            delay: const Duration(milliseconds: 200),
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
            delay: const Duration(milliseconds: 240),
            child: HoneyTextField(
              controller: passwordController,
              label: 'Password',
              hint: 'At least 6 characters',
              icon: Icons.lock_outline_rounded,
              obscure: true,
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          FadeSlideIn(
            delay: const Duration(milliseconds: 300),
            child: HoneyButton(
              label: 'Create account',
              icon: Icons.auto_awesome_rounded,
              onPressed: _signup,
            ),
          ),
        ],
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: const Icon(Icons.arrow_back_rounded,
            color: AppColors.textPrimary, size: 20),
      ),
    );
  }
}
