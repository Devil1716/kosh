import '../domain/social_models.dart';
import '../../splitting/domain/split_engine.dart';

class DemoSocial {
  static const youId = 'you';
  static const arjun = 'arjun';
  static const rahul = 'rahul';
  static const priya = 'priya';
  static const neha = 'neha';

  static const you = KoshUser(
    id: youId,
    displayName: 'You',
    email: 'you@kosh.demo',
    phone: '+91 90000 00000',
    upiId: 'you@upi',
  );

  static List<KoshUser> people() => const [
    you,
    KoshUser(
      id: arjun,
      displayName: 'Arjun',
      email: 'arjun@kosh.demo',
      upiId: 'arjun@upi',
    ),
    KoshUser(
      id: rahul,
      displayName: 'Rahul',
      email: 'rahul@kosh.demo',
      upiId: 'rahul@upi',
    ),
    KoshUser(
      id: priya,
      displayName: 'Priya',
      email: 'priya@kosh.demo',
      upiId: 'priya@upi',
    ),
    KoshUser(
      id: neha,
      displayName: 'Neha',
      email: 'neha@kosh.demo',
      upiId: 'neha@upi',
    ),
  ];

  static List<Friendship> friends() => const [
    Friendship(
      id: 'f-arjun',
      fromId: youId,
      toId: arjun,
      status: FriendStatus.accepted,
    ),
    Friendship(
      id: 'f-rahul',
      fromId: youId,
      toId: rahul,
      status: FriendStatus.accepted,
    ),
    Friendship(
      id: 'f-priya',
      fromId: youId,
      toId: priya,
      status: FriendStatus.accepted,
    ),
    Friendship(
      id: 'f-neha',
      fromId: neha,
      toId: youId,
      status: FriendStatus.pending,
    ),
  ];

  static List<KoshGroup> groups() {
    final now = DateTime(2026, 8, 1);
    return [
      KoshGroup(
        id: 'goa-trip',
        name: 'Goa Trip',
        ownerId: youId,
        memberIds: const [youId, arjun, rahul, priya],
        createdAt: now,
      ),
      KoshGroup(
        id: 'flatmates',
        name: 'Flatmates',
        ownerId: youId,
        memberIds: const [youId, rahul, neha],
        createdAt: now,
      ),
      KoshGroup(
        id: 'college',
        name: 'College Friends',
        ownerId: arjun,
        memberIds: const [youId, arjun, priya],
        createdAt: now,
      ),
    ];
  }

  static List<SplitExpense> expenses() {
    const engine = SplitEngine();
    final dinner = engine.compute(
      const SplitDraft(
        totalPaise: 240000,
        participantIds: [youId, arjun, rahul, priya],
        method: SplitMethod.equal,
      ),
    );
    final cab = engine.compute(
      const SplitDraft(
        totalPaise: 180000,
        participantIds: [youId, arjun, rahul],
        method: SplitMethod.equal,
      ),
    );
    final groceries = engine.compute(
      const SplitDraft(
        totalPaise: 90000,
        participantIds: [youId, rahul, neha],
        method: SplitMethod.exact,
        exactPaise: {youId: 20000, rahul: 40000, neha: 30000},
      ),
    );
    final hotel = engine.compute(
      const SplitDraft(
        totalPaise: 200000,
        participantIds: [youId, arjun],
        method: SplitMethod.equal,
      ),
    );
    final now = DateTime(2026, 8, 20);
    return [
      SplitExpense(
        id: 'exp-goa-dinner',
        title: 'Dinner',
        totalPaise: 240000,
        payerId: youId,
        participantIds: const [youId, arjun, rahul, priya],
        method: SplitMethod.equal.name,
        shares: dinner.lines
            .map((l) => SplitShare(userId: l.userId, paise: l.paise))
            .toList(),
        groupId: 'goa-trip',
        createdAt: now,
        syncState: SyncState.synced,
      ),
      SplitExpense(
        id: 'exp-goa-cab',
        title: 'Airport cab',
        totalPaise: 180000,
        payerId: arjun,
        participantIds: const [youId, arjun, rahul],
        method: SplitMethod.equal.name,
        shares: cab.lines
            .map((l) => SplitShare(userId: l.userId, paise: l.paise))
            .toList(),
        groupId: 'goa-trip',
        createdAt: now.subtract(const Duration(days: 1)),
        syncState: SyncState.synced,
      ),
      SplitExpense(
        id: 'exp-goa-hotel',
        title: 'Hotel night',
        totalPaise: 200000,
        payerId: arjun,
        participantIds: const [youId, arjun],
        method: SplitMethod.equal.name,
        shares: hotel.lines
            .map((l) => SplitShare(userId: l.userId, paise: l.paise))
            .toList(),
        groupId: 'goa-trip',
        createdAt: now.subtract(const Duration(hours: 8)),
        syncState: SyncState.synced,
      ),
      SplitExpense(
        id: 'exp-flat-grocery',
        title: 'Groceries',
        totalPaise: 90000,
        payerId: rahul,
        participantIds: const [youId, rahul, neha],
        method: SplitMethod.exact.name,
        shares: groceries.lines
            .map((l) => SplitShare(userId: l.userId, paise: l.paise))
            .toList(),
        groupId: 'flatmates',
        createdAt: now.subtract(const Duration(days: 3)),
        syncState: SyncState.synced,
      ),
    ];
  }
}
