import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_circle_action.dart';
import '../../../../shared/widgets/app_numeral.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../domain/domain.dart';
import '../providers/habit_detail_provider.dart';
import '../widgets/habit_chip.dart';

/// What a habit's own history says about it, over a chosen span.
///
/// Score and current streak are the habit's live numbers and ignore the
/// span; completions, best streak and weekday rates are scoped by it. The
/// calendar always shows the current month — it is a picture of *this*
/// month, whatever span the figures describe.
enum StatsPeriod { week, month, all }

class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({
    super.key,
    required this.habitId,
    required this.habitTitle,
    required this.hue,
    required this.iconIndex,
  });

  final String habitId;
  final String habitTitle;
  final double hue;
  final int iconIndex;

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  StatsPeriod _period = StatsPeriod.month;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    // Derived synchronously from the entry the detail screen already holds,
    // so there is no async state here — only "computed" or "not enough
    // history".
    final HabitDayEntry? entry = ref
        .watch(habitDetailProvider(widget.habitId))
        .value;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            StatisticsHeader(
              onClose: () => Navigator.of(context).pop(),
              habitTitle: widget.habitTitle,
              hue: widget.hue,
              iconIndex: widget.iconIndex,
            ),
            Expanded(
              child: entry == null
                  ? const StatisticsEmpty()
                  : StatisticsBody(
                      entry: entry,
                      period: _period,
                      onPeriod: (StatsPeriod period) =>
                          setState(() => _period = period),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatisticsHeader extends StatelessWidget {
  const StatisticsHeader({
    super.key,
    required this.onClose,
    required this.habitTitle,
    required this.hue,
    required this.iconIndex,
  });

  final VoidCallback onClose;
  final String habitTitle;
  final double hue;
  final int iconIndex;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: <Widget>[
          AppCircleAction(
            icon: AppIcons.back,
            label: AppStrings.back,
            onPressed: onClose,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            AppStrings.statistics,
            style: text.titleLarge?.copyWith(
              color: palette.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          HabitChip(title: habitTitle, hue: hue, iconIndex: iconIndex),
        ],
      ),
    );
  }
}

class StatisticsBody extends StatelessWidget {
  const StatisticsBody({
    super.key,
    required this.entry,
    required this.period,
    required this.onPeriod,
  });

  final HabitDayEntry entry;
  final StatsPeriod period;
  final ValueChanged<StatsPeriod> onPeriod;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Habit habit = entry.habit;
    final HabitColorRamp ramp = context.habitRampFor(habit.hue);
    final Day today = entry.day;
    final Day from = switch (period) {
      StatsPeriod.week => today.addDays(-6),
      StatsPeriod.month => Day(today.year, today.month, 1),
      StatsPeriod.all => habit.startDay,
    };
    final HabitStatistics stats = StatisticsRules.build(
      habit: habit,
      history: entry.history,
      today: today,
      from: from,
    );
    final List<StreakRange> ranges = StatisticsRules.streakRanges(
      habit: habit,
      history: entry.history,
      today: today,
    );

    // The bars are descriptive, so they use every counted day since the
    // habit began — a young habit still gets a shape. The "best day" claim
    // in the caption stays gated by the domain's minimum-samples rule, so
    // one lucky Tuesday is never called your best.
    final List<double?> displayRates = List<double?>.filled(7, null);
    final List<int> requiredByWeekday = List<int>.filled(8, 0);
    {
      final List<int> required = requiredByWeekday;
      final List<int> completed = List<int>.filled(8, 0);
      Day cursor = habit.startDay;
      while (!cursor.isAfter(today)) {
        if (ScheduleRules.countsForHistory(habit, cursor)) {
          required[cursor.weekday]++;
          if (habit.isSatisfiedBy(entry.history[cursor])) {
            completed[cursor.weekday]++;
          }
        }
        cursor = cursor.next;
      }
      for (int weekday = 1; weekday <= 7; weekday++) {
        displayRates[weekday - 1] = required[weekday] == 0
            ? null
            : completed[weekday] / required[weekday];
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.huge,
      ),
      children: <Widget>[
        StatsPeriodPicker(period: period, onChanged: onPeriod),
        const SizedBox(height: AppSpacing.md),
        IntrinsicHeight(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: StatCard(
                    label: AppStrings.statScore,
                    value: entry.score == null
                        ? AppStrings.noValue
                        : AppDates.percent(entry.score!.value),
                    background: palette.warning.withValues(alpha: 0.28),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: StatCard(
                    label: AppStrings.detailStreak,
                    value: '${stats.currentStreak}',
                    unit: AppStrings.days(stats.currentStreak),
                    background: ramp.weakest,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        IntrinsicHeight(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: StatCard(
                    label: AppStrings.statBestStreak,
                    value: '${stats.bestStreak}',
                    unit: AppStrings.days(stats.bestStreak),
                    background: palette.surface,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: StatCard(
                    label: AppStrings.statCompletions,
                    value: '${stats.completedDays}',
                    // A fixed green member of the offered hues, so the four
                    // cards keep their yellow/blue/paper/mint places whatever
                    // colour this habit wears.
                    background: context.habitRampFor(142).weakest,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        StatsCalendarCard(habit: habit, history: entry.history, today: today),
        const SizedBox(height: AppSpacing.xl),
        AppSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    AppStrings.statWeekdays,
                    style: text.labelLarge?.copyWith(
                      color: palette.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (stats.bestWeekday != null)
                    Text(
                      '${AppDates.percent((stats.bestWeekdayRate! * 100).round())} '
                      '${AppDates.weekdayLong(stats.bestWeekday!)}',
                      style: text.bodySmall?.copyWith(
                        color: palette.onSurfaceMuted,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 112,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    for (int index = 0; index < 7; index++)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            Container(
                              width: 28,
                              height: displayRates[index] == null
                                  ? 6
                                  : 8 + 76 * displayRates[index]!,
                              decoration: BoxDecoration(
                                // Under three samples the bar keeps its
                                // shape but goes pale: descriptive, not a
                                // claim — the same gate the caption uses.
                                color: displayRates[index] == null
                                    ? palette.surfaceSunken
                                    : requiredByWeekday[index + 1] < 3
                                    ? ramp.accent.withValues(alpha: 0.18)
                                    : ramp.accent.withValues(
                                        alpha:
                                            0.35 + 0.65 * displayRates[index]!,
                                      ),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(8),
                                  topRight: Radius.circular(8),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              AppDates.weekdayLetter(index + 1),
                              style: text.bodySmall?.copyWith(
                                color: palette.onSurfaceMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                AppStrings.streakHistory,
                style: text.labelLarge?.copyWith(
                  color: palette.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (ranges.isEmpty)
                Text(
                  AppStrings.streakHistoryEmpty,
                  style: text.bodySmall?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                )
              else
                for (int index = 0; index < ranges.length; index++) ...<Widget>[
                  if (index > 0) const SizedBox(height: AppSpacing.sm),
                  StreakRangeRow(range: ranges[index], accent: ramp.accent),
                ],
            ],
          ),
        ),
        if (stats.slipDays > 0) ...<Widget>[
          const SizedBox(height: AppSpacing.xl),
          Text(
            '${AppStrings.statSlips}: ${stats.slipDays}',
            style: text.bodySmall?.copyWith(color: palette.danger),
          ),
        ],
      ],
    );
  }
}

/// One figure on a tinted card: label at the top, numeral at the bottom.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    required this.background,
  });

  final String label;
  final String value;
  final String? unit;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return AppSurface(
      fillColor: background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
          ),
          const Spacer(),
          AppNumeral(value: value, unit: unit, scale: AppNumeralScale.lg),
        ],
      ),
    );
  }
}

/// Week / Month / All time as three pills sharing one row.
class StatsPeriodPicker extends StatelessWidget {
  const StatsPeriodPicker({
    super.key,
    required this.period,
    required this.onChanged,
  });

  final StatsPeriod period;
  final ValueChanged<StatsPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final List<String> labels = <String>[
      AppStrings.statPeriodWeek,
      AppStrings.statPeriodMonth,
      AppStrings.statPeriodAll,
    ];

    return Row(
      children: <Widget>[
        for (
          int index = 0;
          index < StatsPeriod.values.length;
          index++
        ) ...<Widget>[
          if (index > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Semantics(
              button: true,
              selected: period == StatsPeriod.values[index],
              label: labels[index],
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => onChanged(StatsPeriod.values[index]),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: period == StatsPeriod.values[index]
                        ? palette.onSurface
                        : palette.surface,
                    borderRadius: AppRadii.pillAll,
                    border: Border.all(
                      color: period == StatsPeriod.values[index]
                          ? palette.onSurface
                          : palette.border,
                      width: AppSizes.hairline,
                    ),
                  ),
                  child: Text(
                    labels[index],
                    style: text.labelLarge?.copyWith(
                      color: period == StatsPeriod.values[index]
                          ? palette.background
                          : palette.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The current month as a grid of discs: done days filled in the habit's
/// colour, today ringed, everything else quiet paper.
class StatsCalendarCard extends StatelessWidget {
  const StatsCalendarCard({
    super.key,
    required this.habit,
    required this.history,
    required this.today,
  });

  final Habit habit;
  final Map<Day, DayLog> history;
  final Day today;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Color accent = context.habitRampFor(habit.hue).accent;

    final Day month = Day(today.year, today.month, 1);
    final int daysInMonth = month.endOfMonth.day;
    final Day firstColumn = month.startOfWeek(kDefaultWeekStartDay);
    final int offset = month.daysSince(firstColumn);
    final int rows = (offset + daysInMonth + 6) ~/ 7;

    // Elapsed counts only days the habit actually asked for — a Mon/Wed/Fri
    // habit on the 11th has had about five chances, not eleven.
    int completed = 0;
    int elapsed = 0;
    for (int dayNumber = 1; dayNumber <= today.day; dayNumber++) {
      final Day day = Day(month.year, month.month, dayNumber);
      if (!ScheduleRules.countsForHistory(habit, day)) {
        continue;
      }
      elapsed++;
      if (habit.isSatisfiedBy(history[day])) {
        completed++;
      }
    }

    return AppSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                '${AppDates.monthLong(month)} ${month.year}',
                style: text.bodyLarge?.copyWith(
                  color: palette.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                AppStrings.elapsedOf(completed, elapsed),
                style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              for (int index = 0; index < 7; index++)
                Expanded(
                  child: Center(
                    child: Text(
                      AppDates.weekdayLetter(index + 1),
                      style: text.labelSmall?.copyWith(
                        color: palette.onSurfaceMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          for (int row = 0; row < rows; row++)
            SizedBox(
              height: 44,
              child: Row(
                children: <Widget>[
                  for (int column = 0; column < 7; column++)
                    Expanded(
                      child: Center(
                        child: _cell(
                          context,
                          firstColumn.addDays(row * 7 + column),
                          offset,
                          daysInMonth,
                          accent,
                          palette,
                          text,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(
    BuildContext context,
    Day day,
    int offset,
    int daysInMonth,
    Color accent,
    AppPalette palette,
    TextTheme text,
  ) {
    // Leading days from the previous month keep their number, muted;
    // trailing cells from the next month are simply not drawn.
    if (day.isBefore(Day(today.year, today.month, 1))) {
      return Text(
        '${day.day}',
        style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
      );
    }
    if (day.day > daysInMonth || day.month != today.month) {
      return const SizedBox.shrink();
    }

    final bool satisfied =
        !day.isAfter(today) && habit.isSatisfiedBy(history[day]);
    final bool isToday = day.isSameDayAs(today);

    return Semantics(
      label: AppStrings.dayCellSemantics(
        AppDates.weekdayLong(day.weekday),
        day.day,
        done: satisfied,
      ),
      excludeSemantics: true,
      child: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: satisfied ? accent : palette.surfaceSunken,
          shape: BoxShape.circle,
          border: isToday
              ? Border.all(
                  color: satisfied ? palette.onSurface : accent,
                  width: 2,
                )
              : null,
        ),
        child: Text(
          '${day.day}',
          style: text.labelLarge?.copyWith(
            color: satisfied ? palette.background : palette.onSurfaceMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// One streak's span and length, with the live one flagged in words.
class StreakRangeRow extends StatelessWidget {
  const StreakRangeRow({super.key, required this.range, required this.accent});

  final StreakRange range;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    String dateOf(Day day) =>
        '${AppDates.ordinal(day.day)} ${AppDates.monthShort(day)}';

    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${dateOf(range.start)} - ${dateOf(range.end)}',
                style: text.bodyLarge?.copyWith(
                  color: palette.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                '${range.isCurrent ? AppStrings.activeStreak : AppStrings.streakWord} '
                '· Started ${dateOf(range.start)} ${range.start.year}',
                style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs,
          ),
          decoration: BoxDecoration(
            color: accent,
            borderRadius: AppRadii.pillAll,
          ),
          child: Text(
            '${range.days} ${AppStrings.days(range.days)}',
            style: text.labelLarge?.copyWith(
              color: palette.background,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class StatisticsEmpty extends StatelessWidget {
  const StatisticsEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Text(
          AppStrings.statEmpty,
          style: text.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
