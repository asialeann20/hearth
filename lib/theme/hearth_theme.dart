import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Warm heirloom cookbook design system for Hearth.
abstract final class HearthColors {
  static const Color linen = Color(0xFFFAF5EE);
  static const Color parchment = Color(0xFFF2EAE0);
  static const Color cardCream = Color(0xFFFFFDF9);
  static const Color warmSand = Color(0xFFE8DDD0);
  static const Color divider = Color(0xFFE1D6C8);
  static const Color espresso = Color(0xFF2B211B);
  static const Color walnut = Color(0xFF665548);
  static const Color taupe = Color(0xFF8C7B6D);
  static const Color terracotta = Color(0xFFB54D32);
  static const Color terracottaDark = Color(0xFF8F3923);
  static const Color terracottaTint = Color(0xFFF6E6E0);
  static const Color sage = Color(0xFF566B54);
  static const Color sageTint = Color(0xFFE7EDE5);
  static const Color antiqueGold = Color(0xFFC08D3B);
  static const Color goldTint = Color(0xFFF7EFE0);
  static const Color rosewater = Color(0xFFF7ECE7);
  static const Color errorRed = Color(0xFFA9382C);
}

abstract final class HearthSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double sectionGap = 28;
}

abstract final class HearthRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 18;
  static const double xl = 24;
  static const double pill = 999;
}

/// User-selectable color theme preset for personalizing Kin.
class KinColorPalette {
  const KinColorPalette({
    required this.id,
    required this.name,
    required this.primary,
    required this.primaryDark,
    required this.primaryTint,
    required this.secondary,
    required this.secondaryDark,
    required this.secondaryTint,
    required this.accent,
    required this.accentTint,
  });

  final String id;
  final String name;
  final Color primary;
  final Color primaryDark;
  final Color primaryTint;
  final Color secondary;
  final Color secondaryDark;
  final Color secondaryTint;
  final Color accent;
  final Color accentTint;
}

abstract final class KinPalettes {
  static const terracotta = KinColorPalette(
    id: 'terracotta',
    name: 'Terracotta',
    primary: Color(0xFFB54D32),
    primaryDark: Color(0xFF8F3923),
    primaryTint: Color(0xFFF6E6E0),
    secondary: Color(0xFF566B54),
    secondaryDark: Color(0xFF334232),
    secondaryTint: Color(0xFFE7EDE5),
    accent: Color(0xFFC08D3B),
    accentTint: Color(0xFFF7EFE0),
  );

  static const nightSky = KinColorPalette(
    id: 'night_sky',
    name: 'Night Sky',
    primary: Color(0xFF2F486E),
    primaryDark: Color(0xFF1F3352),
    primaryTint: Color(0xFFE3EAF4),
    secondary: Color(0xFF567387),
    secondaryDark: Color(0xFF354A59),
    secondaryTint: Color(0xFFE4ECEF),
    accent: Color(0xFFC49B56),
    accentTint: Color(0xFFF7F0E2),
  );

  static const sageGarden = KinColorPalette(
    id: 'sage_garden',
    name: 'Sage Garden',
    primary: Color(0xFF45694E),
    primaryDark: Color(0xFF2F4C36),
    primaryTint: Color(0xFFE3EDE5),
    secondary: Color(0xFFB36647),
    secondaryDark: Color(0xFF87482E),
    secondaryTint: Color(0xFFF6E7E1),
    accent: Color(0xFFB99546),
    accentTint: Color(0xFFF6F0E0),
  );

  static const honeyFig = KinColorPalette(
    id: 'honey_fig',
    name: 'Honey & Fig',
    primary: Color(0xFF7B3F5E),
    primaryDark: Color(0xFF592A42),
    primaryTint: Color(0xFFF3E5EC),
    secondary: Color(0xFF586D58),
    secondaryDark: Color(0xFF3A493A),
    secondaryTint: Color(0xFFE6ECE6),
    accent: Color(0xFFC7933E),
    accentTint: Color(0xFFF8F0E0),
  );

