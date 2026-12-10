import 'package:flutter/material.dart' show IconData, Icons;

/// The icons a habit or a category can wear.
///
/// A fixed, curated list rather than a searchable icon font. Two reasons:
///
/// * **A habit needs to be recognised at 20px, in a grid, at a glance.** A thousand
///   icons produces a picker nobody finishes scrolling and choices that look alike. Two
///   dozen, spaced by *meaning*, produces recognition.
/// * **The index is stored.** A stable list means the icon a user picked in month one
///   still renders in month twelve. Reordering this list would silently repaint every
///   habit in the database.
///
/// Append only. Never reorder, never remove.
abstract final class AppHabitIcons {
  static const List<IconData> all = <IconData>[
    // Body
    Icons.fitness_center_rounded,
    Icons.directions_run_rounded,
    Icons.directions_bike_rounded,
    Icons.self_improvement_rounded,
    Icons.sports_martial_arts_rounded,
    Icons.pool_rounded,
    // Mind
    Icons.menu_book_rounded,
    Icons.psychology_rounded,
    Icons.bedtime_rounded,
    Icons.spa_rounded,
    Icons.brush_rounded,
    Icons.music_note_rounded,
    // Work
    Icons.code_rounded,
    Icons.work_rounded,
    Icons.school_rounded,
    Icons.savings_rounded,
    Icons.timer_rounded,
    Icons.language_rounded,
    // Daily
    Icons.water_drop_rounded,
    Icons.restaurant_rounded,
    Icons.local_cafe_rounded,
    Icons.wb_sunny_rounded,
    Icons.favorite_rounded,
    // Quitting
    Icons.smoke_free_rounded,
    Icons.no_food_rounded,
    Icons.phone_disabled_rounded,
  ];

  /// The icon at [index], clamped so a stored value can never throw.
  static IconData at(int index) =>
      all[index < 0 ? 0 : (index >= all.length ? all.length - 1 : index)];

  /// How many icons there are — the picker needs it, and the editor uses it to
  /// validate a stored index.
  static int get count => all.length;

  /// The default for a habit that has never chosen.
  static const int defaultIndex = 0;
}
