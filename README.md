> **Recovered source archive:** See [RECOVERY.md](RECOVERY.md) for provenance, missing generated files and current validation limits. Historical build/test statements below describe the original session.

# Screenshot Suspects

Offline Android-first Flutter game: read fictional group-chat receipts, spot contradictions, restore missing messages, accuse the culprit, and protect a daily streak.

## What Is Built

- Dark, premium Gen-Z UI with polished home, chat, evidence, result, archive, badges, profile, and settings screens.
- Fully local daily case engine with 30 bundled handcrafted seed cases in `assets/cases/handcrafted_cases.json`.
- Deterministic procedural generator for 730 daily cases from a fixed launch epoch.
- SQLite persistence via `sqflite` for generated cases and completed results.
- Local settings via `shared_preferences`.
- Local scoring, hints, streaks, streak savers, achievements, and archive state.
- Local share result card using screenshot rendering plus OS share sheet.
- No backend, API, Firebase, ads, analytics, login, cloud sync, or Android internet permission.

## Run

```bash
flutter pub get
flutter run
```

## Test

```bash
flutter analyze
flutter test
```

The suite validates 730-case generation, deterministic daily output, valid culprits/evidence/contradictions, scoring clamp behavior, streak increment/reset behavior, SQLite archive persistence, schema metadata, missing Android internet permission, and forbidden dependency names.

## Android Build

```bash
flutter build apk --debug
```

This workspace currently reports Android SDK setup issues in `flutter doctor`: missing Android command-line tools and unknown license status. Install cmdline-tools and run `flutter doctor --android-licenses` before producing a local APK.

## Architecture

- `lib/app`: app shell, router, theme.
- `lib/core`: local settings, haptics, reusable polished widgets.
- `lib/data`: SQLite database, repositories, game data models.
- `lib/domain/game_engine`: deterministic generator, scoring, streaks, achievements.
- `lib/features`: user-facing screens and game controller.
- `assets/cases`: bundled handcrafted seed case catalog.

The app maps each date to a stable daily index:

```dart
dailyIndex = daysSinceLaunchEpoch % 730
```

Generated cases are persisted after creation so completed cases can be revisited from Archive.

## Content Authoring

Add handcrafted cases to `assets/cases/handcrafted_cases.json`. Each seed is enriched by the local generator into full cast, chat, clues, puzzle steps, evidence, and explanation.

Example:

```json
{
  "title": "The Fake Payment Screenshot",
  "shortHook": "The amount was correct. The receipt ID was recycled.",
  "category": "Who didn’t pay?",
  "difficulty": "savage",
  "culpritMotive": "Reused an old screenshot to avoid paying today.",
  "coreClue": "The transaction ID matches a previous snack split.",
  "resultFlavorText": "Receipt King behavior."
}
```

Keep content fictional, light, adult-cast, and free of real people, brands, political/religious targeting, hateful content, sexual content, or defamation.

## Release Checklist

See `docs/RELEASE_CHECKLIST.md`.