  static const coastalSlate = KinColorPalette(
    id: 'coastal_slate',
    name: 'Coastal',
    primary: Color(0xFF2C6A75),
    primaryDark: Color(0xFF1E4D55),
    primaryTint: Color(0xFFE1EFF1),
    secondary: Color(0xFFB87052),
    secondaryDark: Color(0xFF8A4E36),
    secondaryTint: Color(0xFFF6E8E2),
    accent: Color(0xFFBA9448),
    accentTint: Color(0xFFF7F0E2),
  );

  static const warmCocoa = KinColorPalette(
    id: 'warm_cocoa',
    name: 'Warm Cocoa',
    primary: Color(0xFF6E4735),
    primaryDark: Color(0xFF4E3124),
    primaryTint: Color(0xFFF0E6E0),
    secondary: Color(0xFF5F725B),
    secondaryDark: Color(0xFF3F4E3C),
    secondaryTint: Color(0xFFE6ECE4),
    accent: Color(0xFFC28C43),
    accentTint: Color(0xFFF7EFE1),
  );

  static const amalfi = KinColorPalette(
    id: 'amalfi',
    name: 'Amalfi',
    primary: Color(0xFF28559A),
    primaryDark: Color(0xFF1A3A6D),
    primaryTint: Color(0xFFE1EAF7),
    secondary: Color(0xFF5B7D4D),
    secondaryDark: Color(0xFF3B5432),
    secondaryTint: Color(0xFFE7F0E2),
    accent: Color(0xFFD4A024),
    accentTint: Color(0xFFFAF2D9),
  );

  static const wildBerry = KinColorPalette(
    id: 'wild_berry',
    name: 'Wild Berry',
    primary: Color(0xFF913458),
    primaryDark: Color(0xFF6A213E),
    primaryTint: Color(0xFFF7E4EC),
    secondary: Color(0xFF4E6B62),
    secondaryDark: Color(0xFF324841),
    secondaryTint: Color(0xFFE3EEEA),
    accent: Color(0xFFC88E40),
    accentTint: Color(0xFFF9F0E1),
  );

  static const List<KinColorPalette> all = [
    terracotta,
    nightSky,
    sageGarden,
    honeyFig,
    coastalSlate,
    warmCocoa,
    amalfi,
    wildBerry,
  ];

  static KinColorPalette byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return terracotta;
  }
}

/// Paper / background mood preset (including Midnight dark mode).
class KinPaperStyle {
  const KinPaperStyle({
    required this.id,
    required this.name,
    required this.background,
    required this.card,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.isDark,
  });

  final String id;
  final String name;
  final Color background;
  final Color card;
  final Color surfaceAlt;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final bool isDark;
}

abstract final class KinPapers {
  static const linen = KinPaperStyle(
    id: 'linen',
    name: 'Warm Linen',
    background: Color(0xFFFAF5EE),
    card: Color(0xFFFFFDF9),
    surfaceAlt: Color(0xFFF2EAE0),
    border: Color(0xFFE1D6C8),
    textPrimary: Color(0xFF2B211B),
    textSecondary: Color(0xFF665548),
    textMuted: Color(0xFF8C7B6D),
    isDark: false,
  );

