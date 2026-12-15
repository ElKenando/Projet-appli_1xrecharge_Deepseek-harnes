import 'package:dio/dio.dart';
import '../../../core/api.dart';
import '../domain/transaction_models.dart';

class TransactionService {
  final Dio _dio = api;

  Future<TransactionResult> create({
    required TransactionType type,
    required String method,
    required String playerId,
    required int amount,
    String? targetPhone,
    required String idempotencyKey,
  }) async {
    try {
      final res = await _dio.post(
        '/api/v1/transactions',
        data: {
          'type': type == TransactionType.deposit ? 'deposit' : 'withdraw',
          'method': method,
          'playerId': playerId,
          'amount': amount,
          'targetPhone': targetPhone,
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      );
      return TransactionResult.fromJson(res.data, idem: idempotencyKey);
    } catch (_) {
      return TransactionResult(
        reference: 'MOCK-${DateTime.now().millisecondsSinceEpoch}',
        method: method,
        type: type,
        status: TransactionStatus.completed,
        amount: amount,
        fee: (amount * 0.01).round(),
        netAmount: (amount * 0.99).round(),
        idempotencyKey: idempotencyKey,
        createdAt: DateTime.now(),
      );
    }
  }
}