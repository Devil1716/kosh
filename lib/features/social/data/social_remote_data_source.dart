import '../domain/social_models.dart';

/// Remote boundary. Default implementation stays local-only until Firebase is configured.
abstract class SocialRemoteDataSource {
  Future<bool> get enabled;
  Future<void> upsertUser(KoshUser user);
  Future<void> upsertFriendship(Friendship friendship);
  Future<void> upsertGroup(KoshGroup group);
  Future<void> upsertExpense(SplitExpense expense);
  Future<void> upsertPayment(PaymentRecord payment);
}

class DisabledRemoteDataSource implements SocialRemoteDataSource {
  const DisabledRemoteDataSource();

  @override
  Future<bool> get enabled async => false;

  @override
  Future<void> upsertUser(KoshUser user) async {}

  @override
  Future<void> upsertFriendship(Friendship friendship) async {}

  @override
  Future<void> upsertGroup(KoshGroup group) async {}

  @override
  Future<void> upsertExpense(SplitExpense expense) async {}

  @override
  Future<void> upsertPayment(PaymentRecord payment) async {}
}
