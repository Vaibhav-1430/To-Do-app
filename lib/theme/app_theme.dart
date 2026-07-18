import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// HoneyDo design system — the single source of truth for color, type,
/// spacing, radii, shadows and gradients. Dark-first, honey-gold accent.
class AppColors {
  AppColors._();

  // Core surfaces (near-black, layered for depth).
  static const Color background = Color(0xFF0A0A0A);
  static const Color surface = Color(0xFF121212);
  static const Color surfaceElevated = Color(0xFF1A1A1B);
  static const Color surfaceHigh = Color(0xFF212123);

  // Hairline borders / dividers.
  static const Color border = Color(0xFF262628);
  static const Color borderStrong = Color(0xFF34343A);

  // Accent — honey gold.
  static const Color honey = Color(0xFFF6C453);
  static const Color honeyDeep = Color(0xFFE0A93B);
  static const Color honeySoft = Color(0x1FF6C453); // 12% honey wash

  // Text.
  static const Color textPrimary = Color(0xFFF4F4F5);
  static const Color textSecondary = Color(0xFFA1A1AA);
  static const Color textTertiary = Color(0xFF71717A);
  static const Color textOnHoney = Color(0xFF1A1405);

  // Semantic.
  static const Color success = Color(0xFF4ADE80);
  static const Color danger = Color(0xFFF87171);
  static const Color info = Color(0xFF60A5FA);

  // Priority accents.
  static const Color priorityLow = Color(0xFF60A5FA);
  static const Color priorityMedium = Color(0xFFF6C453);
  static const Color priorityHigh = Color(0xFFFB923C);
  static const Color priorityUrgent = Color(0xFFF87171);

  // Secret "69" theme.
  static const Color secretAccent = Color(0xFFFF4D97);
}

/// Gradients used across the app (backgrounds, accents, glass sheens).
class AppGradients {
  AppGradients._();

  static const LinearGradient honey = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF6C453), Color(0xFFE0A93B)],
  );

  static const LinearGradient honeyGlow = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFD980), Color(0xFFF6C453), Color(0xFFDB9A2E)],
  );

  /// Subtle radial wash for hero backgrounds.
  static RadialGradient heroGlow(Color color) => RadialGradient(
        center: const Alignment(-0.6, -0.9),
        radius: 1.4,
        colors: [color.withOpacity(0.18), Colors.transparent],
      );

  static const LinearGradient cardSheen = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x14FFFFFF), Color(0x05FFFFFF)],
  );
}

/// Spacing scale (4pt grid).
class AppSpacing {
  AppSpacing._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 28;
  static const double xxxl = 40;
}

/// Corner radii.
class AppRadius {
  AppRadius._();
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

/// Soft, layered shadows — key to the premium depth.
class AppShadows {
  AppShadows._();

  static List<BoxShadow> get card => [
        BoxShadow(
          color: Colors.black.withOpacity(0.35),
          blurRadius: 24,
          offset: const Offset(0, 12),
          spreadRadius: -8,
        ),
        BoxShadow(
          color: Colors.black.withOpacity(0.20),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> glow(Color color, {double opacity = 0.35}) => [
        BoxShadow(
          color: color.withOpacity(opacity),
          blurRadius: 28,
          offset: const Offset(0, 10),
          spreadRadius: -6,
        ),
      ];
}

/// Standard animation timings so motion feels consistent everywhere.
class AppMotion {
  AppMotion._();
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration base = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 520);
  static const Curve emphasized = Curves.easeOutCubic;
  static const Curve spring = Curves.easeOutBack;
}

class AppTheme {
  AppTheme._();

  static Color priorityColor(String priorityName) {
    switch (priorityName) {
      case 'low':
        return AppColors.priorityLow;
      case 'high':
        return AppColors.priorityHigh;
      case 'urgent':
        return AppColors.priorityUrgent;
      default:
        return AppColors.priorityMedium;
    }
  }

  static ThemeData dark({bool secret = false}) {
    final accent = secret ? AppColors.secretAccent : AppColors.honey;

    final textTheme = GoogleFonts.interTextTheme(
      ThemeData.dark().textTheme,
    ).apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      splashColor: accent.withOpacity(0.10),
      highlightColor: accent.withOpacity(0.06),
      colorScheme: ColorScheme.dark(
        primary: accent,
        onPrimary: AppColors.textOnHoney,
        secondary: accent,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.danger,
      ),
      textTheme: textTheme.copyWith(
        headlineLarge: GoogleFonts.inter(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
          color: AppColors.textPrimary,
        ),
        headlineMedium: GoogleFonts.inter(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: AppColors.textPrimary,
        ),
        titleLarge: GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: AppColors.textPrimary,
        ),
        titleMedium: GoogleFonts.inter(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          height: 1.45,
          color: AppColors.textSecondary,
        ),
        labelLarge: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      dividerColor: AppColors.border,
      iconTheme: const IconThemeData(color: AppColors.textSecondary),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceHigh,
        contentTextStyle: GoogleFonts.inter(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }
}
