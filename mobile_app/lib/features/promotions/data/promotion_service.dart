import 'package:dio/dio.dart';
import '../domain/promotion_model.dart';

class PromotionService {
  final Dio _dio;
  PromotionService(this._dio);

  Future<List<Promotion>> list() async {
    final res = await _dio.get('/api/v1/promotions');
    return (res.data as List).map((e) => Promotion.fromJson(e)).toList();
  }
}