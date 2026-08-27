import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/firebase_gateway.dart';
import '../../../models/money_entry.dart';
import '../../social/data/social_remote_data_source.dart';
import '../../social/domain/social_models.dart';
import '../../social/state/social_store.dart';
import '../../../state/wallet_store.dart';
import '../domain/sync_models.dart';

class KoshSyncService extends ChangeNotifier implements SyncService {
  KoshSyncService({
    required WalletStore wallet,
    required SocialStore social,
    SocialRemoteDataSource? remote,
    ConflictResolver? resolver,
  }) : _wallet = wallet,
       _social = social,
       _remote = remote,
       _resolver = resolver ?? const ConflictResolver();

  final WalletStore _wallet;
  final SocialStore _social;
  final SocialRemoteDataSource? _remote;
  final ConflictResolver _resolver;
  final _controller = StreamController<SyncSnapshot>.broadcast();

  SyncSnapshot _status = const SyncSnapshot(status: SyncStatus.offline);
  final List<MoneyEntry> needsReview = [];

  @override
  SyncSnapshot get status => _status;

  @override
  Stream<SyncSnapshot> get statusChanges => _controller.stream;

  @override
  SyncSnapshot getSyncStatus() => _status;

  void bindUid(String? uid, {required bool onlineCapable}) {
    if (uid == null || !onlineCapable) {
      _publish(const SyncSnapshot(status: SyncStatus.offline));
      return;
    }
    if (_status.status == SyncStatus.offline) {
      _publish(const SyncSnapshot(status: SyncStatus.pending, pendingCount: 1));
    }
  }

  void bindOffline() {
    bindUid(null, onlineCapable: false);
  }

  void bindAuthenticated(String uid) {
    bindUid(uid, onlineCapable: FirebaseGateway.isReady);
  }

  @override
  Future<SyncSnapshot> sync() async {
    if (!FirebaseGateway.isReady || _wallet.scopeId == 'guest') {
      _publish(
        const SyncSnapshot(
          status: SyncStatus.offline,
          message: "You're offline. Kosh is using your local data.",
        ),
      );
      return _status;
    }
    _publish(const SyncSnapshot(status: SyncStatus.syncing));
    try {
      await uploadPending();
      await downloadChanges();
      final conflicts = await resolveConflicts();
      _publish(
        SyncSnapshot(
          status: SyncStatus.synced,
          pendingCount: 0,
          lastSyncedAt: DateTime.now(),
          message: conflicts > 0
              ? '$conflicts item(s) need review'
              : 'Cloud sync complete',
        ),
      );
    } catch (e, st) {
      debugPrint('Sync failed: $e\n$st');
      _publish(
        const SyncSnapshot(
          status: SyncStatus.failed,
          message: 'Your data is safe locally. We will try syncing again.',
        ),
      );
    }
    return _status;
  }

  @override
  Future<void> uploadPending() async {
    final uid = _wallet.scopeId;
    if (uid == 'guest' || !FirebaseGateway.isReady) return;
    final db = FirebaseFirestore.instance;
    final batchLimit = _wallet.entries.take(40);
    for (final entry in batchLimit) {
      await db
          .collection('users')
          .doc(uid)
          .collection('ledger')
          .doc(entry.id)
          .set({
            ...entry.toJson(),
            'uid': uid,
            'updatedAt':
                (entry.updatedAt ?? entry.createdAt ?? entry.happenedAt)
                    .toIso8601String(),
            'createdAt': (entry.createdAt ?? entry.happenedAt)
                .toIso8601String(),
          }, SetOptions(merge: true));
    }
    final profile = _social.me.copyWithId(uid);
    final remote = _remote;
    if (remote != null && await remote.enabled) {
      await remote.upsertUser(profile);
      for (final f in _social.friendships.take(20)) {
        await remote.upsertFriendship(f);
      }
      for (final g in _social.groups.take(20)) {
        await remote.upsertGroup(g);
      }
      for (final e in _social.expenses.take(20)) {
        await remote.upsertExpense(e);
      }
    }
  }

  @override
  Future<void> downloadChanges() async {
    final uid = _wallet.scopeId;
    if (uid == 'guest' || !FirebaseGateway.isReady) return;
    final snap = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('ledger')
        .limit(200)
        .get();
    if (snap.docs.isEmpty) return;
    final localById = {for (final e in _wallet.entries) e.id: e};
    final merged = <MoneyEntry>[..._wallet.entries];
    needsReview.clear();
    for (final doc in snap.docs) {
      final remoteJson = doc.data();
      try {
        final remoteEntry = MoneyEntry.fromJson(remoteJson);
        final local = localById[remoteEntry.id];
        if (local == null) {
          merged.add(remoteEntry);
          continue;
        }
        final preferred = _resolver.prefer(
          local: local.toJson(),
          remote: remoteEntry.toJson(),
        );
        if (preferred == null) {
          needsReview.add(
            remoteEntry.copyWith(note: '${remoteEntry.note} [Needs review]'),
          );
          continue;
        }
        final winner = MoneyEntry.fromJson(preferred);
        final idx = merged.indexWhere((e) => e.id == winner.id);
        if (idx >= 0) merged[idx] = winner;
      } catch (e) {
        debugPrint('Skip bad ledger doc ${doc.id}: $e');
      }
    }
    await _wallet.replaceEntries(merged);
  }

  @override
  Future<int> resolveConflicts() async => needsReview.length;

  void _publish(SyncSnapshot next) {
    _status = next;
    _controller.add(next);
    notifyListeners();
  }

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }
}

extension on KoshUser {
  KoshUser copyWithId(String id) => KoshUser(
    id: id,
    displayName: displayName,
    email: email,
    phone: phone,
    avatar: avatar,
    upiId: upiId,
    createdAt: createdAt,
    updatedAt: DateTime.now(),
  );
}
