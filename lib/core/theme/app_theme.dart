import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Semantic theme tokens that vary between Dark and Light mode beyond what
/// Material's [ColorScheme] models (gradients, nav pill highlights, accent
/// tints).
@immutable
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.accentPink,
    required this.homeNavy,
    required this.homeBlue,
    required this.homeSoftBlue,
    required this.homeBackground,
    required this.homeSafetyAccent,
    required this.navBarBackground,
    required this.navActivePill,
    required this.navActiveBorder,
    required this.heroBannerGradient,
    required this.safetyBannerGradient,
    required this.cardElevationShadow,
    required this.logoBadgeBackground,
  });

  final Color accentPink;
  final Color homeNavy;
  final Color homeBlue;
  final Color homeSoftBlue;
  final Color homeBackground;
  final Color homeSafetyAccent;
  final Color navBarBackground;
  final Color navActivePill;
  final Color navActiveBorder;
  final LinearGradient heroBannerGradient;
  final LinearGradient safetyBannerGradient;
  final Color cardElevationShadow;
  final Color logoBadgeBackground;

  static const AppThemeColors light = AppThemeColors(
    accentPink: AppColors.accentPinkTextLight,
    homeNavy: AppColors.homeNavy,
    homeBlue: AppColors.homeBlue,
    homeSoftBlue: AppColors.homeSoftBlue,
    homeBackground: AppColors.homeLightBackground,
    homeSafetyAccent: AppColors.homeSafetyGreen,
    navBarBackground: Color(0xFFFFFFFF),
    navActivePill: Color(0xFFEAF2FE),
    navActiveBorder: Color(0xFFC5DCFC),
    heroBannerGradient: AppColors.heroBannerGradientLight,
    safetyBannerGradient: AppColors.safetyBannerGradientLight,
    cardElevationShadow: Color(0x140E2755),
    logoBadgeBackground: Color(0xFFFFFFFF),
  );

  static const AppThemeColors dark = AppThemeColors(
    accentPink: Color(0xFFFF4D8D),
    homeNavy: Color(0xFFE2ECFF),
    homeBlue: AppColors.homeBlueLight,
    homeSoftBlue: AppColors.homeSoftBlueDark,
    homeBackground: AppColors.darkBackground,
    homeSafetyAccent: AppColors.homeSafetyGreenDark,
    navBarBackground: AppColors.darkSurface,
    navActivePill: Color(0xFF182946),
    navActiveBorder: Color(0xFF2B4B7E),
    heroBannerGradient: AppColors.heroBannerGradientDark,
    safetyBannerGradient: AppColors.safetyBannerGradientDark,
    cardElevationShadow: Color(0x40000000),
    logoBadgeBackground: Color(0xFFFFFFFF),
  );

  @override
  AppThemeColors copyWith({
    Color? accentPink,
    Color? homeNavy,
    Color? homeBlue,
    Color? homeSoftBlue,
    Color? homeBackground,
    Color? homeSafetyAccent,
    Color? navBarBackground,
    Color? navActivePill,
    Color? navActiveBorder,
    LinearGradient? heroBannerGradient,
    LinearGradient? safetyBannerGradient,
    Color? cardElevationShadow,
    Color? logoBadgeBackground,
  }) {
    return AppThemeColors(
      accentPink: accentPink ?? this.accentPink,
      homeNavy: homeNavy ?? this.homeNavy,
      homeBlue: homeBlue ?? this.homeBlue,
      homeSoftBlue: homeSoftBlue ?? this.homeSoftBlue,
      homeBackground: homeBackground ?? this.homeBackground,
      homeSafetyAccent: homeSafetyAccent ?? this.homeSafetyAccent,
      navBarBackground: navBarBackground ?? this.navBarBackground,
      navActivePill: navActivePill ?? this.navActivePill,
      navActiveBorder: navActiveBorder ?? this.navActiveBorder,
      heroBannerGradient: heroBannerGradient ?? this.heroBannerGradient,
      safetyBannerGradient: safetyBannerGradient ?? this.safetyBannerGradient,
      cardElevationShadow: cardElevationShadow ?? this.cardElevationShadow,
      logoBadgeBackground: logoBadgeBackground ?? this.logoBadgeBackground,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      accentPink: Color.lerp(accentPink, other.accentPink, t)!,
      homeNavy: Color.lerp(homeNavy, other.homeNavy, t)!,
      homeBlue: Color.lerp(homeBlue, other.homeBlue, t)!,
      homeSoftBlue: Color.lerp(homeSoftBlue, other.homeSoftBlue, t)!,
      homeBackground: Color.lerp(homeBackground, other.homeBackground, t)!,
      homeSafetyAccent: Color.lerp(
        homeSafetyAccent,
        other.homeSafetyAccent,
        t,
      )!,
      navBarBackground: Color.lerp(
        navBarBackground,
        other.navBarBackground,
        t,
      )!,
      navActivePill: Color.lerp(navActivePill, other.navActivePill, t)!,
      navActiveBorder: Color.lerp(navActiveBorder, other.navActiveBorder, t)!,
      heroBannerGradient: t < 0.5
          ? heroBannerGradient
          : other.heroBannerGradient,
      safetyBannerGradient: t < 0.5
          ? safetyBannerGradient
          : other.safetyBannerGradient,
      cardElevationShadow: Color.lerp(
        cardElevationShadow,
        other.cardElevationShadow,
        t,
      )!,
      logoBadgeBackground: Color.lerp(
        logoBadgeBackground,
        other.logoBadgeBackground,
        t,
      )!,
    );
  }
}

