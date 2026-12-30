# Hearth — Family Recipes

A warm, heirloom Flutter cookbook for preserving, cooking, and sharing family recipes across Web, Android, and iOS.

**Live Web App:** https://asialeann20.github.io/hearth/

## Features

- **Family stories & attribution** — Preserve contributor names, relationships, origin years, and occasion tags alongside every dish.
- **Discovery & filtering** — Search by title, ingredient, contributor, or story; filter by category, dietary tags, occasions, and favorites.
- **Serving scaler & Cook Mode** — Scale recipes with readable kitchen fractions (`¼`, `⅓`, `½`, `⅔`, `¾`), check off ingredients, and follow swipeable full-screen steps with built-in countdown timers.
- **Family notes & variations** — Save star ratings, table notes, and *"Make It My Way"* household twists right next to the original recipe.
- **Heirloom Recipe Card Studio** — Preview double-bordered printable recipe cards in 4 paper stocks and export to **PDF** or **PNG**.
- **Weekly Meal Planner & Grocery List** — Plan Monday–Sunday meals and auto-merge ingredients into an aisle-grouped shopping list.
- **Offline-first sharing** — Local storage with `SharedPreferences`, full-cookbook JSON export/import, and compact `#recipe=...` shareable links that auto-import on launch.

## Running Locally

```bash
flutter pub get
flutter run                                       # Android, iOS, or Chrome
flutter build web --release --base-href /hearth/  # Web bundle for GitHub Pages
flutter build apk --release                       # Android APK
```

## Tests & Analysis

```bash
flutter analyze
flutter test
```
