import 'package:flutter/material.dart';

import 'app.dart';
import 'state/wallet_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = WalletStore();
  // Show UI first so a storage hang never leaves a blank page.
  runApp(KoshApp(store: store));
  try {
    await store.hydrate();
  } catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
  }
}
