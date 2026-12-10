/// A user-defined grouping.
///
/// Categories are a filing system, not a second kind of habit: they carry a name and
/// a colour and nothing else. Everything that actually matters — schedule, streaks,
/// score — lives on the habit, so grouping can never change how a habit behaves.
final class Category {
  const Category({
    required this.id,
    required this.name,
    required this.hue,
    this.sortIndex = 0,
  });

  final String id;
  final String name;

  /// Hue in degrees. The ramp is derived at paint time, exactly as it is for habits.
  final double hue;

  final int sortIndex;
}
