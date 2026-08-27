import 'spend_category.dart';

enum EntryKind { income, spend }

class MoneyEntry {
  const MoneyEntry({
    required this.id,
    required this.amount,
    required this.kind,
    required this.category,
    required this.note,
    required this.happenedAt,
  });

  final String id;
  final double amount;
  final EntryKind kind;
  final SpendCategory category;
  final String note;
  final DateTime happenedAt;

  bool get isIncome => kind == EntryKind.income;

  MoneyEntry copyWith({
    double? amount,
    EntryKind? kind,
    SpendCategory? category,
    String? note,
    DateTime? happenedAt,
  }) {
    return MoneyEntry(
      id: id,
      amount: amount ?? this.amount,
      kind: kind ?? this.kind,
      category: category ?? this.category,
      note: note ?? this.note,
      happenedAt: happenedAt ?? this.happenedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'kind': kind.name,
      'category': category.name,
      'note': note,
      'happenedAt': happenedAt.toIso8601String(),
    };
  }

  factory MoneyEntry.fromJson(Map<String, dynamic> json) {
    return MoneyEntry(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      kind: EntryKind.values.byName(json['kind'] as String),
      category: SpendCategory.values.byName(json['category'] as String),
      note: json['note'] as String? ?? '',
      happenedAt: DateTime.parse(json['happenedAt'] as String),
    );
  }
}
