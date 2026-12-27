import 'package:flutter/material.dart';

/// Consistent spacing scale (Rule 1: Line everything up).
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double screen = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double maxContentWidth = 880;
}

/// Consistent motion tokens (Rule 3: Smooth, or none).
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 220);
  static const Curve curve = Curves.easeOutCubic;
}

/// College 360 Burgundy & Warm Ivory design system.
///
/// Implements the 17-point UI polish checklist:
///  1. Line everything up          -> [AppSpacing] & consistent card radii
///  2. Title and preview           -> Title + subtitle hierarchy in cards
///  3. Smooth, or none             -> [AppMotion]
///  4. One kind of grey            -> Warm grey family derived from #625458
///  5. Button on one line          -> Single-line button style defaults
///  6. Soft gradients              -> [heroGradient] & [surfaceFade]
///  7. Slash the zeros             -> [numericStyle] (tabular + slashed zero)
///  8. Fade it together            -> Soft translucent borders & scrims
///  9. Readable text               -> WCAG AA contrast + 1.4-1.5 line height
/// 10. Use my colours              -> Burgundy & Warm Ivory brand palette
/// 11. Keep the outline            -> Crisp 1px [borderSubtle] outlines
/// 12. No side scroll              -> Flexible/wrapping layout helpers
/// 13. No thin small text          -> Minimum w400/w500 on small sizes
/// 14. Say what's wrong            -> Semantic error tokens + clear messages
/// 15. No jumping page             -> Reserved sizes & skeleton loaders
/// 16. Coloured shadows            -> Burgundy-tinted shadows, never pure black
/// 17. Hang the quotes             -> Used by [CollegeQuoteBlock]
class AppTheme {
  // ── Core Brand Tokens (Rule 10) ───────────────────────────────────────────
  static const Color burgundyPrimary = Color(0xFF6D1A36);
  static const Color burgundyDark = Color(0xFF461022);
  static const Color burgundySoft = Color(0xFFF5E8EC);
  static const Color accentGold = Color(0xFFB8862D);
  static const Color lightGold = Color(0xFFFDF5E6);
  static const Color background = Color(0xFFFBF8F6);
  static const Color card = Color(0xFFFFFFFF);

  // ── Unified Warm Grey Family (Rule 4: One kind of grey) ───────────────────
  static const Color textPrimary = Color(0xFF1F171A);
  static const Color textSecondary = Color(0xFF625458);
  static const Color greyMuted = Color(0xFF8A7A7F);
  static const Color borderSubtle = Color(0xFFE6DCD9);
  static const Color borderInput = Color(0xFFC7B6BA);

  // ── Semantic Status Tokens (Rule 14: Say what's wrong) ────────────────────
  static const Color successFg = Color(0xFF1F6E43);
  static const Color successBg = Color(0xFFE7F4EC);
  static const Color warningFg = Color(0xFF9A6300);
  static const Color warningBg = Color(0xFFFDF3DC);
  static const Color errorFg = Color(0xFFA4161A);
  static const Color errorBg = Color(0xFFFCE8E8);
  static const Color infoFg = burgundyPrimary;
  static const Color infoBg = burgundySoft;

  // ── Soft Gradients (Rule 6 & Rule 8) ──────────────────────────────────────
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF5A142B), burgundyDark],
  );

  static const LinearGradient softCardGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Colors.white, Color(0xFFFDF9F8)],
  );

  // ── Coloured Shadows (Rule 16) ────────────────────────────────────────────
  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: burgundyDark.withValues(alpha: 0.06),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> get heroShadow => [
    BoxShadow(
      color: burgundyDark.withValues(alpha: 0.22),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];

  // ── Tabular & Slashed Zeros (Rule 7) ──────────────────────────────────────
  static TextStyle numericStyle({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w700,
    Color color = textPrimary,
    double? height,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      fontFeatures: const [
        FontFeature.tabularFigures(),
        FontFeature.slashedZero(),
      ],
    );
  }

  // ── Legacy Aliases (keeps existing screens compiling & Burgundy-themed) ───
  static const Color primaryGreen = burgundyPrimary;
  static const Color darkGreen = burgundyDark;
  static const Color paleGreen = burgundySoft;
  static const Color accentOrange = accentGold;
  static const Color lightOrange = lightGold;

  static ThemeData lightTheme() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: burgundyPrimary,
      onPrimary: Colors.white,
      primaryContainer: burgundySoft,
      onPrimaryContainer: burgundyDark,
      secondary: accentGold,
      onSecondary: Colors.white,
      secondaryContainer: lightGold,
      onSecondaryContainer: Color(0xFF5B3F0B),
      error: errorFg,
      onError: Colors.white,
      errorContainer: errorBg,
      onErrorContainer: Color(0xFF6B0C0F),
      surface: card,
      onSurface: textPrimary,
      onSurfaceVariant: textSecondary,
      outline: borderInput,
      outlineVariant: borderSubtle,
    );

    return ThemeData(
      useMaterial3: true,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      scaffoldBackgroundColor: background,
      colorScheme: colorScheme,
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 28,
          height: 1.22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 21,
          height: 1.35,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          height: 1.4,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 1.5,
          fontWeight: FontWeight.w400,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.48,
          fontWeight: FontWeight.w400,
          color: textSecondary,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          height: 1.45,
          // Rule 13: Never use thin small text.
          fontWeight: FontWeight.w500,
          color: textSecondary,
        ),
        labelLarge: TextStyle(
          fontSize: 15,
          height: 1.2,
          fontWeight: FontWeight.w600,
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          height: 1.2,
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
          color: textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          // Rule 11: Keep the outline.
          side: const BorderSide(color: borderSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: borderInput),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: borderInput),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: burgundyPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: errorFg, width: 1.25),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: errorFg, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: burgundyPrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          foregroundColor: burgundyPrimary,
          side: const BorderSide(color: borderInput),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: burgundyPrimary,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: card,
        selectedColor: burgundySoft,
        side: const BorderSide(color: borderSubtle),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        indicatorColor: burgundySoft,
        height: 76,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? burgundyDark
                : textSecondary,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(color: borderSubtle, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: burgundyDark,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
