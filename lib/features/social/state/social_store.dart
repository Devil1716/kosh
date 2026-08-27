import 'package:flutter/material.dart';

import '../../../core/network/firebase_gateway.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/domain/auth_models.dart';
import '../../payments/data/payment_service.dart';
import '../../settlements/domain/balance_engine.dart';
import '../../splitting/domain/split_engine.dart';
import '../data/demo_social.dart';
import '../data/social_local_data_source.dart';
import '../data/social_remote_data_source.dart';
import '../domain/social_models.dart';

class SocialStore extends ChangeNotifier {
  SocialStore({
    SocialLocalDataSource? local,
    SocialRemoteDataSource? remote,
    PaymentService? payments,
    SplitEngine? splits,
    BalanceEngine? balances,
  }) : _local = local ?? SocialLocalDataSource(),
       _remote = remote ?? const DisabledRemoteDataSource(),
       _payments = payments ?? const MockPaymentService(),
       _splits = splits ?? const SplitEngine(),
       _balances = balances ?? const BalanceEngine();

  final SocialLocalDataSource _local;
  final SocialRemoteDataSource _remote;
  final PaymentService _payments;
  final SplitEngine _splits;
  final BalanceEngine _balances;

  SocialRemoteDataSource get remoteForSync => _remote;

  bool ready = false;
  KoshUser me = DemoSocial.you;
  List<KoshUser> users = const [];
  List<Friendship> friendships = const [];
  List<KoshGroup> groups = const [];
  List<SplitExpense> expenses = const [];
  List<PaymentRecord> payments = const [];
  List<String> inbox = const [];
  bool notifyEnabled = true;
  bool demoMode = true;
  String? lastError;
  bool cloudReady = false;
  SyncState syncState = SyncState.synced;

  String get syncLabel {
    switch (syncState) {
      case SyncState.synced:
        return cloudReady && !demoMode ? 'Synced' : 'Offline';
      case SyncState.syncing:
        return 'Syncing';
      case SyncState.pending:
        return 'Pending';
      case SyncState.failed:
        return 'Sync failed';
    }
  }

  bool get cloudSignedIn => !demoMode && me.id != DemoSocial.youId;

  PaymentService get paymentService => _payments;
  SplitEngine get splitEngine => _splits;

  String nameOf(String id) => userById(id)?.displayName ?? id;

  KoshUser? userById(String id) {
    for (final user in users) {
      if (user.id == id) return user;
    }
    return null;
  }

  BalanceSnapshot get balances =>
      _balances.summarize(selfId: me.id, shares: _unsettledShares());

  BalanceSnapshot balancesForGroup(String groupId) => _balances.summarize(
    selfId: me.id,
    shares: _unsettledShares().where((s) {
      for (final exp in expenses) {
        if (exp.id == s.expenseId) return exp.groupId == groupId;
      }
      return false;
    }).toList(),
  );

  List<UnsettledShare> _unsettledShares() {
    final out = <UnsettledShare>[];
    for (final exp in expenses) {
      for (final share in exp.shares) {
        if (share.settled) continue;
        out.add(
          UnsettledShare(
            expenseId: exp.id,
            payerId: exp.payerId,
            userId: share.userId,
            paise: share.paise,
          ),
        );
      }
    }
    return out;
  }

  Future<void> hydrate() async {
    try {
      if (!await _local.seeded()) {
        users = DemoSocial.people();
        friendships = DemoSocial.friends();
        groups = DemoSocial.groups();
        expenses = DemoSocial.expenses();
        me = DemoSocial.you;
        await _persistAll();
        await _local.markSeeded();
        await _local.saveProfile(me);
      } else {
        users = await _local.loadUsers();
        friendships = await _local.loadFriends();
        groups = await _local.loadGroups();
        expenses = await _local.loadExpenses();
        payments = await _local.loadPayments();
        me = await _local.loadProfile();
      }
      notifyEnabled = await _local.notificationsEnabled();
    } catch (_) {
      users = DemoSocial.people();
      friendships = DemoSocial.friends();
      groups = DemoSocial.groups();
      expenses = DemoSocial.expenses();
      me = DemoSocial.you;
    }
    await attachCloud();
    ready = true;
    notifyListeners();
  }

  Future<void> attachCloud() async {
    cloudReady = FirebaseGateway.isReady;
    if (!cloudReady) {
      demoMode = true;
      return;
    }
    final view = AuthService().currentUserView;
    if (view != null && !view.isAnonymous) {
      demoMode = false;
      me = _fromAuth(view);
      await _tryRemote(() => _remote.upsertUser(me));
    }
  }

