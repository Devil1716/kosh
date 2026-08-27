// Generated for project kosh-pocket-app. Client API keys are expected in mobile apps.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDEXKyxrFFKkqYr5wbNlj1Cq7n-Y5vnZKM',
    appId: '1:125420876410:web:27af14b523fc29ad69c1c3',
    messagingSenderId: '125420876410',
    projectId: 'kosh-pocket-app',
    authDomain: 'kosh-pocket-app.firebaseapp.com',
    storageBucket: 'kosh-pocket-app.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBB00ItG_OIMN2hCraCocrYRIgNdOgUQ3M',
    appId: '1:125420876410:android:9eb298a723185dc169c1c3',
    messagingSenderId: '125420876410',
    projectId: 'kosh-pocket-app',
    storageBucket: 'kosh-pocket-app.firebasestorage.app',
  );
}