extension AppThemeExtension on BuildContext {
  AppThemeColors get appColors =>
      Theme.of(this).extension<AppThemeColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppThemeColors.dark
          : AppThemeColors.light);
}

/// Light and dark themes, built from the PP Track palette.
///
/// Everything visual is configured here rather than per-widget, so a screen can
/// be written with plain `ElevatedButton`s and `TextField`s and still look
/// right. Only genuinely reusable compositions live in `shared/widgets`.
///
/// How the brand is applied
/// -----------------------
/// The logo is a gradient, and a gradient cannot be a `ColorScheme` entry -
/// Material's scheme is made of flat colours. So the brand reaches the UI two
/// ways, and the division is deliberate:
///
///   * Flat [AppColors.brand] is the scheme's `primary`. Every selection
///     state, focus ring, switch, tab indicator, progress bar and link picks
///     it up from here without a single screen asking for it. All of those
///     need contrast, and `brand` is the step of the ramp that has it.
///   * The gradient appears only where a surface is large enough to carry it:
///     the primary button, the app bar on branded screens, the logo badge. It
///     is drawn by the widget, not configured here, because `ThemeData` has
///     nowhere to put one.
///
/// The practical consequence is that a screen gets the brand for free and can
/// never accidentally set brand-coloured body text, which would fail contrast.
class AppTheme {
  const AppTheme._();

