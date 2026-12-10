import 'dart:math' as math;
import 'dart:ui' show Brightness, Color;

/// A colour decomposed into OKLCH: perceptual lightness (0–1), chroma, and hue
/// in degrees.
typedef OklchColor = ({double lightness, double chroma, double hue});

/// Habit colours, generated instead of picked.
///
/// A user chooses a **hue**. Everything else is derived here, in OKLCH, so
/// thirty habits chosen by thirty different people still share one contrast
/// rhythm: step 2 of every ramp is as far from step 1 as step 2 of every other
/// ramp. That is the difference between "a grid of user colours" and "a designed
/// grid of user colours".
///
/// Generation is pure. No `BuildContext`, no palette — which is what lets the
/// heatmap paint and the widget render the same ramp from a stored hue alone.
abstract final class Oklch {
  /// Perceptual lightness of [color]. Useful for asserting a ramp actually
  /// progresses, and for nothing in the UI.
  static double lightnessOf(Color color) => oklchOf(color).lightness;

  /// Decomposes [color] into OKLCH.
  static OklchColor oklchOf(Color color) {
    final double r = _srgbToLinear(color.r);
    final double g = _srgbToLinear(color.g);
    final double b = _srgbToLinear(color.b);

    final double l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b;
    final double m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b;
    final double s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b;

    final double lRoot = _cubeRoot(l);
    final double mRoot = _cubeRoot(m);
    final double sRoot = _cubeRoot(s);

    final double okL = 0.2104542553 * lRoot +
        0.7936177850 * mRoot -
        0.0040720468 * sRoot;
    final double okA = 1.9779984951 * lRoot -
        2.4285922050 * mRoot +
        0.4505937099 * sRoot;
    final double okB = 0.0259040371 * lRoot +
        0.7827717662 * mRoot -
        0.8086757660 * sRoot;

    final double hue = math.atan2(okB, okA) * 180 / math.pi;
    return (
      lightness: okL,
      chroma: math.sqrt(okA * okA + okB * okB),
      hue: hue < 0 ? hue + 360 : hue,
    );
  }

  /// True when OKLCH would land inside sRGB without adjusting chroma.
  static bool isInGamut({
    required double lightness,
    required double chroma,
    required double hue,
  }) {
    final _LinearRgb rgb = _toLinearRgb(
      lightness: lightness,
      chroma: chroma,
      hue: hue,
    );
    return rgb.red >= 0 &&
        rgb.red <= 1 &&
        rgb.green >= 0 &&
        rgb.green <= 1 &&
        rgb.blue >= 0 &&
        rgb.blue <= 1;
  }

  /// Converts OKLCH to an opaque sRGB colour, reducing chroma until it fits.
  ///
  /// Chroma is the only axis we give up: lightness and hue are what make a
  /// ramp legible and recognisable, so a colour that cannot hold its chroma
  /// gets *paler*, never darker and never a different hue.
  static Color toColor({
    required double lightness,
    required double chroma,
    required double hue,
  }) {
    final double fitted = _fitChroma(
      lightness: lightness,
      chroma: chroma,
      hue: hue,
    );
    final _LinearRgb rgb = _toLinearRgb(
      lightness: lightness,
      chroma: fitted,
      hue: hue,
    );
    return Color.fromARGB(
      255,
      _channelToByte(rgb.red),
      _channelToByte(rgb.green),
      _channelToByte(rgb.blue),
    );
  }

  static double _fitChroma({
    required double lightness,
    required double chroma,
    required double hue,
  }) {
    if (isInGamut(lightness: lightness, chroma: chroma, hue: hue)) {
      return chroma;
    }
    double low = 0;
    double high = chroma;
    for (int i = 0; i < 18; i++) {
      final double mid = (low + high) / 2;
      if (isInGamut(lightness: lightness, chroma: mid, hue: hue)) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return low;
  }

  static _LinearRgb _toLinearRgb({
    required double lightness,
    required double chroma,
    required double hue,
  }) {
    final double radians = hue * math.pi / 180;
    final double a = chroma * math.cos(radians);
    final double b = chroma * math.sin(radians);

    final double lRoot = lightness + 0.3963377774 * a + 0.2158037573 * b;
    final double mRoot = lightness - 0.1055613458 * a - 0.0638541728 * b;
    final double sRoot = lightness - 0.0894841775 * a - 1.2914855480 * b;

    final double l = lRoot * lRoot * lRoot;
    final double m = mRoot * mRoot * mRoot;
    final double s = sRoot * sRoot * sRoot;

    return _LinearRgb(
      red: 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
      green: -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
      blue: -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
    );
  }

  static double _srgbToLinear(double channel) => channel <= 0.04045
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();

  static double _linearToSrgb(double channel) => channel <= 0.0031308
      ? 12.92 * channel
      : 1.055 * math.pow(channel, 1 / 2.4).toDouble() - 0.055;

  static int _channelToByte(double linear) {
    final double clamped = linear.clamp(0.0, 1.0);
    return (_linearToSrgb(clamped) * 255).round().clamp(0, 255).toInt();
  }

  static double _cubeRoot(double value) => value < 0
      ? -math.pow(-value, 1 / 3).toDouble()
      : math.pow(value, 1 / 3).toDouble();
}

/// Linear-light RGB in 0–1, before gamma encoding.
final class _LinearRgb {
  const _LinearRgb({
    required this.red,
    required this.green,
    required this.blue,
  });

