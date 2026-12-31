import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase configuration for the `kin-family-recipes` project.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'iOS/macOS Firebase options are not registered yet. '
          'Add an iOS app in Firebase Console and run `flutterfire configure`.',
        );
      case TargetPlatform.android:
        throw UnsupportedError(
          'Android Firebase options are not registered yet. '
          'Add an Android app in Firebase Console and run `flutterfire configure`.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCnU9e8ki8xMKSN1V_PUEddGzdOpDe2jOQ',
    appId: '1:115451179741:web:f7c1fe91ccd5d1dbc1e134',
    messagingSenderId: '115451179741',
    projectId: 'kin-family-recipes',
    authDomain: 'kin-family-recipes.firebaseapp.com',
    storageBucket: 'kin-family-recipes.firebasestorage.app',
    measurementId: 'G-2XYSKN3KNN',
  );
}
