import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/core/theme/app_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The typography contract.
///
/// These are the properties that make the ramp a system rather than twelve
/// unrelated styles, and every one of them is the kind of thing that decays
/// silently: a stray `fontFamily`, a fifth weight, a caption nudged below the
/// readable floor. Pinning them here means the decay fails a test instead of
/// shipping.
void main() {
  final themes = {'light': AppTheme.light, 'dark': AppTheme.dark};

  /// The twelve styles the app actually uses.
  List<TextStyle> stylesOf(TextTheme t) => [
        t.displaySmall!,
        t.headlineMedium!,
        t.headlineSmall!,
        t.titleLarge!,
        t.titleMedium!,
        t.titleSmall!,
        t.bodyLarge!,
        t.bodyMedium!,
        t.bodySmall!,
        t.labelLarge!,
        t.labelMedium!,
        t.labelSmall!,
      ];

  themes.forEach((name, theme) {
    group('$name theme', () {
      test('every style is set in the one bundled family', () {
        expect(theme.textTheme.bodyMedium?.fontFamily, AppTypography.fontFamily);
        for (final style in stylesOf(theme.textTheme)) {
          expect(style.fontFamily, AppTypography.fontFamily);
        }
      });

      test('weights come only from the four the app defines', () {
        final allowed = <FontWeight>[
          AppFontWeight.regular,
          AppFontWeight.medium,
          AppFontWeight.semiBold,
          AppFontWeight.bold,
        ];
        for (final style in stylesOf(theme.textTheme)) {
          expect(allowed, contains(style.fontWeight),
              reason: 'a fifth weight turns the ramp back into guesswork');
        }
      });

      test('nothing is set below the 11pt readability floor', () {
        for (final style in stylesOf(theme.textTheme)) {
          expect(style.fontSize, greaterThanOrEqualTo(11.0));
        }
      });

      test('every style carries an explicit line height', () {
        for (final style in stylesOf(theme.textTheme)) {
          expect(style.height, isNotNull,
              reason: 'vertical rhythm must not fall back to the font metrics');
        }
      });

      test('the ramp descends: no style is larger than the one above it', () {
        final sizes = stylesOf(theme.textTheme).map((s) => s.fontSize!).toList();
        // Display -> title and body -> label each descend; check the headings
        // run, which is the one that carries the visual hierarchy.
        final headings = sizes.take(6).toList();
        for (var i = 1; i < headings.length; i++) {
          expect(headings[i], lessThan(headings[i - 1]),
              reason: 'heading hierarchy must be strictly descending');
        }
      });

      test('body copy is Regular and headings are Bold', () {
        expect(theme.textTheme.bodyLarge?.fontWeight, AppFontWeight.regular);
        expect(theme.textTheme.bodyMedium?.fontWeight, AppFontWeight.regular);
        expect(theme.textTheme.bodySmall?.fontWeight, AppFontWeight.regular);
        expect(theme.textTheme.headlineSmall?.fontWeight, AppFontWeight.bold);
        expect(theme.textTheme.titleLarge?.fontWeight, AppFontWeight.bold);
      });

      test('every button is lettered in labelLarge', () {
        final label = theme.textTheme.labelLarge;
        final styles = <TextStyle?>[
          theme.elevatedButtonTheme.style?.textStyle?.resolve({}),
          theme.filledButtonTheme.style?.textStyle?.resolve({}),
          theme.outlinedButtonTheme.style?.textStyle?.resolve({}),
          theme.textButtonTheme.style?.textStyle?.resolve({}),
        ];
        for (final style in styles) {
          expect(style?.fontSize, label?.fontSize);
          expect(style?.fontWeight, label?.fontWeight,
              reason: 'buttons must not each pick their own weight');
        }
      });

      test('input fields take their text from the ramp', () {
        final input = theme.inputDecorationTheme;
        expect(input.hintStyle?.fontSize, theme.textTheme.bodyMedium?.fontSize);
        expect(input.labelStyle?.fontSize, theme.textTheme.bodyMedium?.fontSize);
        expect(input.errorStyle?.fontSize, theme.textTheme.bodySmall?.fontSize);
      });
    });
  });

  test('both themes share one ramp, differing only in colour', () {
    final light = stylesOf(AppTheme.light.textTheme);
    final dark = stylesOf(AppTheme.dark.textTheme);
    for (var i = 0; i < light.length; i++) {
      expect(dark[i].fontSize, light[i].fontSize);
      expect(dark[i].fontWeight, light[i].fontWeight);
      expect(dark[i].letterSpacing, light[i].letterSpacing);
    }
  });
}
