import 'package:flutter/material.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../domain/domain.dart';

/// Opens the check-days calendar and returns the days picked in it.
///
/// Null when cancelled. What the caller does with the set depends on the
/// habit: a tick habit marks every picked day done in one write; any other
/// habit takes the single picked day as its focused day, because a count or
/// checklist day cannot be marked done by fiat.
Future<Set<Day>?> showCheckDaysSheet(
  BuildContext context, {
  required HabitDayEntry entry,
  required Day focusedDay,
}) {
  return showModalBottomSheet<Set<Day>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.palette.background,
    builder: (BuildContext sheetContext) => CheckDaysSheet(
      entry: entry,
      focusedDay: focusedDay,
      onConfirm: (Set<Day> days) => Navigator.of(sheetContext).pop(days),
      onCancel: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

/// A month calendar for checking past days — several at once, then confirm.
///
/// Back-filling is a batch job in real life (\"I missed Mon–Fri, catch me
/// up\"), and a one-day-at-a-time picker makes exactly that job seven round
/// trips. So tick habits multi-select here and commit once; every other
/// tracking type single-selects and lets the screen's action apply to the
/// picked day. Days already done are drawn done and, in multi-select, cannot
/// be picked — confirming adds checks, it never removes them. Days after
/// today, before [ScheduleRules.earliestCheckableDay], and in the months
/// neighbouring the visible one are not tappable.
class CheckDaysSheet extends StatefulWidget {
  const CheckDaysSheet({
    super.key,
    required this.entry,
    required this.focusedDay,
    required this.onConfirm,
    required this.onCancel,
  });

  /// Today's entry: carries the habit, its loaded history, and today itself.
  final HabitDayEntry entry;

  /// The day focused when the sheet opened; pre-selected in single mode.
  final Day focusedDay;

  final ValueChanged<Set<Day>> onConfirm;
  final VoidCallback onCancel;

  @override
  State<CheckDaysSheet> createState() => _CheckDaysSheetState();
}

class _CheckDaysSheetState extends State<CheckDaysSheet> {
  /// First day of the visible month.
  late Day _month;

  late final Set<Day> _selected;

  Day get _today => widget.entry.historyEnd;

  Day get _first => ScheduleRules.earliestCheckableDay(
    habit: widget.entry.habit,
    today: _today,
  );

  /// Multi-select is the tick habit's batch path; everything else focuses a
  /// single day for the action below the sheet to act on.
  bool get _isMulti =>
      widget.entry.habit.tracking == TrackingType.tick &&
      !widget.entry.habit.isQuit;

  bool _isDone(Day day) =>
      widget.entry.habit.isSatisfiedBy(widget.entry.history[day]);

  bool _canSelect(Day day, bool inMonth) {
    if (!inMonth || day.isAfter(_today) || day.isBefore(_first)) {
      return false;
    }
    return !_isMulti || !_isDone(day);
  }

  void _toggle(Day day) {
    setState(() {
      if (!_isMulti) {
        _selected
          ..clear()
          ..add(day);
      } else if (!_selected.remove(day)) {
        _selected.add(day);
      }
    });
  }

  void _shiftMonth(int delta) {
    setState(() => _month = Day(_month.year, _month.month + delta, 1));
  }

  @override
  void initState() {
    super.initState();
    _month = Day(widget.focusedDay.year, widget.focusedDay.month, 1);
    _selected = _isMulti ? <Day>{} : <Day>{widget.focusedDay};
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Day gridStart = _month.startOfWeek(kDefaultWeekStartDay);
    final bool canGoBack = _month.isAfter(Day(_first.year, _first.month, 1));
    final bool canGoForward = _month.isBefore(
      Day(_today.year, _today.month, 1),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(AppStrings.detailCheckOtherDates, style: text.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _isMulti
                  ? AppStrings.checkDaysHintMulti
                  : AppStrings.checkDaysHintSingle,
              style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: AppRadii.xlAll,
                border: Border.all(
                  color: palette.border,
                  width: AppSizes.hairline,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      MonthNavButton(
                        icon: AppIcons.chevronLeft,
                        label: AppStrings.previousMonth,
                        isEnabled: canGoBack,
                        onTap: () => _shiftMonth(-1),
                      ),
                      Expanded(
                        child: Text(
                          '${AppDates.monthLong(_month)} ${_month.year}',
                          textAlign: TextAlign.center,
                          style: text.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      MonthNavButton(
                        icon: AppIcons.chevron,
                        label: AppStrings.nextMonth,
                        isEnabled: canGoForward,
                        onTap: () => _shiftMonth(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: List<Widget>.generate(
                      7,
                      (int index) => Expanded(
                        child: Center(
                          child: Text(
                            AppDates.weekdayLetter(index + 1),
                            style: text.labelSmall?.copyWith(
                              color: palette.onSurfaceMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  for (int row = 0; row < 6; row++)
                    Row(
                      children: List<Widget>.generate(7, (int column) {
                        final Day day = gridStart.addDays(row * 7 + column);
                        return Expanded(
                          child: CheckDayCell(
                            day: day,
                            isInMonth: day.month == _month.month,
                            isSelected: _selected.contains(day),
                            isDone: _isDone(day),
                            isToday: day.isSameDayAs(_today),
                            canSelect: _canSelect(
                              day,
                              day.month == _month.month &&
                                  day.year == _month.year,
                            ),
                            accent: palette.accent,
                            doneColour: context
                                .habitRampFor(widget.entry.habit.hue)
                                .stepAt(1),
                            onTap: () => _toggle(day),
                          ),
                        );
                      }),
                    ),
                ],
              ),
            ),
            if (_isMulti) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              CheckDaysLegend(
                accent: palette.accent,
                doneColour: context
                    .habitRampFor(widget.entry.habit.hue)
                    .stepAt(1),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    AppStrings.checkDaysSelected(_selected.length),
                    style: text.labelLarge?.copyWith(
                      color: palette.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: AppStrings.cancel,
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: widget.onCancel,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: AppRadii.pillAll,
                        border: Border.all(
                          color: palette.border,
                          width: AppSizes.hairline,
                        ),
                      ),
                      child: Text(
                        AppStrings.cancel,
                        style: text.bodyLarge?.copyWith(
                          color: palette.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Semantics(
                  button: true,
                  enabled: _selected.isNotEmpty,
                  label: AppStrings.confirm,
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: _selected.isEmpty
                        ? null
                        : () => widget.onConfirm(Set<Day>.of(_selected)),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _selected.isEmpty
                            ? palette.surfaceSunken
                            : palette.accent,
                        borderRadius: AppRadii.pillAll,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            AppIcons.check,
                            size: 16,
                            color: _selected.isEmpty
                                ? palette.onSurface
                                : palette.onAccent,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            AppStrings.confirm,
                            style: text.bodyLarge?.copyWith(
                              color: _selected.isEmpty
                                  ? palette.onSurface
                                  : palette.onAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One day in the calendar: a filled disc when selected, the habit's tint
/// when already done, a ring on today. Disabled days keep their number
/// visible but muted — the month's shape should not change around them.
class CheckDayCell extends StatelessWidget {
  const CheckDayCell({
    super.key,
    required this.day,
    required this.isInMonth,
    required this.isSelected,
    required this.isDone,
    required this.isToday,
    required this.canSelect,
    required this.accent,
    required this.doneColour,
    required this.onTap,
  });

  final Day day;
  final bool isInMonth;
  final bool isSelected;
  final bool isDone;
  final bool isToday;
  final bool canSelect;
  final Color accent;

  /// The habit colour's second step: the pastel a done day is filled with.
  final Color doneColour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final Color fill = isSelected
        ? accent
        : isDone && isInMonth
        ? doneColour
        : const Color(0x00000000);
    final Color label = !isInMonth || (!canSelect && !isSelected && !isDone)
        ? palette.onSurfaceDisabled
        : isSelected
        ? palette.background
        : isDone
        ? accent
        : palette.onSurface;

    return Semantics(
      button: canSelect,
      selected: isSelected,
      enabled: canSelect,
      label: AppStrings.dayCellSemantics(
        AppDates.weekdayLong(day.weekday),
        day.day,
        done: isDone && isInMonth,
      ),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: canSelect ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                border: isToday && !isSelected
                    ? Border.all(color: palette.accent, width: 2)
                    : null,
              ),
              child: Center(
                child: Text(
                  '${day.day}',
                  style: text.bodyLarge?.copyWith(
                    color: label,
                    fontWeight: isToday ? FontWeight.w600 : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the two fills mean, in the sheet's own colours rather than words
/// about colours.
class CheckDaysLegend extends StatelessWidget {
  const CheckDaysLegend({
    super.key,
    required this.accent,
    required this.doneColour,
  });

  final Color accent;
  final Color doneColour;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Color muted = context.palette.onSurface;

    return Row(
      children: <Widget>[
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          AppStrings.checkDaysLegendSelected,
          style: text.bodySmall?.copyWith(color: muted),
        ),
        const SizedBox(width: AppSpacing.md),
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: doneColour, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          AppStrings.statusDone,
          style: text.bodySmall?.copyWith(color: muted),
        ),
      ],
    );
  }
}

/// The month-stepper at the head of the calendar. Null [onTap] renders the
/// arrow disabled in place, so the header never jumps when a bound is hit.
class MonthNavButton extends StatelessWidget {
  const MonthNavButton({
    super.key,
    required this.icon,
    required this.label,
    required this.isEnabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: isEnabled ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: AppSizes.tapTarget,
          height: AppSizes.tapTarget,
          child: Center(
            child: Icon(
              icon,
              size: AppSizes.iconLg,
              color: isEnabled ? palette.onSurface : palette.onSurfaceDisabled,
            ),
          ),
        ),
      ),
    );
  }
}
