import 'spend_category.dart';

enum EntryKind { income, spend }

enum PaymentMethod { upi, card, cash, bank, other }

class MoneyEntry {
  const MoneyEntry({
    required this.id,
    required this.amount,
    required this.kind,
    required this.category,
    required this.note,
    required this.happenedAt,
    this.merchant = '',
    this.account = 'Primary',
    this.tags = const [],
    this.recurring = false,
    this.paymentMethod = PaymentMethod.upi,
    this.createdAt,
    this.updatedAt,
    this.payerId,
    this.groupId,
    this.splitType,
    this.participantIds = const [],
    this.settlementStatus,
  });

  final String id;
  final double amount;
  final EntryKind kind;
  final SpendCategory category;
  final String note;
  final DateTime happenedAt;
  final String merchant;
  final String account;
  final List<String> tags;
  final bool recurring;
  final PaymentMethod paymentMethod;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? payerId;
  final String? groupId;
  final String? splitType;
  final List<String> participantIds;
  final String? settlementStatus;

  bool get isIncome => kind == EntryKind.income;

  String get displayName {
    if (merchant.trim().isNotEmpty) return merchant.trim();
    if (note.trim().isNotEmpty) return note.trim();
    return category.label;
  }

  MoneyEntry copyWith({
    double? amount,
    EntryKind? kind,
    SpendCategory? category,
    String? note,
    DateTime? happenedAt,
    String? merchant,
    String? account,
    List<String>? tags,
    bool? recurring,
    PaymentMethod? paymentMethod,
    DateTime? updatedAt,
  }) {
    return MoneyEntry(
      id: id,
      amount: amount ?? this.amount,
      kind: kind ?? this.kind,
      category: category ?? this.category,
      note: note ?? this.note,
      happenedAt: happenedAt ?? this.happenedAt,
      merchant: merchant ?? this.merchant,
      account: account ?? this.account,
      tags: tags ?? this.tags,
      recurring: recurring ?? this.recurring,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      payerId: payerId,
      groupId: groupId,
      splitType: splitType,
      participantIds: participantIds,
      settlementStatus: settlementStatus,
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
      'merchant': merchant,
      'account': account,
      'tags': tags,
      'recurring': recurring,
      'paymentMethod': paymentMethod.name,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      if (payerId != null) 'payerId': payerId,
      if (groupId != null) 'groupId': groupId,
      if (splitType != null) 'splitType': splitType,
      if (participantIds.isNotEmpty) 'participantIds': participantIds,
      if (settlementStatus != null) 'settlementStatus': settlementStatus,
    };
  }

  factory MoneyEntry.fromJson(Map<String, dynamic> json) {
    return MoneyEntry(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      kind: EntryKind.values.byName(json['kind'] as String),
      category: SpendCategory.values.byName(json['category'] as String),
      note: json['note'] as String? ?? json['notes'] as String? ?? '',
      happenedAt: DateTime.parse(json['happenedAt'] as String),
      merchant: json['merchant'] as String? ?? '',
      account: json['account'] as String? ?? 'Primary',
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      recurring: json['recurring'] as bool? ?? false,
      paymentMethod: PaymentMethod.values.byName(
        json['paymentMethod'] as String? ?? 'upi',
      ),
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
      payerId: json['payerId'] as String?,
      groupId: json['groupId'] as String?,
      splitType: json['splitType'] as String?,
      participantIds: (json['participantIds'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      settlementStatus: json['settlementStatus'] as String?,
    );
  }
}

enum Recurrence { weekly, monthly, yearly }

class RecurringRule {
  const RecurringRule({
    required this.id,
    required this.merchant,
    required this.amount,
    required this.interval,
    required this.nextDue,
    required this.category,
    this.active = true,
  });

  final String id;
  final String merchant;
  final double amount;
  final Recurrence interval;
  final DateTime nextDue;
  final SpendCategory category;
  final bool active;

  double get monthlyAmount {
    switch (interval) {
      case Recurrence.weekly:
        return amount * 4.345;
      case Recurrence.monthly:
        return amount;
      case Recurrence.yearly:
        return amount / 12;
    }
  }

  RecurringRule copyWith({bool? active, DateTime? nextDue, double? amount}) {
    return RecurringRule(
      id: id,
      merchant: merchant,
      amount: amount ?? this.amount,
      interval: interval,
      nextDue: nextDue ?? this.nextDue,
      category: category,
      active: active ?? this.active,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'merchant': merchant,
    'amount': amount,
    'interval': interval.name,
    'nextDue': nextDue.toIso8601String(),
    'category': category.name,
    'active': active,
  };

  factory RecurringRule.fromJson(Map<String, dynamic> json) {
    return RecurringRule(
      id: json['id'] as String,
      merchant: json['merchant'] as String,
      amount: (json['amount'] as num).toDouble(),
      interval: Recurrence.values.byName(json['interval'] as String),
      nextDue: DateTime.parse(json['nextDue'] as String),
      category: SpendCategory.values.byName(json['category'] as String),
      active: json['active'] as bool? ?? true,
    );
  }
}

class MoneyGoal {
  const MoneyGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.targetDate,
    this.monthlyContribution = 0,
  });

  final String id;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final DateTime targetDate;
  final double monthlyContribution;

  double get progress =>
      targetAmount <= 0 ? 0 : (currentAmount / targetAmount).clamp(0, 1.5);

  double get remaining =>
      (targetAmount - currentAmount).clamp(0, double.infinity);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'targetAmount': targetAmount,
    'currentAmount': currentAmount,
    'targetDate': targetDate.toIso8601String(),
    'monthlyContribution': monthlyContribution,
  };

  factory MoneyGoal.fromJson(Map<String, dynamic> json) {
    return MoneyGoal(
      id: json['id'] as String,
      name: json['name'] as String,
      targetAmount: (json['targetAmount'] as num).toDouble(),
      currentAmount: (json['currentAmount'] as num).toDouble(),
      targetDate: DateTime.parse(json['targetDate'] as String),
      monthlyContribution:
          (json['monthlyContribution'] as num?)?.toDouble() ?? 0,
    );
  }

  MoneyGoal copyWith({
    String? name,
    double? targetAmount,
    double? currentAmount,
    DateTime? targetDate,
    double? monthlyContribution,
  }) {
    return MoneyGoal(
      id: id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      targetDate: targetDate ?? this.targetDate,
      monthlyContribution: monthlyContribution ?? this.monthlyContribution,
    );
  }
}
