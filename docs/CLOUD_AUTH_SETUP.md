# Connecting Real Cloud Auth & Sync (Firebase)

Right now, **Kin** ships with:
- Complete **Apple**, **Google**, and **Email** sign-in/sign-up UI in [`lib/screens/auth_screen.dart`](../lib/screens/auth_screen.dart)
- A clean [`AuthService`](../lib/services/auth_service.dart) interface backed by `LocalAuthService` (salted SHA-256 hashes on-device)
- Completely **blank starts** for every new user and **per-user isolated cookbooks**
- Working **`KIN-XXXX-XXXX` invite codes** and `#invite=...` links across accounts on the same device

When you're ready to sync accounts and shared cookbooks across **different phones and computers**:

## 1. Create a Free Firebase Project
1. Go to https://console.firebase.google.com → **Add project** → name it `kin-family-recipes`.
2. In **Authentication → Sign-in method**, enable:
   - **Email/Password**
   - **Google**
   - **Apple** *(requires your Apple Developer Team ID + Services ID once approved)*
3. In **Firestore Database → Create database** (start in production mode).

## 2. Wire FlutterFire
```bash
dart pub global activate flutterfire_cli
flutterfire configure
flutter pub add firebase_core firebase_auth cloud_firestore google_sign_in sign_in_with_apple
```

## 3. Swap the Implementation
1. Implement `FirebaseAuthService extends AuthService` inside `lib/services/` delegating to `FirebaseAuth.instance`, `GoogleSignIn`, and `SignInWithApple`.
2. Sync `cookbooks` and `recipes` collections in Cloud Firestore scoped by `memberIds` (`arrayContains: currentUser.uid`) and enforce Firestore Security Rules so only members can read/write a cookbook.
3. Flip `CloudBackendConfig.isConnected = true` in [`lib/services/auth_service.dart`](../lib/services/auth_service.dart).

## 4. Recommended Firestore Security Rules Starter
```text
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /cookbooks/{bookId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null && request.resource.data.ownerId == request.auth.uid;
      allow update: if request.auth != null &&
        (request.auth.uid in resource.data.memberIds ||
         request.resource.data.diff(resource.data).affectedKeys().hasOnly(['memberIds']));
      allow delete: if request.auth != null && resource.data.ownerId == request.auth.uid;
    }
    match /recipes/{recipeId} {
      allow read, write: if request.auth != null &&
        request.auth.uid in get(/databases/$(database)/documents/cookbooks/$(request.resource.data.cookbookId)).data.memberIds;
    }
  }
}
```
