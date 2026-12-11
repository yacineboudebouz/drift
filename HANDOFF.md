# Drift — handoff

A local-first habit tracker. Flutter, offline, no accounts, no telemetry.
**43 commits · 333 tests · analyzer clean · unslop detector 0 findings.**

This file is the state of the world. Read the **"Known broken / unverified"** section before
trusting anything else.

---

## 1. Read this first: the phone is running old code

```
installed lastUpdateTime : 14:03
last commit              : 14:11   (1d361c1)
built apk on disk        : 14:10
```

**The last two commits were never installed.** Vivo blocks `adb install` with
`INSTALL_FAILED_ABORTED: User rejected permissions` — it needs a physical tap on an on-screen
prompt each time. If the user reports a bug, **first confirm what is actually on the device**:

```bash
adb -s <serial> shell dumpsys package com.example.drift | grep lastUpdateTime
git log -1 --format=%cd
```

Two bug reports in a row were answered against code that was not running.

---

## 2. Commands

```bash
dart run build_runner watch -d    # REQUIRED. Owner runs it. Riverpod + Drift codegen.
flutter run                       # or: flutter build apk --debug
adb -s 10CE1R1F04000E9 install -r build/app/outputs/flutter-apk/app-debug.apk
flutter analyze && flutter test
```

**Codegen rules learned the hard way**
- Changing `@riverpod` annotations has no effect until `build_runner` runs. A `keepAlive` change
  silently did nothing once; the generated file said `isAutoDispose: true`.
- Deleting `.g.dart` files does **not** make the watcher regenerate them. The cache tracks inputs,
  not output existence. Needs `dart run build_runner clean`, then build.
- `part './x.g.dart'` (with `./`) is a *different URI* to `part 'x.g.dart'`. The builder refuses
  to combine and reports success while writing nothing.

---

## 3. Screenshot / device inspection techniques that actually worked

```bash
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'   # else Git Bash rewrites /data/... paths
adb -s <s> shell am force-stop com.example.drift
adb -s <s> shell am start -W -n com.example.drift/.MainActivity
adb -s <s> exec-out screencap -p > shot.png

# Ground truth: what is actually in the database
adb -s <s> shell am force-stop com.example.drift && sleep 3
adb -s <s> exec-out run-as com.example.drift \
  cat /data/data/com.example.drift/app_flutter/drift.sqlite > dbdump/drift.sqlite
python -c "import sqlite3;d=sqlite3.connect('dbdump/drift.sqlite');print([r for r in d.execute('select day,is_completed from day_logs order by day')])"
```

Traps, each of which cost time:
- **`adb shell cat` corrupts binary**; use `exec-out ... cat`.
- **Git Bash rewrites `/data/...`** into `C:/Program Files/Git/data/...`. Set `MSYS_NO_PATHCONV=1`.
- **Python is a Windows binary** — its `/tmp` is not bash's `/tmp`. Dump into the project directory.
- The DB is **WAL mode**: after a clean force-stop the main file holds everything; reading mid-run
  can show an empty schema.

The reference app (TickOff, `app.vinztech.tickit`) is still installed. Screenshots of it live in
`refs/`; Drift's own in `shots/`. `adb` driving the reference is how the 1:1 work was done.

---

## 4. Structure

