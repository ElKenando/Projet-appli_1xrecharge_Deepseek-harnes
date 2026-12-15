import 'package:dio/dio.dart';
import '../domain/business_model.dart';

class BusinessService {
  final Dio _dio;
  BusinessService(this._dio);

  Future<BusinessInfo> info() async {
    final res = await _dio.get('/api/v1/business');
    return BusinessInfo.fromJson(res.data);
  }
}