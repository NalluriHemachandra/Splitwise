import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/secure_storage.dart';

class AuthProvider extends ChangeNotifier {
  String? _token;
  Map<String, dynamic>? _user;

  bool get isAuthenticated => _token != null;
  String? get token => _token;
  Map<String, dynamic>? get user => _user;

  /// Load token on app start
  Future<void> loadToken() async {
    _token = await SecureStorage.getToken();
    notifyListeners();
  }

  /// Login user and save token + user info
  Future<void> login(String email, String password) async {
    final res = await ApiService.dio.post('/auth/login', data: {
      'email': email,
      'password': password,
    });

    if (res.statusCode == 200) {
      _token = res.data['token'];
      _user = res.data['user'];

      if (_token == null) {
        throw Exception('Failed to retrieve token');
      }

      await SecureStorage.saveToken(_token!);
      notifyListeners();
    } else {
      throw Exception("Login failed. Please check your credentials.");
    }
  }

  /// Register new user
  Future<void> registerUser({
    required String name,
    required String email,
    required String password,
    required String phone,
    String? avatarUrl,
  }) async {
    final res = await ApiService.dio.post('/auth/signup', data: {
      'name': name,
      'email': email,
      'password': password,
      'phone': phone,
      'avatar_url': avatarUrl,
    });

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception("Failed to register user");
    }
  }

  /// Logout user and clear data
  Future<void> logout() async {
    _token = null;
    _user = null;
    await SecureStorage.clear();
    notifyListeners();
  }
}
