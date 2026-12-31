# Kin — App Store Release Checklist

Everything you need to copy-paste when taking **Kin** from **TestFlight** to the public **App Store**.

## 1. App Store Connect Listing Details

- **App Name:** `Kin — Family Recipes` *(or `Kin`)*
- **Subtitle (30 chars max):** `Keep recipes in the family`
- **Bundle ID:** `com.asialeann20.kin`
- **Primary Category:** `Food & Drink`
- **Secondary Category:** `Lifestyle`
- **Age Rating:** `4+` (No objectionable content, no ads, no gambling)
- **Price:** Free
- **Support URL:** `https://github.com/asialeann20/hearth/issues`
- **Privacy Policy URL:** `https://asialeann20.github.io/hearth/privacy.html` *(hosted live!)*
- **Keywords (100 chars max):** `family,recipes,cookbook,heirloom,meal planner,grocery list,cooking,kitchen,share`

### Promotional Text (170 chars)
> Save family heirlooms and social recipe links, cook hands-free with timers, share private cookbooks with invite codes, and customize colors, fonts, & dark mode.

### Description
> **Kin** is a warm, private home for your family's favorite recipes.
>
> **Keep every dish, link, and story**
> • Organize recipes across multiple cookbooks (Sunday Dinners, Grandma's Baking, Holiday Classics, and more).
> • Save recipe links from TikTok, Facebook, Instagram, YouTube, Pinterest, or the web straight into your "Have To Try It" cookbook.
> • Snap real photos from your camera or photo library, synced across your devices.
> • Preserve family stories, origin years, tips, and ingredient notes right beside the recipe.
>
> **Share only with who you choose**
> • Every account starts completely private and blank.
> • Share a cookbook anytime with a private `KIN-XXXX-XXXX` invite code or clickable link.
> • Print heirloom recipe cards or export a JSON backup anytime.
>
> **Make it yours & cook hands-free**
> • Customize Kin in **Kitchen Studio** with 8 color palettes, 6 paper moods (including Midnight Dark Mode), 4 font styles, 3 corner shapes, and 3 Cookbook layouts.
> • Scale servings smoothly with clean kitchen fractions.
> • Step-by-step Cook Mode with built-in timers and a sticky side-by-side ingredients pane on wide screens.
> • Weekly Meal Planner and auto-merged Grocery List by aisle.

## 2. App Privacy Nutrition Labels

In **App Store Connect → App Privacy**, declare:
- **Tracking:** No (Kin does **not** track users across apps/websites.)
- **Contact Info → Email Address, Name:** Collected, linked to user, used for *App Functionality* only.
- **User Content → Photos or Videos, Other User Content:** Collected, linked to user, used for *App Functionality* only (recipes, cookbooks, meal plans, photos).
- **Identifiers → User ID:** Collected, linked to user, used for *App Functionality* only (Firebase Auth UID).

## 3. App Review Notes (Important!)

Paste into **App Review Information → Notes**:
> Kin starts completely empty for every new user for privacy. To test recipe sharing and customization:
> 1. Sign in with Sign in with Apple, Google, or create an account with Email.
> 2. Tap "Create Your First Cookbook" to make a cookbook, then add a recipe (with optional photo) or tap "Save Recipe Link" to drop a food link into "Have To Try It".
> 3. Copy the cookbook's KIN-XXXX-XXXX invite code from the Family tab to test joining from a second account.
> 4. Tap the Settings gear icon (top right of Cookbook or Family) to open Kitchen Studio for themes, dark mode, fonts, and layouts.
> 5. Account deletion is available inside Settings & Style (gear icon) → Privacy & Data → Delete Account.

## 4. Required Screenshot Sizes (2026 / 2027)

- **iPhone 6.9" Display:** `1320 × 2868` px (or `1290 × 2796` px)
- **iPhone Duo (Outer 5.4"):** `1398 × 2034` px
- **iPhone Duo (Inner 7.6"):** `2007 × 2853` px (or `1878 × 2670` px)
- **iPad 13" Display** *(if supporting iPad)*: `2064 × 2752` px

## 5. Pre-Submission Checklist

- [x] In-app **Account Deletion** implemented (Guideline 5.1.1(v)) — inside **Settings & Style → Privacy & Data → Delete Account**
- [x] Hosted **Privacy Policy** live at `https://asialeann20.github.io/hearth/privacy.html`
- [x] Camera & Photo Library usage descriptions added to `Info.plist`
- [x] `ITSAppUsesNonExemptEncryption = false` set in `Info.plist`
- [x] **Sign in with Apple** entitlement + **Associated Domains** (`applinks:asialeann20.github.io`) configured in `Runner.entitlements`
- [x] `web/.well-known/apple-app-site-association` added with `P5NHUDHW53.com.asialeann20.kin`
- [x] In **Apple Developer → Identifiers → `com.asialeann20.kin`**, **Sign in with Apple** and **Associated Domains** enabled
- [x] In **Firebase Console → Authentication → Sign-in method**, **Apple**, **Google**, and **Email/Password** enabled
- [x] Recipe photos compress and sync directly inside Cloud Firestore (100% free Spark plan — no Blaze billing needed)
- [x] In **Firebase Console → Firestore → Rules**, `firestore.rules` published
- [x] **Kin v1.3.0 (Build 18)** uploaded to TestFlight (`1dc1c07b-b5f6-4769-b128-7032d54dc1bc`)
- [ ] Before **April 2027**, switch the GitHub Actions runner to `xcode-27` (iOS 27 SDK) to satisfy Apple's April 2027 SDK requirement and unlock full edge-to-edge iPhone Duo canvas
