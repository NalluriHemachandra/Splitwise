import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../utils/secure_storage.dart';
import 'dart:convert';

class ExpenseProvider extends ChangeNotifier {
  List<dynamic> _expenses = [];
  List<dynamic> get expenses => _expenses;

  // ✅ Fetch group expenses
  Future<void> fetchGroupExpenses(String groupId) async {
    try {
      final token = await SecureStorage.getToken();

      final res = await ApiService.dio.get(
        '/expenses/group/$groupId',
        options: ApiService.authHeader(token),
      );

      _expenses = res.data as List<dynamic>;
      notifyListeners();
    } on DioException catch (e) {
      throw Exception(ApiService.handleError(e));
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }

  // ✅ Create a new expense
  Future<void> createExpense({
    required String groupId,
    required String description,
    required double amount,
    required String currency,
    required String paidBy,
    required String splitType,
    required List<Map<String, dynamic>> participants,
    required List<Map<String, dynamic>> externals,
  }) async {
    try {
      final token = await SecureStorage.getToken();

      final body = {
        "description": description,
        "amount": amount,
        "currency": currency,
        "paid_by": paidBy,
        "split_type": splitType,
        "participants": participants,
        "externals": externals,
      };

      debugPrint("🚀 Expense Payload → ${jsonEncode(body)}");

      // ✅ Build options manually to avoid null-safety issues
      final options = Options(
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      final res = await ApiService.dio.post(
        '/expenses/group/$groupId',
        data: jsonEncode(body),
        options: options,
      );

      debugPrint("✅ Expense Created: ${res.data}");
    } on DioException catch (e) {
      debugPrint("❌ DioException: ${e.response?.data}");
      throw Exception(ApiService.handleError(e));
    } catch (e) {
      debugPrint("❌ Unexpected error: $e");
      throw Exception('Unexpected error: $e');
    }
  }
}
