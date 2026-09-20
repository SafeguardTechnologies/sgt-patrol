import 'package:flutter/material.dart';

class SGTColors {
  // Pure Tri-Color Theme: Black, White, Red
  static const navyDeep = Color(0xFF000000);      // Base background
  static const navy = Color(0xFF09090B);          // Panel base
  static const navyLight = Color(0xFF141416);     // Interactive item surface
  static const surface = Color(0xFF0A0A0C);       // Container fill
  static const surfaceRaised = Color(0xFF121214); // Elevated item fill

  // Hairline borders
  static const border = Color(0xFF27272A);
  static const borderLight = Color(0xFF3F3F46);

  // White Hierarchy
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFD4D4D8);
  static const textMuted = Color(0xFF71717A);
  static const blue = Color(0xFFFFFFFF);
  static const blueLight = Color(0xFFE4E4E7);
  static const blueMuted = Color(0xFFA1A1AA);

  // Red Accents (All Alerts, States, and Status)
  static const danger = Color(0xFFEF4444);
  static const dangerBg = Color(0xFF2E0808);
  static const online = Color(0xFFFFFFFF);        // White for active/online
  static const onlineBg = Color(0xFF141416);
  static const warning = Color(0xFFEF4444);       // Mapped to signal red
}

class SGTTheme {
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: SGTColors.navyDeep,
      fontFamily: 'Google Sans',
      colorScheme: const ColorScheme.dark(
        primary: SGTColors.textPrimary,
        secondary: SGTColors.textSecondary,
        surface: SGTColors.surface,
        error: SGTColors.danger,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: SGTColors.navyDeep,
        foregroundColor: SGTColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Google Sans',
          color: SGTColors.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          letterSpacing: 1.5,
        ),
      ),
      cardTheme: const CardThemeData(
        color: SGTColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: SGTColors.border, width: 1),
        ),
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(fontFamily: 'Google Sans', color: SGTColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w400),
        bodyMedium: TextStyle(fontFamily: 'Google Sans', color: SGTColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w400),
        bodySmall: TextStyle(fontFamily: 'Google Sans', color: SGTColors.textSecondary, fontSize: 10, fontWeight: FontWeight.w400),
        labelSmall: TextStyle(
          fontFamily: 'Google Sans',
          color: SGTColors.textMuted,
          fontSize: 9,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w500,
        ),
      ),
      dividerColor: SGTColors.border,
    );
  }
}