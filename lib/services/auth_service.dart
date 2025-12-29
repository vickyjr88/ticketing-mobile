import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../api/api_client.dart';
import '../models/user.dart';
import '../utils/constants.dart';

class AuthService extends ChangeNotifier {
  final ApiClient _apiClient;
  User? _user;
  bool _isAuthenticated = false;
  bool _isLoading = true;

  AuthService(this._apiClient) {
    _checkAuthStatus();
  }

  User? get user => _user;
  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;

  Future<void> _checkAuthStatus() async {
    try {
      final token = await _apiClient.storage.read(key: Constants.tokenKey);
      final userJson = await _apiClient.storage.read(key: Constants.userKey);

      if (token != null && userJson != null) {
        _user = User.fromJson(jsonDecode(userJson));
        _isAuthenticated = true;
      }
    } catch (e) {
      debugPrint('Error checking auth status: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      final response = await _apiClient.client.post(
        '/auth/login',
        data: {
          'email': email,
          'password': password,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        final token = data['access_token'];
        final userData = data['user'];

        // Allow all users to login
        await _apiClient.storage.write(key: Constants.tokenKey, value: token);
        await _apiClient.storage.write(
          key: Constants.userKey,
          value: jsonEncode(userData),
        );

        _user = User.fromJson(userData);
        _isAuthenticated = true;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Login error: $e');
      rethrow;
    }
  }

  Future<void> logout() async {
    await _apiClient.storage.delete(key: Constants.tokenKey);
    await _apiClient.storage.delete(key: Constants.userKey);
    _user = null;
    _isAuthenticated = false;
    notifyListeners();
  }
}
