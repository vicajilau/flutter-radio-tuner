import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Context extension for quick access to theme extension colors and system UI overlay styles.
extension ThemeContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;

  /// Returns system UI overlay style with transparent status bar dynamically tuned to theme brightness.
  SystemUiOverlayStyle get systemUiOverlayStyle {
    final isDark = Theme.of(this).brightness == Brightness.dark;
    return isDark
        ? SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
          )
        : SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          );
  }
}

/// Custom ThemeExtension defining premium colors and gradients for the design system.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color background;
  final Color surface;
  final Color surfaceLight;
  final Color primaryStart;
  final Color primaryEnd;
  final Color secondary;
  final Color accent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final LinearGradient primaryGradient;

  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceLight,
    required this.primaryStart,
    required this.primaryEnd,
    required this.secondary,
    required this.accent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primaryGradient,
  });

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceLight,
    Color? primaryStart,
    Color? primaryEnd,
    Color? secondary,
    Color? accent,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    LinearGradient? primaryGradient,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceLight: surfaceLight ?? this.surfaceLight,
      primaryStart: primaryStart ?? this.primaryStart,
      primaryEnd: primaryEnd ?? this.primaryEnd,
      secondary: secondary ?? this.secondary,
      accent: accent ?? this.accent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      primaryGradient: primaryGradient ?? this.primaryGradient,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceLight: Color.lerp(surfaceLight, other.surfaceLight, t)!,
      primaryStart: Color.lerp(primaryStart, other.primaryStart, t)!,
      primaryEnd: Color.lerp(primaryEnd, other.primaryEnd, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      primaryGradient: LinearGradient.lerp(
        primaryGradient,
        other.primaryGradient,
        t,
      )!,
    );
  }
}

/// Central design system class that defines colors, gradients,
/// typography, and dark/light theme configurations.
class AppTheme {
  // Colors taken from the illustration of the village.

  static const AppColors darkColors = AppColors(
    background: Color(0xFF0D141D),
    surface: Color(0xFF17212D),
    surfaceLight: Color(0xFF223244),
    primaryStart: Color(0xFF5BBCEB), // Sky
    primaryEnd: Color(0xFF5BBCEB),
    secondary: Color(0xFF6FCF7F), // Grass
    accent: Color(0xFFF26522), // The orange of the antenna
    textPrimary: Color(0xFFF2F6FA),
    textSecondary: Color(0xFF93A4B8),
    textMuted: Color(0xFF6B7C90),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF5BBCEB), Color(0xFF5BBCEB)],
    ),
  );

  static const AppColors lightColors = AppColors(
    background: Color(0xFFF5F8FB),
    surface: Color(0xFFFFFFFF),
    surfaceLight: Color(0xFFE6EEF5),
    primaryStart: Color(0xFF1779B5), // Sky
    primaryEnd: Color(0xFF1779B5),
    secondary: Color(0xFF2E7D4F), // Grass
    accent: Color(0xFFF26522), // The orange of the antenna
    textPrimary: Color(0xFF14263D),
    textSecondary: Color(0xFF5A6C83),
    textMuted: Color(0xFF8A9AAE),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF1779B5), Color(0xFF1779B5)],
    ),
  );

  static ThemeData get darkTheme {
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: darkColors.background,
      colorScheme: ColorScheme.dark(
        primary: darkColors.primaryStart,
        secondary: darkColors.secondary,
        surface: darkColors.surface,
      ),
      cardTheme: CardThemeData(
        color: darkColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      extensions: [darkColors],
      textTheme: TextTheme(
        displayLarge: GoogleFonts.fredoka(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: darkColors.textPrimary,
          letterSpacing: 0,
        ),
        headlineMedium: GoogleFonts.fredoka(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: darkColors.textPrimary,
          letterSpacing: 0,
        ),
        titleLarge: GoogleFonts.fredoka(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: darkColors.textPrimary,
        ),
        titleMedium: GoogleFonts.nunito(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: darkColors.textPrimary,
        ),
        bodyLarge: GoogleFonts.nunito(
          fontSize: 15,
          fontWeight: FontWeight.normal,
          color: darkColors.textPrimary,
          height: 1.4,
        ),
        bodyMedium: GoogleFonts.nunito(
          fontSize: 13,
          fontWeight: FontWeight.normal,
          color: darkColors.textSecondary,
        ),
        labelLarge: GoogleFonts.nunito(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: darkColors.textMuted,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData.light().copyWith(
      scaffoldBackgroundColor: lightColors.background,
      colorScheme: ColorScheme.light(
        primary: lightColors.primaryStart,
        secondary: lightColors.secondary,
        surface: lightColors.surface,
      ),
      cardTheme: CardThemeData(
        color: lightColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      extensions: [lightColors],
      textTheme: TextTheme(
        displayLarge: GoogleFonts.fredoka(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: lightColors.textPrimary,
          letterSpacing: 0,
        ),
        headlineMedium: GoogleFonts.fredoka(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: lightColors.textPrimary,
          letterSpacing: 0,
        ),
        titleLarge: GoogleFonts.fredoka(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: lightColors.textPrimary,
        ),
        titleMedium: GoogleFonts.nunito(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: lightColors.textPrimary,
        ),
        bodyLarge: GoogleFonts.nunito(
          fontSize: 15,
          fontWeight: FontWeight.normal,
          color: lightColors.textPrimary,
          height: 1.4,
        ),
        bodyMedium: GoogleFonts.nunito(
          fontSize: 13,
          fontWeight: FontWeight.normal,
          color: lightColors.textSecondary,
        ),
        labelLarge: GoogleFonts.nunito(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: lightColors.textMuted,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
    );
  }
}
