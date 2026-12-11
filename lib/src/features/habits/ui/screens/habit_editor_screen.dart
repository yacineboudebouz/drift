import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/domain.dart';
import '../state/habit_editor_holder.dart';
import '../state/habit_editor_state.dart';
import '../../data/providers/reminder_providers.dart';
import './categories_screen.dart';
import '../../../../providers/today_provider.dart';
import '../state/habit_save_controller.dart';
import '../widgets/editor_controls.dart';

/// The new-habit form.
///
/// Every value on screen comes from [HabitEditorHolder] and every edit goes back
/// to it. The text controllers exist only because a `TextField` needs one; the
/// holder is still the single owner of the value.
class HabitEditorScreen extends ConsumerStatefulWidget {
  const HabitEditorScreen({super.key, this.habit});

  /// Null when creating. When set, the form opens filled in and saving updates
  /// that habit instead of inserting a new one.
  final Habit? habit;

  @override
  ConsumerState<HabitEditorScreen> createState() => _HabitEditorScreenState();
}

class _HabitEditorScreenState extends ConsumerState<HabitEditorScreen> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _goal;
  late final TextEditingController _unit;
  late final TextEditingController _item;

  @override
  void initState() {
    super.initState();
    // The holder was already prepared by whoever pushed this route — `load` for an
    // edit, `reset` for a new habit. Nothing is mutated here: `initState` runs
    // inside the build phase, and modifying a provider there is not allowed.
    final HabitEditorState form = ref.read(habitEditorHolderProvider);
    _title = TextEditingController(text: form.title);
    _description = TextEditingController(text: form.description);
    _goal = TextEditingController(text: form.countGoalText);
    _unit = TextEditingController(text: form.countUnit);
    _item = TextEditingController();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _goal.dispose();
    _unit.dispose();
    _item.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final HabitEditorState form = ref.watch(habitEditorHolderProvider);
    final HabitEditorHolder holder = ref.read(
      habitEditorHolderProvider.notifier,
    );
    final AsyncValue<void> saving = ref.watch(habitSaveControllerProvider);

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            EditorHeader(
              title: widget.habit == null
                  ? AppStrings.newHabit
                  : AppStrings.editHabit,
              onClose: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                children: <Widget>[
                  const SizedBox(height: AppSpacing.md),
                  EditorTextField(
                    controller: _title,
                    label: AppStrings.fieldName,
                    hint: AppStrings.fieldNameHint,
                    autofocus: true,
                    error: form.showValidation ? form.titleError : null,
                    onChanged: holder.setTitle,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  EditorTextField(
                    controller: _description,
                    label: AppStrings.fieldDescription,
                    hint: AppStrings.fieldDescriptionHint,
                    maxLines: 2,
                    onChanged: holder.setDescription,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  EditorSection(
                    label: AppStrings.sectionColour,
                    child: HueSwatches(
                      selectedHue: form.hue,
                      onSelected: holder.setHue,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  EditorSection(
                    label: AppStrings.sectionIcon,
                    child: IconPicker(
                      selectedIndex: form.iconIndex,
                      onSelected: holder.setIconIndex,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  EditorSection(
                    label: AppStrings.sectionType,
                    hint: form.type == HabitType.build
                        ? AppStrings.typeBuildHint
                        : AppStrings.typeQuitHint,
                    child: ChoiceChips(
                      options: <String>[
                        AppStrings.typeBuild,
                        AppStrings.typeQuit,
                      ],
                      selectedIndex: form.type.index,
                      onSelected: (int index) =>
                          holder.setType(HabitType.values[index]),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  EditorSection(
                    label: AppStrings.sectionFrequency,
                    error: form.showValidation ? form.scheduleError : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        FrequencyChoiceGrid(
                          schedule: form.schedule,
                          onSelected: holder.setFrequencyKind,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        FrequencyDetail(
                          schedule: form.schedule,
                          onToggleWeekday: holder.toggleWeekday,
                          onToggleMonthDay: holder.toggleMonthDay,
                          onQuotaTarget: holder.setQuotaTarget,
                          onQuotaUnit: holder.setQuotaUnit,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  EditorSection(
                    label: AppStrings.sectionTracking,
                    hint: _trackingHint(form.tracking),
                    error: form.tracking == TrackingType.checklist
                        ? (form.showValidation ? form.checklistError : null)
                        : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        ChoiceChips(
                          options: <String>[
                            AppStrings.trackingTick,
                            AppStrings.trackingCount,
                            AppStrings.trackingChecklist,
                          ],
                          selectedIndex: form.tracking.index,
                          onSelected: (int index) =>
                              holder.setTracking(TrackingType.values[index]),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TrackingDetail(
                          form: form,
                          goalController: _goal,
                          unitController: _unit,
                          itemController: _item,
                          holder: holder,
                          onAddItem: () {
                            holder.addChecklistItem(_item.text);
                            _item.clear();
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  EditorSection(
                    label: AppStrings.categories,
                    child: CategoryPicker(
                      selectedId: form.categoryId,
                      onSelected: holder.setCategory,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  EditorSection(
                    label: AppStrings.startDate,
                    hint: AppStrings.startDateHint,
                    child: StartDateRow(
                      day: form.startDay ?? ref.read(todayProvider),
                      isExplicit: form.startDay != null,
                      onPick: _pickStartDay,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  EditorSection(
                    label: AppStrings.remindMe,
                    error: form.reminderDenied
                        ? AppStrings.reminderDenied
                        : null,
                    child: ReminderRow(
                      minuteOfDay: form.reminderMinuteOfDay,
                      onToggle: _toggleReminder,
                      onPickTime: _pickReminderTime,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (saving.hasError) ...<Widget>[
                    Text(
                      AppStrings.saveFailed,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: palette.danger),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  AppButton(
                    label: widget.habit == null
                        ? AppStrings.saveHabit
                        : AppStrings.save,
                    tone: AppButtonTone.accent,
                    isBusy: saving.isLoading,
                    onPressed: form.isValid ? _save : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Turning reminders on asks the system first.
  ///
  /// A switch that flips and then silently never fires is worse than one that
  /// refuses and says why, so a denial reverts the toggle and surfaces the reason.
  Future<void> _toggleReminder(bool enabled) async {
    final HabitEditorHolder holder = ref.read(
      habitEditorHolderProvider.notifier,
    );
    if (!enabled) {
      holder.setReminder(null);
      return;
    }

    final bool granted = await ref
        .read(reminderServiceProvider)
        .ensurePermissions();
    if (!mounted) {
      return;
    }
    if (!granted) {
      holder.denyReminder();
      return;
    }
    await _pickReminderTime();
  }

  /// Choosing when the habit began.
  ///
  /// Bounded to today: a habit cannot have started in the future, and the whole point of the field
  /// is back-dating, not forward-dating.
  Future<void> _pickStartDay() async {
    final Day today = ref.read(todayProvider);
    final Day current = ref.read(habitEditorHolderProvider).startDay ?? today;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      firstDate: DateTime(today.year - 10),
      lastDate: DateTime(today.year, today.month, today.day),
    );
    if (!mounted || picked == null) {
      return;
    }
    ref
        .read(habitEditorHolderProvider.notifier)
        .setStartDay(Day.of(picked), today: today);
  }

  Future<void> _pickReminderTime() async {
    final int initial =
        ref.read(habitEditorHolderProvider).reminderMinuteOfDay ?? 8 * 60;
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    if (!mounted || picked == null) {
      return;
    }
    ref
        .read(habitEditorHolderProvider.notifier)
        .setReminder(
          ReminderRules.minuteOfDayOf(hour: picked.hour, minute: picked.minute),
        );
  }

  Future<void> _save() async {
    final bool saved = await ref
        .read(habitSaveControllerProvider.notifier)
        .save();
    if (!mounted || !saved) {
      return;
    }
    Navigator.of(context).pop();
  }

  String _trackingHint(TrackingType tracking) => switch (tracking) {
    TrackingType.tick => AppStrings.trackingTickHint,
    TrackingType.count => AppStrings.trackingCountHint,
    TrackingType.checklist => AppStrings.trackingChecklistHint,
  };
}

/// Back and title. The save action lives at the bottom of the form, within thumb
/// reach, rather than in this row.
class EditorHeader extends StatelessWidget {
  const EditorHeader({super.key, required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;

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
          Expanded(
            child: Text(
              title,
              style: text.titleLarge?.copyWith(
                color: palette.onSurface,
                fontWeight: FontWeight.w800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// The four schedule shapes, as equal boxes.
class FrequencyChoiceGrid extends StatelessWidget {
  const FrequencyChoiceGrid({
    super.key,
    required this.schedule,
    required this.onSelected,
  });

  final HabitSchedule schedule;
  final ValueChanged<FrequencyChoice> onSelected;

  @override
  Widget build(BuildContext context) {
    final FrequencyChoice current = switch (schedule) {
      EverydaySchedule() => FrequencyChoice.everyday,
      WeekdaySchedule() => FrequencyChoice.weekdays,
      MonthDaySchedule() => FrequencyChoice.monthDays,
      QuotaSchedule() => FrequencyChoice.quota,
    };

    return ChoiceGrid(
      options: <String>[
        AppStrings.freqEveryday,
        AppStrings.freqWeekdays,
        AppStrings.freqMonthDays,
        AppStrings.freqQuota,
      ],
      selectedIndex: current.index,
      onSelected: (int index) => onSelected(FrequencyChoice.values[index]),
    );
  }
}

/// Whatever the chosen schedule needs next.
class FrequencyDetail extends StatelessWidget {
  const FrequencyDetail({
    super.key,
    required this.schedule,
    required this.onToggleWeekday,
    required this.onToggleMonthDay,
    required this.onQuotaTarget,
    required this.onQuotaUnit,
  });

  final HabitSchedule schedule;
  final ValueChanged<int> onToggleWeekday;
  final ValueChanged<int> onToggleMonthDay;
  final ValueChanged<int> onQuotaTarget;
  final ValueChanged<PeriodUnit> onQuotaUnit;

  @override
  Widget build(BuildContext context) {
    switch (schedule) {
      case EverydaySchedule():
        return const SizedBox.shrink();

      case WeekdaySchedule(:final Set<int> weekdays):
        return DayGridPicker(
          values: const <int>[1, 2, 3, 4, 5, 6, 7],
          labels: <String>[
            for (int weekday = 1; weekday <= 7; weekday++)
              AppDates.weekdayLetter(weekday),
          ],
          selected: weekdays,
          onToggle: onToggleWeekday,
        );

      case MonthDaySchedule(:final Set<int> monthDays):
        return DayGridPicker(
          values: List<int>.generate(28, (int index) => index + 1),
          labels: List<String>.generate(28, (int index) => '${index + 1}'),
          selected: monthDays,
          onToggle: onToggleMonthDay,
        );

      case QuotaSchedule(:final int target, :final PeriodUnit unit):
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            NumberStepper(
              value: target,
              onChanged: onQuotaTarget,
              max: 28,
              suffix: unit == PeriodUnit.week
                  ? AppStrings.perWeek
                  : AppStrings.perMonth,
            ),
            const SizedBox(height: AppSpacing.sm),
            ChoiceChips(
              options: <String>[AppStrings.perWeek, AppStrings.perMonth],
              selectedIndex: unit.index,
              useAccentSelection: true,
              onSelected: (int index) => onQuotaUnit(PeriodUnit.values[index]),
            ),
          ],
        );
    }
  }
}

/// The extra fields a tracking mode needs.
class TrackingDetail extends StatelessWidget {
  const TrackingDetail({
    super.key,
    required this.form,
    required this.goalController,
    required this.unitController,
    required this.itemController,
    required this.holder,
    required this.onAddItem,
  });

  final HabitEditorState form;
  final TextEditingController goalController;
  final TextEditingController unitController;
  final TextEditingController itemController;
  final HabitEditorHolder holder;
  final VoidCallback onAddItem;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    switch (form.tracking) {
      case TrackingType.tick:
        return const SizedBox.shrink();

      case TrackingType.count:
        // Goal and unit side by side, each under its own label; the step is
        // a full-width pill under them.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: EditorTextField(
                    controller: goalController,
                    label: AppStrings.fieldGoal,
                    hint: AppStrings.fieldOptional,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    error: form.showValidation ? form.countGoalError : null,
                    onChanged: holder.setCountGoalText,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: EditorTextField(
                    controller: unitController,
                    label: AppStrings.fieldUnit,
                    hint: AppStrings.fieldUnitHint,
                    onChanged: holder.setCountUnit,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            NumberStepper(
              value: form.countStep,
              onChanged: holder.setCountStep,
              max: 100,
              label: AppStrings.fieldStep,
            ),
          ],
        );

      case TrackingType.checklist:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: EditorTextField(
                    controller: itemController,
                    hint: AppStrings.checklistItemHint,
                    onChanged: (_) {},
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  height: 52,
                  child: AppButton(
                    label: AppStrings.checklistAdd,
                    tone: AppButtonTone.accent,
                    expand: false,
                    onPressed: onAddItem,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (form.checklistItems.isEmpty)
              Text(
                AppStrings.checklistEmpty,
                style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
              )
            else
              for (final String item in form.checklistItems)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Semantics(
                    button: true,
                    label: '${AppStrings.remove} $item',
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: () => holder.removeChecklistItem(item),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: AppRadii.mdAll,
                          border: Border.all(
                            color: palette.border,
                            width: AppSizes.hairline,
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.check_box_outline_blank_rounded,
                              size: AppSizes.iconMd,
                              color: palette.accent,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                item,
                                style: text.bodyLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(
                              AppIcons.close,
                              size: 18,
                              color: palette.onSurfaceMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        );
    }
  }
}

/// The reminder control: a switch, and the time it is set for.
///
/// The time is a text action rather than a second control, so the row has one
/// switch and one thing to read. An "off" state is still tappable — that is how you
/// discover the feature.
class ReminderRow extends StatelessWidget {
  const ReminderRow({
    super.key,
    required this.minuteOfDay,
    required this.onToggle,
    required this.onPickTime,
  });

  final int? minuteOfDay;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final bool isOn = minuteOfDay != null;

    return AppSurface(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: isOn
                ? AppTextAction(
                    label: ReminderRules.format(minuteOfDay!),
                    onPressed: onPickTime,
                  )
                : Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.sm),
                    child: Text(
                      AppStrings.reminderOff,
                      style: text.bodyMedium?.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
          ),
          ExcludeSemantics(
            child: Switch(value: isOn, onChanged: onToggle),
          ),
        ],
      ),
    );
  }
}

/// Shows the start date, and opens a picker.
class StartDateRow extends StatelessWidget {
  const StartDateRow({
    super.key,
    required this.day,
    required this.isExplicit,
    required this.onPick,
  });

  final Day day;

  /// False while it is still defaulting to today, so the row can say "Today" rather than a date
  /// the user never chose.
  final bool isExplicit;

  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return AppSurface(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      onTap: onPick,
      child: Row(
        children: <Widget>[
          Icon(AppIcons.calendar, size: AppSizes.iconMd, color: palette.accent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              isExplicit
                  ? '${AppDates.ordinal(day.day)} ${AppDates.monthLong(day)} ${day.year}'
                  : AppStrings.startDateToday,
              style: text.bodyLarge,
            ),
          ),
          Icon(
            AppIcons.chevron,
            size: AppSizes.iconSm,
            color: palette.onSurfaceMuted,
          ),
        ],
      ),
    );
  }
}
