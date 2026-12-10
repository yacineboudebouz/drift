# Drift — state of the build

A local-first habit tracker. Offline, no accounts, no telemetry, GPL-3.0.
**274 tests, analyzer clean, 86 hand-written Dart files.**

---

## Run it

```bash
dart run build_runner watch -d     # required: Riverpod + Drift codegen. The owner runs this.
flutter run                        # empty state
flutter run -t lib/main_demo.dart  # seeds 3 demo habits
```

`build_runner` must be running whenever a `@riverpod` provider or a Drift table
changes. Generated files are committed so a fresh clone compiles without it.

---

## What exists

### Design system (`lib/src/shared/design/`)
Role-named palette with a dark and a bone-paper light implementation; OKLCH habit
ramps generated from a single hue (identical contrast rhythm across every habit);
spacing, size, radius, type, motion, shadow tokens; an icon table named by role;
bouncing scroll behaviour app-wide; `ThemeExtension` carrying the palette.

**The chrome is chromaless.** All colour in the product belongs to a habit. A test
asserts `colorScheme.primary == palette.onSurface` so a brand accent cannot creep in.

### Domain (`features/habits/domain/`) — pure, no I/O, no clock
`Day` (calendar-safe, DST-proof, UTC serial), sealed `HabitSchedule`, schedule
resolution, quotas, streaks (grace day, quit inversion), recency-weighted score,
milestones, achievements, reminder times, statistics, notes, categories,
completion toggles.

### Data (`features/habits/data/`, `shared/services/`)
Drift schema **v2** (habits, day logs, notes, categories, achievements, timeline,
settings) with a real `onUpgrade` path. Row↔domain mappers that throw on corrupt
discriminators rather than guessing. Repositories for habits, day logs, notes,
categories, settings, plus a reminder service (Android).

### State (`providers/`, `features/*/ui/`)
`today` (rolls over at midnight), `activeHabits`, `dayAgenda`, `habitDetail`,
`habitStatistics`, `archivedHabits`, `categories`, `recentNotes`, `themeMode`;
holders for the home screen and the editor; controllers for completion, saving,
notes. The database is a **keep-alive singleton** — Drift invalidates streams per
instance, so a second connection silently breaks reactivity.

### UI
Today screen (week strip with per-day progress rings, heat grids, All/Due filters,
long-press drag to reorder), habit editor (create + edit, all four schedules, three
tracking modes, reminder, category), habit detail (collapsing hero, hero streak +
footnotes, action block, notes, milestones, archive/delete), archive with restore,
categories, statistics, a dialog system with its own motion, skeletons, text/icon
actions.

### Verified
274 tests including real in-memory SQLite coverage: repositories re-emit on write,
settings replace/remove, notes scoped per habit and cascade-deleted, categories
un-file on delete, the agenda drops and restores a habit, reorder persists.

---

## Deliberate decisions worth not undoing

- **`Day`, not `DateTime`.** A habit is done on a day. Every "my streak reset when I
  flew to Lisbon" bug comes from calendar maths on instants.
- **Streaks and scores are derived, never stored.** They cannot drift from the rows.
- **`grep asyncExpand`** — it was chaining two streams and *queued* every update
  behind a drift `watch()` that never completes. Archive/edit silently stopped
  updating. Two providers now, and Riverpod does the switching.
- **Milestones are derived**, not a log. A day-by-day list is a log; this is a story.
- **`AppIcons` / `AppPalette` by role.** No inlined colours, glyphs or strings.
- **Checklist items are identified by their text**, so renaming one loses its ticks.
  Known limitation; fixing it means stable item ids (a schema change).

---

## Not built

| Gap | Notes |
|---|---|
| **Home-screen widgets** | Plan written, no code. Native Glance work; the reference app's biggest differentiator after the grid. |
| **Photo / audio notes** | `Notes` supports them (`kind`, `mediaPath`, `mediaDurationMs`); only text is written. Needs `image_picker` + `record`. |
| **iOS notifications** | Android only. `DarwinInitializationSettings` exists; no iOS permission call, no `AppDelegate` setup. |
| **Achievement unlocks + timeline tables** | `AchievementUnlocks` and `TimelineEvents` exist and **nothing writes them**. Either give them a writer or drop them before release — dead schema is dead code. |
| **Backup / restore / export** | Nothing. The reference app's Google Drive backup has no equivalent here; a local file export is the natural first step. |
| **Share card** | Nothing. |
| **Localisation** | English only, as a typed content table. Month/weekday names are const tables rather than `intl` (which throws without initialising locale data before the first frame). |
| **Migration test** | The v1→v2 column is tested working; the *upgrade path from an existing v1 database* is not. |
| **Contrast audit** | No measured WCAG pass on either palette. |
| **`applicationId`** | Still `com.example.drift` — cannot ship. Needs a real identity, and changing it later is a migration. |

---

## Conventions

- Owner runs `build_runner`; the agent never does.
- Unit tests only — no widget or integration tests.
- `flutter analyze` clean and `flutter test` green before any batch is called done.
- Add a token rather than inline a value; add a string to `AppStrings` rather than
  inlining copy.
- 16 house rules in `.agents`/skill context: no private widget classes, no `dynamic`,
  `const` where it applies, one owner per piece of state, every failure path designed.