  final double red;
  final double green;
  final double blue;
}

/// Four filled steps for one habit. The empty cell is not part of the ramp —
/// it comes from the palette's `surfaceSunken`, so an unstarted grid still
/// reads as a grid instead of a void.
final class HabitColorRamp {
  const HabitColorRamp._({
    required this.hue,
    required this.brightness,
    required this.steps,
  });

  /// Builds the ramp for [hue] (degrees, any value — wrapped) at [brightness].
  factory HabitColorRamp.generate({
    required double hue,
    required Brightness brightness,
  }) {
    final double normalized = _normalizeHue(hue);
    return HabitColorRamp._(
      hue: normalized,
      brightness: brightness,
      steps: _buildSteps(normalized, brightness),
    );
  }

  /// The hue this ramp was generated from, normalised to 0–360.
  final double hue;

  /// The mode this ramp was generated for.
  final Brightness brightness;

  /// Four filled steps, weakest first.
  final List<Color> steps;

  int get length => steps.length;

  /// Step at [index], clamped so a heatmap can index a partial ramp safely.
  Color stepAt(int index) =>
      steps[index.clamp(0, steps.length - 1).toInt()];

  /// The faintest filled step: one day done, long ago.
  Color get weakest => steps.first;

  /// The deepest step: the habit's identity colour. Used for its icon bubble,
  /// its widget colour bar, and the streak numeral.
  Color get strongest => steps.last;

  /// Alias for [strongest], named for how it is used.
  Color get accent => strongest;

  /// Lightness targets, weakest first.
  ///
  /// Dark mode climbs towards the light; light mode sinks towards the deep.
  /// Both directions move *away* from the background, which is what makes a
  /// week of misses recede and a week of hits glow.
  ///
  /// The dark top step sits at 0.76 rather than 0.80 on purpose: sRGB caps
  /// chroma as lightness climbs, and 0.76 is the point where ten of the twelve
  /// offered hues still hold full saturation. At 0.80 a blue habit's "reward"
  /// colour washed out to a pastel (#95C0FF); at 0.76 it stays a real blue
  /// (#7FB3FF) while remaining clearly brighter than step 3.
  static const List<double> darkLightness = <double>[0.40, 0.52, 0.64, 0.76];
  static const List<double> lightLightness = <double>[0.88, 0.78, 0.64, 0.50];

  /// Chroma as a fraction of the ceiling, per step.
  ///
  /// Dark mode keeps chroma high on the brightest steps so a completed day
  /// glows; sRGB then caps it per hue, which is why bright yellows stay vivid
  /// while bright blues wash out — the same physical behaviour as light.
  static const List<double> darkChroma = <double>[0.80, 0.95, 1.00, 1.00];
  static const List<double> lightChroma = <double>[0.50, 0.72, 0.92, 1.00];

  /// The most saturated a habit is ever allowed to be. Above this, habits start
  /// vibrating against the graphite chrome and against each other.
  static const double maxChroma = 0.14;

  static List<Color> _buildSteps(double hue, Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final List<double> lightness = isDark ? darkLightness : lightLightness;
    final List<double> chroma = isDark ? darkChroma : lightChroma;

    return List<Color>.generate(
      lightness.length,
      (int index) => Oklch.toColor(
        lightness: lightness[index],
        chroma: chroma[index] * maxChroma,
        hue: hue,
      ),
      growable: false,
    );
  }

  static double _normalizeHue(double hue) {
    final double wrapped = hue % 360;
    return wrapped < 0 ? wrapped + 360 : wrapped;
  }
}

/// The hues offered as habit colours.
///
/// Twelve, unevenly spaced on purpose: even spacing produces pairs that are
/// indistinguishable at 20px, whereas these stay separable once sRGB caps
/// chroma differently per hue.
abstract final class AppHabitHues {
  static const List<double> all = <double>[
    12,
    38,
    62,
    96,
    142,
    176,
    200,
    224,
    258,
    292,
    322,
    344,
  ];
}
