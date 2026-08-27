import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/network/firebase_gateway.dart';
import '../domain/social_models.dart';
import 'social_remote_data_source.dart';

class FirestoreRemoteDataSource implements SocialRemoteDataSource {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  Future<bool> get enabled async =>
      FirebaseGateway.isReady && FirebaseAuth.instance.currentUser != null;

  @override
  Future<void> upsertUser(KoshUser user) async {
    final now = DateTime.now().toIso8601String();
    await _db.collection('users').doc(user.id).set({
      'uid': user.id,
      'displayName': user.displayName,
      'email': user.email,
      'photoUrl': user.avatar,
      'phoneNumber': user.phone,
      'upiId': user.upiId,
      'createdAt': user.createdAt?.toIso8601String() ?? now,
      'updatedAt': user.updatedAt?.toIso8601String() ?? now,
    }, SetOptions(merge: true));
  }

  @override
  Future<void> upsertFriendship(Friendship friendship) async {
    await _db
        .collection('friendships')
        .doc(friendship.id)
        .set(friendship.toJson());
  }

  @override
  Future<void> upsertGroup(KoshGroup group) async {
    await _db.collection('groups').doc(group.id).set(group.toJson());
  }

  @override
  Future<void> upsertExpense(SplitExpense expense) async {
    await _db.collection('splitExpenses').doc(expense.id).set({
      ...expense.toJson(),
      'syncState': 'synced',
    });
  }

  @override
  Future<void> upsertPayment(PaymentRecord payment) async {
    await _db
        .collection('payments')
        .doc(payment.paymentId)
        .set(payment.toJson());
  }
}
