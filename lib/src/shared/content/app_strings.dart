/// Every user-facing string in the app.
///
/// A typed Dart table rather than the usual ARB + generator: generated
/// localisation needs `build_runner`, and keeping the content layer plain means
/// it can be read, grepped and typed-checked without a build step. When a second
/// locale arrives this file becomes the English implementation of an interface
/// and nothing at the call sites changes.
///
/// No widget may contain a literal user-facing string. If a string is missing,
/// adding it here is part of the task.
abstract final class AppStrings {
  static const String appName = 'Drift';

  // Header
  static const String headerToday = 'Today';
  static const String habitScore = 'Habit Score';
  static const String noValue = '—';

  // Filters
  static const String filterAll = 'All';
  static const String filterDue = 'Due';

  /// The empty screen: what would be here, and how to make it appear.
  static const String emptyTitle = 'Nothing to track yet';
  static const String emptyBody =
      'A habit is one thing you do most days. Start with one, and the grid '
      'starts filling itself.';
  static const String emptyAction = 'Add a habit';

  /// Shown when the habit list itself is empty rather than the day.
  static const String dayCompleteTitle = 'Everything done';
  static const String dayCompleteBody = 'Nothing left today. The grid keeps score.';

  // Row copy
  static const String quitHabit = 'Clean';
  static const String markSlip = 'Mark slip';
  static const String undoSlip = 'Undo slip';
  static const String slipped = 'Slipped';
  static const String permitted = 'Done';

  // Failures
  static const String loadFailedTitle = 'Could not open your habits';
  static const String loadFailedBody =
      'The database could not be read. Your data is still on the device.';
  static const String retry = 'Try again';


  // New-habit form
  static const String newHabit = 'New habit';
  static const String editHabit = 'Edit habit';
  static const String edit = 'Edit';
  static const String save = 'Save';
  static const String fieldName = 'Name';
  static const String fieldNameHint = 'Read 20 pages';
  static const String fieldDescription = 'Description';
  static const String fieldOptional = 'Optional';
  static const String sectionColour = 'Colour';
  static const String sectionIcon = 'Icon';
  static const String startDate = 'Start date';
  static const String startDateHint =
      'When you began. Streaks and scores count from here, so back-dating a habit you have '
      'been keeping for a while gives you its real history.';
  static const String startDateToday = 'Today';
  static const String sectionType = 'Type';
  static const String sectionFrequency = 'How often';
  static const String sectionTracking = 'How you track it';
  static const String typeBuild = 'Build';
  static const String typeQuit = 'Quit';
  static const String typeBuildHint = 'Do it regularly. Tap to mark the day done.';
  static const String typeQuitHint =
      'Clean by default. Only mark the days you slip.';
  static const String freqEveryday = 'Every day';
  static const String freqWeekdays = 'Days of the week';
  static const String freqMonthDays = 'Days of the month';
  static const String freqQuota = 'A few times';
  static const String trackingTick = 'Tap';
  static const String trackingCount = 'Count';
  static const String trackingChecklist = 'Checklist';
  static const String trackingTickHint = 'Tap once to mark the day done.';
  static const String trackingCountHint =
      'Each tap adds your step. The day is done at the goal.';
  static const String trackingChecklistHint =
      'The day is done when every item is ticked.';
  static const String fieldGoal = 'Daily goal';
  static const String fieldUnit = 'Unit';
  static const String fieldUnitHint = 'pages, km, minutes';
  static const String fieldStep = 'Each tap adds';
  static const String remindMe = 'Remind me';
  static const String reminderOff = 'Off';
  static const String reminderBody = 'A minute for your habit.';
  static const String reminderChannelName = 'Habit reminders';
  static const String reminderChannelDescription =
      'Daily reminders for the habits you set them on.';
  static const String reminderDenied =
      'Notifications are switched off for Drift. Turn them on in system settings to '
      'use reminders.';
  static const String reminderPickTime = 'Time';
  static const String checklistItemHint = 'Item name';
  static const String checklistAdd = 'Add';
  static const String checklistEmpty = 'No items yet';
  static const String perWeek = 'times a week';
  static const String perMonth = 'times a month';

