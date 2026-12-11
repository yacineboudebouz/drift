import './app_locale.dart';
import './app_strings_ar.dart';
import './app_strings_es.dart';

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
  /// The non-English tables. English is the fallback literal on each
  /// getter below, so a missing translation can never blank a label.
  static final Map<AppLocale, Map<String, Object>> _translations =
      <AppLocale, Map<String, Object>>{
        AppLocale.ar: appStringsAr,
        AppLocale.es: appStringsEs,
      };

  static String _t(String key, String fallback) =>
      _translations[AppLocaleScope.current]?[key] as String? ?? fallback;

  static List<String> _lt(String key, List<String> fallback) =>
      _translations[AppLocaleScope.current]?[key] as List<String>? ?? fallback;

  static String get appName => _t('appName', 'Drift');

  static String get headerToday => _t('headerToday', 'Today');

  static String get habitScore => _t('habitScore', 'Habit Score');

  static String get noValue => _t('noValue', '—');

  static String get filterAll => _t('filterAll', 'All');

  static String get filterDue => _t('filterDue', 'Due');

  static String get emptyTitle => _t('emptyTitle', 'Nothing to track yet');

  static String get emptyBody => _t(
    'emptyBody',
    'A habit is one thing you do most days. Start with one, and the grid '
        'starts filling itself.',
  );

  static String get emptyAction => _t('emptyAction', 'Add a habit');

  static String get dayCompleteTitle =>
      _t('dayCompleteTitle', 'Everything done');

  static String get dayCompleteBody =>
      _t('dayCompleteBody', 'Nothing left today. The grid keeps score.');

  static String get quitHabit => _t('quitHabit', 'Clean');

  static String get markSlip => _t('markSlip', 'Mark slip');

  static String get undoSlip => _t('undoSlip', 'Undo slip');

  static String get slipped => _t('slipped', 'Slipped');

  static String get permitted => _t('permitted', 'Done');

  static String get loadFailedTitle =>
      _t('loadFailedTitle', 'Could not open your habits');

  static String get loadFailedBody => _t(
    'loadFailedBody',
    'The database could not be read. Your data is still on the device.',
  );

  static String get retry => _t('retry', 'Try again');

  static String get newHabit => _t('newHabit', 'New habit');

  static String get editHabit => _t('editHabit', 'Edit habit');

  static String get edit => _t('edit', 'Edit');

  static String get save => _t('save', 'Save');

  static String get saveHabit => _t('saveHabit', 'Save habit');

  static String get fieldDescriptionHint =>
      _t('fieldDescriptionHint', 'Optional note or cue (e.g. before bed)');

  static String get addCategory => _t('addCategory', 'Add');

  static String get remove => _t('remove', 'Remove');

  static String get fieldName => _t('fieldName', 'Name');

  static String get fieldNameHint => _t('fieldNameHint', 'Read 20 pages');

  static String get fieldDescription => _t('fieldDescription', 'Description');

  static String get fieldOptional => _t('fieldOptional', 'Optional');

  static String get sectionColour => _t('sectionColour', 'Colour');

  static String get sectionIcon => _t('sectionIcon', 'Icon');

  static String get startDate => _t('startDate', 'Start date');

  static String get startDateHint => _t(
    'startDateHint',
    'When you began. Streaks and scores count from here, so back-dating a habit you have '
        'been keeping for a while gives you its real history.',
  );

  static String get startDateToday => _t('startDateToday', 'Today');

  static String get sectionType => _t('sectionType', 'Type');

  static String get sectionFrequency => _t('sectionFrequency', 'How often');

  static String get sectionTracking =>
      _t('sectionTracking', 'How you track it');

  static String get typeBuild => _t('typeBuild', 'Build');

  static String get typeQuit => _t('typeQuit', 'Quit');

  static String get typeBuildHint =>
      _t('typeBuildHint', 'Do it regularly. Tap to mark the day done.');

  static String get typeQuitHint =>
      _t('typeQuitHint', 'Clean by default. Only mark the days you slip.');

  static String get freqEveryday => _t('freqEveryday', 'Every day');

  static String get freqWeekdays => _t('freqWeekdays', 'Days of the week');

  static String get freqMonthDays => _t('freqMonthDays', 'Days of the month');

  static String get freqQuota => _t('freqQuota', 'A few times');

  static String get trackingTick => _t('trackingTick', 'Tap');

  static String get trackingCount => _t('trackingCount', 'Count');

  static String get trackingChecklist => _t('trackingChecklist', 'Checklist');

  static String get trackingTickHint =>
      _t('trackingTickHint', 'Tap once to mark the day done.');

  static String get trackingCountHint => _t(
    'trackingCountHint',
    'Each tap adds your step. The day is done at the goal.',
  );

  static String get trackingChecklistHint =>
      _t('trackingChecklistHint', 'The day is done when every item is ticked.');

  static String get fieldGoal => _t('fieldGoal', 'Daily goal');

  static String get fieldUnit => _t('fieldUnit', 'Unit');

  static String get fieldUnitHint => _t('fieldUnitHint', 'pages, km, minutes');

  static String get fieldStep => _t('fieldStep', 'Each tap adds');

  static String get remindMe => _t('remindMe', 'Remind me');

  static String get reminderOff => _t('reminderOff', 'Off');

  static String get reminderBody =>
      _t('reminderBody', 'A minute for your habit.');

  static String get reminderChannelName =>
      _t('reminderChannelName', 'Habit reminders');

  static String get reminderChannelDescription => _t(
    'reminderChannelDescription',
    'Daily reminders for the habits you set them on.',
  );

  static String get reminderDenied => _t(
    'reminderDenied',
    'Notifications are switched off for Drift. Turn them on in system settings to '
        'use reminders.',
  );

  static String get reminderPickTime => _t('reminderPickTime', 'Time');

  static String get checklistItemHint => _t('checklistItemHint', 'Item name');

  static String get checklistAdd => _t('checklistAdd', 'Add');

  static String get checklistEmpty => _t('checklistEmpty', 'No items yet');

  static String get perWeek => _t('perWeek', 'times a week');

  static String get perMonth => _t('perMonth', 'times a month');

  static String get validationTitle => _t('validationTitle', 'Give it a name');

  static String get validationWeekdays =>
      _t('validationWeekdays', 'Pick at least one day');

  static String get validationMonthDays =>
      _t('validationMonthDays', 'Pick at least one day of the month');

  static String get validationQuota =>
      _t('validationQuota', 'Pick a number of times');

  static String get validationGoal =>
      _t('validationGoal', 'Use a whole number above zero');

  static String get validationChecklist =>
      _t('validationChecklist', 'Add at least one item');

  static String get saveFailed =>
      _t('saveFailed', 'Could not save. Nothing was changed.');

  static String get detailStreak => _t('detailStreak', 'Current streak');

  static String get detailBest => _t('detailBest', 'Best streak');

  static String get detailScore => _t('detailScore', 'Score');

  static String get detailHistory => _t('detailHistory', 'History');

  static String get detailArchive => _t('detailArchive', 'Archive');

  static String get detailDelete => _t('detailDelete', 'Delete');

  static String get detailNotFound =>
      _t('detailNotFound', 'This habit is gone');

  static String get detailNotFoundBody => _t(
    'detailNotFoundBody',
    'It was deleted, or archived from another screen.',
  );

  static String get detailChecklistHint =>
      _t('detailChecklistHint', 'Tap an item to tick it');

  static String get detailCountHint =>
      _t('detailCountHint', 'Each tap adds one step');

  static String get detailQuitHint =>
      _t('detailQuitHint', 'Clean by default. Report a slip below.');

  static String get detailCheckOtherDates =>
      _t('detailCheckOtherDates', 'Check other dates');

  static String get checkDaysHintMulti => _t(
    'checkDaysHintMulti',
    'Tap the days you did it, then confirm. Already-done days stay as they are.',
  );

  static String get checkDaysHintSingle => _t(
    'checkDaysHintSingle',
    'Pick a day — the action below will apply to it.',
  );

  static String get checkDaysLegendSelected =>
      _t('checkDaysLegendSelected', 'Selected');

  static String get previousMonth => _t('previousMonth', 'Previous month');

  static String get nextMonth => _t('nextMonth', 'Next month');

  static String checkDaysSelected(int count) =>
      switch (AppLocaleScope.current) {
        AppLocale.en => count == 1 ? '1 day selected' : '$count days selected',
        AppLocale.es =>
          count == 1 ? '1 día seleccionado' : '$count días seleccionados',
        AppLocale.ar =>
          count == 0
              ? 'لم يُختر شيء'
              : count == 1
              ? 'يوم واحد مختار'
              : count == 2
              ? 'يومان مختاران'
              : '$count ${days(count)} مختارة',
      };

  static String get detailBackToToday => _t('detailBackToToday', 'Today');

  static String get detailBeforeStartHint => _t(
    'detailBeforeStartHint',
    'Before this habit began — checking it extends its history.',
  );

  static String get deleteTitle => _t('deleteTitle', 'Delete this habit?');

  static String get deleteBody =>
      _t('deleteBody', 'Its history goes with it. This cannot be undone.');

  static String get cancel => _t('cancel', 'Cancel');

  static String get confirm => _t('confirm', 'Confirm');

  static String get gotIt => _t('gotIt', 'Got it');

  static String get scoreTitle => _t('scoreTitle', 'What is Habit Score?');

  static List<String> get scoreParagraphs => _lt('scoreParagraphs', <String>[
    'A score, not a streak. A streak asks how long since you last broke it — one missed '
        'day erases four months. This asks how strong the habit is right now.',
    'Recent days count more than old ones, so getting back on track pulls the number up '
        'within days, while a good month behind you keeps it steady.',
    'Days the habit was not scheduled are left out of both sides. A Monday habit is not '
        'punished for Tuesday.',
    'A flexible quota — three times a week — has no daily target to measure against, so '
        'it shows no score here. Its streak is what to watch.',
  ]);

  static String get scoreFootnote => _t(
    'scoreFootnote',
    'Between 0 and 100. It grows fast at first and takes steady effort to keep rising.',
  );

  static String get streakVsScore => _t('streakVsScore', 'Streak and score');

  static String get archive => _t('archive', 'Archive');

  static String get appearance => _t('appearance', 'Appearance');

  static String get appearanceDark => _t('appearanceDark', 'Dark');

  static String get appearanceLight => _t('appearanceLight', 'Cream Light');

  static String get appearanceSystem => _t('appearanceSystem', 'System');

  static String get archiveEmpty => _t('archiveEmpty', 'Nothing archived');

  static String get archiveEmptyBody => _t(
    'archiveEmptyBody',
    'Archived habits keep their history and can come back at any time.',
  );

  static String get offDay => _t('offDay', 'Not scheduled');

  static String get statusDone => _t('statusDone', 'Done');

  static String get todayDone => _t('todayDone', 'Today done');

  static String get doneToday => _t('doneToday', 'Done today');

  static String bestLine(int best) => switch (AppLocaleScope.current) {
    AppLocale.en => 'Best: $best',
    AppLocale.ar => 'الأفضل: $best',
    AppLocale.es => 'Mejor: $best',
  };

  static String get scoreWord => _t('scoreWord', 'Score');

  static String lastWeeks(int weeks) => switch (AppLocaleScope.current) {
    AppLocale.en => 'Last $weeks weeks',
    AppLocale.ar =>
      weeks == 1
          ? 'آخر أسبوع'
          : weeks == 2
          ? 'آخر أسبوعين'
          : 'آخر $weeks أسابيع',
    AppLocale.es => weeks == 1 ? 'Última semana' : 'Últimas $weeks semanas',
  };

  static String get statusPartial => _t('statusPartial', 'Partial');

  static String get statusMissed => _t('statusMissed', 'Missed');

  static String get statusClean => _t('statusClean', 'Clean');

  static String get statusSlipped => _t('statusSlipped', 'Slipped');

  static String get milestones => _t('milestones', 'Milestones');

  static String get achievements => _t('achievements', 'Achievements');

  static String get allBadgesEarned =>
      _t('allBadgesEarned', 'Every badge earned.');

  static String ofBadges(int total) => switch (AppLocaleScope.current) {
    AppLocale.en => 'of $total badges',
    AppLocale.ar => 'من $total شارات',
    AppLocale.es => 'de $total insignias',
  };

  static String daysToBadge(int days) => switch (AppLocaleScope.current) {
    AppLocale.en =>
      days == 1 ? 'One day to the next badge' : '$days days to the next badge',
    AppLocale.es =>
      days == 1
          ? 'Un día para la siguiente insignia'
          : '$days días para la siguiente insignia',
    AppLocale.ar =>
      days == 1
          ? 'يوم واحد للشارة التالية'
          : days == 2
          ? 'يومان للشارة التالية'
          : '$days ${AppStrings.days(days)} للشارة التالية',
  };

  static String get notes => _t('notes', 'Notes');

  static String get categories => _t('categories', 'Categories');

  static String get settings => _t('settings', 'Settings');

  static String get about => _t('about', 'About');

  static String get github => _t('github', 'GitHub');

  static String get supportKofi => _t('supportKofi', 'Support on Ko-fi');

  static String get privacy => _t('privacy', 'Privacy');

  static List<String> get privacyParagraphs =>
      _lt('privacyParagraphs', const <String>[
        'Drift stores your habits on this device only. There are no accounts, no cloud sync, and no analytics — nothing you record is sent anywhere.',
        'The only things that ever leave the app are the ones you start yourself: sharing a card image, or a backup file you choose to share. Everything else stays here.',
      ]);

  static String get licenses => _t('licenses', 'Licenses');

  static String get linkFailed => _t('linkFailed', 'Could not open the link.');

  static String versionLine(String version) => switch (AppLocaleScope.current) {
    AppLocale.en => 'Drift $version · Made with Flutter',
    AppLocale.ar => 'Drift $version · صُنع بـ Flutter',
    AppLocale.es => 'Drift $version · Hecho con Flutter',
  };

  static String get language => _t('language', 'Language');

  static String get layout => _t('layout', 'Layout');

  static String get layoutList => _t('layoutList', 'List');

  static String get layoutGrid => _t('layoutGrid', 'Grid');

  static String get layoutAgenda => _t('layoutAgenda', 'Agenda');

  static String get shareProgress => _t('shareProgress', 'Share progress');

  static String get shareCardAction => _t('shareCardAction', 'Share card');

  static String get back => _t('back', 'Back');

  static String get habitsColumn => _t('habitsColumn', 'Habits');

  static String get shareCardTone => _t('shareCardTone', 'Card tone');

  static String get shareCard => _t('shareCard', 'Share a card');

  static String get shareCardBody => _t(
    'shareCardBody',
    'A picture of this month. Nothing leaves the device until you share it.',
  );

  static String get shareCardEmpty => _t(
    'shareCardEmpty',
    'Nothing recorded this month yet, so the card would be blank.',
  );

  static String get share => _t('share', 'Share');

  static String get previous => _t('previous', '‹');

  static String get next => _t('next', '›');

  static String get sharePeriodMonth => _t('sharePeriodMonth', 'Month');

  static String get sharePeriodYear => _t('sharePeriodYear', 'Year');

  static String get shareYearCaption => _t('shareYearCaption', 'A year of it');

  static String get shareChooseHabits =>
      _t('shareChooseHabits', 'Habits on the card');

  static String get sharePickAll => _t('sharePickAll', 'All');

  static String get sharePickNone => _t('sharePickNone', 'None');

  static String shareHabits(int count) => switch (AppLocaleScope.current) {
    AppLocale.en => 'Habits $count',
    AppLocale.ar => 'العادات $count',
    AppLocale.es => 'Hábitos $count',
  };

  static String shareCardFooter(int count) => switch (AppLocaleScope.current) {
    AppLocale.en => count == 1 ? '1 habit' : '$count habits',
    AppLocale.es => count == 1 ? '1 hábito' : '$count hábitos',
    AppLocale.ar =>
      count == 1
          ? 'عادة واحدة'
          : count == 2
          ? 'عادتان'
          : '$count ${days(count)}',
  };

  static String get shareFailed =>
      _t('shareFailed', 'Could not make the image.');

  static String get backup => _t('backup', 'Backup');

  static String get backupBody => _t(
    'backupBody',
    'Backups are files on this device. Nothing is uploaded anywhere.',
  );

  static String get backupNow => _t('backupNow', 'Back up now');

  static String get restore => _t('restore', 'Restore');

  static String get backupSubject => _t('backupSubject', 'Drift backup');

  static String get backupNothing =>
      _t('backupNothing', 'Nothing to back up yet.');

  static String get backupNone =>
      _t('backupNone', 'No backups found on this device.');

  static String get restoreTitle =>
      _t('restoreTitle', 'Restore from a backup?');

  static String get restoreBody => _t(
    'restoreBody',
    'This replaces everything on this device with the newest backup. Anything '
        'recorded since it was made is lost.',
  );

  static String get restoreDone => _t('restoreDone', 'Restored.');

  static String backupMade(String file) => switch (AppLocaleScope.current) {
    AppLocale.en => 'Saved $file',
    AppLocale.ar => 'تم حفظ $file',
    AppLocale.es => 'Guardado $file',
  };

  static String backupFailed(String reason) => switch (AppLocaleScope.current) {
    AppLocale.en => 'Could not finish: $reason',
    AppLocale.ar => 'تعذّر الإنهاء: $reason',
    AppLocale.es => 'No se pudo terminar: $reason',
  };

  static String get categoryNone => _t('categoryNone', 'None');

  static String get categoryNew => _t('categoryNew', 'New category');

  static String get categoryNameHint => _t('categoryNameHint', 'Name');

  static String get categoryEmpty => _t('categoryEmpty', 'No categories yet');

  static String get categoryEmptyBody => _t(
    'categoryEmptyBody',
    'Group habits by area — health, work, home — without changing how they behave.',
  );

  static String get categoryDuplicate =>
      _t('categoryDuplicate', 'That name is already used.');

  static String get categoryDeleteTitle =>
      _t('categoryDeleteTitle', 'Delete this category?');

  static String get categoryDeleteBody => _t(
    'categoryDeleteBody',
    'The habits filed under it are kept and become unfiled.',
  );

  static String get statistics => _t('statistics', 'Statistics');

  static String get statCompletion => _t('statCompletion', 'Completion rate');

  static String get statDaysKept => _t('statDaysKept', 'Days kept');

  static String get statBestDay => _t('statBestDay', 'Best day');

  static String get statBestStreak => _t('statBestStreak', 'Best streak');

  static String get statSlips => _t('statSlips', 'Slips');

  static String get statMonths => _t('statMonths', 'By month');

  static String get statWeekdays => _t('statWeekdays', 'By day of week');

  static String get statPeriodWeek => _t('statPeriodWeek', 'Week');

  static String get statPeriodMonth => _t('statPeriodMonth', 'Month');

  static String get statPeriodAll => _t('statPeriodAll', 'All time');

  static String get statScore => _t('statScore', 'Habit score');

  static String get statCompletions => _t('statCompletions', 'Completions');

  static String get streakHistory => _t('streakHistory', 'Streak history');

  static String get streakHistoryEmpty =>
      _t('streakHistoryEmpty', 'No streaks yet.');

  static String get activeStreak => _t('activeStreak', 'Active streak');

  static String get streakWord => _t('streakWord', 'Streak');

  static String elapsedOf(int completed, int elapsed) =>
      switch (AppLocaleScope.current) {
        AppLocale.en => '$completed / $elapsed elapsed',
        AppLocale.ar => '$completed / $elapsed منقضية',
        AppLocale.es => '$completed / $elapsed transcurridos',
      };

  static String get unlockedTitle => _t('unlockedTitle', 'Unlocked');

  static String get upNextTitle => _t('upNextTitle', 'Up next');

  static String earnedCount(int count) => switch (AppLocaleScope.current) {
    AppLocale.en => '$count earned',
    AppLocale.ar => 'تم اكتساب $count',
    AppLocale.es => count == 1 ? '1 ganada' : '$count ganadas',
  };

  static String remainingCount(int count) => switch (AppLocaleScope.current) {
    AppLocale.en => '$count remaining',
    AppLocale.ar => 'تبقّى $count',
    AppLocale.es => count == 1 ? 'queda 1' : 'quedan $count',
  };

  static String badgesTitle(String habitTitle) =>
      switch (AppLocaleScope.current) {
        AppLocale.en => '$habitTitle badges',
        AppLocale.ar => 'شارات $habitTitle',
        AppLocale.es => 'Insignias de $habitTitle',
      };

  static String nextBadgeLine(String name, int threshold, int daysTo) =>
      switch (AppLocaleScope.current) {
        AppLocale.en =>
          'Next up: $name ($threshold ${days(threshold)} streak) · '
              '$daysTo ${days(daysTo)} to go',
        AppLocale.es =>
          'Siguiente: $name (racha de $threshold ${days(threshold)}) · '
              'faltan $daysTo ${days(daysTo)}',
        AppLocale.ar =>
          'التالية: $name ($threshold ${days(threshold)} من السلسلة) · '
              'تبقّى $daysTo ${days(daysTo)}',
      };

  static String get badgeFirstStep => _t('badgeFirstStep', 'First Step');

  static String badgeName(int threshold) => switch (AppLocaleScope.current) {
    AppLocale.en => switch (threshold) {
      1 => 'Day One',
      3 => '3-Day Spark',
      7 => 'Week Warrior',
      14 => 'Fortnight',
      21 => 'Three-Week Run',
      30 => 'Month Master',
      60 => 'Two Months',
      100 => 'Century Club',
      365 => 'Year Legend',
      _ => '$threshold-day streak',
    },
    AppLocale.ar => switch (threshold) {
      1 => 'اليوم الأول',
      3 => 'شرارة 3 أيام',
      7 => 'محارب الأسبوع',
      14 => 'أسبوعان',
      21 => 'ثلاثة أسابيع',
      30 => 'سيد الشهر',
      60 => 'شهران',
      100 => 'نادي المئة',
      365 => 'أسطورة السنة',
      _ => 'سلسلة $threshold يوم',
    },
    AppLocale.es => switch (threshold) {
      1 => 'Día uno',
      3 => 'Chispa de 3 días',
      7 => 'Guerrero semanal',
      14 => 'Quincena',
      21 => 'Tres semanas',
      30 => 'Maestro del mes',
      60 => 'Dos meses',
      100 => 'Club del siglo',
      365 => 'Leyenda del año',
      _ => 'Racha de $threshold días',
    },
  };

  static String get statTrend => _t('statTrend', 'Last two weeks');

  static String get statTrendEmpty =>
      _t('statTrendEmpty', 'Not enough history yet.');

  static String get statEmpty => _t(
    'statEmpty',
    'Nothing to measure yet. Statistics appear once this habit has a few days.',
  );

  static String statOfDays(int completed, int required) =>
      switch (AppLocaleScope.current) {
        AppLocale.en => '$completed of $required days',
        AppLocale.ar => '$completed من $required ${days(required)}',
        AppLocale.es => '$completed de $required ${days(required)}',
      };

  static String get noteHint => _t('noteHint', 'What happened?');

  static String get noteAdd => _t('noteAdd', 'Add');

  static String get noteAddPhoto => _t('noteAddPhoto', 'Photo');

  static String get noteAddVoice => _t('noteAddVoice', 'Voice');

  static String get newNote => _t('newNote', 'New note');

  static String get noteHintLong => _t(
    'noteHintLong',
    'What happened? How did it feel? Anything worth remembering.',
  );

  static String get voiceRecording => _t('voiceRecording', 'Listening');

  static String get voiceDone => _t('voiceDone', 'Use this recording');

  static String get voiceUnavailable => _t(
    'voiceUnavailable',
    'The microphone is not available. Check the permission in system settings.',
  );

  static String get noteStop => _t('noteStop', 'Stop');

  static String get notePlay => _t('notePlay', 'Play');

  static String get notePlaying => _t('notePlaying', 'Playing');

  static String get noteEmpty => _t('noteEmpty', 'Nothing written yet.');

  static String get noteDelete => _t('noteDelete', 'Delete');

  static String get noteFailed => _t('noteFailed', 'Could not save that note.');

  static String get milestonesEmpty =>
      _t('milestonesEmpty', 'Milestones appear here as your streaks grow.');

  static String get milestoneStarted =>
      _t('milestoneStarted', 'Started tracking');

  static String get milestoneSlip => _t('milestoneSlip', 'Slipped');

  static String get milestoneNote => _t('milestoneNote', 'Wrote a note');

  static String get milestonePhoto => _t('milestonePhoto', 'Added a photo');

  static String get milestoneVoice =>
      _t('milestoneVoice', 'Recorded a voice note');

  static String get milestonePerfectMonth =>
      _t('milestonePerfectMonth', 'A perfect month');

  static String milestoneStreak(int days) => switch (AppLocaleScope.current) {
    AppLocale.en =>
      days == 1 ? '1 day streak unlocked' : '$days day streak unlocked',
    AppLocale.es =>
      days == 1
          ? 'Racha de 1 día desbloqueada'
          : 'Racha de $days días desbloqueada',
    AppLocale.ar =>
      days == 1
          ? 'فُتحت سلسلة يوم واحد'
          : 'فُتحت سلسلة $days ${AppStrings.days(days)}',
  };

  static String milestoneComeback(int days) => switch (AppLocaleScope.current) {
    AppLocale.en =>
      days == 1 ? 'Back after a day off' : 'Back after $days days off',
    AppLocale.es =>
      days == 1 ? 'Vuelta tras un día libre' : 'Vuelta tras $days días libres',
    AppLocale.ar =>
      days == 1
          ? 'عودة بعد يوم راحة'
          : 'عودة بعد $days ${AppStrings.days(days)} راحة',
  };

  static String milestoneMonthDays(int days) =>
      switch (AppLocaleScope.current) {
        AppLocale.en => 'Every day, $days of them',
        AppLocale.ar => 'كل يوم، $days منها',
        AppLocale.es => 'Todos los días, $days de ellos',
      };

  static String days(int count) => switch (AppLocaleScope.current) {
    AppLocale.en => count == 1 ? 'day' : 'days',
    AppLocale.es => count == 1 ? 'día' : 'días',
    AppLocale.ar =>
      count == 1
          ? 'يوم'
          : count == 2
          ? 'يومان'
          : (count >= 3 && count <= 10)
          ? 'أيام'
          : 'يومًا',
  };

  static String streakDays(int days) => switch (AppLocaleScope.current) {
    AppLocale.en => days == 1 ? '1 day streak' : '$days day streak',
    AppLocale.es => '$days ${AppStrings.days(days)} de racha',
    AppLocale.ar => '$days ${AppStrings.days(days)} من السلسلة',
  };

  static String countProgress(int current, int goal) =>
      switch (AppLocaleScope.current) {
        AppLocale.en => '$current of $goal today',
        AppLocale.ar => '$current من $goal اليوم',
        AppLocale.es => '$current de $goal hoy',
      };

  static String checklistProgress(int done, int total) =>
      switch (AppLocaleScope.current) {
        AppLocale.en => '$done of $total items',
        AppLocale.ar => '$done من $total عناصر',
        AppLocale.es => '$done de $total elementos',
      };

  static String quotaProgress(int done, int target, String period) =>
      switch (AppLocaleScope.current) {
        AppLocale.en => '$done of $target $period',
        AppLocale.ar => '$done من $target $period',
        AppLocale.es => '$done de $target $period',
      };

  static String dayCellSemantics(
    String weekday,
    int day, {
    required bool done,
  }) => switch (AppLocaleScope.current) {
    AppLocale.en => '$weekday $day, ${done ? 'done' : 'not done'}',
    AppLocale.es => '$weekday $day, ${done ? 'hecho' : 'no hecho'}',
    AppLocale.ar => '$weekday $day، ${done ? 'منجز' : 'غير منجز'}',
  };
}
