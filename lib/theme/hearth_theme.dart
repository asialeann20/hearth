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

abstract final class HearthTheme {
  static TextTheme _buildTextTheme() {
    final baseSans = GoogleFonts.dmSansTextTheme();
    return baseSans.copyWith(
      displayLarge: GoogleFonts.playfairDisplay(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.15,
        color: HearthColors.espresso,
      ),
      displayMedium: GoogleFonts.playfairDisplay(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.2,
        color: HearthColors.espresso,
      ),
      headlineMedium: GoogleFonts.playfairDisplay(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        height: 1.25,
        color: HearthColors.espresso,
      ),
      titleLarge: GoogleFonts.playfairDisplay(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        height: 1.28,
        color: HearthColors.espresso,
      ),
      titleMedium: GoogleFonts.dmSans(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.35,
        color: HearthColors.espresso,
      ),
      titleSmall: GoogleFonts.dmSans(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        height: 1.3,
        color: HearthColors.walnut,
      ),
      bodyLarge: GoogleFonts.dmSans(
        fontSize: 15.5,
        fontWeight: FontWeight.w400,
        height: 1.55,
        color: HearthColors.espresso,
      ),
      bodyMedium: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: HearthColors.walnut,
      ),
      bodySmall: GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: HearthColors.taupe,
      ),
      labelLarge: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: HearthColors.espresso,
      ),
      labelMedium: GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
        color: HearthColors.walnut,
      ),
      labelSmall: GoogleFonts.dmSans(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.7,
        color: HearthColors.taupe,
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

  static ThemeData build() {
    const colorScheme = ColorScheme.light(
      primary: HearthColors.terracotta,
      onPrimary: Colors.white,
      primaryContainer: HearthColors.terracottaTint,
      onPrimaryContainer: HearthColors.terracottaDark,
      secondary: HearthColors.sage,
      onSecondary: Colors.white,
      secondaryContainer: HearthColors.sageTint,
      onSecondaryContainer: Color(0xFF334232),
      tertiary: HearthColors.antiqueGold,
      onTertiary: Colors.white,
      surface: HearthColors.linen,
      onSurface: HearthColors.espresso,
      surfaceContainerLowest: HearthColors.cardCream,
      surfaceContainerLow: HearthColors.parchment,
      surfaceContainer: HearthColors.parchment,
      surfaceContainerHigh: HearthColors.warmSand,
      onSurfaceVariant: HearthColors.walnut,
      outline: HearthColors.divider,
      outlineVariant: Color(0xFFECE3D6),
      error: HearthColors.errorRed,
      onError: Colors.white,
    );

    final textTheme = _buildTextTheme();

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: HearthColors.linen,
      textTheme: textTheme,
      dividerColor: HearthColors.divider,
      dividerTheme: const DividerThemeData(
        color: HearthColors.divider,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: HearthColors.linen,
        foregroundColor: HearthColors.espresso,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
      ),
      cardTheme: CardThemeData(
        color: HearthColors.cardCream,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HearthRadii.lg),
          side: const BorderSide(color: HearthColors.divider, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: HearthColors.cardCream,
        selectedColor: HearthColors.terracotta,
        disabledColor: HearthColors.parchment,
        checkmarkColor: Colors.white,
        side: const BorderSide(color: HearthColors.divider),
        labelStyle: WidgetStateTextStyle.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : HearthColors.walnut,
          );
        }),
        secondaryLabelStyle: GoogleFonts.dmSans(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        labelPadding: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: HearthColors.cardCream,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: GoogleFonts.dmSans(color: HearthColors.taupe, fontSize: 14),
        labelStyle: GoogleFonts.dmSans(color: HearthColors.walnut, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HearthRadii.md),
          borderSide: const BorderSide(color: HearthColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HearthRadii.md),
          borderSide: const BorderSide(color: HearthColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HearthRadii.md),
          borderSide: const BorderSide(color: HearthColors.terracotta, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HearthRadii.md),
          borderSide: const BorderSide(color: HearthColors.errorRed),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: HearthColors.terracotta,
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
          foregroundColor: HearthColors.espresso,
          side: const BorderSide(color: HearthColors.divider, width: 1.2),
          backgroundColor: HearthColors.cardCream,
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
          foregroundColor: HearthColors.terracotta,
          textStyle: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: HearthColors.terracotta,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HearthRadii.lg),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: HearthColors.cardCream,
        surfaceTintColor: Colors.transparent,
        indicatorColor: HearthColors.terracottaTint,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.dmSans(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? HearthColors.terracottaDark : HearthColors.taupe,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? HearthColors.terracotta : HearthColors.taupe,
            size: 23,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: HearthColors.cardCream,
        indicatorColor: HearthColors.terracottaTint,
        selectedIconTheme: const IconThemeData(color: HearthColors.terracotta),
        unselectedIconTheme: const IconThemeData(color: HearthColors.taupe),
        selectedLabelTextStyle: GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: HearthColors.terracottaDark,
        ),
        unselectedLabelTextStyle: GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: HearthColors.taupe,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: HearthColors.espresso,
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
        backgroundColor: HearthColors.cardCream,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HearthRadii.xl),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: HearthColors.cardCream,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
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
