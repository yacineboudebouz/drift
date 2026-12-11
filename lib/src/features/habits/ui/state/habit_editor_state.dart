import '../../../../shared/content/app_strings.dart';
import '../../domain/domain.dart';

/// The new-habit form: its fields, its errors, and whether it can be submitted.
///
/// Errors are **getters, not stored fields**. A stored error is derived state
/// that can disagree with the value it describes — the classic "button enabled
/// but the field is invalid" bug. `showValidation` is the only thing that is
/// stored, and it only decides whether an error is *spoken*, never whether it
/// exists.
final class HabitEditorState {
  const HabitEditorState({
    this.editingHabitId,
    this.editingStartDay,
    this.title = '',
    this.description = '',
    this.hue = 224,
    this.iconIndex = 0,
    this.type = HabitType.build,
    this.tracking = TrackingType.tick,
    this.schedule = const EverydaySchedule(),
    this.countGoalText = '',
    this.countUnit = '',
    this.countStep = 1,
    this.checklistItems = const <String>[],
    this.categoryId,
    this.startDay,
    this.reminderMinuteOfDay,
    this.reminderDenied = false,
    this.showValidation = false,
  });

  /// Set when editing an existing habit, null when creating one.
  ///
  /// The id and the start day travel together because both must be preserved: a
  /// save must update the row, not insert a second one, and it must not move the
  /// day the habit's history begins.
  final String? editingHabitId;

  final Day? editingStartDay;

  bool get isEditing => editingHabitId != null;

  final String title;
  final String description;

  /// Hue in degrees. The colour ramp is derived from it at paint time.
  final double hue;

  /// Index into [AppHabitIcons.all]. Append-only, so a stored index keeps its glyph.
  final int iconIndex;

  final HabitType type;
  final TrackingType tracking;

  /// The schedule itself, mutated as the user picks days. Storing the domain
  /// type rather than a UI enum means there is no second representation to keep
  /// in sync and no switch to forget when a fifth schedule arrives.
  final HabitSchedule schedule;

  /// Kept as text because a text field's empty state and a number's zero are
  /// different answers.
  final String countGoalText;

  final String countUnit;
  final int countStep;
  final List<String> checklistItems;

  /// Which category the habit is filed under. Null means unfiled.
  final String? categoryId;

  /// When the habit began. Null means today, for a new habit.
  ///
  /// Explicit rather than implied: a habit you have been doing for a month should not report a
  /// one-day streak because the app was installed today. It is also what makes browsing back
  /// meaningful — streaks, score and the week ring all take their window from this day.
  final Day? startDay;

  /// Daily reminder in minutes from local midnight. Null means off.
  final int? reminderMinuteOfDay;

  /// Set when the user turned reminders on and the system said no. Shown once, then
  /// cleared the next time they try.
  final bool reminderDenied;

  /// Set once the user has tried to save, so a pristine form does not scold.
  final bool showValidation;

  HabitEditorState copyWith({
    String? editingHabitId,
    Day? editingStartDay,
    String? title,
    String? description,
    double? hue,
    int? iconIndex,
    HabitType? type,
    TrackingType? tracking,
    HabitSchedule? schedule,
    String? countGoalText,
    String? countUnit,
    int? countStep,
    List<String>? checklistItems,
    String? categoryId,
    bool clearCategory = false,
    Day? startDay,
    int? reminderMinuteOfDay,
    bool clearReminder = false,
    bool? reminderDenied,
    bool? showValidation,
  }) => HabitEditorState(
    editingHabitId: editingHabitId ?? this.editingHabitId,
    editingStartDay: editingStartDay ?? this.editingStartDay,
    title: title ?? this.title,
    description: description ?? this.description,
    hue: hue ?? this.hue,
    iconIndex: iconIndex ?? this.iconIndex,
    type: type ?? this.type,
    tracking: tracking ?? this.tracking,
    schedule: schedule ?? this.schedule,
    countGoalText: countGoalText ?? this.countGoalText,
    countUnit: countUnit ?? this.countUnit,
    countStep: countStep ?? this.countStep,
    checklistItems: checklistItems ?? this.checklistItems,
    categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
    // Two flags rather than a nullable field: "leave it alone" and "turn it off" are
    // different intents, and `null` cannot express both.
    startDay: startDay ?? this.startDay,
    reminderMinuteOfDay: clearReminder
        ? null
        : (reminderMinuteOfDay ?? this.reminderMinuteOfDay),
    reminderDenied: reminderDenied ?? this.reminderDenied,
    showValidation: showValidation ?? this.showValidation,
  );

  /// A title is required; nothing else about it is policed.
  String? get titleError =>
      title.trim().isEmpty ? AppStrings.validationTitle : null;

  /// A schedule must actually schedule something.
  String? get scheduleError => switch (schedule) {
    EverydaySchedule() => null,
    WeekdaySchedule(:final Set<int> weekdays) =>
      weekdays.isEmpty ? AppStrings.validationWeekdays : null,
    MonthDaySchedule(:final Set<int> monthDays) =>
      monthDays.isEmpty ? AppStrings.validationMonthDays : null,
    QuotaSchedule(:final int target) =>
      target < 1 ? AppStrings.validationQuota : null,
  };

  /// A goal is optional, but if given it must be a positive whole number.
  String? get countGoalError {
    if (tracking != TrackingType.count) {
      return null;
    }
    final String trimmed = countGoalText.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final int? value = int.tryParse(trimmed);
    return (value == null || value < 1) ? AppStrings.validationGoal : null;
  }

  /// A checklist with no items can never be completed, so it is not a valid
  /// habit to create.
  String? get checklistError =>
      tracking == TrackingType.checklist && checklistItems.isEmpty
      ? AppStrings.validationChecklist
      : null;

  /// Whether the form can be submitted. The button and the action read the same
  /// value, so they cannot disagree.
  bool get isValid =>
      titleError == null &&
      scheduleError == null &&
      countGoalError == null &&
      checklistError == null;

  /// The daily goal, or null when the habit is not counted or the goal is blank.
  int? get countGoal => int.tryParse(countGoalText.trim());

  /// Assembles the domain object.
  ///
  /// Lives here rather than in the controller so the exact result of the form can
  /// be asserted in a unit test without a widget or a database.
  Habit toHabit({required String id, required Day startDay}) => Habit(
    id: id,
    title: title.trim(),
    description: description.trim(),
    type: type,
    tracking: tracking,
    schedule: schedule,
    hue: hue,
    iconIndex: iconIndex,
    startDay: startDay,
    countGoal: tracking == TrackingType.count ? countGoal : null,
    countUnit: tracking == TrackingType.count ? countUnit.trim() : '',
    countStep: countStep < 1 ? 1 : countStep,
    categoryId: categoryId,
    checklistItemIds: tracking == TrackingType.checklist
        ? checklistItems
        : const <String>[],
    reminderMinuteOfDay: reminderMinuteOfDay,
  );
}