  static const cotton = KinPaperStyle(
    id: 'cotton',
    name: 'Crisp Cotton',
    background: Color(0xFFFAF9F7),
    card: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF1EFEC),
    border: Color(0xFFE2DDD7),
    textPrimary: Color(0xFF1F1C19),
    textSecondary: Color(0xFF5A534C),
    textMuted: Color(0xFF857D75),
    isDark: false,
  );

  static const parchment = KinPaperStyle(
    id: 'parchment',
    name: 'Parchment',
    background: Color(0xFFF2E6D4),
    card: Color(0xFFFBF5EB),
    surfaceAlt: Color(0xFFE8D8C1),
    border: Color(0xFFD6C3A9),
    textPrimary: Color(0xFF2E2118),
    textSecondary: Color(0xFF654E3E),
    textMuted: Color(0xFF8B7361),
    isDark: false,
  );

  static const mist = KinPaperStyle(
    id: 'mist',
    name: 'Soft Mist',
    background: Color(0xFFF1F5F7),
    card: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFE6EDF0),
    border: Color(0xFFD3DEE3),
    textPrimary: Color(0xFF1E2930),
    textSecondary: Color(0xFF4F616B),
    textMuted: Color(0xFF748690),
    isDark: false,
  );

  static const blush = KinPaperStyle(
    id: 'blush',
    name: 'Blush Cream',
    background: Color(0xFFFAF0ED),
    card: Color(0xFFFFFBFA),
    surfaceAlt: Color(0xFFF2E3DF),
    border: Color(0xFFE5D2CC),
    textPrimary: Color(0xFF2F201E),
    textSecondary: Color(0xFF6A514E),
    textMuted: Color(0xFF917875),
    isDark: false,
  );

  static const midnight = KinPaperStyle(
    id: 'midnight',
    name: 'Midnight',
    background: Color(0xFF1A1512),
    card: Color(0xFF26201C),
    surfaceAlt: Color(0xFF312924),
    border: Color(0xFF433832),
    textPrimary: Color(0xFFF4ECE4),
    textSecondary: Color(0xFFCBBBAE),
    textMuted: Color(0xFF9D8D80),
    isDark: true,
  );

  static const List<KinPaperStyle> all = [
    linen,
    cotton,
    parchment,
    mist,
    blush,
    midnight,
  ];

  static KinPaperStyle byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return linen;
  }
}

/// Typography pairing option.
class KinFontStyle {
  const KinFontStyle({
    required this.id,
    required this.name,
    required this.tagline,
  });

  final String id;
  final String name;
  final String tagline;
}

abstract final class KinFonts {
  static const heirloom = KinFontStyle(
    id: 'heirloom',
    name: 'Heirloom',
    tagline: 'Classic serif',
  );
  static const modern = KinFontStyle(
    id: 'modern',
    name: 'Modern',
    tagline: 'Clean & crisp',
  );
  static const storybook = KinFontStyle(
    id: 'storybook',
    name: 'Storybook',
    tagline: 'Warm literary',
  );
  static const handwritten = KinFontStyle(
    id: 'handwritten',
    name: 'Handwritten',
    tagline: 'Recipe card',
  );

  static const List<KinFontStyle> all = [
    heirloom,
    modern,
    storybook,
    handwritten,
  ];

  static KinFontStyle byId(String id) {
    for (final f in all) {
      if (f.id == id) return f;
    }
    return heirloom;
  }
}

/// Card corner radius style.
class KinCornerStyle {
  const KinCornerStyle({
    required this.id,
    required this.name,
    required this.cardRadius,
    required this.inputRadius,
  });

  final String id;
  final String name;
  final double cardRadius;
  final double inputRadius;
}

abstract final class KinCorners {
  static const classic = KinCornerStyle(
    id: 'classic',
    name: 'Classic',
    cardRadius: 8,
    inputRadius: 8,
  );
  static const rounded = KinCornerStyle(
    id: 'rounded',
    name: 'Rounded',
    cardRadius: 18,
    inputRadius: 12,
  );
  static const plush = KinCornerStyle(
    id: 'plush',
    name: 'Plush',
    cardRadius: 26,
    inputRadius: 18,
  );

  static const List<KinCornerStyle> all = [classic, rounded, plush];

  static KinCornerStyle byId(String id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    return rounded;
  }
}