  // Validation
  static const String validationTitle = 'Give it a name';
  static const String validationWeekdays = 'Pick at least one day';
  static const String validationMonthDays = 'Pick at least one day of the month';
  static const String validationQuota = 'Pick a number of times';
  static const String validationGoal = 'Use a whole number above zero';
  static const String validationChecklist = 'Add at least one item';

  // Save failure
  static const String saveFailed = 'Could not save. Nothing was changed.';


  // Habit detail
  static const String detailStreak = 'Current streak';
  static const String detailBest = 'Best streak';
  static const String detailScore = 'Score';
  static const String detailHistory = 'History';
  static const String detailArchive = 'Archive';
  static const String detailDelete = 'Delete';
  static const String detailNotFound = 'This habit is gone';
  static const String detailNotFoundBody =
      'It was deleted, or archived from another screen.';
  static const String detailChecklistHint = 'Tap an item to tick it';
  static const String detailCountHint = 'Each tap adds one step';
  static const String detailQuitHint = 'Clean by default. Report a slip below.';
  static const String deleteTitle = 'Delete this habit?';
  static const String deleteBody =
      'Its history goes with it. This cannot be undone.';
  static const String cancel = 'Cancel';
  static const String gotIt = 'Got it';

  // Score explainer
  static const String scoreTitle = 'What is Habit Score?';
  static const List<String> scoreParagraphs = <String>[
    'A score, not a streak. A streak asks how long since you last broke it — one missed '
        'day erases four months. This asks how strong the habit is right now.',
    'Recent days count more than old ones, so getting back on track pulls the number up '
        'within days, while a good month behind you keeps it steady.',
    'Days the habit was not scheduled are left out of both sides. A Monday habit is not '
        'punished for Tuesday.',
    'A flexible quota — three times a week — has no daily target to measure against, so '
        'it shows no score here. Its streak is what to watch.',
  ];
  static const String scoreFootnote =
      'Between 0 and 100. It grows fast at first and takes steady effort to keep rising.';
  static const String streakVsScore = 'Streak and score';
  static const String archive = 'Archive';
  static const String appearance = 'Appearance';
  static const String appearanceDark = 'Dark';
  static const String appearanceLight = 'Light';
  static const String appearanceSystem = 'System';
  static const String archiveEmpty = 'Nothing archived';
  static const String archiveEmptyBody =
      'Archived habits keep their history and can come back at any time.';
  static const String offDay = 'Not scheduled';
  static const String statusDone = 'Done';
  static const String statusPartial = 'Partial';
  static const String statusMissed = 'Missed';
  static const String statusClean = 'Clean';
  static const String statusSlipped = 'Slipped';
  static const String milestones = 'Milestones';
  static const String achievements = 'Achievements';
  static const String allBadgesEarned = 'Every badge earned.';
  static String ofBadges(int total) => 'of $total badges';
  static String daysToBadge(int days) =>
      days == 1 ? 'One day to the next badge' : '$days days to the next badge';
  static const String notes = 'Notes';
  static const String categories = 'Categories';
  static const String settings = 'Settings';
  static const String layout = 'Layout';
  static const String layoutList = 'List';
  static const String layoutGrid = 'Grid';
  static const String layoutAgenda = 'Agenda';
  static const String shareProgress = 'Share Progress';
  static const String habitsColumn = 'Habits';
  static const String shareCardTone = 'Card tone';
  static const String shareCard = 'Share a card';
  static const String shareCardBody =
      'A picture of this month. Nothing leaves the device until you share it.';
  static const String shareCardEmpty =
      'Nothing recorded this month yet, so the card would be blank.';
  static const String share = 'Share';
  static const String previous = '‹';
  static const String next = '›';
  static const String sharePeriodMonth = 'Month';
  static const String sharePeriodYear = 'Year';
  static const String shareYearCaption = 'A year of it';
  static const String shareChooseHabits = 'Habits on the card';
  static const String sharePickAll = 'All';
  static const String sharePickNone = 'None';
  static String shareHabits(int count) => 'Habits $count';
  static String shareCardFooter(int count) =>
      count == 1 ? '1 habit' : '$count habits';
  static const String shareFailed = 'Could not make the image.';
  static const String backup = 'Backup';
  static const String backupBody =
      'Backups are files on this device. Nothing is uploaded anywhere.';
  static const String backupNow = 'Back up now';
  static const String restore = 'Restore';
  static const String backupSubject = 'Drift backup';
  static const String backupNothing = 'Nothing to back up yet.';
  static const String backupNone = 'No backups found on this device.';
  static const String restoreTitle = 'Restore from a backup?';
  static const String restoreBody =
      'This replaces everything on this device with the newest backup. Anything '
      'recorded since it was made is lost.';
  static const String restoreDone = 'Restored.';
  static String backupMade(String file) => 'Saved $file';
  static String backupFailed(String reason) => 'Could not finish: $reason';
  static const String categoryNone = 'None';
  static const String categoryNew = 'New category';
  static const String categoryNameHint = 'Name';
  static const String categoryEmpty = 'No categories yet';
  static const String categoryEmptyBody =
      'Group habits by area — health, work, home — without changing how they behave.';
  static const String categoryDuplicate = 'That name is already used.';
  static const String categoryDeleteTitle = 'Delete this category?';
  static const String categoryDeleteBody =
      'The habits filed under it are kept and become unfiled.';
  static const String statistics = 'Statistics';
  static const String statCompletion = 'Completion rate';
  static const String statDaysKept = 'Days kept';
  static const String statBestDay = 'Best day';
  static const String statBestStreak = 'Best streak';
  static const String statSlips = 'Slips';
  static const String statMonths = 'By month';
  static const String statWeekdays = 'By weekday';
  static const String statTrend = 'Last two weeks';
  static const String statTrendEmpty = 'Not enough history yet.';
  static const String statEmpty =
      'Nothing to measure yet. Statistics appear once this habit has a few days.';
  static String statOfDays(int completed, int required) =>
      '$completed of $required days';
  static const String noteHint = 'What happened?';
  static const String noteAdd = 'Add';
  static const String noteAddPhoto = 'Photo';
  static const String noteAddVoice = 'Voice';
  static const String newNote = 'New note';
  static const String noteHintLong =
      'What happened? How did it feel? Anything worth remembering.';
  static const String voiceRecording = 'Listening';
  static const String voiceDone = 'Use this recording';
  static const String voiceUnavailable =
      'The microphone is not available. Check the permission in system settings.';
  static const String noteStop = 'Stop';
  static const String notePlay = 'Play';
  static const String notePlaying = 'Playing';
  static const String noteEmpty = 'Nothing written yet.';
  static const String noteDelete = 'Delete';
  static const String noteFailed = 'Could not save that note.';
  static const String milestonesEmpty =
      'Milestones appear here as your streaks grow.';
  static const String milestoneStarted = 'Started tracking';
  static const String milestoneSlip = 'Slipped';
  static const String milestoneNote = 'Wrote a note';
  static const String milestonePhoto = 'Added a photo';
  static const String milestoneVoice = 'Recorded a voice note';
  static const String milestonePerfectMonth = 'A perfect month';
  static String milestoneStreak(int days) =>
      days == 1 ? '1 day streak unlocked' : '$days day streak unlocked';
  static String milestoneComeback(int days) =>
      days == 1 ? 'Back after a day off' : 'Back after $days days off';
  static String milestoneMonthDays(int days) => 'Every day, $days of them';

  /// The unit beside a hero figure: "day" / "days".
  static String days(int count) => count == 1 ? 'day' : 'days';

  /// "1 day streak" / "12 day streak".
  static String streakDays(int days) =>
      days == 1 ? '1 day streak' : '$days day streak';

  /// "3 of 5 today".
  static String countProgress(int current, int goal) =>
      '$current of $goal today';

  /// "2 of 4 items".
  static String checklistProgress(int done, int total) => '$done of $total items';

  /// "2 of 3 this week".
  static String quotaProgress(int done, int target, String period) =>
      '$done of $target $period';

  /// Accessible label for a day cell, e.g. "Thursday 10 December, done".
  static String dayCellSemantics(String weekday, int day, {required bool done}) =>
      '$weekday $day, ${done ? 'done' : 'not done'}';
}
