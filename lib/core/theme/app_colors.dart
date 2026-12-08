import 'package:flutter/material.dart';

/// The palette, taken from the PP Travels & Cab logo.
///
/// The mark is a single gradient sweep - orange at the lower left, through red
/// and pink, into purple at the lower right - and the palette is built so that
/// sweep carries the brand while a neutral ink carries structure and text.
///
/// Two ideas are kept apart here, and keeping them apart is what makes the
/// theme usable rather than merely colourful:
///
///   * [brandGradient] and the raw [logoRed] family are *decoration*. They go
///     behind things. Nothing small or textual is drawn in them, because the
///     logo's own red is `#fa1f32`, which is 3.95:1 on white and fails WCAG AA
///     for body text.
///   * [brand] and its ramp are *interface*. [brand] is 5.2:1 on white and
///     [brandDark] is 7.1:1, so a label, an icon or a focus ring drawn in them
///     is legible at any size.
///
/// A screen that wants to look branded reaches for the gradient; a screen that
/// wants to be read reaches for the ramp. Every text/background pair below
/// meets WCAG AA (4.5:1) at body size.
class AppColors {
  const AppColors._();

  // --- The logo's own colours, for gradients only --------------------------

  /// Sampled from the mark, lower left to lower right.
  static const Color logoOrange = Color(0xFFFD6A3E);
  static const Color logoRed = Color(0xFFFA1F32);
  static const Color logoPink = Color(0xFFF33685);
  static const Color logoMagenta = Color(0xFFE63199);
  static const Color logoPurple = Color(0xFF9B3DBB);

  /// The brand sweep. The stop positions are the proportions the colours
  /// occupy in the mark itself, which is why they are not evenly spaced: red
  /// dominates the top arc and purple only appears at the very end.
  static const List<Color> brandGradientColors = [
    logoOrange,
    logoRed,
    logoPink,
    logoMagenta,
    logoPurple,
  ];

  static const List<double> brandGradientStops = [0.0, 0.28, 0.58, 0.78, 1.0];

