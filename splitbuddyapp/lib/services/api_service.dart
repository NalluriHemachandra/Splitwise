import 'package:dio/dio.dart';

class ApiService {
  static String baseUrl = 'http://192.168.0.180:8000'; // your backend IP
  static String? authToken;

  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Content-Type': 'application/json'},
    ),
  );
  
/// ✅ Helper to include Authorization header
  static Options authHeader(String? token) {
    if (token == null || token.isEmpty) {
      throw Exception("Missing auth token");
    }
    return Options(headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    });
  }

  /// ✅ Error wrapper for consistent error handling
  static String handleError(DioException e) {
    if (e.response != null && e.response?.data != null) {
      return e.response?.data['detail']?.toString() ?? 'Something went wrong';
    } else {
      return e.message ?? 'Network error';
    }
  }
}