  Future<void> switchScope(String nextScope, {bool seedIfEmpty = true}) async {
    ready = false;
    notifyListeners();
    _local.useScope(nextScope);
    users = const [];
    friendships = const [];
    groups = const [];
    expenses = const [];
    payments = const [];
    inbox = const [];
    try {
      if (!await _local.seeded()) {
        if (seedIfEmpty) {
          users = DemoSocial.people();
          friendships = DemoSocial.friends();
          groups = DemoSocial.groups();
          expenses = DemoSocial.expenses();
          me = DemoSocial.you;
          await _persistAll();
          await _local.markSeeded();
          await _local.saveProfile(me);
        }
      } else {
        users = await _local.loadUsers();
        friendships = await _local.loadFriends();
        groups = await _local.loadGroups();
        expenses = await _local.loadExpenses();
        payments = await _local.loadPayments();
        me = await _local.loadProfile();
      }
      notifyEnabled = await _local.notificationsEnabled();
    } catch (_) {
      if (seedIfEmpty) {
        users = DemoSocial.people();
        friendships = DemoSocial.friends();
        groups = DemoSocial.groups();
        expenses = DemoSocial.expenses();
        me = DemoSocial.you;
      }
    }
    demoMode = nextScope == 'guest';
    ready = true;
    notifyListeners();
  }

  Future<void> migrateGuestDataTo(String uid) async {
    await _local.migrateGuestInto(uid);
  }

  Future<void> applyAuthenticatedProfile(AuthUserView view) async {
    me = _fromAuth(view);
    demoMode = false;
    await _local.saveProfile(me);
    await _tryRemote(() => _remote.upsertUser(me));
    notifyListeners();
  }

  Future<String?> signInWithEmail(
    String email,
    String password, {
    bool register = false,
    String name = 'You',
  }) async {
    try {
      final view = register
          ? await AuthService().registerEmail(email, password, name)
          : await AuthService().signInEmail(email, password);
      await applyAuthenticatedProfile(view);
      return null;
    } catch (_) {
      return "We couldn't sign you in. Please check your credentials.";
    }
  }

  Future<String?> signInGuest() async {
    try {
      final view = await AuthService().signInAnonymously();
      await applyAuthenticatedProfile(view);
      return null;
    } catch (_) {
      return 'Cloud is not available on this session.';
    }
  }

  Future<void> signOutCloud() async {
    if (FirebaseGateway.isReady) {
      await AuthService().signOut();
    }
    demoMode = true;
    me = DemoSocial.you;
    notifyListeners();
  }

  KoshUser _fromAuth(AuthUserView view) {
    return KoshUser(
      id: view.uid,
      displayName: view.displayName,
      email: view.email,
      phone: view.phoneNumber,
      avatar: view.photoUrl,
      upiId: me.upiId,
      createdAt: me.createdAt,
      updatedAt: DateTime.now(),
    );
  }

  Future<void> saveProfile(KoshUser user) async {
    me = user;
    await _local.saveProfile(user);
    await _tryRemote(() => _remote.upsertUser(user));
    notifyListeners();
  }

  Future<void> setNotify(bool value) async {
    notifyEnabled = value;
    await _local.setNotifications(value);
    notifyListeners();
  }

  Future<void> sendFriendRequest(String toId) async {
    final existing = friendships.where(
      (f) =>
          (f.fromId == me.id && f.toId == toId) ||
          (f.fromId == toId && f.toId == me.id),
    );
    if (existing.isNotEmpty) return;
    final row = Friendship(
      id: 'f-${me.id}-$toId',
      fromId: me.id,
      toId: toId,
      status: FriendStatus.pending,
    );
    friendships = [...friendships, row];
    await _local.saveFriends(friendships);
    await _tryRemote(() => _remote.upsertFriendship(row));
    notifyListeners();
  }

  Future<void> setFriendStatus(String id, FriendStatus status) async {
    friendships = friendships
        .map(
          (f) => f.id == id
              ? Friendship(
                  id: f.id,
                  fromId: f.fromId,
                  toId: f.toId,
                  status: status,
                )
              : f,
        )
        .toList();
    await _local.saveFriends(friendships);
    notifyListeners();
  }

  Future<void> removeFriend(String id) async {
    friendships = friendships.where((f) => f.id != id).toList();
    await _local.saveFriends(friendships);
    notifyListeners();
  }