  /// The gradient as the app draws it: top-left to bottom-right, matching the
  /// diagonal of the mark.
  static const LinearGradient brandGradient = LinearGradient(
    colors: brandGradientColors,
    stops: brandGradientStops,
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// The same sweep laid out horizontally, for bars, underlines and dividers
  /// where a diagonal would read as a mistake.
  static const LinearGradient brandGradientHorizontal = LinearGradient(
    colors: brandGradientColors,
    stops: brandGradientStops,
  );

  /// Primary CTA sweep (deep navy -> royal blue), used on prominent
  /// action buttons across the app.
  static const LinearGradient ctaGradient = LinearGradient(
    colors: [
      Color(0xFF0E3473),
      Color(0xFF0D63E5),
    ],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Selected chip / segmented pill gradient (royal blue -> deep navy).
  static const LinearGradient chipSelectedGradient = LinearGradient(
    colors: [Color(0xFF0D63E5), Color(0xFF0E3473)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Hero promo banner gradients.
  static const LinearGradient heroBannerGradientDark = LinearGradient(
    colors: [Color(0xFF132542), Color(0xFF1C3864), Color(0xFF254B84)],
    stops: [0.0, 0.55, 1.0],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroBannerGradientLight = LinearGradient(
    colors: [Color(0xFFEDF4FC), Color(0xFFD8E7FA), Color(0xFFBDD4F2)],
    stops: [0.0, 0.55, 1.0],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Safety banner gradients.
  static const LinearGradient safetyBannerGradientDark = LinearGradient(
    colors: [Color(0xFF122F20), Color(0xFF19422C)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient safetyBannerGradientLight = LinearGradient(
    colors: [Color(0xFFE8F6EC), Color(0xFFD6EEDF)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // --- Home travel-blue palette --------------------------------------------

  static const Color homeLightBackground = Color(0xFFF2F6FC);
  static const Color homeNavy = Color(0xFF0E3473);
  static const Color homeNavyDark = Color(0xFF0B2A5E);
  static const Color homeBlue = Color(0xFF0D63E5);
  static const Color homeBlueLight = Color(0xFF4D94FF);
  static const Color homeSoftBlue = Color(0xFFDDEBFD);
  static const Color homeSoftBlueDark = Color(0xFF1B2D4B);
  static const Color homeSafetyGreen = Color(0xFF137A3D);
  static const Color homeSafetyGreenDark = Color(0xFF6EE7B7);

  // --- Vibrant feature accents ---------------------------------------------

  static const Color accentPink = Color(0xFFF33685);
  static const Color accentPinkTextLight = Color(0xFFD81B60);
  static const Color accentBlue = Color(0xFF3B82F6);
  static const Color accentPurple = Color(0xFFA855F7);
  static const Color accentGreen = Color(0xFF10B981);
  static const Color accentAmber = Color(0xFFF59E0B);
  static const Color goldHighlight = Color(0xFFFFD54F);

  // --- The interface ramp ---------------------------------------------------

  /// Travel-blue interface ramp matching the home and bookings design.
  static const Color brand50 = Color(0xFFEEF4FD);
  static const Color brand100 = Color(0xFFDCEBFC);
  static const Color brand200 = Color(0xFFBBD7FA);
  static const Color brand300 = Color(0xFF8ABAF5);
  static const Color brand400 = Color(0xFF4D94FF);
  static const Color brand500 = Color(0xFF1A73E8);
  static const Color brand600 = Color(0xFF0D63E5);
  static const Color brand700 = Color(0xFF0E3473);
  static const Color brand800 = Color(0xFF0B2A5E);
  static const Color brand900 = Color(0xFF081F47);

  /// The primary brand colour for interface use (royal blue, 5.4:1 on white).
  static const Color brand = brand600;

  /// For text, headings and primary buttons that need deep contrast (11.7:1 on white).
  static const Color brandDark = brand700;

  /// The brand on a dark surface, where [brand] would be too heavy.
  static const Color brandOnDark = brand400;

  /// Tinted fills: a selected chip, a highlighted row, an info strip.
  static const Color brandSoft = brand100;
  static const Color brandSoftBorder = brand200;

  // --- Structure ------------------------------------------------------------

  /// Headers, body text and the map route line.
  static const Color ink = Color(0xFF0E254D);
  static const Color inkSoft = Color(0xFF1E365C);
  static const Color inkMuted = Color(0xFF3A4E6E);

  // --- Light scheme ---------------------------------------------------------

  static const Color lightBackground = Color(0xFFF2F6FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFF5F8FD);
  static const Color lightBorder = Color(0xFFDCE5F2);
  static const Color lightTextPrimary = Color(0xFF0E254D);
  static const Color lightTextSecondary = Color(0xFF536480);
  static const Color lightTextTertiary = Color(0xFF7D8DA6);

  // --- Dark scheme ----------------------------------------------------------

  static const Color darkBackground = Color(0xFF0A101D);
  static const Color darkSurface = Color(0xFF121B2E);
  static const Color darkSurfaceAlt = Color(0xFF1A2640);
  static const Color darkBorder = Color(0xFF28395C);
  static const Color darkTextPrimary = Color(0xFFF1F5FC);
  static const Color darkTextSecondary = Color(0xFF9EB0CC);
  static const Color darkTextTertiary = Color(0xFF6B7E9E);

  // --- Semantic -------------------------------------------------------------

  /// Status colours stay outside the brand ramp on purpose. "Paid" in green
  /// and "cancelled" in red have to mean those things at a glance.
  static const Color success = Color(0xFF1B9E5A);
  static const Color successSoft = Color(0xFFE3F6EC);
  static const Color warning = Color(0xFFCF8100);
  static const Color warningSoft = Color(0xFFFDF2DC);

  /// Destructive actions.
  static const Color danger = Color(0xFFC62828);
  static const Color dangerSoft = Color(0xFFFBE9E9);
  static const Color info = Color(0xFF0D63E5);
  static const Color infoSoft = Color(0xFFE5EFFD);

  /// Route polyline on the map, and the two end pins.
  static const Color route = brand600;
  static const Color pickupPin = Color(0xFF1B9E5A);
  static const Color destinationPin = danger;
}
