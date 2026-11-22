# Osratouna · Al-Fatha (`osratouna_fatha`)

Children's Arabic reading game (Flutter). See `OSRATOUNA PROJECT CONTEXT.md` for product rules.

## Run (M0)

```bash
flutter pub get
flutter analyze
flutter test
flutter run   # Android device/emulator; landscape + Arabic font test
```

## Stack (pinned in M0)

- Flutter stable / Dart (see `docs/decisions.md`)
- Flame, Rive, Riverpod
- Android first (minSdk 24); iOS later
