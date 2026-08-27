import 'package:flutter/material.dart';

import '../state/wallet_store.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          return ListView(
            children: [
              const ListTile(title: Text('Appearance')),
              RadioListTile<ThemeMode>(
                title: const Text('System'),
                value: ThemeMode.system,
                groupValue: store.themeMode,
                onChanged: (value) => store.setTheme(value!),
              ),
              RadioListTile<ThemeMode>(
                title: const Text('Light'),
                value: ThemeMode.light,
                groupValue: store.themeMode,
                onChanged: (value) => store.setTheme(value!),
              ),
              RadioListTile<ThemeMode>(
                title: const Text('Dark'),
                value: ThemeMode.dark,
                groupValue: store.themeMode,
                onChanged: (value) => store.setTheme(value!),
              ),
              const Divider(),
              const ListTile(title: Text('Currency symbol')),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  children: ['₹', '\$', '€', '£'].map((symbol) {
                    final selected = store.currencySymbol == symbol;
                    return ChoiceChip(
                      label: Text(symbol),
                      selected: selected,
                      onSelected: (_) => store.setSymbol(symbol),
                    );
                  }).toList(),
                ),
              ),
              const Divider(),
              ListTile(
                title: const Text('Clear all entries'),
                subtitle: const Text('Removes every record stored on this device'),
                textColor: Theme.of(context).colorScheme.error,
                onTap: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Wipe the ledger?'),
                      content: const Text('This cannot be undone.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Wipe'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await store.wipe();
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
