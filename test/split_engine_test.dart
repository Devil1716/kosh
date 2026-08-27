import 'package:kosh/features/payments/data/payment_service.dart';
import 'package:kosh/features/settlements/domain/balance_engine.dart';
import 'package:kosh/features/social/data/demo_social.dart';
import 'package:kosh/features/social/domain/social_models.dart';
import 'package:kosh/features/splitting/domain/split_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = SplitEngine();
  const balances = BalanceEngine();

  test('equal split uses paise remainder on first people', () {
    final result = engine.compute(
      const SplitDraft(
        totalPaise: 100,
        participantIds: ['a', 'b', 'c'],
        method: SplitMethod.equal,
      ),
    );
    expect(result.isReconciled, isTrue);
    expect(result.lines.map((l) => l.paise).reduce((a, b) => a + b), 100);
    expect(result.lines.map((l) => l.paise), [34, 33, 33]);
  });

  test('exact split must match total', () {
    final ok = engine.compute(
      const SplitDraft(
        totalPaise: 240000,
        participantIds: ['you', 'arjun'],
        method: SplitMethod.exact,
        exactPaise: {'you': 120000, 'arjun': 120000},
      ),
    );
    expect(ok.isReconciled, isTrue);
    final bad = engine.compute(
      const SplitDraft(
        totalPaise: 240000,
        participantIds: ['you', 'arjun'],
        method: SplitMethod.exact,
        exactPaise: {'you': 100000, 'arjun': 100000},
      ),
    );
    expect(bad.isReconciled, isFalse);
  });

  test('percentage split uses largest remainder', () {
    final result = engine.compute(
      const SplitDraft(
        totalPaise: 100,
        participantIds: ['a', 'b'],
        method: SplitMethod.percentage,
        percentages: {'a': 40, 'b': 60},
      ),
    );
    expect(result.isReconciled, isTrue);
    expect(result.allocatedPaise, 100);
  });

  test('item split plus tax equals bill', () {
    final result = engine.compute(
      const SplitDraft(
        totalPaise: 150000,
        participantIds: ['you', 'arjun', 'rahul'],
        method: SplitMethod.items,
        taxPaise: 30000,
        items: [
          SplitItem(
            name: 'Pizza',
            paise: 80000,
            participantIds: ['you', 'arjun'],
          ),
          SplitItem(name: 'Burger', paise: 40000, participantIds: ['rahul']),
        ],
      ),
    );
    expect(result.isReconciled, isTrue);
    expect(result.lines.fold<int>(0, (s, l) => s + l.paise), 150000);
  });

  test('dinner 2400 equal four ways is 600 each', () {
    final result = engine.compute(
      const SplitDraft(
        totalPaise: 240000,
        participantIds: [
          DemoSocial.youId,
          DemoSocial.arjun,
          DemoSocial.rahul,
          DemoSocial.priya,
        ],
        method: SplitMethod.equal,
      ),
    );
    expect(result.lines.every((l) => l.paise == 60000), isTrue);
  });

  test('debt simplification nets cycles', () {
    final suggestions = balances.simplify({
      'you': 80000,
      'arjun': -50000,
      'rahul': -30000,
    });
    expect(suggestions.length, 2);
    expect(suggestions.fold<int>(0, (s, r) => s + r.paise), 80000);
  });

  test('payment request amount is locked to settlement paise', () {
    const mock = MockPaymentService();
    final request = mock.createPaymentRequest(
      receiverVpa: 'arjun@upi',
      receiverName: 'Arjun',
      amountPaise: 64000,
      note: 'Kosh',
      transactionReference: 'KOSHTEST1',
    );
    expect(request.amountRupees, '640.00');
    expect(request.upiUri.queryParameters['am'], '640.00');
    expect(request.transactionReference, 'KOSHTEST1');
  });

  test('client success is not accepted as verification', () {
    const verifier = PaymentVerifier();
    expect(
      verifier.validateServerSide(
        settlementPaise: 64000,
        claimedPaise: 64000,
        clientStatus: ShareStatus.success,
      ),
      ShareStatus.verificationRequired,
    );
    expect(
      verifier.validateServerSide(
        settlementPaise: 64000,
        claimedPaise: 1,
        clientStatus: ShareStatus.initiated,
      ),
      ShareStatus.failed,
    );
  });

  test('mock verify confirms only matching amounts', () async {
    final mock = const MockPaymentService();
    final record = PaymentRecord(
      paymentId: 'p1',
      settlementId: 's1',
      payerId: 'you',
      payeeId: 'arjun',
      amountPaise: 60000,
      currency: 'INR',
      provider: PaymentProvider.mock,
      transactionReference: 'KOSH1',
      status: ShareStatus.verificationRequired,
      createdAt: DateTime(2026, 8, 1),
    );
    expect(
      await mock.verifyPayment(record: record, expectedPaise: 60000),
      ShareStatus.success,
    );
    expect(
      await mock.verifyPayment(record: record, expectedPaise: 1),
      ShareStatus.failed,
    );
  });
}
