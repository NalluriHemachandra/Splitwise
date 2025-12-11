import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../utils/secure_storage.dart';

class ActivityProvider extends ChangeNotifier {
  List<dynamic> _activities = [];

  List<dynamic> get activities => _activities;

  Future<void> fetchGroupActivity(String groupId) async {
    try {
      final token = await SecureStorage.getToken();
      final res = await ApiService.dio.get(
        '/groups/$groupId/activity',
        options: ApiService.authHeader(token),
      );
      _activities = res.data;
      notifyListeners();
    } on DioException catch (e) {
      debugPrint("Error fetching activity: ${e.response?.data}");
    }
  }
}
