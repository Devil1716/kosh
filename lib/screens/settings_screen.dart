import 'package:flutter/material.dart';

import '../features/auth/presentation/register_screen.dart';
import '../features/auth/state/auth_controller.dart';
import '../features/social/domain/social_models.dart';
import '../features/social/state/social_store.dart';
import '../state/wallet_store.dart';
import '../widgets/category_picker.dart';
import '../widgets/kosh_chrome.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    final auth = AuthScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: Listenable.merge([store, auth, auth.sync]),
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              const KoshBrandMark(),
              const SizedBox(height: 16),
              SettingsSection(
                icon: Icons.person_outline,
                title: auth.isGuest ? 'Guest mode' : 'Account',
                child: ListenableBuilder(
                  listenable: SocialScope.of(context),
                  builder: (context, _) {
                    final social = SocialScope.of(context);
                    final sync = auth.sync.status;
                    final last = sync.lastSyncedAt;
                    return Column(
                      children: [
                        ListTile(
                          title: Text(
                            auth.isAuthenticated
                                ? auth.displayName
                                : social.me.displayName,
                          ),
                          subtitle: Text(
                            auth.isAuthenticated
                                ? (auth.email.isEmpty
                                      ? 'Signed in'
                                      : auth.email)
                                : 'Your data is currently stored locally.',
                          ),
                        ),
                        if (auth.isAuthenticated) ...[
                          ListTile(
                            dense: true,
                            title: Text('● ${sync.label}'),
                            subtitle: Text(
                              last == null
                                  ? 'Cloud sync connected'
                                  : 'Last synchronized: ${_rel(last)}',
                            ),
                          ),
                          TextButton(
                            onPressed: auth.busy ? null : auth.syncNow,
                            child: const Text('Sync Now'),
                          ),
                          TextButton(
                            onPressed: auth.busy
                                ? null
                                : () async => auth.signOut(),
                            child: const Text('Sign Out'),
                          ),
                        ] else ...[
                          const ListTile(
                            dense: true,
                            title: Text('GUEST MODE'),
                            subtitle: Text(
                              'Your data is local. Create an account to sync to the cloud.',
                            ),
                          ),
                          FilledButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AuthScope(
                                    controller: auth,
                                    child: const RegisterScreen(),
                                  ),
                                ),
                              );
                            },
                            child: const Text('Create Account'),
                          ),
                          TextButton(
                            onPressed: () async {
                              await auth.showLoginGate();
                            },
                            child: const Text('Open welcome / Sign In'),
                          ),
                        ],
                        TextFormField(
                          initialValue: social.me.displayName,
                          decoration: const InputDecoration(
                            labelText: 'Display name',
                          ),
                          onFieldSubmitted: (value) {
                            social.saveProfile(
                              KoshUser(
                                id: social.me.id,
                                displayName: value,
                                email: social.me.email,
                                phone: social.me.phone,
                                avatar: social.me.avatar,
                                upiId: social.me.upiId,
                                createdAt: social.me.createdAt,
                                updatedAt: DateTime.now(),
                              ),
                            );
                          },
                        ),
                        SwitchListTile(
                          title: const Text('Social notifications'),
                          subtitle: const Text(
                            'Splits, groups, confirmed settlements',
                          ),
                          value: social.notifyEnabled,
                          onChanged: social.setNotify,
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              SettingsSection(
                icon: Icons.palette_outlined,
                title: 'Appearance',
                child: Column(
                  children: [
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                          icon: Icon(Icons.phone_iphone),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                          icon: Icon(Icons.light_mode),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode),
                        ),
                      ],
                      selected: {store.themeMode},
                      onSelectionChanged: (value) =>
                          store.setTheme(value.first),
                    ),
                    SwitchListTile(
                      title: const Text('Compact chips'),
                      subtitle: const Text(
                        'Visual density stays tight on small screens',
                      ),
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
                        label:
                            '${store.currencySymbol}${store.monthlyBudget.round()}',
                        value: store.monthlyBudget.clamp(5000, 80000),
                        onChanged: store.setBudget,
                      ),
                      trailing: Text(
                        '${store.currencySymbol}${store.monthlyBudget.round()}',
                      ),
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
                icon: Icons.notifications_outlined,
                title: 'Alerts & lock',
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('In-app reminders'),
                      subtitle: const Text(
                        'Budget lines, upcoming recurring, goal hits',
                      ),
                      value: store.alertsEnabled,
                      onChanged: store.setAlerts,
                    ),
                    SwitchListTile(
                      title: const Text('PIN lock'),
                      subtitle: const Text(
                        'Local PIN only. Not biometric banking security.',
                      ),
                      value: store.lockEnabled,
                      onChanged: (on) async {
                        if (!on) {
                          await store.setPin('', enabled: false);
                          return;
                        }
                        final pin = TextEditingController();
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Set a 4+ digit PIN'),
                            content: TextField(
                              controller: pin,
                              obscureText: true,
                              keyboardType: TextInputType.number,
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Save'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) {
                          await store.setPin(pin.text.trim(), enabled: true);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SettingsSection(
                icon: Icons.account_balance_outlined,
                title: 'Connect account',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: Text(
                        'Automatically import your transactions via a '
                        'consent-driven financial-data provider. Kosh never '
                        'scrapes Google Pay private app data.',
                      ),
                    ),
                    ListTile(
                      leading: Icon(
                        store.accountLinked
                            ? Icons.link
                            : Icons.link_off_outlined,
                      ),
                      title: Text(
                        store.accountLinked
                            ? 'Demo account connected'
                            : 'Connect account',
                      ),
                      subtitle: Text(
                        store.importBusy
                            ? 'Importing…'
                            : store.accountLinked
                            ? (store.lastImportCount > 0
                                  ? 'Last sync added ${store.lastImportCount} entries'
                                  : 'Ready to refresh imports')
                            : 'Uses MockFinancialDataProvider in demo mode',
                      ),
                      trailing: store.importBusy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                      onTap: store.importBusy
                          ? null
                          : () async {
                              if (store.accountLinked) {
                                final n = await store
                                    .importProviderTransactions();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        n == 0
                                            ? 'No new transactions'
                                            : 'Imported $n transactions',
                                      ),
                                    ),
                                  );
                                }
                                return;
                              }
                              final ok = await store.connectAccount();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'Demo account connected · imports are labelled'
                                          : (store.importError ??
                                                'Connect failed'),
                                    ),
                                  ),
                                );
                              }
                            },
                    ),
                    if (store.accountLinked)
                      TextButton(
                        onPressed: store.disconnectAccount,
                        child: const Text('Disconnect demo account'),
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
                      subtitle: const Text(
                        'Fills the current month with sample entries',
                      ),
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
                      leading: Icon(
                        Icons.delete_forever,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      title: const Text('Clear all entries'),
                      subtitle: const Text(
                        'Removes every record stored on this device',
                      ),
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

  static String _rel(DateTime at) {
    final delta = DateTime.now().difference(at);
    if (delta.inMinutes < 1) return 'just now';
    if (delta.inMinutes < 60) return '${delta.inMinutes} minutes ago';
    if (delta.inHours < 24) return '${delta.inHours} hours ago';
    return '${delta.inDays} days ago';
  }
}
