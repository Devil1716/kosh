import 'package:flutter/material.dart';

import '../../../core/theme/kosh_tokens.dart';
import '../../../shared/widgets/kosh_ds.dart';
import '../state/auth_controller.dart';

class GuestMigrationSheet extends StatelessWidget {
  const GuestMigrationSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: KoshTokens.line,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Your Kosh data is ready.',
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Sync your existing local ledger, friends, and splits into this account?',
              style: text.bodyMedium?.copyWith(color: KoshTokens.textMuted),
            ),
            const SizedBox(height: 24),
            KoshButton(
              label: auth.busy ? 'Syncing…' : 'Sync My Data',
              onPressed: auth.busy
                  ? null
                  : () async {
                      await auth.migrateGuestData();
                      if (context.mounted) Navigator.pop(context);
                    },
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: auth.busy
                  ? null
                  : () async {
                      await auth.startFreshAfterAuth();
                      if (context.mounted) Navigator.pop(context);
                    },
              child: const Text('Start Fresh'),
            ),
          ],
        ),
      ),
    );
  }
}
