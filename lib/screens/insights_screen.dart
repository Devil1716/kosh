import 'package:flutter/material.dart';

import '../state/wallet_store.dart';
import '../widgets/month_chart.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final slices = store.spendByCategory;
          if (slices.isEmpty) {
            return const Center(child: Text('Spend something this month to see a split.'));
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Spend split',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 220,
                child: MonthChart(
                  slices: slices,
                  holeColor: Theme.of(context).scaffoldBackgroundColor,
                ),
              ),
              const SizedBox(height: 24),
              ...slices.entries.map((item) {
                final total = store.monthSpend;
                final share = total == 0 ? 0 : (item.value / total * 100);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.key.label),
                  trailing: Text(
                    '${store.currencySymbol}${item.value.toStringAsFixed(0)}  ·  ${share.toStringAsFixed(0)}%',
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
