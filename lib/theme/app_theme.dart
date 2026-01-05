import 'package:flutter/material.dart';

/// Eventyr Performance App - Research-backed Color System
/// Dark mode (marine/performance theme)
/// WCAG AA compliant contrasts

class AppColors {
  // Background & Surfaces (navy-black; layered)
  static const Color background = Color(0xFF070A0F); // Deep blue-black background
  static const Color surface1 = Color(0xFF0E1420); // Card base
  static const Color surface2 = Color(0xFF121B2A); // Raised card / bottom sheets
  static const Color surface3 = Color(0xFF162237); // Hover/pressed overlays or elevated
  static const Color border = Color(0xFF223048); // Subtle separators
  static const Color divider = Color(0x14F2F5FA); // rgba(242,245,250,0.08) - hairline dividers

  // Text
  static const Color textPrimary = Color(0xFFF2F5FA); // Primary text
  static const Color textSecondary = Color(0xFFA8B3C7); // Secondary text (muted)
  static const Color textTertiary = Color(0xFF7E8AA3); // Tertiary (dim)
  static const Color textInverse = Color(0xFF070A0F); // On bright buttons

  // Primary brand accent (teal)
  static const Color primary = Color(0xFF2DD4BF); // Primary teal
  static const Color primaryPressed = Color(0xFF14B8A6); // Pressed state
  static const Color primarySoft = Color(0x1F2DD4BF); // rgba(45,212,191,0.12) - chips, highlights
  static const Color primaryOutline = Color(0x732DD4BF); // rgba(45,212,191,0.45) - strokes

  // High-salience accent (use sparingly)
  static const Color accent = Color(0xFFF97316); // Orange - for LIVE, Start, Record, critical CTAs

  // Semantic colors
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF38BDF8); // Optional, for navigation/info

  // Legacy compatibility (deprecated - use semantic tokens above)
  @Deprecated('Use AppColors.background instead')
  static const Color backgroundPrimary = background;
  @Deprecated('Use AppColors.surface1 instead')
  static const Color surface = surface1;
  @Deprecated('Use AppColors.surface2 instead')
  static const Color surfaceElevated = surface2;
  @Deprecated('Use AppColors.accentTeal instead')
  static const Color accentTeal = primary;
}

/// Semantic spacing tokens
class AppSpacing {
  static const double spacing4 = 4.0;
  static const double spacing8 = 8.0;
  static const double spacing12 = 12.0;
  static const double spacing16 = 16.0;
  static const double spacing20 = 20.0;
  static const double spacing24 = 24.0;
  static const double spacing32 = 32.0;
  static const double spacing40 = 40.0;
  static const double spacing48 = 48.0;
  static const double spacing60 = 60.0;
  static const double spacing80 = 80.0;
}

/// Border radius tokens
class AppRadius {
  static const double small = 8.0;
  static const double medium = 12.0;
  static const double large = 18.0;
  static const double xLarge = 24.0;
  static const double card = 18.0; // Primary card radius (18-24 range)
}

/// Legacy radius compatibility
class AppTheme {
  static const double radiusSmall = AppRadius.small;
  static const double radiusMedium = AppRadius.medium;
  static const double radiusLarge = AppRadius.large;
  static const double radiusCard = AppRadius.card;

  // Legacy spacing compatibility
  static const double spacing4 = AppSpacing.spacing4;
  static const double spacing6 = 6.0; // Legacy support
  static const double spacing8 = AppSpacing.spacing8;
  static const double spacing12 = AppSpacing.spacing12;
  static const double spacing16 = AppSpacing.spacing16;
  static const double spacing20 = AppSpacing.spacing20;
  static const double spacing24 = AppSpacing.spacing24;
  static const double spacing32 = AppSpacing.spacing32;
  static const double spacing40 = AppSpacing.spacing40;
  static const double spacing48 = AppSpacing.spacing48;
  static const double spacing60 = AppSpacing.spacing60;
  static const double spacing80 = AppSpacing.spacing80;

  // Legacy color compatibility (redirect to AppColors)
  static const Color backgroundPrimary = AppColors.background;
  static const Color surface = AppColors.surface1;
  static const Color surfaceElevated = AppColors.surface2;
  static const Color accentTeal = AppColors.primary;
  static const Color textPrimary = AppColors.textPrimary;
  static const Color textSecondary = AppColors.textSecondary;
  static const Color textTertiary = AppColors.textTertiary;
  static const Color border = AppColors.border;
  static const Color success = AppColors.success;
  static const Color error = AppColors.danger;
  static const Color warning = AppColors.warning;
  static const Color info = AppColors.info;
  static const Color accent = AppColors.accent; // Orange for LIVE/critical CTAs

