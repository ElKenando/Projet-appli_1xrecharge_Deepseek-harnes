enum TransactionType { deposit, withdraw }
enum TransactionStatus {
  initiated, pendingPayment, paymentConfirmed,
  processingMobcash, completed, failed, manualReview
}

class TransactionResult {
  final String reference;
  final String method;
  final TransactionType type;
  final TransactionStatus status;
  final int amount;
  final int fee;
  final int netAmount;
  final String idempotencyKey;
  final DateTime createdAt;

  TransactionResult({
    required this.reference,
    required this.method,
    required this.type,
    required this.status,
    required this.amount,
    required this.fee,
    required this.netAmount,
    required this.idempotencyKey,
    required this.createdAt,
  });

  factory TransactionResult.fromJson(Map<String, dynamic> j, {required String idem}) =>
    TransactionResult(
      reference: j['reference'] ?? 'MOCK-${DateTime.now().millisecondsSinceEpoch}',
      method: j['method'] ?? 'flooz',
      type: (j['type'] ?? 'deposit') == 'deposit' ? TransactionType.deposit : TransactionType.withdraw,
      status: _status(j['status']),
      amount: j['amount'] ?? 0,
      fee: j['fee'] ?? 0,
      netAmount: j['netAmount'] ?? 0,
      idempotencyKey: idem,
      createdAt: DateTime.now(),
    );

  static TransactionStatus _status(dynamic s) {
    final v = (s ?? 'initiated').toString().toLowerCase();
    switch (v) {
      case 'pending_payment': return TransactionStatus.pendingPayment;
      case 'payment_confirmed': return TransactionStatus.paymentConfirmed;
      case 'processing_mobcash': return TransactionStatus.processingMobcash;
      case 'completed': return TransactionStatus.completed;
      case 'failed': return TransactionStatus.failed;
      case 'manual_review': return TransactionStatus.manualReview;
      default: return TransactionStatus.initiated;
    }
  }
}