import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../utils/secure_storage.dart';

class BalanceProvider extends ChangeNotifier {
  List<dynamic> _balances = [];
  List<dynamic> _settlements = [];

  List<dynamic> get balances => _balances;
  List<dynamic> get settlements => _settlements;

  Future<void> fetchGroupBalances(String groupId) async {
    try {
      final token = await SecureStorage.getToken();

      final res = await ApiService.dio.get(
        '/balances/group/$groupId',
        options: ApiService.authHeader(token),
      );

      final data = res.data;
      _balances = data['balances'] ?? [];
      _settlements = data['settlements'] ?? [];

      notifyListeners();
    } on DioException catch (e) {
      throw Exception(ApiService.handleError(e));
    } catch (e) {
      throw Exception("Unexpected error: $e");
    }
  }
}
