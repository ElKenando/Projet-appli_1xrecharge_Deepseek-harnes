import 'package:dio/dio.dart';
import '../domain/history_transaction_model.dart';

class HistoryService {
  final Dio _dio;
  HistoryService(this._dio);

  Future<List<HistoryTransaction>> list({String? type, String? method, String? status, String? search}) async {
    final res = await _dio.get('/api/v1/transactions', queryParameters: {
      'type': type,
      'method': method,
      'status': status,
      'search': search,
    });
    return (res.data as List).map((e) => HistoryTransaction.fromJson(e)).toList();
  }
}