```
lib/src/
├── app.dart                    DriftApp + driftRoot()
├── providers/                  app-wide only: database, today
├── features/habits/
│   ├── domain/                 PURE, no Flutter, no clock, no I/O
│   │   ├── day.dart            Day value type
│   │   ├── habit.dart          Habit, HabitType, TrackingType, DayLog
│   │   ├── habit_schedule.dart sealed: Everyday/Weekday/MonthDay/Quota
│   │   ├── schedule_rules.dart isScheduledOn, needsAttentionOn, quotaProgress
│   │   ├── streak.dart         current + best
│   │   ├── habit_score.dart    recency-weighted score
│   │   ├── day_agenda.dart     HabitDayEntry + DayAgenda
│   │   ├── build_day_agenda.dart   runs all the rules for one day
│   │   ├── toggle_completion.dart  next DayLog for each action
│   │   ├── milestone.dart      derived event feed
│   │   ├── achievement.dart    9-tier ladder
│   │   ├── statistics.dart     rates, weekday breakdown, trend
│   │   ├── share_card.dart     month/year card data
│   │   ├── reminder.dart, note.dart, category.dart
│   ├── data/
│   │   ├── repositories/       habit, note, category + mappers
│   │   ├── services/           media_store, reminder_service, habit_widget_service
│   │   └── providers/          every provider
│   └── ui/
│       ├── screens/            11 screens
│       ├── state/              holders, controllers, syncs
│       ├── providers/          habit_history, day_agenda, habit_detail, statistics, archive
│       └── widgets/            habit_card, heat_grid, week_strip, milestones, notes…
└── shared/
    ├── design/                 palette, tokens, icons, motion, scroll, shadows
    ├── content/                AppStrings, AppDates
    ├── models/                 Day
    ├── services/{backup,database,settings}/
    └── widgets/                AppSurface, AppButton, AppDayCell, dialogs, skeletons…
```

**Schema v3**: `habits`, `day_logs`, `notes`, `categories`, `settings`.
(`timeline_events` and `achievement_unlocks` were dropped — nothing ever wrote them; the milestone
feed derives from day logs instead.)

---

## 5. Known broken / unverified — the honest list

### 5a. The two reported bugs I could not close

Both were reported, "fixed", and reported broken again. **They may still be broken.**

**"Habit score only shows on the current date; on previous dates it shows `—`."**

Cause identified: `ScoreRules.compute` walks back from the viewed day to `habit.startDay`. A habit
created today therefore has *no window* on yesterday → `null` → `—`. The week ring had the same
shape of problem: `weekProgress` skips `day.isBefore(habit.startDay)`, so `required` was 0 and the
ring was empty.

Fix attempted in `1d361c1` (never installed):
- `Habit.startingFromEarliest(logs)` re-bases a habit to its earliest log, applied in
  `DayAgendaBuilder` and both share-card builders.
- An explicit **Start date** field in the editor (`StartDateRow`, `_pickStartDay`).

**If it is still broken, start here:** the re-basing only fires when a log exists on the earlier
day. Viewing 10 Dec with *no* log on 10 Dec still yields no score by design. Decide whether the
score should be `0` or `—` for a day before the start. Also confirm the entry's habit is the
re-based one — `DayAgendaBuilder._entryFor` reassigns its `habit` parameter, and that value is what
`HabitDayEntry.habit` receives.

**"Completion circle not shown on previous dates."**

`weekProgress` in `widgets/week_strip.dart` is the only source of the ring. It skips
`habit.isQuit || day.isBefore(habit.startDay)`. With re-basing this should be moot — but it was
never seen working on a device.

### 5b. Unverified on device (built, never installed)

- Start date picker (`StartDateRow`), habit re-basing.
- Voice recorder rework (screen watches the provider; `ref.mounted` guards; amplitude meter).
- The home heat strip at 11px with `reverse: true` and `drawBeforeStart`.
- Share card year grid with GitHub month labels.
- Anything after commit `995a152` (12:52).

### 5c. Never compiled/verified at all

None remaining — `flutter build apk --debug` passes, which validates the Kotlin widget provider,
both widget XMLs, the manifest (desugaring, `compileSdk 37`, notification receivers). iOS Swift
(`AppDelegate` UNUserNotificationCenter delegate) is written but has never been built.

### 5d. Known gaps

