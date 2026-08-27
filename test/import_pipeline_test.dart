import 'package:flutter_test/flutter_test.dart';
import 'package:kosh/features/accounts/domain/financial_data_provider.dart';
import 'package:kosh/features/accounts/domain/import_pipeline.dart';
import 'package:kosh/features/settlements/domain/balance_engine.dart';
import 'package:kosh/models/spend_category.dart';

void main() {
  group('MerchantCategorizer', () {
    const cat = MerchantCategorizer();

    test('maps known merchants deterministically', () {
      expect(cat.categorize('NETFLIX.COM'), SpendCategory.fun);
      expect(cat.categorize('Swiggy Bangalore'), SpendCategory.food);
      expect(cat.categorize('UBER TRIP'), SpendCategory.travel);
      expect(cat.categorize('Amazon.in'), SpendCategory.shopping);
      expect(cat.categorize('BESCOM Electricity'), SpendCategory.bills);
    });

    test('learns from local corrections', () {
      final learned = cat.withCorrection('WeirdCafe XYZ', SpendCategory.food);
      expect(learned.categorize('WeirdCafe XYZ'), SpendCategory.food);
      expect(cat.categorize('WeirdCafe XYZ'), SpendCategory.other);
    });
  });

  group('DuplicateDetector', () {
    const dup = DuplicateDetector();
    final at = DateTime(2026, 8, 1, 12);

    test('blocks known external ids', () {
      expect(
        dup.isDuplicate(
          externalId: 'a1',
          knownExternalIds: {'a1'},
          merchant: 'Swiggy',
          amount: 100,
          happenedAt: at,
          recent: const [],
        ),
        isTrue,
      );
    });

    test('blocks near-identical recent rows', () {
      expect(
        dup.isDuplicate(
          externalId: 'new',
          knownExternalIds: {},
          merchant: 'Swiggy',
          amount: 420,
          happenedAt: at,
          recent: [
            (
              merchant: 'Swiggy',
              amount: 420.0,
              at: at.add(const Duration(minutes: 2)),
            ),
          ],
        ),
        isTrue,
      );
    });

    test('allows distinct imports', () {
      expect(
        dup.isDuplicate(
          externalId: 'new',
          knownExternalIds: {},
          merchant: 'Uber',
          amount: 186,
          happenedAt: at,
          recent: [(merchant: 'Swiggy', amount: 420.0, at: at)],
        ),
        isFalse,
      );
    });
  });

  group('ImportPipeline', () {
    test('normalizes mock provider feed without float residual', () {
      const pipeline = ImportPipeline();
      final raw = [
        RawProviderTxn(
          externalId: 'mock-1',
          amountRupees: 649.50,
          isCredit: false,
          merchantRaw: 'NETFLIX.COM',
          happenedAt: DateTime(2026, 8, 1),
        ),
        RawProviderTxn(
          externalId: 'mock-1',
          amountRupees: 649.50,
          isCredit: false,
          merchantRaw: 'NETFLIX.COM',
          happenedAt: DateTime(2026, 8, 1),
        ),
      ];
      final out = pipeline.normalize(
        raw,
        knownExternalIds: {},
        recent: const [],
      );
      expect(out, hasLength(1));
      expect(out.single.category, SpendCategory.fun);
      expect((out.single.amount * 100).round(), 64950);
    });
  });

  group('BalanceEngine extras', () {
    const engine = BalanceEngine();

    test('circular debts net to simplified edges', () {
      final snap = engine.summarize(
        selfId: 'you',
        shares: const [
          UnsettledShare(
            expenseId: 'e1',
            payerId: 'you',
            userId: 'a',
            paise: 100,
          ),
          UnsettledShare(
            expenseId: 'e2',
            payerId: 'a',
            userId: 'b',
            paise: 100,
          ),
          UnsettledShare(
            expenseId: 'e3',
            payerId: 'b',
            userId: 'you',
            paise: 100,
          ),
        ],
      );
      expect(snap.owedByMe + snap.owedToMe, 0);
      expect(snap.suggestions, isEmpty);
    });

    test('partial settlement pair key zeroes that edge', () {
      final open = engine.summarize(
        selfId: 'you',
        shares: const [
          UnsettledShare(
            expenseId: 'e1',
            payerId: 'arjun',
            userId: 'you',
            paise: 60000,
          ),
        ],
      );
      expect(open.owedByMe, 60000);
      final settled = engine.summarize(
        selfId: 'you',
        shares: const [
          UnsettledShare(
            expenseId: 'e1',
            payerId: 'arjun',
            userId: 'you',
            paise: 60000,
          ),
        ],
        settledPairKeys: {'arjun|you'},
      );
      expect(settled.owedByMe, 0);
      expect(settled.suggestions, isEmpty);
    });

    test('zero balance when no shares', () {
      final snap = engine.summarize(selfId: 'you', shares: const []);
      expect(snap.owedByMe, 0);
      expect(snap.owedToMe, 0);
      expect(snap.perPerson, isEmpty);
    });
  });

  group('RecurringDetector', () {
    const detector = RecurringDetector();

    test('flags known subscription merchants', () {
      expect(detector.looksRecurring('netflix'), isTrue);
      expect(detector.looksRecurring('bescom'), isTrue);
      expect(detector.looksRecurring('random cafe'), isFalse);
    });
  });
}
