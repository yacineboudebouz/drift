import 'package:flutter/material.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/domain.dart';

/// A week of days, selectable.
///
/// The strip is the app's back-fill affordance: tapping a day re-reads the whole
/// agenda as of that day, so a forgotten Tuesday can be fixed without a special
/// edit mode.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.selectedDay,
    required this.today,
    required this.hue,
    required this.completion,
    required this.onSelect,
    this.weekStartDay = kDefaultWeekStartDay,
  });

  final Day selectedDay;
  final Day today;
  final double hue;

  /// How much of each day in this week is done, 0–1.
  ///
  /// Null for a day that required nothing, which draws no ring at all.
  final Map<Day, double?> completion;

  final ValueChanged<Day> onSelect;
  final int weekStartDay;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Day start = selectedDay.startOfWeek(weekStartDay);

    // `Expanded` rather than `spaceBetween`: seven fixed-width cells overflow a
    // 360dp screen, and equal shares never can.
    return Row(
      children: List<Widget>.generate(7, (int index) {
        final Day day = start.addDays(index);
        final double? progress = completion[day];
        final bool isComplete = progress != null && progress >= 1;
        // Today is the last day you can be on. A future day has nothing to show and nothing
        // to record, so it is drawn but not tappable.
        final bool isFuture = day.isAfter(today);

        return Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                AppDates.weekdayLetter(day.weekday),
                style: text.labelSmall?.copyWith(
                  color: day.isSameDayAs(today)
                      ? palette.onSurface
                      : palette.onSurfaceMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              AppDayCell(
                label: '${day.day}',
                semanticsLabel: AppStrings.dayCellSemantics(
                  AppDates.weekdayLong(day.weekday),
                  day.day,
                  done: isComplete,
                ),
                hue: hue,
                isComplete: isComplete,
                progress: progress,
                isToday: day.isSameDayAs(today),
                isSelected: day.isSameDayAs(selectedDay),
                isEnabled: !isFuture,
                onTap: isFuture ? null : () => onSelect(day),
              ),
            ],
          ),
        );
      }),
    );
  }
}

/// How much of each day in a week is done, 0–1.
///
/// The ratio is satisfied ÷ required, counted per habit for *that* day — so a
/// Monday-only habit is asked about Monday and left out of Tuesday entirely. A day
/// that required nothing returns null rather than 0: a rest day is not a failure,
/// and a hollow ring would say it was.
///
/// Quit habits are excluded. Their days are satisfied by default, so including
/// them would show every day as done no matter what the user did.
Map<Day, double?> weekProgress({
  required List<HabitDayEntry> entries,
  required Day weekStart,
  int weekStartDay = kDefaultWeekStartDay,
}) {
  final Map<Day, double?> result = <Day, double?>{};
  for (int index = 0; index < 7; index++) {
    final Day day = weekStart.addDays(index);
    int required = 0;
    int satisfied = 0;

    for (final HabitDayEntry entry in entries) {
      final Habit habit = entry.habit;
      if (habit.isQuit || day.isBefore(habit.startDay)) {
        continue;
      }
      final bool isRequired =
          ScheduleRules.isScheduledOn(habit.schedule, day) ||
          habit.schedule is QuotaSchedule;
      if (!isRequired) {
        continue;
      }
      required++;
      if (habit.isSatisfiedBy(entry.history[day])) {
        satisfied++;
      }
    }

    result[day] = required == 0 ? null : satisfied / required;
  }
  return result;
}
