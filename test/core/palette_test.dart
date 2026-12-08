import 'dart:math' as math;

import 'package:customer_app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The palette, pinned to the reference design and to WCAG AA.
///
/// Two different things are guarded here, and they fail for different reasons:
///
///   * The *anchors* are the three colours sampled straight out of the
///     reference mockup. If one of them drifts, the app has stopped matching
///     the design it was asked to match, and that is a decision somebody
///     should have to make on purpose.
///   * The *ratios* are the reason the palette is not simply the mockup's
///     colours copied in. The reference's own secondary grey is 3.58:1 on its
///     own background, which fails AA for body text, so the hue was kept and
///     the lightness pulled down until it cleared 4.5:1. A later "let's make
///     it look more like the picture" tweak would quietly undo that, so every
///     text/background pair the app actually draws is asserted here.
void main() {
  group('reference anchors', () {
    test('the brand is the mockup azure, not the old indigo', () {
      // Sampled from the reference's primary button fill. The palette this
      // replaced was #2C56CD, a muted indigo - visibly a different brand.
      expect(AppColors.brand600.toARGB32(), 0xFF0055FD);
      expect(AppColors.brand, AppColors.brand600);
    });

    test('the page background is the mockup cool near-white', () {
      expect(AppColors.lightBackground.toARGB32(), 0xFFF1F3FF);
    });

    test('primary ink is the mockup near-black navy', () {
      // The darkest glyph pixels in the mockup sat at #00001A-#00003F, so the
      // ink is near-black with a blue cast rather than the old #0E254D navy.
      expect(AppColors.lightTextPrimary.toARGB32(), 0xFF04102E);
      expect(AppColors.ink, AppColors.lightTextPrimary);
    });
  });

  group('WCAG AA', () {
    test('every light-scheme body pair clears 4.5:1', () {
      _expectAA(AppColors.lightTextPrimary, AppColors.lightBackground);
      _expectAA(AppColors.lightTextPrimary, AppColors.lightSurface);
      _expectAA(AppColors.lightTextPrimary, AppColors.lightSurfaceAlt);
      _expectAA(AppColors.lightTextSecondary, AppColors.lightBackground);
      _expectAA(AppColors.lightTextSecondary, AppColors.lightSurface);
    });

    test('every dark-scheme body pair clears 4.5:1', () {
      _expectAA(AppColors.darkTextPrimary, AppColors.darkBackground);
      _expectAA(AppColors.darkTextPrimary, AppColors.darkSurface);
      _expectAA(AppColors.darkTextSecondary, AppColors.darkBackground);
      _expectAA(AppColors.darkTextSecondary, AppColors.darkSurface);
    });

    test('a tertiary label clears the 3:1 large-text floor', () {
      // Tertiary is the de-emphasised tier - a timestamp, a unit, a hint - so
      // the large-text threshold is the right one. It is deliberately not
      // held to 4.5:1, because that would collapse it into secondary.
      _expectLargeText(AppColors.lightTextTertiary, AppColors.lightBackground);
      _expectLargeText(AppColors.lightTextTertiary, AppColors.lightSurface);
      _expectLargeText(AppColors.darkTextTertiary, AppColors.darkSurface);
    });

    test('white holds up along the whole CTA sweep', () {
      // The sweep is nearly flat, but "nearly" is not "exactly": the label has
      // to stay legible at the light end, which is the worse of the two.
      for (final stop in AppColors.ctaGradient.colors) {
        _expectAA(Colors.white, stop);
      }
    });

    test('the brand is legible as text and as a fill', () {
      // A link or an icon drawn in the brand, on each surface it lands on.
      _expectAA(AppColors.brand, AppColors.lightSurface);
      _expectAA(AppColors.brand, AppColors.lightBackground);
      _expectAA(AppColors.brandDark, AppColors.lightSurface);
      _expectAA(AppColors.brandDark, AppColors.brandSoft);
      // And a white label on the brand as a button fill.
      _expectAA(Colors.white, AppColors.brand);
      _expectAA(Colors.white, AppColors.brand700);
      _expectAA(Colors.white, AppColors.brand800);
      // The brand on a dark surface, where `brand` itself is too heavy.
      _expectAA(AppColors.brandOnDark, AppColors.darkSurface);
      _expectAA(AppColors.brandOnDark, AppColors.darkBackground);
    });

    test('the informational blue is legible on its own tint', () {
      _expectAA(AppColors.info, AppColors.lightSurface);
      _expectAA(AppColors.info, AppColors.infoSoft);
    });

    test('status colours are legible on their own tints', () {
      // These sit outside the brand ramp on purpose, so the ramp change must
      // not have left them stranded.
      _expectAA(AppColors.success, AppColors.successSoft);
      _expectAA(AppColors.danger, AppColors.dangerSoft);
      _expectAA(AppColors.warning, AppColors.warningSoft);
    });
  });

  group('ramp shape', () {
    test('the ramp darkens monotonically from 50 to 900', () {
      // A ramp that is not monotonic makes "one step darker" meaningless, and
      // every hover/pressed state in the app is expressed as one step.
      const ramp = [
        AppColors.brand50,
        AppColors.brand100,
        AppColors.brand200,
        AppColors.brand300,
        AppColors.brand400,
        AppColors.brand500,
        AppColors.brand600,
        AppColors.brand700,
        AppColors.brand800,
        AppColors.brand900,
      ];
      for (var i = 1; i < ramp.length; i++) {
        expect(
          _luminance(ramp[i]),
          lessThan(_luminance(ramp[i - 1])),
          reason: 'brand step $i is not darker than the one before it',
        );
      }
    });

    test('a border is visible against the surfaces it separates', () {
      // A hairline cannot reach 3:1 and no design asks it to; what it must not
      // do is vanish. The palette this replaced sat at 1.20:1, so that is the
      // bar.
      expect(_contrast(AppColors.lightBorder, AppColors.lightBackground),
          greaterThan(1.2));
      expect(_contrast(AppColors.lightBorder, AppColors.lightSurface),
          greaterThan(1.2));
    });
  });
}

/// Relative luminance, per WCAG 2.1.
double _luminance(Color color) {
  final argb = color.toARGB32();
  double channel(int shift) {
    final c = ((argb >> shift) & 0xFF) / 255;
    return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4) as double;
  }

  return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

void _expectAA(Color foreground, Color background) {
  final ratio = _contrast(foreground, background);
  expect(
    ratio,
    greaterThanOrEqualTo(4.5),
    reason: '${_hex(foreground)} on ${_hex(background)} is '
        '${ratio.toStringAsFixed(2)}:1, below the 4.5:1 AA floor for body text',
  );
}

void _expectLargeText(Color foreground, Color background) {
  final ratio = _contrast(foreground, background);
  expect(
    ratio,
    greaterThanOrEqualTo(3.0),
    reason: '${_hex(foreground)} on ${_hex(background)} is '
        '${ratio.toStringAsFixed(2)}:1, below the 3:1 AA floor for large text',
  );
}
