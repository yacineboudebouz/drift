// TEMPORARY — deleted once the add-habit flow has been exercised by hand.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import './src/features/habits/data/repositories/habit_repository.dart';
import './src/features/habits/data/providers/habit_repository_providers.dart';
import './src/features/habits/domain/domain.dart';

/// Seeds three demo habits so the home screen has something to draw.
///
/// Collects every row and writes them in **one transaction**: the previous
/// version awaited ~140 individual inserts, which blocked the first frame and
/// produced a white screen.
Future<void> seedDemo(ProviderContainer container) async {
  final HabitRepository habits = container.read(habitRepositoryProvider);
  final DayLogRepository logs = container.read(dayLogRepositoryProvider);
  final Day today = Day.of(DateTime.now());

  final List<Habit> demo = <Habit>[
    Habit(
      id: 'h_read',
      title: 'Read 20 pages',
      type: HabitType.build,
      tracking: TrackingType.tick,
      schedule: const EverydaySchedule(),
      hue: 224,
      startDay: today.addDays(-45),
    ),
    Habit(
      id: 'h_sugar',
      title: 'No sugar',
      type: HabitType.quit,
      tracking: TrackingType.tick,
      schedule: const EverydaySchedule(),
      hue: 12,
      startDay: today.addDays(-32),
    ),
    Habit(
      id: 'h_gym',
      title: 'Gym',
      type: HabitType.build,
      tracking: TrackingType.tick,
      schedule: const QuotaSchedule(target: 3, unit: PeriodUnit.week),
      hue: 142,
      startDay: today.addDays(-60),
    ),
  ];

  // Check by primary key, not by the active list. An archived habit still has a
  // row, so `watchActive()` would report it missing and the insert would collide
  // with the primary key — which is exactly what happened.
  for (final Habit habit in demo) {
    if (await habits.findById(habit.id) == null) {
      await habits.create(habit);
    }
  }

  final List<({String habitId, Day day, DayLog log})> rows =
      <({String habitId, Day day, DayLog log})>[];
  final int seed = today.serial;

  for (int back = 1; back < 46; back++) {
    final Day day = today.addDays(-back);
    if ((seed + back) % 7 != 3) {
      rows.add((habitId: 'h_read', day: day, log: const DayLog(isCompleted: true)));
    }
    if (back % 9 == 5) {
      rows.add((habitId: 'h_sugar', day: day, log: const DayLog(isSlip: true)));
    }
    if (back % 3 != 2) {
      rows.add((habitId: 'h_gym', day: day, log: const DayLog(isCompleted: true)));
    }
  }

  await logs.writeMany(rows);
}
