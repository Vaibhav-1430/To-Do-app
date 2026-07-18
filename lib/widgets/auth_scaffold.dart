import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shared premium backdrop for auth screens: near-black with a slow, animated
/// honey glow drifting behind the content.
class AuthScaffold extends StatefulWidget {
  final Widget child;
  const AuthScaffold({super.key, required this.child});

  @override
  State<AuthScaffold> createState() => _AuthScaffoldState();
}

class _AuthScaffoldState extends State<AuthScaffold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Drifting honey glow.
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              return Positioned(
                top: -120 + (_c.value * 40),
                left: -80 + (_c.value * 60),
                child: Container(
                  width: 360,
                  height: 360,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.honey.withOpacity(0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              return Positioned(
                bottom: -160 - (_c.value * 30),
                right: -100 - (_c.value * 40),
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.honeyDeep.withOpacity(0.10),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl, vertical: AppSpacing.xxl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The HoneyDo wordmark + logo lockup used on auth screens.
class HoneyLogo extends StatelessWidget {
  final double size;
  const HoneyLogo({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: AppGradients.honeyGlow,
            borderRadius: BorderRadius.circular(size * 0.3),
            boxShadow: AppShadows.glow(AppColors.honey, opacity: 0.4),
          ),
          child: Icon(Icons.hive_rounded,
              color: AppColors.textOnHoney, size: size * 0.55),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          'HoneyDo',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: size * 0.5,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
          ),
        ),
      ],
    );
  }
}
