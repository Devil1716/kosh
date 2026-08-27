import 'package:flutter/material.dart';

import '../state/wallet_store.dart';
import '../widgets/category_picker.dart';
import '../widgets/kosh_chrome.dart';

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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              const KoshBrandMark(),
              const SizedBox(height: 16),
              SettingsSection(
                icon: Icons.palette_outlined,
                title: 'Appearance',
                child: Column(
                  children: [
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.phone_iphone)),
                        ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode)),
                        ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode)),
                      ],
                      selected: {store.themeMode},
                      onSelectionChanged: (value) => store.setTheme(value.first),
                    ),
                    SwitchListTile(
                      title: const Text('Compact chips'),
                      subtitle: const Text('Visual density stays tight on small screens'),
                      value: true,
                      onChanged: (_) {},
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SettingsSection(
                icon: Icons.savings_outlined,
                title: 'Money',
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('Monthly spend budget'),
                      subtitle: Slider(
                        min: 5000,
                        max: 80000,
                        divisions: 15,
                        label: '${store.currencySymbol}${store.monthlyBudget.round()}',
                        value: store.monthlyBudget.clamp(5000, 80000),
                        onChanged: (value) {
                          store.setBudget(value);
                        },
                      ),
                      trailing: Text('${store.currencySymbol}${store.monthlyBudget.round()}'),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Currency symbol'),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Wrap(
                        spacing: 8,
                        children: ['₹', '\$', '€', '£'].map((symbol) {
                          return ChoiceChip(
                            label: Text(symbol),
                            selected: store.currencySymbol == symbol,
                            onSelected: (_) => store.setSymbol(symbol),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SettingsSection(
                icon: Icons.science_outlined,
                title: 'Demo & data',
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.auto_awesome),
                      title: const Text('Load demo month'),
                      subtitle: const Text('Fills the current month with sample entries'),
                      onTap: () async {
                        await store.loadDemoMonth();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Demo month loaded')),
                          );
                        }
                      },
                    ),
                    ListTile(
                      leading: Icon(Icons.delete_forever, color: Theme.of(context).colorScheme.error),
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
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
