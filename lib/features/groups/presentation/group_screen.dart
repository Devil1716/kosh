import 'package:flutter/material.dart';

import '../../../shared/widgets/kosh_ds.dart';
import '../../settlements/presentation/settle_up_screen.dart';
import '../../social/state/social_store.dart';
import '../../splitting/domain/split_engine.dart';
import '../../splitting/presentation/split_bill_screen.dart';

class GroupScreen extends StatelessWidget {
  const GroupScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) {
    final social = SocialScope.of(context);
    return ListenableBuilder(
      listenable: social,
      builder: (context, _) {
        final group = social.groups.firstWhere((g) => g.id == groupId);
        final groupExpenses = social.expenses
            .where((e) => e.groupId == groupId)
            .toList();
        final total = groupExpenses.fold<int>(
          0,
          (sum, e) => sum + e.totalPaise,
        );
        final snap = social.balancesForGroup(groupId);
        return Scaffold(
          appBar: AppBar(title: Text(group.name.toUpperCase())),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              KoshCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total spent'),
                    Text(
                      Money.formatPaise(total),
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snap.owedByMe > 0
                          ? 'You owe ${Money.formatPaise(snap.owedByMe)}'
                          : 'You are settled in this group',
                    ),
                    ...snap.perPerson
                        .where((p) => p.paise > 0)
                        .map(
                          (p) => Text(
                            '${social.nameOf(p.userId)} owes you ${Money.formatPaise(p.paise)}',
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: KoshButton(
                      label: 'Add Expense',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SplitBillScreen(
                              groupId: group.id,
                              participantIds: group.memberIds,
                              title: 'Dinner',
                              rupees: 2400,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: KoshButton(
                      label: 'Settle Up',
                      tonal: true,
                      onPressed: snap.suggestions.isEmpty
                          ? null
                          : () {
                              final mine = snap.suggestions.firstWhere(
                                (s) =>
                                    s.fromId == social.me.id ||
                                    s.toId == social.me.id,
                                orElse: () => snap.suggestions.first,
                              );
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      SettleUpScreen(suggestion: mine),
                                ),
                              );
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Members'),
              Wrap(
                spacing: 8,
                children: group.memberIds
                    .map((id) => Chip(label: Text(social.nameOf(id))))
                    .toList(),
              ),
              const SizedBox(height: 16),
              const Text('Recent expenses'),
              ...groupExpenses.map(
                (exp) => ListTile(
                  title: Text(exp.title),
                  subtitle: Text(
                    '${social.nameOf(exp.payerId)} paid · ${exp.syncState.name}',
                  ),
                  trailing: Text(Money.formatPaise(exp.totalPaise)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
