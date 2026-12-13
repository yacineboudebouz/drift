<p align="center">
  <img src="assets/branding/drift_icon_1024.png" width="160" alt="Drift app icon">
</p>

<h1 align="center">Drift</h1>

<p align="center">
  A calm, local-first habit tracker for Android.<br>
  No accounts. No tracking. Your habits stay on your device.
</p>

---

## Features

- **Streaks & scores** — derived from your history, never stored, so they can never disagree with your data
- **Flexible schedules** — every day, weekdays, days of the month, or a few times per week/month
- **Ways to track** — tap, count toward a daily goal, or a checklist of items
- **Quit habits** — clean by default; mark a slip when it happens
- **Milestones & achievements** — a live feed of streaks unlocked, comebacks, and perfect months
- **Statistics** — completion by day of week, streak history, and a month calendar
- **Share cards** — month and year cards exported as images, in your habit's colours
- **Reminders & home-screen widget** — stay on track without opening the app
- **Backup & restore** — plain files you control, stored on your device
- **Three languages** — English, العربية (full RTL), and Español

## Privacy

Drift is offline-first by design: no sign-up, no analytics, no network calls
for your data. The only things that ever leave the app are the ones you start
yourself — a shared card image, or a backup file you choose to share.

## Building

```bash
flutter pub get
dart run build_runner watch   # Riverpod + Drift codegen (keep running)
flutter run                   # debug on device/emulator
flutter build appbundle --release
```

Release builds are signed with an upload keystore configured in
`android/key.properties` (gitignored — see Flutter's Android release docs).

## Built with

- [Flutter](https://flutter.dev) · [Riverpod](https://riverpod.dev) · [Drift](https://drift.simonbinder.eu) (SQLite)
- Fonts: [Archivo](https://fonts.google.com/specimen/Archivo) · [IBM Plex Sans Arabic](https://fonts.google.com/specimen/IBM+Plex+Sans+Arabic) · [IBM Plex Mono](https://fonts.google.com/specimen/IBM+Plex+Mono) (SIL Open Font License, bundled in `assets/fonts/`)
