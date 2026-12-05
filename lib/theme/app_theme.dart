import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Candy pastel / desaturated-glass tint family for Bento tiles across Light & Dark modes.
enum CandyTone { lavender, peach, sky, pink, mint, lime }

/// Centralized color palette for Bunkkerrs ("Candy Bento + Glass").
abstract final class AppColors {
  // Primary light theme surfaces & brand accents.
  static const Color background = Color(0xFFFAF8FF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFF1EDFF);
  static const Color surfaceMuted = Color(0xFFF3F1FC);
  static const Color chatCanvas = Color(0xFFF4F1FF);

  // Primary near-black Ink CTA tokens for light mode.
  static const Color ink = Color(0xFF14112B);
  static const Color onInk = Color(0xFFFFFFFF);

  static const Color accentPurple = Color(0xFF6842F5);
  static const Color accentVioletLight = Color(0xFF8463FF);
  static const Color accentIndigo = Color(0xFF4F46E5);
  static const Color accentTeal = Color(0xFF0EA5A4);
  static const Color accentPink = Color(0xFFEC4899);
  static const Color accentPeach = Color(0xFFF59E0B);
  static const Color accentMint = Color(0xFF10B981);
  static const Color accentSky = Color(0xFF0284C7);

  static const Color textPrimary = Color(0xFF14112B);
  static const Color textSecondary = Color(0xFF5D577A);
  static const Color onAccent = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE7E2F7);

  static const Color success = Color(0xFF15803D);
  static const Color successSurface = Color(0xFFEAFBF0);
  static const Color peachSurface = Color(0xFFFEF3C7);
  static const Color mintSurface = Color(0xFFE3FAEE);
  static const Color error = Color(0xFFE5484D);
  static const Color errorSurface = Color(0xFFFFF1F1);

  // Candy pastel fills (Light Mode).
  static const Color candyLavender = Color(0xFFEEE9FF);
  static const Color candyPeach = Color(0xFFFFEDE0);
  static const Color candySky = Color(0xFFE5F4FF);
  static const Color candyPink = Color(0xFFFCE9F3);
  static const Color candyMint = Color(0xFFE2FAEE);
  static const Color candyLime = Color(0xFFF2FFD1);

  // Candy deep desaturated fills (Dark Mode).
  static const Color candyDarkLavender = Color(0xFF211B3F);
  static const Color candyDarkPeach = Color(0xFF2A1E1B);
  static const Color candyDarkSky = Color(0xFF152538);
  static const Color candyDarkPink = Color(0xFF2C1928);
  static const Color candyDarkMint = Color(0xFF132A23);
  static const Color candyDarkLime = Color(0xFF222A14);

  // Aurora ambient washes (Light Mode).
  static const Color auroraPeach = Color(0xFFFFD8BA);
  static const Color auroraLavender = Color(0xFFDED2FF);
  static const Color auroraSky = Color(0xFFC8EAFF);

  // Twilight / Obsidian dark theme palette with neon lime & royal violet highlights.
  static const Color accentLime = Color(0xFFD4FF33);
  static const Color accentLimeDarkText = Color(0xFF12101F);
  static const Color darkBackground = Color(0xFF0A0914);
  static const Color darkSurface = Color(0xFF161326);
  static const Color darkSurfaceElevated = Color(0xFF231E3C);
  static const Color darkSurfaceMuted = Color(0xFF1D1A30);
  static const Color darkChatCanvas = Color(0xFF0F0D1D);
  static const Color darkTextPrimary = Color(0xFFF8F7FF);
  static const Color darkTextSecondary = Color(0xFFB4AED3);
  static const Color darkBorder = Color(0xFF2E2750);

  /// Primary royal-violet gradient used for hero cards and accents.
  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFF5B3CE8), Color(0xFF7C5CFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Soft pastel lavender gradient for secondary teaser cards.
  static const LinearGradient pastelBannerGradient = LinearGradient(
    colors: [candyLavender, Color(0xFFE8E0FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Twilight backdrop gradient for the Splash screen.
  static const LinearGradient splashGradient = LinearGradient(
    colors: [darkBackground, darkSurface, Color(0xFF4528A8)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Harmonized purple-spectrum gradient pairs for Today's Plan options.
  static const List<Color> planBunkGradient = [
    Color(0xFF5B3CE8),
    Color(0xFF7C5CFF),
  ];
  static const List<Color> planStudyGradient = [
    Color(0xFF4F46E5),
    Color(0xFF6842F5),
  ];
  static const List<Color> planCanteenGradient = [
    Color(0xFF7C3AED),
    Color(0xFFF59E0B),
  ];
  static const List<Color> planChillGradient = [
    Color(0xFF6842F5),
    Color(0xFF8463FF),
  ];
  static const List<Color> planLibraryGradient = [
    Color(0xFF0EA5A4),
    Color(0xFF4F46E5),
  ];

  /// Harmonized tonal pairs for each EventCategory.
  static const List<Color> eventHackathonGradient = [
    Color(0xFF4338CA),
    Color(0xFF6842F5),
  ];
  static const List<Color> eventFestGradient = [
    Color(0xFF6842F5),
    Color(0xFFEC4899),
  ];
  static const List<Color> eventWorkshopGradient = [
    Color(0xFF5B3CE8),
    Color(0xFF8463FF),
  ];
  static const List<Color> eventClubGradient = [
    Color(0xFF7E22CE),
    Color(0xFFA855F7),
  ];
  static const List<Color> eventSportsGradient = [
    Color(0xFF0D9488),
    Color(0xFF0EA5A4),
  ];
  static const List<Color> eventOtherGradient = [
    Color(0xFF6842F5),
    Color(0xFF4F46E5),
  ];
}

/// Smooth fade + subtle upward slide page transition for pushed screens.
class _FadeSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const _FadeSlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Global Candy Bento + Glass light and obsidian dark themes with unified typography.
abstract final class AppTheme {
  static const double radiusMedium = 20.0;
  static const double radiusLarge = 24.0;
  static const double radiusXLarge = 28.0;
  static const double radiusBento = 30.0;
  static const double radiusPill = 999.0;

  /// Extra bottom clearance for scrollable content above the floating bottom pill dock.
  static const double bottomNavClearance = 112.0;

  /// Soft low-opacity purple-tinted shadow for light candy bento cards.
  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: AppColors.ink.withValues(alpha: 0.045),
      blurRadius: 20,
      spreadRadius: 0,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: AppColors.accentPurple.withValues(alpha: 0.05),
      blurRadius: 12,
      spreadRadius: -2,
      offset: const Offset(0, 2),
    ),
  ];

  /// Soft elevated shadow for the floating pill dock.
  static List<BoxShadow> get topNavShadow => [
    BoxShadow(
      color: AppColors.ink.withValues(alpha: 0.14),
      blurRadius: 28,
      spreadRadius: 0,
      offset: const Offset(0, 10),
    ),
    BoxShadow(
      color: AppColors.accentPurple.withValues(alpha: 0.10),
      blurRadius: 16,
      spreadRadius: -4,
      offset: const Offset(0, 4),
    ),
  ];

  /// Gradient + soft-glow decoration for primary CTA buttons.
  static BoxDecoration get glowingButtonDecoration => BoxDecoration(
    gradient: AppColors.accentGradient,
    borderRadius: BorderRadius.circular(radiusLarge),
    boxShadow: [
      BoxShadow(
        color: AppColors.accentPurple.withValues(alpha: 0.28),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ],
  );

  static TextTheme _buildTextTheme(
    TextTheme base,
    Color primary,
    Color secondary,
  ) {
    final jakarta = GoogleFonts.plusJakartaSansTextTheme(
      base,
    ).apply(bodyColor: primary, displayColor: primary);

    return jakarta.copyWith(
      displayLarge: GoogleFonts.spaceGrotesk(
        fontSize: 38,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.2,
        height: 1.08,
        color: primary,
      ),
      displayMedium: GoogleFonts.spaceGrotesk(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        height: 1.12,
        color: primary,
      ),
      headlineLarge: GoogleFonts.spaceGrotesk(
        fontSize: 27,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.65,
        height: 1.15,
        color: primary,
      ),
      headlineMedium: GoogleFonts.spaceGrotesk(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.45,
        height: 1.2,
        color: primary,
      ),
      titleLarge: GoogleFonts.spaceGrotesk(
        fontSize: 18.5,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
        height: 1.24,
        color: primary,
      ),
      titleMedium: GoogleFonts.spaceGrotesk(
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.15,
        height: 1.28,
        color: primary,
      ),
      titleSmall: GoogleFonts.spaceGrotesk(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        height: 1.28,
        color: primary,
      ),
      bodyLarge: GoogleFonts.plusJakartaSans(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: primary,
      ),
      bodyMedium: GoogleFonts.plusJakartaSans(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: secondary,
      ),
      bodySmall: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.35,
        color: secondary,
      ),
      labelLarge: GoogleFonts.spaceGrotesk(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
        color: primary,
      ),
      labelMedium: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      labelSmall: GoogleFonts.plusJakartaSans(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: secondary,
      ),
    );
  }

  /// Candy Bento light theme with unified Space Grotesk + Plus Jakarta Sans typography.
  static ThemeData get lightTheme {
    final baseLight = ThemeData.light(useMaterial3: true);
    final textTheme = _buildTextTheme(
      baseLight.textTheme,
      AppColors.textPrimary,
      AppColors.textSecondary,
    );

    return baseLight.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.accentPurple,
        secondary: AppColors.accentVioletLight,
        tertiary: AppColors.accentPeach,
        surface: AppColors.surface,
        error: AppColors.error,
        onPrimary: AppColors.onAccent,
        onSecondary: AppColors.onAccent,
        onSurface: AppColors.textPrimary,
        outline: AppColors.border,
      ),
      textTheme: textTheme,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.macOS: _FadeSlidePageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusBento),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusBento),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusBento),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.onInk,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.ink,
        labelStyle: textTheme.bodyMedium!,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusPill),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.ink,
          foregroundColor: AppColors.onInk,
          shadowColor: AppColors.ink.withValues(alpha: 0.18),
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusPill),
          ),
          textStyle: GoogleFonts.spaceGrotesk(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusPill),
          ),
          textStyle: GoogleFonts.spaceGrotesk(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accentPurple,
          minimumSize: const Size(48, 48),
          textStyle: GoogleFonts.spaceGrotesk(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceMuted,
        hintStyle: GoogleFonts.plusJakartaSans(
          color: AppColors.textSecondary,
          fontSize: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          borderSide: const BorderSide(color: AppColors.ink, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          borderSide: const BorderSide(color: AppColors.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
    );
  }

  /// Obsidian-glass dark theme with desaturated candy tints and neon lime accents.
  static ThemeData get darkTheme {
    final baseDark = ThemeData.dark(useMaterial3: true);
    final textTheme = _buildTextTheme(
      baseDark.textTheme,
      AppColors.darkTextPrimary,
      AppColors.darkTextSecondary,
    );

    return baseDark.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accentVioletLight,
        secondary: AppColors.accentLime,
        tertiary: AppColors.accentPeach,
        surface: AppColors.darkSurface,
        surfaceContainerHighest: AppColors.darkSurfaceElevated,
        error: AppColors.error,
        onPrimary: AppColors.onAccent,
        onSecondary: AppColors.accentLimeDarkText,
        onSurface: AppColors.darkTextPrimary,
        outline: AppColors.darkBorder,
      ),
      textTheme: textTheme,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.macOS: _FadeSlidePageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.darkTextPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusBento),
          side: const BorderSide(color: AppColors.darkBorder, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkSurfaceElevated,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusBento),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusBento),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.darkSurfaceElevated,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.darkTextPrimary,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.darkSurfaceElevated,
        selectedColor: AppColors.accentLime,
        labelStyle: textTheme.bodyMedium!,
        side: const BorderSide(color: AppColors.darkBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusPill),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkBorder,
        thickness: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accentPurple,
          foregroundColor: AppColors.onAccent,
          shadowColor: AppColors.accentPurple.withValues(alpha: 0.35),
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusPill),
          ),
          textStyle: GoogleFonts.spaceGrotesk(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkTextPrimary,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: AppColors.darkBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusPill),
          ),
          textStyle: GoogleFonts.spaceGrotesk(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accentLime,
          minimumSize: const Size(48, 48),
          textStyle: GoogleFonts.spaceGrotesk(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurfaceMuted,
        hintStyle: GoogleFonts.plusJakartaSans(
          color: AppColors.darkTextSecondary,
          fontSize: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          borderSide: const BorderSide(color: AppColors.accentLime, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          borderSide: const BorderSide(color: AppColors.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
    );
  }
}

/// Brightness-adaptive Candy Bento + Glass design tokens for screens & widgets.
extension AppThemeContext on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get bgColor => isDark ? AppColors.darkBackground : AppColors.background;
  Color get surfaceColor => isDark ? AppColors.darkSurface : AppColors.surface;
  Color get elevatedSurface =>
      isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceElevated;
  Color get mutedSurface =>
      isDark ? AppColors.darkSurfaceMuted : AppColors.surfaceMuted;
  Color get chatCanvasColor =>
      isDark ? AppColors.darkChatCanvas : AppColors.chatCanvas;
  Color get primaryText =>
      isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
  Color get secondaryText =>
      isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
  Color get borderColor =>
      isDark ? Colors.white.withValues(alpha: 0.14) : AppColors.border;
  Color get accentColor =>
      isDark ? AppColors.accentLime : AppColors.accentPurple;
  Color get badgeTextOnAccent =>
      isDark ? AppColors.accentLimeDarkText : AppColors.onAccent;

  /// Primary Ink CTA colors: near-black pill in light mode, neon lime pill in dark mode.
  Color get inkBg => isDark ? AppColors.accentLime : AppColors.ink;
  Color get onInkFg => isDark ? AppColors.accentLimeDarkText : AppColors.onInk;

  /// Glass card surfaces & borders (with contrast-safe WCAG AA translucency).
  Color get glassSurface => isDark
      ? AppColors.darkSurface.withValues(alpha: 0.82)
      : AppColors.surface.withValues(alpha: 0.88);
  Color get glassBorder => isDark
      ? Colors.white.withValues(alpha: 0.14)
      : AppColors.ink.withValues(alpha: 0.06);

  /// Subtle protective scrim beneath text rendered over vibrant gradients.
  Color get subtleScrim => Colors.black.withValues(alpha: isDark ? 0.28 : 0.16);

  /// Floating pill dock colors.
  Color get navDockBg =>
      isDark ? AppColors.darkSurface.withValues(alpha: 0.84) : AppColors.ink;
  Color get navDockBorder => isDark
      ? Colors.white.withValues(alpha: 0.16)
      : Colors.white.withValues(alpha: 0.12);
  Color get navSelectedOrb => isDark ? AppColors.accentLime : AppColors.surface;
  Color get navSelectedIcon =>
      isDark ? AppColors.accentLimeDarkText : AppColors.ink;
  Color get navUnselectedIcon => Colors.white.withValues(alpha: 0.72);
  Color get navSelectedLabel => isDark ? AppColors.accentLime : AppColors.onInk;

  Color get chipTintBg =>
      isDark ? AppColors.darkSurfaceElevated : AppColors.candyLavender;
  Color get chipTintFg =>
      isDark ? AppColors.accentLime : AppColors.accentPurple;
  Color get successTintBg =>
      isDark ? AppColors.success.withValues(alpha: 0.18) : AppColors.candyMint;
  Color get peachTintBg => isDark
      ? AppColors.accentPeach.withValues(alpha: 0.20)
      : AppColors.candyPeach;
  Color get errorTintBg =>
      AppColors.error.withValues(alpha: isDark ? 0.18 : 0.12);

  /// Soft candy background tint for a [CandyTone].
  Color candyFill(CandyTone tone) => switch (tone) {
    CandyTone.lavender =>
      isDark ? AppColors.candyDarkLavender : AppColors.candyLavender,
    CandyTone.peach => isDark ? AppColors.candyDarkPeach : AppColors.candyPeach,
    CandyTone.sky => isDark ? AppColors.candyDarkSky : AppColors.candySky,
    CandyTone.pink => isDark ? AppColors.candyDarkPink : AppColors.candyPink,
    CandyTone.mint => isDark ? AppColors.candyDarkMint : AppColors.candyMint,
    CandyTone.lime => isDark ? AppColors.candyDarkLime : AppColors.candyLime,
  };

  /// Accent ink tint for a [CandyTone] (icons, chips, badges, 3D blobs).
  Color candyAccent(CandyTone tone) => switch (tone) {
    CandyTone.lavender =>
      isDark ? const Color(0xFFB39DFF) : const Color(0xFF5B3CE8),
    CandyTone.peach =>
      isDark ? const Color(0xFFFFB76B) : const Color(0xFFC2410C),
    CandyTone.sky => isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1),
    CandyTone.pink =>
      isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D),
    CandyTone.mint =>
      isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D),
    CandyTone.lime => isDark ? AppColors.accentLime : const Color(0xFF4D7C0F),
  };

  /// Crisp 1px border tuned to [CandyTone] in both themes.
  Color candyBorder(CandyTone tone) => isDark
      ? candyAccent(tone).withValues(alpha: 0.24)
      : candyAccent(tone).withValues(alpha: 0.14);

  /// Soft tinted shadow in Light Mode, deeper ambient elevation in Dark Mode.
  List<BoxShadow> softTintedShadow([Color? tint]) => isDark
      ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.42),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ]
      : [
          BoxShadow(
            color: (tint ?? AppColors.accentPurple).withValues(alpha: 0.12),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ];

  List<BoxShadow> get adaptiveShadow => isDark
      ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.42),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ]
      : AppTheme.softShadow;
}
