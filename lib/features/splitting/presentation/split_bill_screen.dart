import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/kosh_tokens.dart';
import '../../../shared/widgets/kosh_ds.dart';
import '../../social/state/social_store.dart';
import '../domain/split_engine.dart';

class SplitBillScreen extends StatefulWidget {
  const SplitBillScreen({
    super.key,
    this.participantIds = const [],
    this.groupId,
    this.title = 'Dinner',
    this.rupees = 2400,
  });

  final List<String> participantIds;
  final String? groupId;
  final String title;
  final int rupees;

  @override
  State<SplitBillScreen> createState() => _SplitBillScreenState();
}

class _SplitBillScreenState extends State<SplitBillScreen> {
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late List<String> _people;
  SplitMethod _method = SplitMethod.equal;
  final Map<String, TextEditingController> _exact = {};
  final Map<String, TextEditingController> _pct = {};
  final List<_ItemDraft> _items = [];

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.title);
    _amount = TextEditingController(text: '${widget.rupees}');
    _people = [...widget.participantIds];
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    for (final c in _exact.values) {
      c.dispose();
    }
    for (final c in _pct.values) {
      c.dispose();
    }
    super.dispose();
  }

  SplitDraft _draft(SocialStore social) {
    final total = Money.rupeesToPaise(
      double.tryParse(_amount.text.trim()) ?? 0,
    );
    if (_people.isEmpty) {
      _people = [social.me.id];
    }
    for (final id in _people) {
      _exact.putIfAbsent(id, () => TextEditingController());
      _pct.putIfAbsent(id, () => TextEditingController());
    }
    return SplitDraft(
      totalPaise: total,
      participantIds: _people,
      method: _method,
      exactPaise: {
        for (final id in _people)
          id: Money.rupeesToPaise(double.tryParse(_exact[id]?.text ?? '') ?? 0),
      },
      percentages: {
        for (final id in _people)
          id: double.tryParse(_pct[id]?.text ?? '') ?? 0,
      },
      items: _items
          .map(
            (item) => SplitItem(
              name: item.name.text,
              paise: Money.rupeesToPaise(
                double.tryParse(item.amount.text) ?? 0,
              ),
              participantIds: item.people,
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final social = SocialScope.of(context);
    return ListenableBuilder(
      listenable: social,
      builder: (context, _) {
        final draft = _draft(social);
        final result = social.preview(draft);
        return Scaffold(
          appBar: AppBar(title: const Text('Split bill')),
          body: AnimatedSwitcher(
            duration: KoshTokens.motion,
            child: ListView(
              key: ValueKey(_method),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                TextField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: const InputDecoration(labelText: 'Amount (₹)'),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                Text(
                  '${_people.length} people',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final user in social.users)
                      FilterChip(
                        label: Text(user.displayName),
                        selected: _people.contains(user.id),
                        onSelected: (on) {
                          setState(() {
                            if (on) {
                              _people.add(user.id);
                            } else {
                              _people.remove(user.id);
                            }
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SegmentedButton<SplitMethod>(
                  segments: const [
                    ButtonSegment(
                      value: SplitMethod.equal,
                      label: Text('Equal'),
                    ),
                    ButtonSegment(
                      value: SplitMethod.exact,
                      label: Text('Exact'),
                    ),
                    ButtonSegment(
                      value: SplitMethod.percentage,
                      label: Text('%'),
                    ),
                    ButtonSegment(
                      value: SplitMethod.items,
                      label: Text('Items'),
                    ),
                  ],
                  selected: {_method},
                  onSelectionChanged: (value) =>
                      setState(() => _method = value.first),
                ),
                const SizedBox(height: 12),
                if (_method == SplitMethod.exact)
                  ..._people.map(
                    (id) => TextField(
                      controller: _exact[id],
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: '${social.nameOf(id)} ₹',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                if (_method == SplitMethod.percentage)
                  ..._people.map(
                    (id) => TextField(
                      controller: _pct[id],
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: '${social.nameOf(id)} %',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                if (_method == SplitMethod.items) ...[
                  KoshButton(
                    label: 'Add item',
                    tonal: true,
                    onPressed: () {
                      setState(() {
                        _items.add(_ItemDraft(people: [..._people]));
                      });
                    },
                  ),
                  ..._items.map((item) {
                    return KoshCard(
                      child: Column(
                        children: [
                          TextField(
                            controller: item.name,
                            decoration: const InputDecoration(
                              labelText: 'Item',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          TextField(
                            controller: item.amount,
                            decoration: const InputDecoration(labelText: '₹'),
                            onChanged: (_) => setState(() {}),
                          ),
                          Wrap(
                            children: _people
                                .map(
                                  (id) => FilterChip(
                                    label: Text(social.nameOf(id)),
                                    selected: item.people.contains(id),
                                    onSelected: (on) {
                                      setState(() {
                                        if (on) {
                                          item.people.add(id);
                                        } else {
                                          item.people.remove(id);
                                        }
                                      });
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 16),
                KoshCard(
                  color: result.isReconciled
                      ? Theme.of(
                          context,
                        ).colorScheme.secondary.withValues(alpha: 0.16)
                      : Theme.of(
                          context,
                        ).colorScheme.error.withValues(alpha: 0.12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Allocated: ${Money.formatPaise(result.allocatedPaise)} / ${Money.formatPaise(result.totalPaise)}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      if (!result.isReconciled)
                        Text(
                          'Remaining: ${Money.formatPaise(result.remainingPaise.abs())}',
                        ),
                      const SizedBox(height: 8),
                      ...result.lines.map(
                        (line) => Text(
                          '${social.nameOf(line.userId)}  ${Money.formatPaise(line.paise)}',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                KoshButton(
                  label: 'Create Split',
                  onPressed: result.isReconciled
                      ? () async {
                          final saved = await social.saveSplit(
                            title: _title.text,
                            draft: draft,
                            payerId: social.me.id,
                            groupId: widget.groupId,
                          );
                          if (saved != null && context.mounted) {
                            Navigator.pop(context);
                          }
                        }
                      : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ItemDraft {
  _ItemDraft({required this.people});
  final name = TextEditingController();
  final amount = TextEditingController();
  final List<String> people;
}
