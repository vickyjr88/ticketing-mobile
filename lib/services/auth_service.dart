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

  Future<void> updateProfile({
    String? firstName,
    String? lastName,
    String? phoneNumber,
  }) async {
    try {
      final response = await _apiClient.client.put(
        '/users/me',
        data: {
          'first_name': firstName,
          'last_name': lastName,
          'phone_number': phoneNumber,
        },
      );

      final updatedUser = User.fromJson(response.data);
      _user = updatedUser;
      await _apiClient.storage.write(
        key: Constants.userKey,
        value: jsonEncode(response.data),
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Update profile error: $e');
      rethrow;
    }
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    try {
      await _apiClient.client.post(
        '/auth/change-password',
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
    } catch (e) {
      debugPrint('Change password error: $e');
      rethrow;
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await _apiClient.client.post(
        '/auth/forgot-password',
        data: {'email': email},
      );
    } catch (e) {
      debugPrint('Forgot password error: $e');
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

  Future<void> registerDeviceToken(String token) async {
    try {
      if (_isAuthenticated) {
        await _apiClient.client.post(
          '/notifications/register-device',
          data: {'token': token},
        );
        debugPrint('Device token registered: $token');
      }
    } catch (e) {
      debugPrint('Error registering device token: $e');
      // Don't rethrow, notification failure shouldn't block app
    }
  }
}
