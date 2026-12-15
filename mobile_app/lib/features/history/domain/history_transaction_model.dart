class HistoryTransaction {
  final String id;
  final String reference;
  final String type;
  final String method;
  final int amount;
  final int fee;
  final int netAmount;
  final String status;
  final DateTime createdAt;

  HistoryTransaction({
    required this.id,
    required this.reference,
    required this.type,
    required this.method,
    required this.amount,
    required this.fee,
    required this.netAmount,
    required this.status,
    required this.createdAt,
  });

  factory HistoryTransaction.fromJson(Map<String, dynamic> j) => HistoryTransaction(
        id: j['id'],
        reference: j['reference'],
        type: j['type'],
        method: j['method'],
        amount: j['amount'],
        fee: j['fee'] ?? 0,
        netAmount: j['netAmount'],
        status: j['status'],
        createdAt: DateTime.parse(j['createdAt']),
      );
}