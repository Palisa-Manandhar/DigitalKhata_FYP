import 'package:dio/dio.dart';

import '../storage/token_storage.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient(this.storage);
  final TokenStorage storage;
  final _dio = Dio(
    BaseOptions(
      baseUrl: const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://10.0.2.2:4000/api',
      ),
      connectTimeout: const Duration(seconds: 7),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );
  Future<Map<String, dynamic>> request(
    String path, {
    Map<String, String>? body,
  }) async {
    try {
      final token = await storage.read();
      final response = await _dio.request<Map<String, dynamic>>(
        path,
        data: body,
        options: Options(
          method: body == null ? 'GET' : 'POST',
          headers: {if (token != null) 'Authorization': 'Bearer $token'},
        ),
      );
      return response.data!;
    } on DioException catch (e) {
      final data = e.response?.data;
      final error = data is Map ? data['error'] : null;
      if (error is Map) {
        throw ApiException(
          error['message'] ?? 'Request failed',
          status: e.response?.statusCode,
          fields: Map<String, String>.from(error['fields'] ?? {}),
        );
      }
      throw ApiException(
        'Cannot connect to the server. Check your internet or try again.',
        status: e.response?.statusCode,
      );
    }
  }
}
