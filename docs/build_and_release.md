# Build instructions and release readiness

For the developer producing installable builds. Stage 6, 2026-12-14.

## Status

**No release artifact was produced in Stage 6.** A `flutter build apk
--release` was started and stopped at the client's request before it
finished; no APK/AAB exists in `build/app/outputs/`. Nothing was deployed.

## Environment (checked)

- Flutter 3.50.1 (stable); Android SDK 36.0.0 at `~/Library/Android/sdk`;
  Xcode 27.2 (flutter doctor asks for an extra platform component).
- Android `applicationId` `com.osratouna.fatha.osratouna_fatha`, minSdk 24.

## Build

```
flutter pub get
python3 tool/gen_content_packs.py      # only after content/asset changes
flutter analyze
flutter test test
flutter build apk --release            # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release      # build/app/outputs/bundle/release/app-release.aab
flutter build ios --release            # then archive in Xcode with the client's team
```

Profile build for performance (PERF-01): `flutter run --profile -d <device>`.

## Release readiness

| Item | State |
|---|---|
| Release signing (Android) | **Not ready**: `android/app/build.gradle.kts` signs release with the debug key (Flutter template). A client keystore and `signingConfig` are needed for a store build. |
| iOS signing | Needs the client's Apple team and provisioning. |
| Network | None used by the app (no HTTP/socket code in `lib/`); all content bundled. |
| Versions | App `1.0.0+1`; content `fatha_2.1.0`; DB schema v3. |
| Asset approvals | 261 assets `pending_review` (`docs/audio_asset_status.md`). |
| Source control | All Stage 1–6 work is uncommitted on `main` (by instruction). |
