import 'package:flutter/foundation.dart';

enum SyncStatus { offline, syncing, synced, pending, failed }

@immutable
class SyncSnapshot {
  const SyncSnapshot({
    required this.status,
    this.pendingCount = 0,
    this.lastSyncedAt,
    this.message = '',
  });

  final SyncStatus status;
  final int pendingCount;
  final DateTime? lastSyncedAt;
  final String message;

  String get label {
    switch (status) {
      case SyncStatus.offline:
        return 'Offline';
      case SyncStatus.syncing:
        return 'Syncing…';
      case SyncStatus.synced:
        return 'Synced';
      case SyncStatus.pending:
        return pendingCount <= 0
            ? 'Pending'
            : '$pendingCount change${pendingCount == 1 ? '' : 's'} pending';
      case SyncStatus.failed:
        return 'Sync failed';
    }
  }
}

abstract class SyncService {
  SyncSnapshot get status;
  Stream<SyncSnapshot> get statusChanges;

  Future<SyncSnapshot> sync();
  Future<void> uploadPending();
  Future<void> downloadChanges();
  Future<int> resolveConflicts();
  SyncSnapshot getSyncStatus();
}

/// Deterministic last-write-wins merge for records with updatedAt.
class ConflictResolver {
  const ConflictResolver();

  /// Returns the preferred record. If both look valid and diverge without
  /// timestamps, returns null to signal "needs review".
  Map<String, dynamic>? prefer({
    required Map<String, dynamic> local,
    required Map<String, dynamic> remote,
    String updatedField = 'updatedAt',
  }) {
    final localAt = _parse(local[updatedField]);
    final remoteAt = _parse(remote[updatedField]);
    if (localAt != null && remoteAt != null) {
      if (remoteAt.isAfter(localAt)) return remote;
      if (localAt.isAfter(remoteAt)) return local;
      return remote;
    }
    if (localAt == null && remoteAt != null) return remote;
    if (remoteAt == null && localAt != null) return local;
    final localJson = local.toString();
    final remoteJson = remote.toString();
    if (localJson == remoteJson) return local;
    return null;
  }

  DateTime? _parse(Object? raw) {
    if (raw is DateTime) return raw;
    if (raw is String && raw.isNotEmpty) return DateTime.tryParse(raw);
    return null;
  }
}
