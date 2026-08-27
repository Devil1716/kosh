import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../state/wallet_store.dart';
import '../widgets/month_chart.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    final money = NumberFormat.decimalPattern();
    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final slices = store.spendByCategory;
          if (slices.isEmpty) {
            return const Center(
              child: Text('Spend something this month to see a split.'),
            );
          }
          final leftover = store.budgetLeft;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: ListTile(
                  title: Text(
                    leftover >= 0
                        ? '${store.currencySymbol}${money.format(leftover.round())} left in budget'
                        : '${store.currencySymbol}${money.format(leftover.abs().round())} over budget',
                  ),
                  subtitle: Text(
                    'Spent ${store.currencySymbol}${money.format(store.monthSpend.round())} of ${store.currencySymbol}${money.format(store.monthlyBudget.round())}',
                  ),
                ),
              ),
              const SizedBox(height: 20),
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
                  leading: Icon(item.key.icon),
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
