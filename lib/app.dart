import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'state/wallet_store.dart';
import 'theme/kosh_theme.dart';

class KoshApp extends StatelessWidget {
  const KoshApp({super.key, required this.store});

  final WalletStore store;

  @override
  Widget build(BuildContext context) {
    return WalletScope(
      store: store,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          return MaterialApp(
            title: 'Kosh',
            debugShowCheckedModeBanner: false,
            theme: KoshTheme.light(),
            darkTheme: KoshTheme.dark(),
            themeMode: store.themeMode,
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
