/**
 * Callable verification stub.
 * Recalculate settlement amount server-side. Never trust client amount.
 *
 * Deploy after `firebase init functions` and attach to a real PSP webhook.
 */
exports.verifyPayment = async function verifyPayment(payload, settlement) {
  if (!settlement || payload.amountPaise !== settlement.amountPaise) {
    return { status: 'failed', reason: 'amount_mismatch' };
  }
  if (payload.transactionReference !== settlement.transactionReference) {
    return { status: 'failed', reason: 'reference_mismatch' };
  }
  return { status: 'verification_required', reason: 'psp_webhook_not_configured' };
};
