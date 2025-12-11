import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../utils/secure_storage.dart';

class SettlementProvider extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> createSettlement({
    required String groupId,
    required String fromUserId,
    required String toUserId,
    required double amount,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final token = await SecureStorage.getToken();

      final response = await ApiService.dio.post(
        '/settlements/',
        data: {
          "group_id": groupId,
          "from_user_id": fromUserId,
          "to_user_id": toUserId,
          "amount": amount,
        },
        options: ApiService.authHeader(token),
      );

      debugPrint("✅ Settlement created: ${response.data}");
    } on DioException catch (e) {
      throw Exception(ApiService.handleError(e));
    } catch (e) {
      throw Exception("Unexpected error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