| Gap | Notes |
|---|---|
| **`applicationId`** | Still `com.example.drift`. **Cannot ship.** Changing it later is a migration. |
| **Migration path** | v1→v3 upgrade written, never run against a real old database. |
| **Contrast audit** | No measured WCAG pass. |
| **Localisation** | English only. Month/weekday names are const tables (intl throws without initialised locale data before the first frame). |
| **Checklist item identity** | Items keyed by their text, so renaming loses ticks. |
| **Cross-device sync** | Not started. The obvious differentiator. |
| **Monetisation** | Nothing. |

---

## 6. Architectural decisions worth not undoing

- **`Day`, not `DateTime`.** A habit is done on a *day*. Streaks use a UTC serial, so DST cannot
  create or eat a day.
- **Streaks, score, milestones, share data are derived, never stored.** They cannot drift from the
  rows. This is why the two unused tables were dropped.
- **`grep asyncExpand` — never chain two streams with it.** It queues each outer event until the
  inner stream *completes*, and a Drift `watch()` never completes. Archive, edit and day updates
  silently stopped propagating because of it, twice. Use two providers with `ref.watch`.
- **The database provider is keep-alive.** Drift invalidates streams per *instance*; a second
  connection to the same file breaks reactivity silently.
- **Anything holding a platform resource must be `watch`ed, not `read`.** `read` doesn't keep a
  provider alive; the audio recorder was disposed mid-recording.
- **A year window ends today.** A quit habit's every day is "clean by default", so a calendar year
  painted future days as successes. Trailing 365 has no future cells to fill.
- **A logged day is real**, whatever `startDay` says (`startingFromEarliest`).
- **`dayAgendaProvider` is synchronous.** It derives from `habitHistoryProvider`, so switching days
  is arithmetic, not a new query. This is why a day change no longer flashes a skeleton.

---

## 7. Process lessons (all learned by shipping a bug)

1. **`flutter analyze` and green tests never caught a UI bug here.** Every visual defect was found
   by installing and looking:
   - `DecoratedBox` with no child collapses to zero height → the share card's day cells were
     invisible.
   - A month axis laid out in equal ~15px columns clipped `Jan` to `J`.
   - `'${AppStrings.fn} ($n)'` interpolated a *function*, printing `closure : (int) => String`.
   - `InkWell` inside a `DecoratedBox` dialog has no `Material` ancestor → crash.
   - A start day blanking a day that had a log → row says Done, grid says empty.
2. **Read the database when the UI and the data disagree.** Last time the write was fine all along;
   only the renderer was wrong. `run-as` + `sqlite3` settles it in one minute.
3. **Check what is installed before believing a bug report** (§1).
4. **`build_runner` must be running** before claiming anything compiles after touching a
   `@riverpod` or a table.
5. The unslop skill's detector is worth running (`node <skill>/scripts/detect.js lib/src
   --platform mobile --json`) — it caught `status-dot`, `tracked-caps-label`, `icon-tile` and
   `unvirtualized-list`. Waivers go on the offending line or the line directly above.

---

## 8. What exists and is believed to work

Verified on device at some point: home (day strip with progress rings, filter segmented control,
score pill, habit cards with full-width year heat strip), three layouts, editor with icon picker
and schedules, detail screen (tinted hero, milestones, notes), statistics, achievements, share card
in month and year mode with plate colours, categories, archive, settings, reminders (Android),
home-screen widget, backup/restore, notes (text/photo/voice).

Builds but not seen working: start-date picker, voice recorder rework, the trailing-window year
strip at 11px.

---

## 9. Sensible next steps

1. **Get a build onto the device and confirm §5a.** That is the only thing blocking trust.
2. If the score/ring is still wrong: decide the semantics first — should a day before `startDay`
   with no log show `0` or `—`? Then make the ring and the score read the *same* source
   (`HabitDayEntry`), rather than each recomputing from `habit.startDay`.
3. `applicationId` — pick a real one before any release.
4. Migration test against a v1 database.
5. Then cross-device sync, which is the honest differentiator against the reference app.
