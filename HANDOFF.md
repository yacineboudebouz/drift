# Drift — state of the build

A local-first habit tracker. Offline, no accounts, no telemetry.
**326 tests, analyzer clean, unslop detector 0 findings, APK installs and runs on the device.**

---

## Run it

```bash
dart run build_runner watch -d     # REQUIRED: Riverpod + Drift codegen. The owner runs this.
flutter run
flutter build apk --debug          # verified working, including all native code
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

`build_runner` must be running whenever a `@riverpod` provider or Drift table changes.
**Two bugs came from forgetting this** — a `keepAlive` annotation that never took effect, and a
provider family that failed to compile. If the analyzer disagrees with what you just wrote,
suspect stale codegen first.

---

## What exists and is verified on device

### Home
- `Today, 11th Dec` header, two 44px circular chrome actions (share, settings)
- 7-day strip with **per-day progress rings** (satisfied ÷ required, that day), three-letter
  weekday labels, today's label bold
- `Filter` (segmented All/Due with counts) and `Habit Score` (gauge pill, tap for explainer)
- Habit card: tinted icon bubble, title, `Streak: N days`, note + check round actions, and a
  **full-year heat strip that scrolls horizontally**, opening on today. Empty cells are the
  habit's own colour at 22%; filled cells show only what was ticked
- Three layouts (list / grid / agenda) cycled from Settings; list is long-press reorderable

### Habit detail
Tinted hero: back + edit, 108px rounded icon, title, status pill, schedule chip with doors to
achievements and statistics, three glass stat cards, Note/Photo/Audio row, one full-width
primary action, then the milestone timeline and archive/delete.

### Everything else
- **Editor**: create *and* edit; all four schedules (everyday / weekdays / month days / quota),
  three tracking modes, icon picker (26 curated glyphs), colour, reminder, category
- **Notes**: composer screen, photo notes (copied into app storage, relative paths), voice
  notes with a live microphone meter
- **Achievements**: badge ladder + threaded milestone timeline
- **Statistics**: completion rate, best weekday, all seven weekday rates, two-week score trend,
  month bars
- **Share Progress**: plate + card, month or trailing-year, habit picker, Fit/9:16/1:1, card
  tone, seven plate colours, PNG at 3× through the share sheet
- **Settings**: appearance (dark/light/system, persisted), layout, categories, archive with
  restore, share, local backup/restore
- **Reminders**: daily local notifications, Android + iOS permission flows
- **Home-screen widget**: Kotlin provider + RemoteViews, fed from the Dart agenda

---

## Decisions worth not undoing

- **`Day`, not `DateTime`.** A habit is done on a *day*. Every "my streak reset when I flew to
  Lisbon" bug comes from calendar maths on instants.
- **Streaks, scores, milestones and share data are derived, never stored.** They cannot drift
  from the rows they describe. `TimelineEvents` and `AchievementUnlocks` were dropped for this
  reason.
- **`grep asyncExpand`.** It chains two streams by *queueing* the second event until the first
  inner stream completes — and a Drift `watch()` never completes. Archive and edit silently
  stopped updating because of it. Two providers + `ref.watch` instead.
- **The database provider is keep-alive.** Drift invalidates streams per *instance*; a second
  connection to the same file breaks reactivity with no error.
- **A year window ends today.** A quit habit's every day is "clean by default", so a calendar
  year painted future days as successes. Trailing 365 fixes it structurally.
- **Anything holding a platform resource must be `watch`ed, not `read`.** `read` doesn't keep a
  provider alive, so the audio recorder was disposed mid-recording.
- **`open/references`**: `AppIcons`, `AppPalette`, `AppStrings` — role-named. No inlined colours,
  glyphs or copy.

---

## Not built

| Gap | Notes |
|---|---|
| **Making money** | Nothing. No paywall, no IAP, no accounts. Deliberate so far. |
| **Cross-device sync** | The one feature that would beat the reference app. Turns a local app into a client/server project. |
| **`applicationId`** | Still `com.example.drift`. **Cannot ship.** Changing it later is a migration. |
| **Migration path untested** | The v1→v3 upgrade is written but has never been run against a real existing database. One launch on a device with old data would settle it. |
| **Contrast audit** | No measured WCAG pass on either palette. |
| **Localisation** | English only. Month/weekday names are const tables because `intl` throws without initialised locale data before the first frame. |
| **Checklist item identity** | Items are identified by their text, so renaming one loses its ticks. Needs stable ids. |
| **`riverpod_lint`** | Blocked: incompatible with `riverpod_annotation` 4.x on Dart 3.13 (needs an SDK `_macros` package that doesn't exist). |

---

## Process notes that cost real time

- **Never trust `flutter analyze` for UI.** Four bugs shipped clean through it and 326 tests:
  invisible share-card cells (`DecoratedBox` with no child collapses to zero), a clipped label
  axis, a function interpolated as text, and an `InkWell` with no `Material` ancestor. Install
  and look.
- **Native code is only proven by a build.** `flutter build apk` now passes, which validates the
  Kotlin widget, both widget XMLs, the manifest (desugaring, receivers, `compileSdk 37`).
- **`adb` is how to see the reference app.** Screenshots in `refs/` are the source of truth for
  the 1:1 work; `shots/` are Drift's own.
- Vivo blocks `adb install` unless the phone is unlocked and the prompt is accepted.

---

## Verifying by hand

```bash
adb -s <serial> shell am force-stop com.example.drift
adb -s <serial> shell am start -W -n com.example.drift/.MainActivity
adb -s <serial> exec-out screencap -p > shot.png
```
