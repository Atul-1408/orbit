import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:orbit/core/api_config.dart';
import 'package:orbit/core/dio_provider.dart';
import 'package:orbit/core/exceptions.dart';
import 'package:orbit/shared/models/user_model.dart';

/// Authentication repository handling API calls
class AuthRepository {
  final Dio _dio;
  final SharedPreferences _prefs;

  AuthRepository(this._dio, this._prefs);

  static const String _tokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';

  // Register new user
  Future<Map<String, dynamic>> register({
    required String username,
    required String password,
    String? email,
  }) async {
    try {
      final response = await _dio.post(
        '${ApiConfig.baseUrl}/auth/register',
        data: {'username': username, 'password': password, 'email': email},
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Login user
  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        '${ApiConfig.baseUrl}/auth/login',
        data: {
          'username': username,
          'password': password,
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
        ),
      );

      // Store tokens
      await _saveTokens(
        response.data['access_token'],
        response.data['refresh_token'],
      );

      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Get current user info
  Future<UserModel> getCurrentUser() async {
    try {
      final response = await _dio.get(
        '${ApiConfig.baseUrl}/auth/me',
      );
      return UserModel.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Refresh token
  Future<String> refreshToken(String refreshToken) async {
    try {
      final response = await _dio.post(
        '${ApiConfig.baseUrl}/auth/refresh',
        data: {'refresh_token': refreshToken},
      );

      final newAccessToken = response.data['access_token'];
      await _prefs.setString(_tokenKey, newAccessToken);

      return newAccessToken;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Logout
  Future<void> logout() async {
    await _prefs.remove(_tokenKey);
    await _prefs.remove(_refreshTokenKey);
  }

  // Check if user is logged in
  bool isLoggedIn() {
    return _prefs.containsKey(_tokenKey);
  }

  // Get stored access token
  String? getAccessToken() {
    return _prefs.getString(_tokenKey);
  }

  // Save tokens
  Future<void> _saveTokens(String accessToken, String refreshToken) async {
    await _prefs.setString(_tokenKey, accessToken);
    await _prefs.setString(_refreshTokenKey, refreshToken);
  }

  // Handle Dio errors
  Exception _handleError(DioException e) {
    return ApiException.fromDio(e);
  }
}

// Provider for AuthRepository
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = ref.watch(dioProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return AuthRepository(dio, prefs);
});
