import 'package:flutter/material.dart';

/// The app's typography, in one place.
///
/// Every piece of text in the app resolves to one of the twelve styles below,
/// through `Theme.of(context).textTheme`. Nothing should set a `fontFamily` or
/// a raw `fontSize` at a call site: a screen picks the style whose *job*
/// matches what it is writing - a heading, a label, a line of body copy - and
/// the ramp decides how that looks. That is what keeps thirty-odd screens
/// written at different times reading as one app, and it is what makes a
/// change like "make everything a little smaller" a single edit here rather
/// than an archaeology expedition through the features.
class AppTypography {
  const AppTypography._();

  /// Inter, bundled under the SIL Open Font Licence (see
  /// `assets/fonts/OFL-Inter.txt`) and declared in `pubspec.yaml`.
  ///
  /// It is a variable font with a continuous weight axis from 100 to 900,
  /// which is why [AppFontWeight] can offer a true Medium and a true SemiBold.
  /// A static family would have to fake one of them by smearing the outlines,
  /// and faked weights are exactly what makes an interface look cheap at small
  /// sizes.
  static const String fontFamily = 'Inter';

  /// Line heights, as multiples of the font size.
  ///
  /// Headings are set tight because they are short and their size already
  /// carries them; body copy is set loose because addresses and fare
  /// breakdowns are read line by line rather than skimmed.
  static const double _headingHeight = 1.22;
  static const double _titleHeight = 1.30;
  static const double _bodyHeight = 1.45;
  static const double _labelHeight = 1.25;

  /// The ramp.
  ///
  /// Sizes sit about 12% below Material's defaults, which is what gives the
  /// app its compact feel: more of a booking fits on a handset. The floor is
  /// 11pt and it is deliberate - below that, secondary text on a phone held at
  /// arm's length stops being comfortably readable, and `labelSmall` is
  /// already the smallest thing the app asks anyone to read.
  ///
  /// Tracking follows the size: negative on headings, where Inter's default
  /// spacing looks loose once the letters are large, and slightly positive on
  /// the smallest labels, where tight spacing turns into mush.
  static TextTheme textTheme({
    required Color primary,
    required Color secondary,
    required Color tertiary,
  }) {
    return TextTheme(
      // --- Display and headings: the largest thing on a screen -------------
      displaySmall: TextStyle(
        fontSize: 30,
        fontWeight: AppFontWeight.bold,
        color: primary,
        letterSpacing: -0.8,
        height: _headingHeight,
      ),
      headlineMedium: TextStyle(
        fontSize: 25,
        fontWeight: AppFontWeight.bold,
        color: primary,
        letterSpacing: -0.6,
        height: _headingHeight,
      ),
      headlineSmall: TextStyle(
        fontSize: 21,
        fontWeight: AppFontWeight.bold,
        color: primary,
        letterSpacing: -0.4,
        height: _headingHeight,
      ),

      // --- Titles: section headers, card headings, app bar -----------------
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: AppFontWeight.bold,
        color: primary,
        letterSpacing: -0.2,
        height: _titleHeight,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: AppFontWeight.semiBold,
        color: primary,
        letterSpacing: -0.1,
        height: _titleHeight,
      ),
      titleSmall: TextStyle(
        fontSize: 13.5,
        fontWeight: AppFontWeight.semiBold,
        color: primary,
        height: _titleHeight,
      ),

      // --- Body: descriptions, addresses, anything read as prose -----------
      bodyLarge: TextStyle(
        fontSize: 14.5,
        fontWeight: AppFontWeight.regular,
        color: primary,
        height: _bodyHeight,
      ),
      bodyMedium: TextStyle(
        fontSize: 13,
        fontWeight: AppFontWeight.regular,
        color: primary,
        height: _bodyHeight,
      ),
      bodySmall: TextStyle(
        fontSize: 11.5,
        fontWeight: AppFontWeight.regular,
        color: secondary,
        height: 1.4,
      ),

      // --- Labels: buttons, chips, field labels, captions ------------------
      // `labelLarge` is what every button in the app is lettered in, so it is
      // SemiBold rather than Bold: a button is already a filled shape, and
      // Bold on top of that reads as shouting.
      labelLarge: TextStyle(
        fontSize: 13.5,
        fontWeight: AppFontWeight.semiBold,
        color: primary,
        letterSpacing: 0.1,
        height: _labelHeight,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: AppFontWeight.medium,
        color: secondary,
        letterSpacing: 0.1,
        height: _labelHeight,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: AppFontWeight.medium,
        color: tertiary,
        letterSpacing: 0.2,
        height: _labelHeight,
      ),
    ).apply(fontFamily: fontFamily);
  }
}

/// The four weights the app uses.
///
/// Named rather than numbered, so a style says what it means. Anything outside
/// these four is a mistake: a ramp with six weights in it stops reading as a
/// system and starts reading as a series of individual decisions.
class AppFontWeight {
  const AppFontWeight._();

  /// Body copy, descriptions, addresses.
  static const FontWeight regular = FontWeight.w400;

  /// Secondary labels and captions - present, but not competing.
  static const FontWeight medium = FontWeight.w500;

  /// Buttons, field labels, card titles.
  static const FontWeight semiBold = FontWeight.w600;

  /// Headings, and the few numbers that have to be seen first - a fare, a
  /// booking reference.
  static const FontWeight bold = FontWeight.w700;
}
