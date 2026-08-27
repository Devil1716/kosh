import 'package:flutter/material.dart';

import '../../../core/theme/kosh_tokens.dart';
import '../../groups/presentation/group_screen.dart';
import '../../settlements/domain/balance_engine.dart';
import '../../settlements/presentation/settle_up_screen.dart';
import '../../social/data/demo_social.dart';
import '../../social/domain/social_models.dart';
import '../../social/state/social_store.dart';
import '../../splitting/domain/split_engine.dart';
import '../../splitting/presentation/split_bill_screen.dart';

class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final social = SocialScope.of(context);
    return ListenableBuilder(
      listenable: social,
      builder: (context, _) {
        final q = _query.trim().toLowerCase();
        final friends = social.friendships.where(
          (f) => f.status == FriendStatus.accepted,
        );
        final pending = social.friendships.where(
          (f) => f.status == FriendStatus.pending && f.toId == social.me.id,
        );
        final balances = social.balances;
        final owe = balances.perPerson.where((p) => p.paise < 0).toList();
        final owed = balances.perPerson.where((p) => p.paise > 0).toList();
        final people = social.users.where((u) {
          if (u.id == social.me.id) return false;
          if (q.isEmpty) return true;
          return u.displayName.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q);
        });
        final text = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(
            title: const Text('People'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Center(
                  child: Text(
                    social.syncLabel,
                    style: text.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
            children: [
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Search people',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Text('PEOPLE', style: text.labelLarge),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SplitBillScreen(
                            participantIds: [
                              DemoSocial.youId,
                              DemoSocial.arjun,
                              DemoSocial.rahul,
                              DemoSocial.priya,
                            ],
                            groupId: 'goa-trip',
                            title: 'Dinner',
                            rupees: 2400,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.call_split, size: 16),
                    label: const Text('Split'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('You owe', style: text.titleMedium),
              const SizedBox(height: 4),
              if (owe.isEmpty)
                Text('Nothing outstanding.', style: text.bodySmall)
              else
                ...owe.map(
                  (row) => _balanceRow(context, social, row, owing: true),
                ),
              const SizedBox(height: 20),
              Text('You are owed', style: text.titleMedium),
              const SizedBox(height: 4),
              if (owed.isEmpty)
                Text('No inbound balances.', style: text.bodySmall)
              else
                ...owed.map(
                  (row) => _balanceRow(context, social, row, owing: false),
                ),
              const SizedBox(height: 24),
              Text('Friends', style: text.titleMedium),
              const SizedBox(height: 4),
              ...friends.map((f) {
                final other = f.fromId == social.me.id ? f.toId : f.fromId;
                final name = social.nameOf(other);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: KoshTokens.lift,
                    child: Text(name.isEmpty ? '?' : name.substring(0, 1)),
                  ),
                  title: Text(name),
                  subtitle: Text(
                    social.userById(other)?.upiId ?? '',
                    style: text.bodySmall,
                  ),
                  trailing: IconButton(
                    tooltip: 'Remove',
                    onPressed: () => social.removeFriend(f.id),
                    icon: const Icon(Icons.person_remove_outlined, size: 20),
                  ),
                );
              }),
              const SizedBox(height: 24),
              Text('Groups', style: text.titleMedium),
              ...social.groups.map((group) {
                final snap = social.balancesForGroup(group.id);
                return InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GroupScreen(groupId: group.id),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                group.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${group.memberIds.length} members',
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          snap.owedByMe > 0
                              ? Money.formatPaise(snap.owedByMe)
                              : 'Settled',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (pending.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Requests', style: text.titleMedium),
                ...pending.map((f) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(social.nameOf(f.fromId)),
                    subtitle: const Text('Friend request'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => social.setFriendStatus(
                            f.id,
                            FriendStatus.rejected,
                          ),
                          child: const Text('Reject'),
                        ),
                        FilledButton(
                          onPressed: () => social.setFriendStatus(
                            f.id,
                            FriendStatus.accepted,
                          ),
                          child: const Text('Accept'),
                        ),
                      ],
                    ),
                  );
                }),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Text('Directory', style: text.titleMedium),
                  const Spacer(),
                  Text('+ Add Friend', style: text.bodySmall),
                ],
              ),
              ...people.map((user) {
                final linked = friends.any(
                  (f) => f.fromId == user.id || f.toId == user.id,
                );
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: KoshTokens.lift,
                    child: Text(user.displayName.substring(0, 1)),
                  ),
                  title: Text(user.displayName),
                  subtitle: Text(
                    user.upiId.isEmpty ? user.email : user.upiId,
                    style: text.bodySmall,
                  ),
                  trailing: linked
                      ? Text('Friend', style: text.bodySmall)
                      : TextButton(
                          onPressed: () => social.sendFriendRequest(user.id),
                          child: const Text('Add'),
                        ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _balanceRow(
    BuildContext context,
    SocialStore social,
    PersonBalance row, {
    required bool owing,
  }) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: KoshTokens.lift,
            child: Text(social.nameOf(row.userId).substring(0, 1)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              social.nameOf(row.userId),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Money.formatPaise(row.paise.abs()),
                style: TextStyle(
                  color: owing ? KoshTokens.danger : KoshTokens.success,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(40, 28),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SplitBillScreen(
                            participantIds: [social.me.id, row.userId],
                          ),
                        ),
                      );
                    },
                    child: Text('Split', style: text.bodySmall),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(48, 28),
                    ),
                    onPressed: () {
                      final suggestion = social.suggestionWith(row.userId);
                      if (suggestion == null) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              SettleUpScreen(suggestion: suggestion),
                        ),
                      );
                    },
                    child: Text(
                      'Settle',
                      style: text.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
