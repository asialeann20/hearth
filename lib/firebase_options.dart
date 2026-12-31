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
        return ios;
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'macOS Firebase options are not registered yet. '
          'Add a macOS app in Firebase Console and run `flutterfire configure`.',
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

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCthxkXBN4ilcZ9tgx5gqla3L7y1J3iQaA',
    appId: '1:115451179741:ios:2949229b342f8639c1e134',
    messagingSenderId: '115451179741',
    projectId: 'kin-family-recipes',
    storageBucket: 'kin-family-recipes.firebasestorage.app',
    iosClientId: '115451179741-8f5s8noln3etdkhl1q4m64qjfd1lj2b1.apps.googleusercontent.com',
    iosBundleId: 'com.asialeann20.kin',
  );
}
