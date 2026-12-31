# Kin — Family Recipes

Home-cooked family recipes, stories, and heirloom cards — preserved and shared across **iOS**, **Web**, and **Android**.

**Live Web App:** https://asialeann20.github.io/hearth/

## Features

- **Family stories & attribution** — Preserve contributor names, relationships, origin years, and occasion tags alongside every dish.
- **Discovery & filtering** — Search by title, ingredient, contributor, or story; filter by category, dietary tags, occasions, and favorites.
- **Serving scaler & Cook Mode** — Scale recipes with readable kitchen fractions (`¼`, `⅓`, `½`, `⅔`, `¾`), check off ingredients, and follow swipeable full-screen steps with built-in countdown timers.
- **Family notes & variations** — Save star ratings, table notes, and *"Make It My Way"* household twists right next to the original recipe.
- **Heirloom Recipe Card Studio** — Preview double-bordered printable recipe cards in 4 paper stocks and export to **PDF** or **PNG**.
- **Weekly Meal Planner & Grocery List** — Plan Monday–Sunday meals and auto-merge ingredients into an aisle-grouped shopping list.
- **Offline-first sharing** — Local storage with `SharedPreferences`, full-cookbook JSON export/import, and compact `#recipe=...` shareable links that auto-import on launch.

## Apple / iOS Development

The `ios/` project is preconfigured for Apple devices:
- Display name: **Kin**
- Bundle ID: `com.asialeann20.kin` (change in Xcode to match your Apple Developer Team)
- Minimum iOS version: **iOS 15.0**
- Custom **K** AppIcon set (all 15 RGB no-alpha sizes) and matching `#FAF5EE` cream linen `LaunchScreen.storyboard`
- `ITSAppUsesNonExemptEncryption = false` set in `ios/Runner/Info.plist` for faster TestFlight uploads

### Build on a Mac (Xcode)
```bash
flutter pub get
cd ios && pod install && cd ..
open ios/Runner.xcworkspace   # Select your Team under Signing & Capabilities, then Run or Archive
```

### Build Without a Mac (GitHub Actions)
Go to **Actions → Build iOS (Kin) → Run workflow** in this repository. It runs on a `macos-latest` runner, checks `flutter analyze` and `flutter test`, and outputs a downloadable **`Kin-iOS-unsigned.ipa`** artifact you can inspect, sideload, or extend with App Store Connect signing secrets for TestFlight.

### Quick iPhone Install Today (Safari PWA)
Open https://asialeann20.github.io/hearth/ in **Safari** → tap **Share** → **Add to Home Screen** → **Add**. Includes a dedicated `180×180` `apple-touch-icon` and Kin cream/terracotta standalone manifest.

## Local Development & Tests

```bash
flutter pub get
flutter analyze
flutter test
flutter run                                       # iOS Simulator, Android, or Chrome
flutter build web --release --base-href /hearth/  # Web bundle for GitHub Pages
flutter build apk --release                       # Android APK
```
