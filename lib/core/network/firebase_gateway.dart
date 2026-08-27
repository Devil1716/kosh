import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

class FirebaseGateway {
  const FirebaseGateway();

  static bool get isReady => Firebase.apps.isNotEmpty;

  /// Pass `--dart-define=USE_FIREBASE_EMULATOR=true` to attach local emulators.
  static bool get useEmulator {
    const flag = String.fromEnvironment('USE_FIREBASE_EMULATOR');
    return flag == 'true' || flag == '1';
  }

  static String get emulatorHost {
    const host = String.fromEnvironment(
      'FIREBASE_EMULATOR_HOST',
      defaultValue: '127.0.0.1',
    );
    return host;
  }

  static Future<bool> bootstrap() async {
    if (isReady) {
      await _maybeConnectEmulators();
      return true;
    }
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await _maybeConnectEmulators();
      return true;
    } catch (error) {
      debugPrint('Firebase unavailable: $error');
    }
    return false;
  }

  static Future<void> _maybeConnectEmulators() async {
    if (!useEmulator || !isReady) return;
    try {
      await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
      debugPrint(
        'Firebase emulators attached at $emulatorHost (Auth 9099, Firestore 8080)',
      );
    } catch (error) {
      debugPrint('Firebase emulator attach failed: $error');
    }
  }
}
