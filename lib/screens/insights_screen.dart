import 'package:flutter/material.dart';

import '../state/wallet_store.dart';
import '../widgets/insight_cards.dart';
import '../widgets/kosh_chrome.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
        actions: [
          IconButton.filledTonal(
            tooltip: 'Reload demo',
            onPressed: store.loadDemoMonth,
            icon: const Icon(Icons.auto_awesome),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final slices = store.spendByCategory;
          if (slices.isEmpty) {
            return const Center(
              child: KoshSurface(
                child: Text('Spend something this month to see a split.'),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              InsightKpiCard(
                symbol: store.currencySymbol,
                leftover: store.budgetLeft,
                spent: store.monthSpend,
                budget: store.monthlyBudget,
              ),
              const SizedBox(height: 12),
              CategorySplitCard(
                slices: slices,
                symbol: store.currencySymbol,
                total: store.monthSpend,
              ),
              const SizedBox(height: 12),
              const InsightTips(),
            ],
          );
        },
      ),
    );
  }
}
