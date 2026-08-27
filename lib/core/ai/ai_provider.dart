class AiAnswer {
  const AiAnswer({
    required this.question,
    required this.body,
    required this.fromModel,
  });

  final String question;
  final String body;
  final bool fromModel;
}

abstract class AiInsightProvider {
  Future<AiAnswer> explain(String question, Map<String, Object?> context);
}

/// Local, deterministic explainer. No network, no secrets.
class LocalExplainProvider implements AiInsightProvider {
  const LocalExplainProvider();

  @override
  Future<AiAnswer> explain(
    String question,
    Map<String, Object?> context,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final spend = context['monthSpend'] as num? ?? 0;
    final income = context['monthIncome'] as num? ?? 0;
    final rec = context['recurringMonthly'] as num? ?? 0;
    final top = context['topCategory'] as String? ?? '—';
    final remaining = context['forecast30Remaining'] as num? ?? 0;
    final q = question.toLowerCase();
    late final String body;
    if (q.contains('why') || q.contains('increase')) {
      body =
          'This month spending is ${_n(spend)} against ${_n(income)} income. '
          'The largest outflow category is $top. Recurring commitments already lock ${_n(rec)} per month. '
          'These figures come from the ledger, not from an estimate.';
    } else if (q.contains('afford') || q.contains('purchase')) {
      body =
          'Projected remaining cash over the next 30 days is ${_n(remaining)} after expected income, '
          'recurring payments, and typical variable spend. Treat that as an estimate. '
          'A purchase larger than that remaining figure would require cutting variable spend or delaying the buy.';
    } else if (q.contains('save') || q.contains('reduc')) {
      body =
          'Reducing $top is the highest-leverage cut this month because it is the top spend category. '
          'Every rupee taken off $top increases month net one-for-one in the ledger math.';
    } else if (q.contains('recurring') || q.contains('commit')) {
      body =
          'Active recurring rules total ${_n(rec)} per month, which is already committed before discretionary spend. '
          'That number is the sum of monthly-normalized recurring amounts.';
    } else {
      body =
          'Watch $top, keep recurring at ${_n(rec)}, and compare spend ${_n(spend)} to income ${_n(income)}. '
          'The 30-day remaining estimate is ${_n(remaining)}. Labeled AI copy — calculations are deterministic.';
    }
    return AiAnswer(question: question, body: body, fromModel: true);
  }

  String _n(num value) => value.round().toString();
}
