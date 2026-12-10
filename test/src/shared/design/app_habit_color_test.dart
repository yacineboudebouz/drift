import 'dart:math' as math;
import 'dart:ui' show Brightness, Color;

import 'package:drift_app/src/shared/design/design.dart';
import 'package:flutter_test/flutter_test.dart';

/// Circular hue distance, in degrees.
double _hueDistance(double a, double b) {
  final double raw = (a - b).abs() % 360;
  return raw > 180 ? 360 - raw : raw;
}

void main() {
  group('HabitColorRamp', () {
    test('produces four filled steps in both modes', () {
      for (final Brightness brightness in Brightness.values) {
        final HabitColorRamp ramp = HabitColorRamp.generate(
          hue: 142,
          brightness: brightness,
        );
        expect(ramp.length, 4);
        expect(ramp.steps, hasLength(4));
      }
    });

    test('dark mode climbs in perceptual lightness and matches the targets', () {
      final HabitColorRamp ramp = HabitColorRamp.generate(
        hue: 12,
        brightness: Brightness.dark,
      );

      for (int i = 0; i < ramp.length; i++) {
        final double lightness = Oklch.lightnessOf(ramp.stepAt(i));
        expect(
          lightness,
          closeTo(HabitColorRamp.darkLightness[i], 0.02),
          reason: 'step $i lightness drifted from its target',
        );
        if (i > 0) {
          expect(
            lightness,
            greaterThan(Oklch.lightnessOf(ramp.stepAt(i - 1))),
            reason: 'dark ramps must ascend so a completed day glows',
          );
        }
      }
    });

    test('light mode sinks in perceptual lightness', () {
      final HabitColorRamp ramp = HabitColorRamp.generate(
        hue: 258,
        brightness: Brightness.light,
      );

      for (int i = 0; i < ramp.length; i++) {
        final double lightness = Oklch.lightnessOf(ramp.stepAt(i));
        expect(lightness, closeTo(HabitColorRamp.lightLightness[i], 0.02));
        if (i > 0) {
          expect(
            lightness,
            lessThan(Oklch.lightnessOf(ramp.stepAt(i - 1))),
            reason: 'light ramps must sink so intensity reads as depth',
          );
        }
      }
    });

    test('never exceeds the requested chroma (gamut mapping only reduces)', () {
      for (final double hue in AppHabitHues.all) {
        for (final Brightness brightness in Brightness.values) {
          final HabitColorRamp ramp = HabitColorRamp.generate(
            hue: hue,
            brightness: brightness,
          );
          final List<double> factors =
              brightness == Brightness.dark
                  ? HabitColorRamp.darkChroma
                  : HabitColorRamp.lightChroma;

          for (int i = 0; i < ramp.length; i++) {
            final double requested =
                factors[i] * HabitColorRamp.maxChroma;
            expect(
              Oklch.oklchOf(ramp.stepAt(i)).chroma,
              lessThanOrEqualTo(requested + 0.002),
              reason: 'hue $hue step $i gained chroma instead of losing it',
            );
          }
        }
      }
    });

    test('preserves hue wherever the result is saturated enough to read', () {
      for (final double hue in AppHabitHues.all) {
        for (final Brightness brightness in Brightness.values) {
          final HabitColorRamp ramp = HabitColorRamp.generate(
            hue: hue,
            brightness: brightness,
          );
          for (final Color step in ramp.steps) {
            final OklchColor result = Oklch.oklchOf(step);
            if (result.chroma < 0.03) {
              // Below this, hue is not recoverable through 8-bit quantisation
              // and the eye cannot judge it either.
              continue;
            }
            expect(
              _hueDistance(result.hue, hue),
              lessThan(6),
              reason: 'hue $hue shifted to ${result.hue}',
            );
          }
        }
      }
    });

    test('is deterministic', () {
      final HabitColorRamp a = HabitColorRamp.generate(
        hue: 200,
        brightness: Brightness.dark,
      );
      final HabitColorRamp b = HabitColorRamp.generate(
        hue: 200,
        brightness: Brightness.dark,
      );
      expect(a.steps, equals(b.steps));
    });

    test('normalises hue outside 0–360', () {
      final HabitColorRamp negative = HabitColorRamp.generate(
        hue: -20,
        brightness: Brightness.dark,
      );
      final HabitColorRamp positive = HabitColorRamp.generate(
        hue: 340,
        brightness: Brightness.dark,
      );
      expect(negative.hue, 340);
      expect(negative.steps, equals(positive.steps));
    });

    test('covers the whole hue wheel without throwing', () {
      for (double hue = 0; hue < 360; hue += 5) {
        for (final Brightness brightness in Brightness.values) {
          final HabitColorRamp ramp = HabitColorRamp.generate(
            hue: hue,
            brightness: brightness,
          );
          expect(ramp.steps, hasLength(4));
          for (final Color step in ramp.steps) {
            expect(step.a, 1.0);
            expect(step.r.isNaN, isFalse);
            expect(step.g.isNaN, isFalse);
            expect(step.b.isNaN, isFalse);
          }
        }
      }
    });

    test('accent is the strongest step and indexing is clamped', () {
      final HabitColorRamp ramp = HabitColorRamp.generate(
        hue: 62,
        brightness: Brightness.dark,
      );
      expect(ramp.accent, ramp.strongest);
      expect(ramp.accent, ramp.steps.last);
      expect(ramp.strongest, isNot(ramp.weakest));
      expect(ramp.stepAt(-5), ramp.steps.first);
      expect(ramp.stepAt(99), ramp.steps.last);
    });

    test('Oklch.lightnessOf round-trips a known neutral', () {
      // Mid grey sits at ~0.6 perceptual lightness in OKLab, far from the 0.5
      // a naive HSL implementation would report.
      expect(Oklch.lightnessOf(const Color(0xFF808080)), closeTo(0.60, 0.02));
    });
  });

  group('AppHabitHues', () {
    test('offers twelve distinct hues inside the wheel', () {
      expect(AppHabitHues.all, hasLength(12));
      expect(AppHabitHues.all.toSet(), hasLength(12));
      for (final double hue in AppHabitHues.all) {
        expect(hue, greaterThanOrEqualTo(0));
        expect(hue, lessThan(360));
      }
    });

    test('no two adjacent hues collapse into the same colour at 20px', () {
      final List<Color> accents = <Color>[
        for (final double hue in AppHabitHues.all)
          HabitColorRamp.generate(
            hue: hue,
            brightness: Brightness.dark,
          ).accent,
      ];
      for (int i = 1; i < accents.length; i++) {
        final double delta = _colorDistance(accents[i], accents[i - 1]);
        expect(
          delta,
          greaterThan(0.05),
          reason: 'hues $i and ${i - 1} are indistinguishable',
        );
      }
    });
  });
}

/// Euclidean distance in OKLab, which approximates perceived difference far
/// better than an RGB distance would.
double _colorDistance(Color a, Color b) {
  final OklchColor ca = Oklch.oklchOf(a);
  final OklchColor cb = Oklch.oklchOf(b);
  final double radiansA = ca.hue * math.pi / 180;
  final double radiansB = cb.hue * math.pi / 180;
  final double a1 = ca.chroma * math.cos(radiansA);
  final double b1 = ca.chroma * math.sin(radiansA);
  final double a2 = cb.chroma * math.cos(radiansB);
  final double b2 = cb.chroma * math.sin(radiansB);
  return math.sqrt(
    math.pow(ca.lightness - cb.lightness, 2) +
        math.pow(a1 - a2, 2) +
        math.pow(b1 - b2, 2),
  );
}
