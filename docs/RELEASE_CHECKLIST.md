# Release Checklist

## Product

- [ ] Daily case is playable from Home.
- [ ] Result screen appears after final evidence selection.
- [ ] Streak updates after solving today.
- [ ] Archive shows completed, missed, today, and locked states.
- [ ] Share card opens the OS share sheet.
- [ ] Settings toggles persist locally.
- [ ] Privacy note is visible in Settings.

## Offline Safety

- [ ] No `android.permission.INTERNET` in `android/app/src/main/AndroidManifest.xml`.
- [ ] No Firebase, ad, analytics, backend, remote-config, or HTTP client dependency.
- [ ] App launches with device network disabled.
- [ ] 730 daily cases validate locally.

## QA

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

## Android Store Readiness

- [ ] Install Android cmdline-tools.
- [ ] Accept Android licenses with `flutter doctor --android-licenses`.
- [ ] Replace default launcher icon with final app icon.
- [ ] Verify small Android phone layout.
- [ ] Verify high contrast and large text.
- [ ] Verify reduced motion setting.
- [ ] Confirm release signing config.
- [ ] Build release APK/AAB.