/// Full user customization snapshot synced across devices.
class KinThemeConfig {
  const KinThemeConfig({
    this.paletteId = 'terracotta',
    this.paperId = 'linen',
    this.fontId = 'heirloom',
    this.cornerId = 'rounded',
    this.layoutMode = 'cards',
  });

  final String paletteId;
  final String paperId;
  final String fontId;
  final String cornerId;
  final String layoutMode;

  KinColorPalette get palette => KinPalettes.byId(paletteId);
  KinPaperStyle get paper => KinPapers.byId(paperId);
  KinFontStyle get font => KinFonts.byId(fontId);
  KinCornerStyle get corners => KinCorners.byId(cornerId);
}

abstract final class HearthTheme {
  static TextStyle displayFont(
    String fontId, {
    required double fontSize,
    required Color color,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = -0.3,
    double height = 1.2,
  }) {
    switch (fontId) {
      case 'modern':
        return GoogleFonts.dmSans(
          fontSize: fontSize * 0.94,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing - 0.1,
          height: height,
          color: color,
        );
      case 'storybook':
        return GoogleFonts.lora(
          fontSize: fontSize * 0.96,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing,
          height: height,
          color: color,
        );
      case 'handwritten':
        return GoogleFonts.caveat(
          fontSize: fontSize * 1.24,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
          height: height * 0.95,
          color: color,
        );
      case 'heirloom':
      default:
        return GoogleFonts.playfairDisplay(
          fontSize: fontSize,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing,
          height: height,
          color: color,
        );
    }
  }

