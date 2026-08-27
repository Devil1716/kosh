enum FriendStatus { pending, accepted, rejected, blocked }

enum ShareStatus {
  unpaid,
  pending,
  initiated,
  success,
  failed,
  cancelled,
  verificationRequired,
}

enum SyncState { synced, syncing, pending, failed }

enum PaymentProvider { googlePay, otherUpi, mock, marked }

class KoshUser {
  const KoshUser({
    required this.id,
    required this.displayName,
    this.email = '',
    this.phone = '',
    this.avatar = '',
    this.upiId = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String displayName;
  final String email;
  final String phone;
  final String avatar;
  final String upiId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'displayName': displayName,
    'email': email,
    'phone': phone,
    'avatar': avatar,
    'upiId': upiId,
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory KoshUser.fromJson(Map<String, dynamic> json) {
    return KoshUser(
      id: json['id'] as String,
      displayName: json['displayName'] as String,
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      avatar: json['avatar'] as String? ?? '',
      upiId: json['upiId'] as String? ?? '',
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );
  }
}

class Friendship {
  const Friendship({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.status,
  });

  final String id;
  final String fromId;
  final String toId;
  final FriendStatus status;

  Map<String, dynamic> toJson() => {
    'id': id,
    'fromId': fromId,
    'toId': toId,
    'status': status.name,
  };

  factory Friendship.fromJson(Map<String, dynamic> json) {
    return Friendship(
      id: json['id'] as String,
      fromId: json['fromId'] as String,
      toId: json['toId'] as String,
      status: FriendStatus.values.byName(json['status'] as String),
    );
  }
}

class KoshGroup {
  const KoshGroup({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    required this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String ownerId;
  final List<String> memberIds;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'ownerId': ownerId,
    'memberIds': memberIds,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory KoshGroup.fromJson(Map<String, dynamic> json) {
    return KoshGroup(
      id: json['id'] as String,
      name: json['name'] as String,
      ownerId: json['ownerId'] as String,
      memberIds: (json['memberIds'] as List<dynamic>)
          .map((e) => e.toString())
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );
  }
}

class SplitShare {
  const SplitShare({
    required this.userId,
    required this.paise,
    this.status = ShareStatus.unpaid,
    this.paidAt,
    this.paymentReference,
  });

  final String userId;
  final int paise;
  final ShareStatus status;
  final DateTime? paidAt;
  final String? paymentReference;

  bool get settled => status == ShareStatus.success;

  SplitShare copyWith({
    ShareStatus? status,
    DateTime? paidAt,
    String? paymentReference,
  }) {
    return SplitShare(
      userId: userId,
      paise: paise,
      status: status ?? this.status,
      paidAt: paidAt ?? this.paidAt,
      paymentReference: paymentReference ?? this.paymentReference,
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'paise': paise,
    'status': status.name,
    'paidAt': paidAt?.toIso8601String(),
    'paymentReference': paymentReference,
  };

  factory SplitShare.fromJson(Map<String, dynamic> json) {
    return SplitShare(
      userId: json['userId'] as String,
      paise: json['paise'] as int,
      status: ShareStatus.values.byName(json['status'] as String? ?? 'unpaid'),
      paidAt: json['paidAt'] == null
          ? null
          : DateTime.parse(json['paidAt'] as String),
      paymentReference: json['paymentReference'] as String?,
    );
  }
}

class SplitExpense {
  const SplitExpense({
    required this.id,
    required this.title,
    required this.totalPaise,
    required this.payerId,
    required this.participantIds,
    required this.method,
    required this.shares,
    required this.createdAt,
    this.groupId,
    this.updatedAt,
    this.syncState = SyncState.pending,
  });

  final String id;
  final String title;
  final int totalPaise;
  final String payerId;
  final List<String> participantIds;
  final String method;
  final List<SplitShare> shares;
  final String? groupId;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final SyncState syncState;

  SplitExpense copyWith({
    List<SplitShare>? shares,
    SyncState? syncState,
    DateTime? updatedAt,
  }) {
    return SplitExpense(
      id: id,
      title: title,
      totalPaise: totalPaise,
      payerId: payerId,
      participantIds: participantIds,
      method: method,
      shares: shares ?? this.shares,
      groupId: groupId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncState: syncState ?? this.syncState,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'totalPaise': totalPaise,
    'payerId': payerId,
    'participantIds': participantIds,
    'method': method,
    'shares': shares.map((s) => s.toJson()).toList(),
    'groupId': groupId,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
    'syncState': syncState.name,
  };

  factory SplitExpense.fromJson(Map<String, dynamic> json) {
    return SplitExpense(
      id: json['id'] as String,
      title: json['title'] as String,
      totalPaise: json['totalPaise'] as int,
      payerId: json['payerId'] as String,
      participantIds: (json['participantIds'] as List<dynamic>)
          .map((e) => e.toString())
          .toList(),
      method: json['method'] as String,
      shares: (json['shares'] as List<dynamic>)
          .map((e) => SplitShare.fromJson(e as Map<String, dynamic>))
          .toList(),
      groupId: json['groupId'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
      syncState: SyncState.values.byName(
        json['syncState'] as String? ?? 'pending',
      ),
    );
  }
}

class PaymentRecord {
  const PaymentRecord({
    required this.paymentId,
    required this.settlementId,
    required this.payerId,
    required this.payeeId,
    required this.amountPaise,
    required this.currency,
    required this.provider,
    required this.transactionReference,
    required this.status,
    required this.createdAt,
    this.providerTransactionId,
    this.updatedAt,
  });

  final String paymentId;
  final String settlementId;
  final String payerId;
  final String payeeId;
  final int amountPaise;
  final String currency;
  final PaymentProvider provider;
  final String transactionReference;
  final ShareStatus status;
  final String? providerTransactionId;
  final DateTime createdAt;
  final DateTime? updatedAt;

  PaymentRecord copyWith({
    ShareStatus? status,
    String? providerTransactionId,
    DateTime? updatedAt,
  }) {
    return PaymentRecord(
      paymentId: paymentId,
      settlementId: settlementId,
      payerId: payerId,
      payeeId: payeeId,
      amountPaise: amountPaise,
      currency: currency,
      provider: provider,
      transactionReference: transactionReference,
      status: status ?? this.status,
      providerTransactionId:
          providerTransactionId ?? this.providerTransactionId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'paymentId': paymentId,
    'settlementId': settlementId,
    'payerId': payerId,
    'payeeId': payeeId,
    'amountPaise': amountPaise,
    'currency': currency,
    'provider': provider.name,
    'transactionReference': transactionReference,
    'status': status.name,
    'providerTransactionId': providerTransactionId,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    return PaymentRecord(
      paymentId: json['paymentId'] as String,
      settlementId: json['settlementId'] as String,
      payerId: json['payerId'] as String,
      payeeId: json['payeeId'] as String,
      amountPaise: json['amountPaise'] as int,
      currency: json['currency'] as String? ?? 'INR',
      provider: PaymentProvider.values.byName(json['provider'] as String),
      transactionReference: json['transactionReference'] as String,
      status: ShareStatus.values.byName(json['status'] as String),
      providerTransactionId: json['providerTransactionId'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );
  }
}
