import '../../social/domain/social_models.dart';

class PaymentRequest {
  const PaymentRequest({
    required this.receiverVpa,
    required this.receiverName,
    required this.amountPaise,
    required this.transactionReference,
    required this.note,
    this.currency = 'INR',
  });

  final String receiverVpa;
  final String receiverName;
  final int amountPaise;
  final String transactionReference;
  final String note;
  final String currency;

  String get amountRupees => (amountPaise / 100).toStringAsFixed(2);

  Uri get upiUri => Uri.parse(
    'upi://pay?pa=${Uri.encodeComponent(receiverVpa)}'
    '&pn=${Uri.encodeComponent(receiverName)}'
    '&am=$amountRupees'
    '&cu=$currency'
    '&tn=${Uri.encodeComponent(note)}'
    '&tr=${Uri.encodeComponent(transactionReference)}',
  );

  Uri get gpayUri => Uri.parse(
    'tez://upi/pay?pa=${Uri.encodeComponent(receiverVpa)}'
    '&pn=${Uri.encodeComponent(receiverName)}'
    '&am=$amountRupees'
    '&cu=$currency'
    '&tn=${Uri.encodeComponent(note)}'
    '&tr=${Uri.encodeComponent(transactionReference)}',
  );
}

class PaymentLaunchResult {
  const PaymentLaunchResult({
    required this.status,
    this.raw = '',
    this.providerTransactionId,
  });

  final ShareStatus status;
  final String raw;
  final String? providerTransactionId;
}

abstract class PaymentService {
  Future<bool> isAvailable();
  PaymentRequest createPaymentRequest({
    required String receiverVpa,
    required String receiverName,
    required int amountPaise,
    required String note,
    required String transactionReference,
  });
  Future<PaymentLaunchResult> launchPayment(PaymentRequest request);
  PaymentLaunchResult parseResponse(String raw);
  Future<ShareStatus> verifyPayment({
    required PaymentRecord record,
    required int expectedPaise,
  });
}

class MockPaymentService implements PaymentService {
  const MockPaymentService({this.succeed = true});

  final bool succeed;

  @override
  Future<bool> isAvailable() async => true;

  @override
  PaymentRequest createPaymentRequest({
    required String receiverVpa,
    required String receiverName,
    required int amountPaise,
    required String note,
    required String transactionReference,
  }) {
    return PaymentRequest(
      receiverVpa: receiverVpa,
      receiverName: receiverName,
      amountPaise: amountPaise,
      transactionReference: transactionReference,
      note: note,
    );
  }

  @override
  Future<PaymentLaunchResult> launchPayment(PaymentRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return PaymentLaunchResult(
      status: ShareStatus.initiated,
      raw: 'MOCK_SUBMITTED',
      providerTransactionId: 'mock-${request.transactionReference}',
    );
  }

  @override
  PaymentLaunchResult parseResponse(String raw) {
    if (raw.contains('SUCCESS') || raw.contains('MOCK')) {
      return const PaymentLaunchResult(
        status: ShareStatus.verificationRequired,
        raw: 'submitted',
      );
    }
    if (raw.contains('FAILURE')) {
      return const PaymentLaunchResult(status: ShareStatus.failed);
    }
    return const PaymentLaunchResult(status: ShareStatus.cancelled);
  }

  @override
  Future<ShareStatus> verifyPayment({
    required PaymentRecord record,
    required int expectedPaise,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!succeed) return ShareStatus.failed;
    if (record.amountPaise != expectedPaise) return ShareStatus.failed;
    return ShareStatus.success;
  }
}

class UpiPaymentService implements PaymentService {
  UpiPaymentService({this.launcher});

  final Future<bool> Function(Uri uri)? launcher;

  @override
  Future<bool> isAvailable() async => true;

  @override
  PaymentRequest createPaymentRequest({
    required String receiverVpa,
    required String receiverName,
    required int amountPaise,
    required String note,
    required String transactionReference,
  }) {
    return PaymentRequest(
      receiverVpa: receiverVpa,
      receiverName: receiverName,
      amountPaise: amountPaise,
      transactionReference: transactionReference,
      note: note,
    );
  }

  @override
  Future<PaymentLaunchResult> launchPayment(PaymentRequest request) async {
    final launch = launcher;
    if (launch == null) {
      return const PaymentLaunchResult(
        status: ShareStatus.initiated,
        raw: 'INTENT_QUEUED',
      );
    }
    final opened =
        await launch(request.gpayUri) || await launch(request.upiUri);
    if (!opened) {
      return const PaymentLaunchResult(
        status: ShareStatus.failed,
        raw: 'NO_UPI_APP',
      );
    }
    return const PaymentLaunchResult(
      status: ShareStatus.verificationRequired,
      raw: 'CLIENT_RETURN_IS_NOT_PROOF',
    );
  }

  @override
  PaymentLaunchResult parseResponse(String raw) {
    final upper = raw.toUpperCase();
    if (upper.contains('SUCCESS')) {
      return PaymentLaunchResult(
        status: ShareStatus.verificationRequired,
        raw: raw,
      );
    }
    if (upper.contains('FAIL')) {
      return PaymentLaunchResult(status: ShareStatus.failed, raw: raw);
    }
    return PaymentLaunchResult(status: ShareStatus.cancelled, raw: raw);
  }

  @override
  Future<ShareStatus> verifyPayment({
    required PaymentRecord record,
    required int expectedPaise,
  }) async {
    if (record.amountPaise != expectedPaise) return ShareStatus.failed;
    return ShareStatus.verificationRequired;
  }
}

class PaymentVerifier {
  const PaymentVerifier();

  ShareStatus validateServerSide({
    required int settlementPaise,
    required int claimedPaise,
    required ShareStatus clientStatus,
  }) {
    if (claimedPaise != settlementPaise) return ShareStatus.failed;
    if (clientStatus == ShareStatus.success) {
      return ShareStatus.verificationRequired;
    }
    return clientStatus;
  }
}

String newTransactionReference(String Function() id) {
  return 'KOSH${DateTime.now().millisecondsSinceEpoch}${id().replaceAll('-', '').substring(0, 8)}'
      .toUpperCase();
}
