// lib/providers/group_provider.dart
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../utils/secure_storage.dart';

class GroupProvider extends ChangeNotifier {
  List<dynamic> _groups = [];
  bool _loading = false;

  List<dynamic> get groups => _groups;
  bool get isLoading => _loading;

  // Fetch all groups for the logged-in user (supports active/inactive)
  Future<void> fetchGroups({bool isActive = true}) async {
    _loading = true;
    notifyListeners();

    try {
      final token = await SecureStorage.getToken();
      final status = isActive ? 'active' : 'inactive';

      final res = await ApiService.dio.get(
        '/groups?status=$status',
        options: ApiService.authHeader(token),
      );

      _groups = res.data as List<dynamic>;
    } on DioException catch (e) {
      debugPrint('Error fetching groups: ${ApiService.handleError(e)}');
      _groups = [];
    } catch (e) {
      debugPrint('Unexpected error fetching groups: $e');
      _groups = [];
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // Create a new group
  Future<void> createGroup(Map<String, dynamic> groupData) async {
    try {
      final token = await SecureStorage.getToken();

      final res = await ApiService.dio.post(
        '/groups',
        data: 
          groupData,
        options: ApiService.authHeader(token),
      );

      // append to list for instant UI feedback
      if (res.data != null) {
        _groups.add(res.data);
        notifyListeners();
      }
    } on DioException catch (e) {
      throw Exception(ApiService.handleError(e));
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }

  // Fetch full group details (optional - if you have this endpoint)
  Future<Map<String, dynamic>> fetchGroupDetails(String groupId) async {
    try {
      final token = await SecureStorage.getToken();

      final res = await ApiService.dio.get(
        '/groups/$groupId',
        options: ApiService.authHeader(token),
      );

      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw Exception(ApiService.handleError(e));
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }

  // ✅ fetchGroupMembers - returns the list of members for a group
  Future<List<dynamic>> fetchGroupMembers(String groupId) async {
    try {
      final token = await SecureStorage.getToken();

      final res = await ApiService.dio.get(
        '/groups/$groupId/members',
        options: ApiService.authHeader(token),
      );

      // Expecting a JSON array as your example
      return (res.data as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } on DioException catch (e) {
      throw Exception(ApiService.handleError(e));
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }

  // Add a member to a group by email
  Future<void> addMember(String groupId, String email) async {
    try {
      final token = await SecureStorage.getToken();

      final res = await ApiService.dio.post(
        '/groups/$groupId/members', // adapt if your backend route differs (e.g. /groups/{id}/add-member)
        data: {'email': email},
        options: ApiService.authHeader(token),
      );

      // optionally refresh group members or groups list after success
      debugPrint('✅ Member added: ${res.data}');
    } on DioException catch (e) {
      throw Exception(ApiService.handleError(e));
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }
}
