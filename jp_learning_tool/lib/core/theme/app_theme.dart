import 'package:material_ui/material_ui.dart';

/// Semantic design tokens for JP Learning Tool (Warm Wabi-Sabi & Sumi Ink).
class AppPalette {
  const AppPalette._();

  // Brand & Accents (Light tokens >= 4.5:1 vs white; Dark soft tokens >= 4.5:1 vs darkBg)
  static const Color indigo = Color(0xFF4F46E5);
  static const Color indigoSoft = Color(0xFF818CF8);
  static const Color sakura = Color(0xFFBE123C);
  static const Color sakuraSoft = Color(0xFFFB7185);
  static const Color matcha = Color(0xFF15803D);
  static const Color matchaSoft = Color(0xFF22C55E);
  static const Color amber = Color(0xFFB45309);
  static const Color amberSoft = Color(0xFFF59E0B);
  static const Color slateTeal = Color(0xFF0F766E);
  static const Color slateTealSoft = Color(0xFF2DD4BF);

  // Light Surfaces (Warm Washi)
  static const Color lightBg = Color(0xFFFAF9F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFF4F1EA);
  static const Color lightBorder = Color(0xFFE7E5E4);
  static const Color lightText = Color(0xFF1C1917);
  static const Color lightTextMuted = Color(0xFF57534E);

  // Dark Surfaces (Sumi Ink)
  static const Color darkBg = Color(0xFF0F1117);
  static const Color darkSurface = Color(0xFF181B24);
  static const Color darkSurfaceMuted = Color(0xFF222633);
  static const Color darkBorder = Color(0xFF2C3142);
  static const Color darkText = Color(0xFFF1F5F9);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  /// Computes WCAG 2.1 contrast ratio between two opaque colors.
  static double contrastRatio(Color a, Color b) {
    final l1 = a.computeLuminance();
    final l2 = b.computeLuminance();
    final lighter = l1 > l2 ? l1 : l2;
    final darker = l1 > l2 ? l2 : l1;
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Returns a high-contrast foreground (`Colors.white` or `darkBg`) for [bg].
  static Color onAccent(Color bg) {
    return contrastRatio(Colors.white, bg) >= contrastRatio(darkBg, bg)
        ? Colors.white
        : darkBg;
  }

  /// Semantic accent helpers for Light and Dark modes.
  static Color matchaFor(Brightness brightness) =>
      brightness == Brightness.dark ? matchaSoft : matcha;

  static Color amberFor(Brightness brightness) =>
      brightness == Brightness.dark ? amberSoft : amber;

  static Color sakuraFor(Brightness brightness) =>
      brightness == Brightness.dark ? sakuraSoft : sakura;

  static Color slateTealFor(Brightness brightness) =>
      brightness == Brightness.dark ? slateTealSoft : slateTeal;

  static Color indigoFor(Brightness brightness) =>
      brightness == Brightness.dark ? indigoSoft : indigo;
}

class AppTheme {
  const AppTheme._();

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppPalette.indigo,
      brightness: Brightness.light,
      primary: AppPalette.indigo,
      onPrimary: Colors.white,
      secondary: AppPalette.sakura,
      onSecondary: Colors.white,
      surface: AppPalette.lightSurface,
      onSurface: AppPalette.lightText,
      surfaceContainerLow: AppPalette.lightSurfaceMuted,
      outline: AppPalette.lightBorder,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBg: AppPalette.lightBg,
      cardBg: AppPalette.lightSurface,
      borderColor: AppPalette.lightBorder,
      mutedText: AppPalette.lightTextMuted,
      inputFill: AppPalette.lightSurfaceMuted,
    );
  }

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppPalette.indigoSoft,
      brightness: Brightness.dark,
      primary: AppPalette.indigoSoft,
      onPrimary: AppPalette.darkBg,
      secondary: AppPalette.sakuraSoft,
      onSecondary: AppPalette.darkBg,
      surface: AppPalette.darkSurface,
      onSurface: AppPalette.darkText,
      surfaceContainerLow: AppPalette.darkSurfaceMuted,
      outline: AppPalette.darkBorder,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBg: AppPalette.darkBg,
      cardBg: AppPalette.darkSurface,
      borderColor: AppPalette.darkBorder,
      mutedText: AppPalette.darkTextMuted,
      inputFill: AppPalette.darkSurfaceMuted,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBg,
    required Color cardBg,
    required Color borderColor,
    required Color mutedText,
    required Color inputFill,
  }) {
    final isDark = colorScheme.brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: isDark ? 0 : 0.5,
        shadowColor: isDark ? Colors.transparent : const Color(0x141C1917),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        labelStyle: TextStyle(color: mutedText),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: inputFill,
        side: BorderSide(color: borderColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: borderColor)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: mutedText,
        indicatorColor: colorScheme.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: borderColor,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        unselectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: colorScheme.onSurface,
        ),
        titleLarge: TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: colorScheme.onSurface,
        ),
        titleMedium: TextStyle(
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
        bodyMedium: TextStyle(
          color: isDark ? AppPalette.darkText : AppPalette.lightText,
          height: 1.4,
        ),
        bodySmall: TextStyle(
          color: mutedText,
          height: 1.4,
        ),
      ),
    );
  }
}
