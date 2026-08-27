class PersonBalance {
  const PersonBalance({required this.userId, required this.paise});

  final String userId;

  /// Positive = this person owes the current user.
  /// Negative = the current user owes this person.
  final int paise;
}

class SettlementSuggestion {
  const SettlementSuggestion({
    required this.fromId,
    required this.toId,
    required this.paise,
  });

  final String fromId;
  final String toId;
  final int paise;
}

class BalanceSnapshot {
  const BalanceSnapshot({
    required this.owedByMe,
    required this.owedToMe,
    required this.perPerson,
    required this.suggestions,
  });

  final int owedByMe;
  final int owedToMe;
  final List<PersonBalance> perPerson;
  final List<SettlementSuggestion> suggestions;
}

class UnsettledShare {
  const UnsettledShare({
    required this.expenseId,
    required this.payerId,
    required this.userId,
    required this.paise,
  });

  final String expenseId;
  final String payerId;
  final String userId;
  final int paise;
}

class BalanceEngine {
  const BalanceEngine();

  /// Net pairwise balances from unsettled shares, then simplify with greedy min-cash-flow.
  BalanceSnapshot summarize({
    required String selfId,
    required List<UnsettledShare> shares,
    Set<String> settledPairKeys = const {},
  }) {
    final net = <String, int>{};
    for (final share in shares) {
      if (share.userId == share.payerId) continue;
      final pair = _pairKey(share.userId, share.payerId);
      if (settledPairKeys.contains(pair)) continue;
      net[share.userId] = (net[share.userId] ?? 0) - share.paise;
      net[share.payerId] = (net[share.payerId] ?? 0) + share.paise;
    }

    final suggestions = simplify(net);
    final perPerson = <PersonBalance>[];
    var owedByMe = 0;
    var owedToMe = 0;
    for (final suggestion in suggestions) {
      if (suggestion.fromId == selfId) {
        owedByMe += suggestion.paise;
        perPerson.add(
          PersonBalance(userId: suggestion.toId, paise: -suggestion.paise),
        );
      } else if (suggestion.toId == selfId) {
        owedToMe += suggestion.paise;
        perPerson.add(
          PersonBalance(userId: suggestion.fromId, paise: suggestion.paise),
        );
      }
    }
    perPerson.sort((a, b) => b.paise.abs().compareTo(a.paise.abs()));
    return BalanceSnapshot(
      owedByMe: owedByMe,
      owedToMe: owedToMe,
      perPerson: perPerson,
      suggestions: suggestions,
    );
  }

  List<SettlementSuggestion> simplify(Map<String, int> net) {
    final debtors = <_Node>[];
    final creditors = <_Node>[];
    net.forEach((id, value) {
      if (value < 0) debtors.add(_Node(id, -value));
      if (value > 0) creditors.add(_Node(id, value));
    });
    debtors.sort((a, b) => b.amount.compareTo(a.amount));
    creditors.sort((a, b) => b.amount.compareTo(a.amount));
    final out = <SettlementSuggestion>[];
    var i = 0;
    var j = 0;
    while (i < debtors.length && j < creditors.length) {
      final pay = debtors[i].amount < creditors[j].amount
          ? debtors[i].amount
          : creditors[j].amount;
      if (pay > 0) {
        out.add(
          SettlementSuggestion(
            fromId: debtors[i].id,
            toId: creditors[j].id,
            paise: pay,
          ),
        );
      }
      debtors[i].amount -= pay;
      creditors[j].amount -= pay;
      if (debtors[i].amount == 0) i += 1;
      if (creditors[j].amount == 0) j += 1;
    }
    return out;
  }

  String _pairKey(String a, String b) {
    final ids = [a, b]..sort();
    return '${ids[0]}|${ids[1]}';
  }
}

class _Node {
  _Node(this.id, this.amount);
  final String id;
  int amount;
}
