import '../../../models/spend_category.dart';
import 'financial_data_provider.dart';

class MerchantCategorizer {
  const MerchantCategorizer({Map<String, SpendCategory>? overrides})
    : _overrides = overrides ?? const {};

  final Map<String, SpendCategory> _overrides;

  static const _rules = <String, SpendCategory>{
    'netflix': SpendCategory.fun,
    'spotify': SpendCategory.fun,
    'pvr': SpendCategory.fun,
    'swiggy': SpendCategory.food,
    'zomato': SpendCategory.food,
    'uber': SpendCategory.travel,
    'ola': SpendCategory.travel,
    'metro': SpendCategory.travel,
    'amazon': SpendCategory.shopping,
    'flipkart': SpendCategory.shopping,
    'myntra': SpendCategory.shopping,
    'bescom': SpendCategory.bills,
    'electricity': SpendCategory.bills,
    'airtel': SpendCategory.bills,
    'jio': SpendCategory.bills,
    'pharmacy': SpendCategory.health,
    'apollo': SpendCategory.health,
    'salary': SpendCategory.salary,
    'payroll': SpendCategory.salary,
  };

  SpendCategory categorize(String merchantRaw, {bool isCredit = false}) {
    final key = normalize(merchantRaw);
    if (_overrides.containsKey(key)) return _overrides[key]!;
    if (isCredit) {
      if (key.contains('salary') || key.contains('payroll')) {
        return SpendCategory.salary;
      }
      return SpendCategory.other;
    }
    for (final entry in _rules.entries) {
      if (key.contains(entry.key)) return entry.value;
    }
    return SpendCategory.other;
  }

  String normalize(String merchantRaw) {
    return merchantRaw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  MerchantCategorizer withCorrection(
    String merchantRaw,
    SpendCategory category,
  ) {
    final next = Map<String, SpendCategory>.from(_overrides);
    next[normalize(merchantRaw)] = category;
    return MerchantCategorizer(overrides: next);
  }
}

class DuplicateDetector {
  const DuplicateDetector();

  bool isDuplicate({
    required String externalId,
    required Set<String> knownExternalIds,
    required String merchant,
    required double amount,
    required DateTime happenedAt,
    required Iterable<({String merchant, double amount, DateTime at})> recent,
  }) {
    if (knownExternalIds.contains(externalId)) return true;
    for (final row in recent) {
      if (row.amount != amount) continue;
      if (row.merchant.toLowerCase() != merchant.toLowerCase()) continue;
      final delta = row.at.difference(happenedAt).inMinutes.abs();
      if (delta <= 5) return true;
    }
    return false;
  }
}

class RecurringDetector {
  const RecurringDetector();

  bool looksRecurring(String merchantNormalized) {
    const hints = {
      'netflix',
      'spotify',
      'prime',
      'gym',
      'rent',
      'electricity',
      'bescom',
      'airtel',
      'jio',
    };
    return hints.any(merchantNormalized.contains);
  }
}

class ImportPipeline {
  const ImportPipeline({
    this.categorizer = const MerchantCategorizer(),
    this.duplicates = const DuplicateDetector(),
    this.recurring = const RecurringDetector(),
  });

  final MerchantCategorizer categorizer;
  final DuplicateDetector duplicates;
  final RecurringDetector recurring;

  List<NormalizedImport> normalize(
    List<RawProviderTxn> raw, {
    required Set<String> knownExternalIds,
    required Iterable<({String merchant, double amount, DateTime at})> recent,
  }) {
    final out = <NormalizedImport>[];
    final seen = Set<String>.from(knownExternalIds);
    for (final txn in raw) {
      final merchant = categorizer.normalize(txn.merchantRaw);
      if (duplicates.isDuplicate(
        externalId: txn.externalId,
        knownExternalIds: seen,
        merchant: merchant,
        amount: txn.amountRupees,
        happenedAt: txn.happenedAt,
        recent: recent,
      )) {
        continue;
      }
      seen.add(txn.externalId);
      out.add(
        NormalizedImport(
          externalId: txn.externalId,
          amount: txn.amountRupees,
          isCredit: txn.isCredit,
          merchant: merchant.isEmpty ? txn.merchantRaw : merchant,
          category: categorizer.categorize(
            txn.merchantRaw,
            isCredit: txn.isCredit,
          ),
          happenedAt: txn.happenedAt,
          note: txn.note,
          recurring: recurring.looksRecurring(merchant),
        ),
      );
    }
    return out;
  }
}

class NormalizedImport {
  const NormalizedImport({
    required this.externalId,
    required this.amount,
    required this.isCredit,
    required this.merchant,
    required this.category,
    required this.happenedAt,
    required this.note,
    required this.recurring,
  });

  final String externalId;
  final double amount;
  final bool isCredit;
  final String merchant;
  final SpendCategory category;
  final DateTime happenedAt;
  final String note;
  final bool recurring;
}