  static ThemeData get light => _build(
    brightness: Brightness.light,
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    surfaceAlt: AppColors.lightSurfaceAlt,
    border: AppColors.lightBorder,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textTertiary: AppColors.lightTextTertiary,
  );

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    surfaceAlt: AppColors.darkSurfaceAlt,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textTertiary: AppColors.darkTextTertiary,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color surfaceAlt,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
    required Color textTertiary,
  }) {
    final isDark = brightness == Brightness.dark;

    /// On a dark surface the 600 step is too heavy to read against, so the
    /// ramp is stepped back to 300, which clears AA the other way round.
    final brandPrimary = isDark ? AppColors.brandOnDark : AppColors.brand;
    final onBrandPrimary = isDark ? AppColors.ink : Colors.white;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: brandPrimary,
      onPrimary: onBrandPrimary,
      primaryContainer: isDark ? AppColors.brand800 : AppColors.brand700,
      onPrimaryContainer: Colors.white,
      secondary: isDark ? AppColors.homeBlueLight : AppColors.brand700,
      onSecondary: Colors.white,
      secondaryContainer: isDark ? AppColors.brand900 : AppColors.brandSoft,
      onSecondaryContainer: isDark ? AppColors.brand100 : AppColors.brand800,
      tertiary: isDark ? AppColors.homeBlueLight : AppColors.brand500,
      onTertiary: Colors.white,
      surface: surface,
      onSurface: textPrimary,
      surfaceContainerHighest: surfaceAlt,
      onSurfaceVariant: textSecondary,
      error: AppColors.danger,
      onError: Colors.white,
      errorContainer: isDark ? const Color(0xFF3A1D1D) : AppColors.dangerSoft,
      onErrorContainer: isDark ? const Color(0xFFFFB4AB) : AppColors.danger,
      outline: border,
      outlineVariant: border,
      shadow: Colors.black,
      scrim: Colors.black54,
      inverseSurface: textPrimary,
      onInverseSurface: surface,
    );

    final textTheme = AppTypography.textTheme(
      primary: textPrimary,
      secondary: textSecondary,
      tertiary: textTertiary,
    );
    final actionShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      fontFamily: AppTypography.fontFamily,
      textTheme: textTheme,
      extensions: [isDark ? AppThemeColors.dark : AppThemeColors.light],
      // Material's default is a visible ripple on every tap; a subtler splash
      // suits a utility app where people tap the same button repeatedly.
      splashFactory: InkSparkle.splashFactory,

      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: isDark ? textPrimary : AppColors.homeNavy,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: border)),
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: isDark ? textPrimary : AppColors.homeNavy,
          fontWeight: FontWeight.w800,
        ),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brandPrimary,
          foregroundColor: onBrandPrimary,
          disabledBackgroundColor: isDark
              ? AppColors.darkSurfaceAlt
              : AppColors.lightBorder,
          disabledForegroundColor: textTertiary,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          textStyle: textTheme.labelLarge,
          shape: actionShape,
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, AppSpacing.minTapTarget),
          shape: actionShape,
          textStyle: textTheme.labelLarge,
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? textPrimary : AppColors.homeNavy,
          backgroundColor: isDark ? Colors.transparent : surface,
          minimumSize: const Size(64, AppSpacing.minTapTarget),
          side: BorderSide(color: border),
          textStyle: textTheme.labelLarge,
          shape: actionShape,
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brandPrimary,
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          minimumSize: const Size(0, AppSpacing.minTapTarget),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: textTertiary),
        labelStyle: textTheme.bodyMedium?.copyWith(color: textSecondary),
        floatingLabelStyle: textTheme.bodySmall?.copyWith(
          color: brandPrimary,
          fontWeight: FontWeight.w600,
        ),
        // Errors wrap to two lines rather than being clipped, because a
        // server-side field error can be a full sentence.
        errorMaxLines: 2,
        errorStyle: textTheme.bodySmall?.copyWith(color: AppColors.danger),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: brandPrimary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.6),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: border.withValues(alpha: 0.5)),
        ),
      ),

      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: border),
        ),
      ),

      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
        showDragHandle: true,
        dragHandleColor: textTertiary,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
        iconColor: brandPrimary,
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: textSecondary),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: surfaceAlt,
        selectedColor: isDark ? AppColors.brand900 : AppColors.brandSoft,
        checkmarkColor: brandPrimary,
        side: BorderSide(color: border),
        labelStyle: textTheme.labelMedium?.copyWith(color: textPrimary),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? AppColors.darkSurfaceAlt : AppColors.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        // The snackbar sits on ink, where the 600 step is unreadable; its
        // action takes the light end of the ramp for the same reason the dark
        // scheme does.
        actionTextColor: AppColors.brand300,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
      ),

      tabBarTheme: TabBarThemeData(
        labelColor: brandPrimary,
        unselectedLabelColor: textSecondary,
        labelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: textTheme.labelLarge,
        indicatorColor: brandPrimary,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: border,
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: brandPrimary,
        unselectedItemColor: textTertiary,
        selectedLabelStyle: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: textTheme.labelSmall,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? Colors.white : surface,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? brandPrimary : surfaceAlt,
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        height: 68,
        elevation: 0,
        indicatorColor: colorScheme.secondaryContainer,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        surfaceTintColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? brandPrimary
                : textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelSmall?.copyWith(
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? brandPrimary
                : textSecondary,
          ),
        ),
      ),

      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? brandPrimary : border,
        ),
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? brandPrimary
              : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(onBrandPrimary),
        side: BorderSide(color: border, width: 1.4),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: brandPrimary,
        foregroundColor: onBrandPrimary,
      ),

      listTileTheme: ListTileThemeData(
        iconColor: textSecondary,
        selectedColor: brandPrimary,
        selectedTileColor: isDark ? AppColors.brand900 : AppColors.brandSoft,
        titleTextStyle: textTheme.bodyLarge,
        subtitleTextStyle: textTheme.bodySmall?.copyWith(color: textSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        minVerticalPadding: AppSpacing.md,
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: brandPrimary,
        linearTrackColor: surfaceAlt,
        circularTrackColor: Colors.transparent,
      ),
    );
  }
}
