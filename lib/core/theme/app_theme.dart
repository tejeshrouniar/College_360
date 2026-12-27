import 'package:flutter/material.dart';

/// Consistent spacing scale.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double screen = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double maxContentWidth = 880;
}

/// Consistent subtle motion tokens (respects system Reduced Motion).
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration normal = Duration(milliseconds: 200);
  static const Curve curve = Curves.easeOutCubic;

  static Duration durationOf(BuildContext context, Duration base) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true
          ? Duration.zero
          : base;
}

/// Semantic theme extension so light and dark modes share crisp status colors.
@immutable
class CollegeColors extends ThemeExtension<CollegeColors> {
  final Color surfaceSubtle;
  final Color borderSubtle;
  final Color successFg;
  final Color successBg;
  final Color warningFg;
  final Color warningBg;
  final Color errorFg;
  final Color errorBg;
  final Color infoFg;
  final Color infoBg;
  final Color mutedIcon;

  const CollegeColors({
    required this.surfaceSubtle,
    required this.borderSubtle,
    required this.successFg,
    required this.successBg,
    required this.warningFg,
    required this.warningBg,
    required this.errorFg,
    required this.errorBg,
    required this.infoFg,
    required this.infoBg,
    required this.mutedIcon,
  });

  static const CollegeColors light = CollegeColors(
    surfaceSubtle: Color(0xFFF3EFEF),
    borderSubtle: Color(0xFFE5DFDD),
    successFg: Color(0xFF1A6B3F),
    successBg: Color(0xFFEAF5EF),
    warningFg: Color(0xFF8F5D00),
    warningBg: Color(0xFFFCF3E1),
    errorFg: Color(0xFFA61B22),
    errorBg: Color(0xFFFCECEC),
    infoFg: Color(0xFF6D1A36),
    infoBg: Color(0xFFF6ECF0),
    mutedIcon: Color(0xFF877A7E),
  );

  static const CollegeColors dark = CollegeColors(
    surfaceSubtle: Color(0xFF211B1D),
    borderSubtle: Color(0xFF33292C),
    successFg: Color(0xFF6AD098),
    successBg: Color(0xFF172B21),
    warningFg: Color(0xFFEBB85A),
    warningBg: Color(0xFF2E2414),
    errorFg: Color(0xFFF28B90),
    errorBg: Color(0xFF33191B),
    infoFg: Color(0xFFE08AA4),
    infoBg: Color(0xFF2E1B22),
    mutedIcon: Color(0xFF9A8B90),
  );

  static CollegeColors of(BuildContext context) =>
      Theme.of(context).extension<CollegeColors>() ?? light;

  @override
  CollegeColors copyWith({
    Color? surfaceSubtle,
    Color? borderSubtle,
    Color? successFg,
    Color? successBg,
    Color? warningFg,
    Color? warningBg,
    Color? errorFg,
    Color? errorBg,
    Color? infoFg,
    Color? infoBg,
    Color? mutedIcon,
  }) => CollegeColors(
    surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
    borderSubtle: borderSubtle ?? this.borderSubtle,
    successFg: successFg ?? this.successFg,
    successBg: successBg ?? this.successBg,
    warningFg: warningFg ?? this.warningFg,
    warningBg: warningBg ?? this.warningBg,
    errorFg: errorFg ?? this.errorFg,
    errorBg: errorBg ?? this.errorBg,
    infoFg: infoFg ?? this.infoFg,
    infoBg: infoBg ?? this.infoBg,
    mutedIcon: mutedIcon ?? this.mutedIcon,
  );

