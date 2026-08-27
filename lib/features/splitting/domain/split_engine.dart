class Money {
  static int rupeesToPaise(num rupees) => (rupees * 100).round();

  static double paiseToRupees(int paise) => paise / 100.0;

  static String formatPaise(int paise, {String symbol = '₹'}) {
    final sign = paise < 0 ? '-' : '';
    return '$sign$symbol${(paise.abs() / 100).toStringAsFixed(paise.abs() % 100 == 0 ? 0 : 2)}';
  }
}

enum SplitMethod { equal, exact, percentage, items }

enum TaxMode { equal, proportional }

class SplitLine {
  const SplitLine({required this.userId, required this.paise});

  final String userId;
  final int paise;
}

class SplitItem {
  const SplitItem({
    required this.name,
    required this.paise,
    required this.participantIds,
  });

  final String name;
  final int paise;
  final List<String> participantIds;
}

class SplitDraft {
  const SplitDraft({
    required this.totalPaise,
    required this.participantIds,
    required this.method,
    this.exactPaise = const {},
    this.percentages = const {},
    this.items = const [],
    this.taxPaise = 0,
    this.taxMode = TaxMode.equal,
  });

  final int totalPaise;
  final List<String> participantIds;
  final SplitMethod method;
  final Map<String, int> exactPaise;
  final Map<String, double> percentages;
  final List<SplitItem> items;
  final int taxPaise;
  final TaxMode taxMode;
}

class SplitResult {
  const SplitResult({
    required this.lines,
    required this.allocatedPaise,
    required this.totalPaise,
    this.error,
  });

  final List<SplitLine> lines;
  final int allocatedPaise;
  final int totalPaise;
  final String? error;

  int get remainingPaise => totalPaise - allocatedPaise;

  bool get isReconciled =>
      error == null && remainingPaise == 0 && allocatedPaise == totalPaise;
}

class SplitEngine {
  const SplitEngine();

  SplitResult compute(SplitDraft draft) {
    if (draft.participantIds.isEmpty) {
      return SplitResult(
        lines: const [],
        allocatedPaise: 0,
        totalPaise: draft.totalPaise,
        error: 'Add at least one participant',
      );
    }
    if (draft.totalPaise <= 0) {
      return SplitResult(
        lines: const [],
        allocatedPaise: 0,
        totalPaise: draft.totalPaise,
        error: 'Amount must be greater than zero',
      );
    }
    switch (draft.method) {
      case SplitMethod.equal:
        return _equal(draft);
      case SplitMethod.exact:
        return _exact(draft);
      case SplitMethod.percentage:
        return _percentage(draft);
      case SplitMethod.items:
        return _items(draft);
    }
  }

  SplitResult _equal(SplitDraft draft) {
    final n = draft.participantIds.length;
    final base = draft.totalPaise ~/ n;
    var remainder = draft.totalPaise % n;
    final lines = <SplitLine>[];
    for (final id in draft.participantIds) {
      final extra = remainder > 0 ? 1 : 0;
      if (remainder > 0) remainder -= 1;
      lines.add(SplitLine(userId: id, paise: base + extra));
    }
    return _checked(lines, draft.totalPaise);
  }

  SplitResult _exact(SplitDraft draft) {
    final lines = draft.participantIds
        .map((id) => SplitLine(userId: id, paise: draft.exactPaise[id] ?? 0))
        .toList();
    return _checked(lines, draft.totalPaise);
  }

  SplitResult _percentage(SplitDraft draft) {
    final weights = <String, double>{};
    var sum = 0.0;
    for (final id in draft.participantIds) {
      final pct = draft.percentages[id] ?? 0;
      weights[id] = pct;
      sum += pct;
    }
    if ((sum - 100).abs() > 0.0001) {
      return SplitResult(
        lines: const [],
        allocatedPaise: 0,
        totalPaise: draft.totalPaise,
        error: 'Percentages must total 100',
      );
    }
    return _checked(
      _largestRemainder(draft.participantIds, weights, draft.totalPaise),
      draft.totalPaise,
    );
  }

