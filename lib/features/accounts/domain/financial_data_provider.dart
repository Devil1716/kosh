enum ConsentStatus { disconnected, pending, granted, revoked }

class LinkedAccount {
  const LinkedAccount({
    required this.id,
    required this.provider,
    required this.displayName,
    required this.maskedNumber,
  });

  final String id;
  final String provider;
  final String displayName;
  final String maskedNumber;
}

class RawProviderTxn {
  const RawProviderTxn({
    required this.externalId,
    required this.amountRupees,
    required this.isCredit,
    required this.merchantRaw,
    required this.happenedAt,
    this.note = '',
  });

  final String externalId;
  final double amountRupees;
  final bool isCredit;
  final String merchantRaw;
  final DateTime happenedAt;
  final String note;
}

/// Consent-driven financial-data provider. Never scrapes Google Pay private data.
abstract class FinancialDataProvider {
  Future<bool> connect();
  Future<ConsentStatus> getConsentStatus();
  Future<List<LinkedAccount>> fetchAccounts();
  Future<List<RawProviderTxn>> fetchTransactions({DateTime? since});
  Future<void> disconnect();
  Future<void> refresh();
}

class MockFinancialDataProvider implements FinancialDataProvider {
  ConsentStatus _status = ConsentStatus.disconnected;

  @override
  Future<bool> connect() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    _status = ConsentStatus.granted;
    return true;
  }

  @override
  Future<ConsentStatus> getConsentStatus() async => _status;

  @override
  Future<List<LinkedAccount>> fetchAccounts() async {
    if (_status != ConsentStatus.granted) return const [];
    return const [
      LinkedAccount(
        id: 'acct-demo-1',
        provider: 'Mock AA',
        displayName: 'Savings · HDFC',
        maskedNumber: 'XXXX4521',
      ),
    ];
  }

  @override
  Future<List<RawProviderTxn>> fetchTransactions({DateTime? since}) async {
    if (_status != ConsentStatus.granted) return const [];
    final now = DateTime.now();
    return [
      RawProviderTxn(
        externalId: 'mock-netflix-1',
        amountRupees: 649,
        isCredit: false,
        merchantRaw: 'NETFLIX.COM',
        happenedAt: now.subtract(const Duration(days: 2, hours: 3)),
        note: 'Subscription',
      ),
      RawProviderTxn(
        externalId: 'mock-swiggy-1',
        amountRupees: 420,
        isCredit: false,
        merchantRaw: 'SWIGGY BANGALORE',
        happenedAt: now.subtract(const Duration(days: 1, hours: 5)),
        note: 'Food delivery',
      ),
      RawProviderTxn(
        externalId: 'mock-uber-1',
        amountRupees: 186,
        isCredit: false,
        merchantRaw: 'UBER TRIP',
        happenedAt: now.subtract(const Duration(hours: 20)),
      ),
      RawProviderTxn(
        externalId: 'mock-amazon-1',
        amountRupees: 1299,
        isCredit: false,
        merchantRaw: 'AMAZON PAY INDIA',
        happenedAt: now.subtract(const Duration(days: 4)),
      ),
      RawProviderTxn(
        externalId: 'mock-bescom-1',
        amountRupees: 980,
        isCredit: false,
        merchantRaw: 'BESCOM ELECTRICITY',
        happenedAt: now.subtract(const Duration(days: 6)),
      ),
      RawProviderTxn(
        externalId: 'mock-salary-1',
        amountRupees: 60000,
        isCredit: true,
        merchantRaw: 'ACME PAYROLL',
        happenedAt: now.subtract(const Duration(days: 8)),
        note: 'Salary credit',
      ),
    ];
  }

  @override
  Future<void> disconnect() async {
    _status = ConsentStatus.revoked;
  }

  @override
  Future<void> refresh() async {
    if (_status == ConsentStatus.granted) return;
  }
}

/// Production boundary — wire a real AA/aggregator SDK here with credentials offline.
class ProductionFinancialDataProvider implements FinancialDataProvider {
  const ProductionFinancialDataProvider();

  @override
  Future<bool> connect() async => throw UnsupportedError(
    'Configure an India AA provider before enabling production connect.',
  );

  @override
  Future<ConsentStatus> getConsentStatus() async => ConsentStatus.disconnected;

  @override
  Future<List<LinkedAccount>> fetchAccounts() async => const [];

  @override
  Future<List<RawProviderTxn>> fetchTransactions({DateTime? since}) async =>
      const [];

  @override
  Future<void> disconnect() async {}

  @override
  Future<void> refresh() async {}
}
