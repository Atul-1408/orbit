import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_config.dart';

/// Provider for SharedPreferences
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be initialized');
});

/// Provider to track unauthorized (401) state
final isUnauthorizedProvider = StateProvider<bool>((ref) => false);

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      headers: {
        'Content-Type': 'application/json',
      },
    ),
  );

  // Add Log Interceptor for debugging
  dio.interceptors.add(LogInterceptor(
    requestBody: true,
    responseBody: true,
    logPrint: (obj) => print('dio: $obj'),
  ));

  // Add Auth Interceptor
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = ref.read(sharedPreferencesProvider);
        final token = prefs.getString('access_token');

        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (err, handler) async {
        if (err.response?.statusCode == 401) {
          final path = err.requestOptions.path;
          // Only treat the token as truly invalid when the auth/me or
          // auth/refresh endpoints return 401. Other endpoints (analytics,
          // journal, finance, etc.) can return 401 while the app is still
          // initialising — wiping the token there would cause a race
          // condition that logs the user out immediately after login.
          final isAuthEndpoint = path.contains('/auth/me') ||
              path.contains('/auth/refresh');
          if (isAuthEndpoint) {
            final prefs = ref.read(sharedPreferencesProvider);
            await prefs.remove('access_token');
            await prefs.remove('refresh_token');
            // Signal unauthorized state to trigger redirect to login
            ref.read(isUnauthorizedProvider.notifier).state = true;
          }
        }
        return handler.next(err);
      },
    ),
  );

  return dio;
});