  /// Dark theme (marine/performance)
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      
      // Color Scheme
      colorScheme: ColorScheme.dark(
        primary: AppColors.primary,
        onPrimary: AppColors.textInverse,
        primaryContainer: AppColors.primarySoft,
        onPrimaryContainer: AppColors.textPrimary,
        
        secondary: AppColors.surface2,
        onSecondary: AppColors.textPrimary,
        
        error: AppColors.danger,
        onError: Colors.white,
        errorContainer: AppColors.danger.withValues(alpha: 0.2),
        onErrorContainer: AppColors.danger,
        
        surface: AppColors.surface1,
        onSurface: AppColors.textPrimary,
        surfaceContainerHighest: AppColors.surface3,
        
        // background and onBackground deprecated - using surface
        
        outline: AppColors.border,
        outlineVariant: AppColors.divider,
      ),
      
      // Scaffold
      scaffoldBackgroundColor: AppColors.background,
      
      // App Bar
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      
      // Cards
      cardTheme: CardThemeData(
        color: AppColors.surface1,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: AppColors.border, width: 1),
        ),
        margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.spacing16,
          vertical: AppSpacing.spacing8,
        ),
      ),
      
      // Buttons
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textInverse,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.spacing24,
            vertical: AppSpacing.spacing16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
        ).copyWith(
          // Pressed state
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return AppColors.primaryPressed;
            }
            if (states.contains(WidgetState.disabled)) {
              return AppColors.primary.withValues(alpha: 0.4);
            }
            return AppColors.primary;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.textInverse.withValues(alpha: 0.6);
            }
            return AppColors.textInverse;
          }),
        ),
      ),
      
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.spacing16,
            vertical: AppSpacing.spacing12,
          ),
        ).copyWith(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return AppColors.primaryPressed;
            }
            if (states.contains(WidgetState.disabled)) {
              return AppColors.textTertiary;
            }
            return AppColors.primary;
          }),
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.spacing24,
            vertical: AppSpacing.spacing16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
        ).copyWith(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return AppColors.textPrimary;
            }
            if (states.contains(WidgetState.disabled)) {
              return AppColors.textTertiary;
            }
            return AppColors.textPrimary;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return BorderSide(color: AppColors.primary, width: 1.5);
            }
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 1);
            }
            return BorderSide(color: AppColors.border, width: 1);
          }),
        ),
      ),
      
      // Input Fields
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface1,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: BorderSide(color: AppColors.danger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: BorderSide(color: AppColors.danger, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.spacing16,
          vertical: AppSpacing.spacing16,
        ),
        labelStyle: TextStyle(color: AppColors.textSecondary),
        hintStyle: TextStyle(color: AppColors.textTertiary),
      ),
      
      // Text Theme
      textTheme: TextTheme(
        displayLarge: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 32,
          fontWeight: FontWeight.bold,
        ),
        displayMedium: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 28,
          fontWeight: FontWeight.bold,
        ),
        displaySmall: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
        headlineLarge: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
        headlineMedium: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        headlineSmall: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        titleSmall: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 16,
        ),
        bodyMedium: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
        ),
        bodySmall: TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
        ),
        labelLarge: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        labelMedium: TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        labelSmall: TextStyle(
          color: AppColors.textTertiary,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
      
      // Chips
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface2,
        deleteIconColor: AppColors.textSecondary,
        disabledColor: AppColors.surface1.withValues(alpha: 0.5),
        selectedColor: AppColors.primarySoft,
        secondarySelectedColor: AppColors.primarySoft,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.spacing12,
          vertical: AppSpacing.spacing8,
        ),
        labelStyle: TextStyle(color: AppColors.textPrimary),
        secondaryLabelStyle: TextStyle(color: AppColors.textPrimary),
        brightness: Brightness.dark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
        ),
      ),
      
      // Bottom Navigation
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface1,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textTertiary,
        selectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      
      // Dividers
      dividerTheme: DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      
      // Switch
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return AppColors.surface2;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary.withValues(alpha: 0.5);
          }
          return AppColors.border;
        }),
      ),
    );
  }

  /// Light theme (for future use)
  static ThemeData get lightTheme {
    // For now, return dark theme
    // Can be extended later with light mode colors
    return darkTheme;
  }
}

/// Text styles (semantic)
class AppTextStyles {
  static const TextStyle heading1 = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );
  
  static const TextStyle heading2 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );
  
  static const TextStyle heading3 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );
  
  static const TextStyle body = TextStyle(
    fontSize: 16,
    color: AppColors.textPrimary,
  );
  
  static const TextStyle bodySecondary = TextStyle(
    fontSize: 14,
    color: AppColors.textSecondary,
  );
  
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    color: AppColors.textTertiary,
  );
  
  static const TextStyle label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textTertiary,
    letterSpacing: 0.5,
  );
}