  @override
  CollegeColors lerp(ThemeExtension<CollegeColors>? other, double t) {
    if (other is! CollegeColors) return this;
    return CollegeColors(
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      successFg: Color.lerp(successFg, other.successFg, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      warningFg: Color.lerp(warningFg, other.warningFg, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      errorFg: Color.lerp(errorFg, other.errorFg, t)!,
      errorBg: Color.lerp(errorBg, other.errorBg, t)!,
      infoFg: Color.lerp(infoFg, other.infoFg, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      mutedIcon: Color.lerp(mutedIcon, other.mutedIcon, t)!,
    );
  }
}

/// College 360 refined institutional Material 3 theme (Light + Dark).
///
/// Design direction: calm, crisp, flat-with-hairlines university companion app.
/// Burgundy is reserved for primary emphasis, active states, and institutional
/// accents instead of loud full-bleed gradients.
class AppTheme {
  // ── Core Brand Tokens (Light) ─────────────────────────────────────────────
  static const Color burgundyPrimary = Color(0xFF6D1A36);
  static const Color burgundyDark = Color(0xFF461022);
  static const Color burgundySoft = Color(0xFFF6ECF0);
  static const Color accentGold = Color(0xFFA87822);
  static const Color lightGold = Color(0xFFFCF3E1);
  static const Color background = Color(0xFFF7F5F4);
  static const Color card = Color(0xFFFFFFFF);

  // ── Unified Warm Grey Family (Light) ──────────────────────────────────────
  static const Color textPrimary = Color(0xFF1C1618);
  static const Color textSecondary = Color(0xFF63585B);
  static const Color greyMuted = Color(0xFF877A7E);
  static const Color borderSubtle = Color(0xFFE5DFDD);
  static const Color borderInput = Color(0xFFCFC6C4);

  // ── Dark Mode Tokens ──────────────────────────────────────────────────────
  static const Color darkBackground = Color(0xFF120E10);
  static const Color darkSurface = Color(0xFF1B1517);
  static const Color darkPrimary = Color(0xFFD97897);
  static const Color darkPrimaryContainer = Color(0xFF3A1A26);
  static const Color darkBorder = Color(0xFF33292C);
  static const Color darkBorderInput = Color(0xFF493B3F);
  static const Color darkTextPrimary = Color(0xFFF3ECEE);
  static const Color darkTextSecondary = Color(0xFFB3A5A9);

  // ── Semantic Status Tokens (Light defaults) ───────────────────────────────
  static const Color successFg = Color(0xFF1A6B3F);
  static const Color successBg = Color(0xFFEAF5EF);
  static const Color warningFg = Color(0xFF8F5D00);
  static const Color warningBg = Color(0xFFFCF3E1);
  static const Color errorFg = Color(0xFFA61B22);
  static const Color errorBg = Color(0xFFFCECEC);
  static const Color infoFg = burgundyPrimary;
  static const Color infoBg = burgundySoft;

  // Kept intentionally minimal — real institutional apps prefer crisp borders.
  static List<BoxShadow> get softShadow => const [];
  static List<BoxShadow> get heroShadow => [
    BoxShadow(
      color: burgundyDark.withValues(alpha: 0.14),
      blurRadius: 14,
      offset: const Offset(0, 6),
    ),
  ];

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF5C152D), burgundyDark],
  );

  // ── Tabular & Slashed Zeros ───────────────────────────────────────────────
  static TextStyle numericStyle({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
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

  // ── Legacy Aliases (keeps older screens compiling & Burgundy-themed) ──────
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
      onSecondaryContainer: Color(0xFF563B0A),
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

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBg: background,
      surfaceCard: card,
      dividerColor: borderSubtle,
      inputBorder: borderInput,
      appBarBg: background,
      ext: CollegeColors.light,
    );
  }

  static ThemeData darkTheme() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: darkPrimary,
      onPrimary: Color(0xFF2B0A16),
      primaryContainer: darkPrimaryContainer,
      onPrimaryContainer: Color(0xFFF7D5E0),
      secondary: Color(0xFFE0B45A),
      onSecondary: Color(0xFF2B1D04),
      secondaryContainer: Color(0xFF332610),
      onSecondaryContainer: Color(0xFFF7DFAA),
      error: Color(0xFFF28B90),
      onError: Color(0xFF3C0A0D),
      errorContainer: Color(0xFF33191B),
      onErrorContainer: Color(0xFFFAD3D5),
      surface: darkSurface,
      onSurface: darkTextPrimary,
      onSurfaceVariant: darkTextSecondary,
      outline: darkBorderInput,
      outlineVariant: darkBorder,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBg: darkBackground,
      surfaceCard: darkSurface,
      dividerColor: darkBorder,
      inputBorder: darkBorderInput,
      appBarBg: darkBackground,
      ext: CollegeColors.dark,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBg,
    required Color surfaceCard,
    required Color dividerColor,
    required Color inputBorder,
    required Color appBarBg,
    required CollegeColors ext,
  }) {
    final isDark = colorScheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      scaffoldBackgroundColor: scaffoldBg,
      cardColor: surfaceCard,
      colorScheme: colorScheme,
      extensions: [ext],
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontSize: 24,
          height: 1.24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: colorScheme.onSurface,
        ),
        titleLarge: TextStyle(
          fontSize: 19,
          height: 1.32,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
          color: colorScheme.onSurface,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          height: 1.38,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          height: 1.48,
          fontWeight: FontWeight.w400,
          color: colorScheme.onSurface,
        ),
        bodyMedium: TextStyle(
          fontSize: 13.5,
          height: 1.44,
          fontWeight: FontWeight.w400,
          color: colorScheme.onSurfaceVariant,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          height: 1.4,
          fontWeight: FontWeight.w500,
          color: colorScheme.onSurfaceVariant,
        ),
        labelLarge: TextStyle(
          fontSize: 14.5,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBg,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: dividerColor),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceCard,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error, width: 1.25),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(color: inputBorder),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 40),
          foregroundColor: colorScheme.primary,
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceCard,
        selectedColor: colorScheme.primaryContainer,
        side: BorderSide(color: dividerColor),
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceCard,
        indicatorColor: colorScheme.primaryContainer,
        height: 68,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11.5,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dividerTheme: DividerThemeData(color: dividerColor, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? const Color(0xFF2B2225) : burgundyDark,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