  Future<KoshGroup> createGroup(String name, List<String> memberIds) async {
    final group = KoshGroup(
      id: 'g-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      ownerId: me.id,
      memberIds: {me.id, ...memberIds}.toList(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    groups = [...groups, group];
    await _local.saveGroups(groups);
    await _tryRemote(() => _remote.upsertGroup(group));
    _ping('You created ${group.name}.');
    notifyListeners();
    return group;
  }

  SplitResult preview(SplitDraft draft) => _splits.compute(draft);

  Future<SplitExpense?> saveSplit({
    required String title,
    required SplitDraft draft,
    required String payerId,
    String? groupId,
  }) async {
    final result = _splits.compute(draft);
    if (!result.isReconciled) {
      lastError = result.error ?? 'Split does not reconcile';
      notifyListeners();
      return null;
    }
    final expense = SplitExpense(
      id: 'exp-${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim().isEmpty ? 'Split' : title.trim(),
      totalPaise: draft.totalPaise,
      payerId: payerId,
      participantIds: draft.participantIds,
      method: draft.method.name,
      shares: result.lines
          .map((l) => SplitShare(userId: l.userId, paise: l.paise))
          .toList(),
      groupId: groupId,
      createdAt: DateTime.now(),
      syncState: SyncState.pending,
    );
    expenses = [...expenses, expense];
    await _local.saveExpenses(expenses);
    final synced = await _tryRemote(() => _remote.upsertExpense(expense));
    expenses = expenses
        .map(
          (e) => e.id == expense.id
              ? e.copyWith(
                  syncState: synced ? SyncState.synced : SyncState.pending,
                )
              : e,
        )
        .toList();
    await _local.saveExpenses(expenses);
    _ping('${nameOf(payerId)} added you to a ${expense.title} split.');
    notifyListeners();
    return expense;
  }

  SettlementSuggestion? suggestionWith(String otherId) {
    for (final row in balances.suggestions) {
      if ((row.fromId == me.id && row.toId == otherId) ||
          (row.fromId == otherId && row.toId == me.id)) {
        return row;
      }
    }
    return null;
  }

  Future<PaymentRecord> beginSettlement({
    required SettlementSuggestion suggestion,
    required PaymentProvider provider,
  }) async {
    final ref = newTransactionReference(
      () => suggestion.fromId + suggestion.toId,
    );
    final record = PaymentRecord(
      paymentId: 'pay-$ref',
      settlementId:
          '${suggestion.fromId}-${suggestion.toId}-${suggestion.paise}',
      payerId: suggestion.fromId,
      payeeId: suggestion.toId,
      amountPaise: suggestion.paise,
      currency: 'INR',
      provider: provider,
      transactionReference: ref,
      status: ShareStatus.pending,
      createdAt: DateTime.now(),
    );
    payments = [...payments, record];
    await _local.savePayments(payments);
    notifyListeners();
    return record;
  }

  Future<PaymentRecord> launchAndVerify(
    PaymentRecord record,
    PaymentRequest request,
  ) async {
    var next = record.copyWith(
      status: ShareStatus.initiated,
      updatedAt: DateTime.now(),
    );
    _replacePayment(next);
    final launched = await _payments.launchPayment(request);
    next = next.copyWith(
      status: launched.status,
      providerTransactionId: launched.providerTransactionId,
      updatedAt: DateTime.now(),
    );
    _replacePayment(next);
    next = next.copyWith(
      status: ShareStatus.verificationRequired,
      updatedAt: DateTime.now(),
    );
    _replacePayment(next);
    final verified = await _payments.verifyPayment(
      record: next,
      expectedPaise: record.amountPaise,
    );
    next = next.copyWith(status: verified, updatedAt: DateTime.now());
    _replacePayment(next);
    await _local.savePayments(payments);
    await _tryRemote(() => _remote.upsertPayment(next));
    if (verified == ShareStatus.success) {
      await _markPairSettled(
        record.payerId,
        record.payeeId,
        record.amountPaise,
      );
      _ping(
        'Your ${Money.formatPaise(record.amountPaise)} settlement was confirmed.',
      );
    }
    notifyListeners();
    return next;
  }

  Future<PaymentRecord> markPaidOffline(PaymentRecord record) async {
    final next = record.copyWith(
      status: ShareStatus.success,
      updatedAt: DateTime.now(),
    );
    _replacePayment(next);
    await _markPairSettled(record.payerId, record.payeeId, record.amountPaise);
    await _local.savePayments(payments);
    notifyListeners();
    return next;
  }

  Future<void> _markPairSettled(String fromId, String toId, int paise) async {
    var remaining = paise;
    expenses = expenses.map((exp) {
      if (remaining <= 0) return exp;
      final updated = exp.shares.map((share) {
        if (remaining <= 0) return share;
        final owesPayer =
            share.userId == fromId && exp.payerId == toId && !share.settled;
        if (!owesPayer) return share;
        remaining -= share.paise;
        return share.copyWith(
          status: ShareStatus.success,
          paidAt: DateTime.now(),
        );
      }).toList();
      return exp.copyWith(shares: updated, updatedAt: DateTime.now());
    }).toList();
    await _local.saveExpenses(expenses);
  }

  void _replacePayment(PaymentRecord record) {
    payments = payments
        .map((p) => p.paymentId == record.paymentId ? record : p)
        .toList();
  }

  void _ping(String message) {
    if (!notifyEnabled) return;
    inbox = [message, ...inbox].take(12).toList();
  }

  Future<bool> _tryRemote(Future<void> Function() op) async {
    try {
      if (!await _remote.enabled) {
        syncState = SyncState.pending;
        notifyListeners();
        return false;
      }
      syncState = SyncState.syncing;
      notifyListeners();
      await op();
      syncState = SyncState.synced;
      notifyListeners();
      return true;
    } catch (_) {
      syncState = SyncState.failed;
      notifyListeners();
      return false;
    }
  }

  Future<void> _persistAll() async {
    await _local.saveUsers(users);
    await _local.saveFriends(friendships);
    await _local.saveGroups(groups);
    await _local.saveExpenses(expenses);
    await _local.savePayments(payments);
  }
}

class SocialScope extends InheritedNotifier<SocialStore> {
  const SocialScope({
    super.key,
    required SocialStore store,
    required super.child,
  }) : super(notifier: store);

  static SocialStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SocialScope>();
    assert(scope != null, 'SocialScope missing');
    return scope!.notifier!;
  }
}
