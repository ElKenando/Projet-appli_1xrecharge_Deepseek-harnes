import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/transaction_models.dart';
import '../data/transaction_service.dart';

class TransactionViewModel extends Notifier<AsyncValue<TransactionResult?>> {
  final _service = TransactionService();
  final _uuid = const Uuid();

  @override
  AsyncValue<TransactionResult?> build() => const AsyncValue.data(null);

  Future<void> submit({
    required TransactionType type,
    required String method,
    required String playerId,
    required int amount,
    String? targetPhone,
    String? existingKey,
  }) async {
    state = const AsyncValue.loading();
    final key = existingKey ?? _uuid.v4();
    final result = await _service.create(
      type: type, method: method, playerId: playerId,
      amount: amount, targetPhone: targetPhone, idempotencyKey: key,
    );
    state = AsyncValue.data(result);
  }
}

final transactionViewModelProvider =
  NotifierProvider<TransactionViewModel, AsyncValue<TransactionResult?>>(
    TransactionViewModel.new,
  );