  static TextTheme _buildTextTheme(KinPaperStyle paper, String fontId) {
    final baseSans = paper.isDark
        ? GoogleFonts.dmSansTextTheme(ThemeData.dark().textTheme)
        : GoogleFonts.dmSansTextTheme();
    return baseSans.copyWith(
      displayLarge: displayFont(
        fontId,
        fontSize: 36,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.15,
        color: paper.textPrimary,
      ),
      displayMedium: displayFont(
        fontId,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.2,
        color: paper.textPrimary,
      ),
      headlineMedium: displayFont(
        fontId,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        height: 1.25,
        color: paper.textPrimary,
      ),
      titleLarge: displayFont(
        fontId,
        fontSize: 19,
        fontWeight: FontWeight.w600,
        height: 1.28,
        color: paper.textPrimary,
      ),
      titleMedium: GoogleFonts.dmSans(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.35,
        color: paper.textPrimary,
      ),
      titleSmall: GoogleFonts.dmSans(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        height: 1.3,
        color: paper.textSecondary,
      ),
      bodyLarge: GoogleFonts.dmSans(
        fontSize: 15.5,
        fontWeight: FontWeight.w400,
        height: 1.55,
        color: paper.textPrimary,
      ),
      bodyMedium: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: paper.textSecondary,
      ),
      bodySmall: GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: paper.textMuted,
      ),
      labelLarge: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: paper.textPrimary,
      ),
      labelMedium: GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
        color: paper.textSecondary,
      ),
      labelSmall: GoogleFonts.dmSans(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.7,
        color: paper.textMuted,
      ),
    );
  }

  /// Editorial italic/serif style for family stories and heirloom cards.
  static TextStyle storyStyle({
    double fontSize = 15,
    Color color = HearthColors.espresso,
    FontStyle fontStyle = FontStyle.italic,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.62,
  }) {
    return GoogleFonts.lora(
      fontSize: fontSize,
      color: color,
      fontStyle: fontStyle,
      fontWeight: fontWeight,
      height: height,
    );
  }

  static TextStyle serifDisplay({
    double fontSize = 24,
    Color color = HearthColors.espresso,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = -0.3,
    double height = 1.2,
  }) {
    return GoogleFonts.playfairDisplay(
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static ThemeData build([
    KinColorPalette palette = KinPalettes.terracotta,
    KinPaperStyle paper = KinPapers.linen,
    KinFontStyle font = KinFonts.heirloom,
    KinCornerStyle corners = KinCorners.rounded,
  ]) {
    final brightness = paper.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.primary,
      onPrimary: Colors.white,
      primaryContainer: paper.isDark
          ? palette.primary.withValues(alpha: 0.28)
          : palette.primaryTint,
      onPrimaryContainer: paper.isDark ? const Color(0xFFFFEAE3) : palette.primaryDark,
      secondary: palette.secondary,
      onSecondary: Colors.white,
      secondaryContainer: paper.isDark
          ? palette.secondary.withValues(alpha: 0.28)
          : palette.secondaryTint,
      onSecondaryContainer: paper.isDark ? const Color(0xFFE7F0E5) : palette.secondaryDark,
      tertiary: palette.accent,
      onTertiary: Colors.white,
      surface: paper.background,
      onSurface: paper.textPrimary,
      surfaceContainerLowest: paper.card,
      surfaceContainerLow: paper.surfaceAlt,
      surfaceContainer: paper.surfaceAlt,
      surfaceContainerHigh: paper.isDark ? const Color(0xFF3B322C) : HearthColors.warmSand,
      onSurfaceVariant: paper.textSecondary,
      outline: paper.border,
      outlineVariant: paper.border.withValues(alpha: 0.65),
      error: HearthColors.errorRed,
      onError: Colors.white,
    );

    final textTheme = _buildTextTheme(paper, font.id);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: paper.background,
      textTheme: textTheme,
      dividerColor: paper.border,
      dividerTheme: DividerThemeData(
        color: paper.border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: paper.background,
        foregroundColor: paper.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
      ),
      cardTheme: CardThemeData(
        color: paper.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(corners.cardRadius),
          side: BorderSide(color: paper.border, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: paper.card,
        selectedColor: palette.primary,
        disabledColor: paper.surfaceAlt,
        checkmarkColor: Colors.white,
        side: BorderSide(color: paper.border),
        labelStyle: WidgetStateTextStyle.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : paper.textSecondary,
          );
        }),
        secondaryLabelStyle: WidgetStateTextStyle.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : paper.textSecondary,
          );
        }),
        labelPadding: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: paper.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: GoogleFonts.dmSans(color: paper.textMuted, fontSize: 14),
        labelStyle: GoogleFonts.dmSans(color: paper.textSecondary, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(corners.inputRadius),
          borderSide: BorderSide(color: paper.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(corners.inputRadius),
          borderSide: BorderSide(color: paper.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(corners.inputRadius),
          borderSide: BorderSide(color: palette.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(corners.inputRadius),
          borderSide: const BorderSide(color: HearthColors.errorRed),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HearthRadii.pill),
          ),
          textStyle: GoogleFonts.dmSans(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: paper.textPrimary,
          side: BorderSide(color: paper.border, width: 1.2),
          backgroundColor: paper.card,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HearthRadii.pill),
          ),
          textStyle: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.primary,
          textStyle: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(corners.cardRadius),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: paper.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.dmSans(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? colorScheme.onPrimaryContainer : paper.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? palette.primary : paper.textMuted,
            size: 23,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: paper.card,
        indicatorColor: colorScheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: palette.primary),
        unselectedIconTheme: IconThemeData(color: paper.textMuted),
        selectedLabelTextStyle: GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: colorScheme.onPrimaryContainer,
        ),
        unselectedLabelTextStyle: GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: paper.textMuted,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: paper.isDark ? const Color(0xFF3A302B) : HearthColors.espresso,
        contentTextStyle: GoogleFonts.dmSans(
          color: HearthColors.linen,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HearthRadii.md),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: paper.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(corners.cardRadius + 4),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: paper.card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
    );
  }

  static List<BoxShadow> softShadow = [
    BoxShadow(
      color: const Color(0xFF473121).withValues(alpha: 0.06),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
    BoxShadow(
      color: const Color(0xFF473121).withValues(alpha: 0.03),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];
}
