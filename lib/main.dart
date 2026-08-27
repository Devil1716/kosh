import 'package:flutter/material.dart';

import 'app.dart';
import 'state/wallet_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = WalletStore();
  await store.hydrate();
  runApp(KoshApp(store: store));
}
