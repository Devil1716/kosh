import 'package:flutter/material.dart';

import '../../../core/theme/kosh_tokens.dart';
import '../../../shared/widgets/kosh_ds.dart';
import '../../settlements/domain/balance_engine.dart';
import '../../social/domain/social_models.dart';
import '../../social/state/social_store.dart';
import '../../splitting/domain/split_engine.dart';

class SettleUpScreen extends StatefulWidget {
  const SettleUpScreen({super.key, required this.suggestion});

  final SettlementSuggestion suggestion;

  @override
  State<SettleUpScreen> createState() => _SettleUpScreenState();
}

class _SettleUpScreenState extends State<SettleUpScreen> {
  PaymentRecord? _record;
  String _phase = 'ready';
  String? _error;

  @override
  Widget build(BuildContext context) {
    final social = SocialScope.of(context);
    final suggestion = widget.suggestion;
    final iPay = suggestion.fromId == social.me.id;
    final other = iPay ? suggestion.toId : suggestion.fromId;
    final amount = Money.formatPaise(suggestion.paise);
    return Scaffold(
      appBar: AppBar(title: const Text('Settle up')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              iPay
                  ? 'You owe ${social.nameOf(other)}'
                  : '${social.nameOf(other)} owes you',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: suggestion.paise / 100),
              duration: KoshTokens.motion,
              builder: (context, value, _) {
                return Text(
                  '₹${value.toStringAsFixed(0)}',
                  style: Theme.of(context).textTheme.displaySmall,
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Payment ready',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Text(
              amount,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22),
            ),
            const SizedBox(height: 16),
            if (_phase == 'ready') ...[
              KoshButton(
                label: 'Google Pay',
                icon: Icons.account_balance_wallet_outlined,
                onPressed: iPay
                    ? () => _pay(social, PaymentProvider.googlePay)
                    : null,
              ),
              const SizedBox(height: 8),
              KoshButton(
                label: 'Other UPI',
                tonal: true,
                onPressed: iPay
                    ? () => _pay(social, PaymentProvider.otherUpi)
                    : null,
              ),
              const SizedBox(height: 8),
              KoshButton(
                label: 'Mark as Paid',
                tonal: true,
                onPressed: () => _mark(social),
              ),
              const SizedBox(height: 12),
              Text(
                social.demoMode
                    ? 'Demo uses MockPaymentService. Launching UPI is not proof of receipt.'
                    : 'Client UPI responses are not treated as settlement proof.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (_phase == 'opening')
              const KoshLoadingState(label: 'Opening Google Pay…'),
            if (_phase == 'submitted')
              const KoshInsightCard(
                title: 'Payment submitted',
                body: 'Waiting to verify the amount on the settlement engine.',
              ),
            if (_phase == 'verifying')
              const KoshLoadingState(label: 'Verifying payment…'),
            if (_phase == 'confirmed')
              KoshInsightCard(
                title: 'Payment confirmed',
                body:
                    '$amount was verified against the settlement engine and marked paid.',
              ),
            if (_phase == 'failed')
              KoshInsightCard(
                title: 'Payment failed',
                body: _error ?? 'Try again. Nothing was marked paid.',
              ),
            if (_record != null) ...[
              const SizedBox(height: 12),
              Text('Status: ${_record!.status.name}'),
              Text('Ref: ${_record!.transactionReference}'),
            ],
            if (_phase == 'failed')
              KoshButton(
                label: 'Try again',
                onPressed: () => setState(() => _phase = 'ready'),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pay(SocialStore social, PaymentProvider provider) async {
    final suggestion = widget.suggestion;
    setState(() => _phase = 'opening');
    final record = await social.beginSettlement(
      suggestion: suggestion,
      provider: provider,
    );
    final payee = social.userById(suggestion.toId);
    final request = social.paymentService.createPaymentRequest(
      receiverVpa: payee?.upiId ?? 'unknown@upi',
      receiverName: social.nameOf(suggestion.toId),
      amountPaise: suggestion.paise,
      note: 'Kosh settlement',
      transactionReference: record.transactionReference,
    );
    setState(() {
      _record = record;
      _phase = 'submitted';
    });
    setState(() => _phase = 'verifying');
    final done = await social.launchAndVerify(record, request);
    setState(() {
      _record = done;
      _phase = done.status == ShareStatus.success ? 'confirmed' : 'failed';
      _error = done.status == ShareStatus.success
          ? null
          : 'Verification did not confirm this payment.';
    });
  }

  Future<void> _mark(SocialStore social) async {
    final record = await social.beginSettlement(
      suggestion: widget.suggestion,
      provider: PaymentProvider.marked,
    );
    final done = await social.markPaidOffline(record);
    setState(() {
      _record = done;
      _phase = 'confirmed';
    });
  }
}
