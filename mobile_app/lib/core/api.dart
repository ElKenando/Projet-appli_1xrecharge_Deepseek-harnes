import 'package:dio/dio.dart';

final api = Dio(BaseOptions(
  baseUrl: 'https://api.mobcash.example',
  validateStatus: (s) => s != null && s >= 200 && s < 300,
));