  SplitResult _items(SplitDraft draft) {
    final shares = {for (final id in draft.participantIds) id: 0};
    var itemTotal = 0;
    for (final item in draft.items) {
      if (item.participantIds.isEmpty) {
        return SplitResult(
          lines: const [],
          allocatedPaise: 0,
          totalPaise: draft.totalPaise,
          error: '${item.name} has no people',
        );
      }
      itemTotal += item.paise;
      final piece = _largestRemainder(item.participantIds, {
        for (final id in item.participantIds) id: 1,
      }, item.paise);
      for (final line in piece) {
        shares[line.userId] = (shares[line.userId] ?? 0) + line.paise;
      }
    }
    final taxableBase = itemTotal;
    if (draft.taxPaise > 0 && taxableBase > 0) {
      late final List<SplitLine> taxLines;
      if (draft.taxMode == TaxMode.equal) {
        taxLines = _largestRemainder(draft.participantIds, {
          for (final id in draft.participantIds) id: 1,
        }, draft.taxPaise);
      } else {
        taxLines = _largestRemainder(draft.participantIds, {
          for (final id in draft.participantIds)
            id: (shares[id] ?? 0).toDouble(),
        }, draft.taxPaise);
      }
      for (final line in taxLines) {
        shares[line.userId] = (shares[line.userId] ?? 0) + line.paise;
      }
    }
    final expected = itemTotal + draft.taxPaise;
    if (expected != draft.totalPaise) {
      return SplitResult(
        lines: shares.entries
            .map((e) => SplitLine(userId: e.key, paise: e.value))
            .toList(),
        allocatedPaise: shares.values.fold(0, (a, b) => a + b),
        totalPaise: draft.totalPaise,
        error: 'Items + tax must equal the bill total',
      );
    }
    final lines = draft.participantIds
        .map((id) => SplitLine(userId: id, paise: shares[id] ?? 0))
        .toList();
    return _checked(lines, draft.totalPaise);
  }

  List<SplitLine> _largestRemainder(
    List<String> ids,
    Map<String, double> weights,
    int total,
  ) {
    final weightSum = ids.fold<double>(
      0,
      (sum, id) => sum + (weights[id] ?? 0),
    );
    if (weightSum <= 0) {
      return ids.map((id) => SplitLine(userId: id, paise: 0)).toList();
    }
    final raw = <String, double>{
      for (final id in ids) id: total * ((weights[id] ?? 0) / weightSum),
    };
    final floors = <String, int>{for (final id in ids) id: raw[id]!.floor()};
    var leftover = total - floors.values.fold(0, (a, b) => a + b);
    final order = [...ids]
      ..sort((a, b) {
        final fa = raw[a]! - floors[a]!;
        final fb = raw[b]! - floors[b]!;
        return fb.compareTo(fa);
      });
    for (final id in order) {
      if (leftover <= 0) break;
      floors[id] = floors[id]! + 1;
      leftover -= 1;
    }
    return ids.map((id) => SplitLine(userId: id, paise: floors[id]!)).toList();
  }

  SplitResult _checked(List<SplitLine> lines, int total) {
    final allocated = lines.fold<int>(0, (sum, line) => sum + line.paise);
    if (allocated != total) {
      return SplitResult(
        lines: lines,
        allocatedPaise: allocated,
        totalPaise: total,
        error: 'Split does not reconcile',
      );
    }
    if (lines.any((line) => line.paise < 0)) {
      return SplitResult(
        lines: lines,
        allocatedPaise: allocated,
        totalPaise: total,
        error: 'Shares cannot be negative',
      );
    }
    return SplitResult(
      lines: lines,
      allocatedPaise: allocated,
      totalPaise: total,
    );
  }
}
