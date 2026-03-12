import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/dio_provider.dart';
import '../../../core/exceptions.dart';
import '../../../shared/models/user_model.dart';

/// Repository for settings and user preferences
class SettingsRepository {
  final Dio _dio;
  SettingsRepository(this._dio);

  Future<UserModel> getUserProfile() async {
    try {
      final response = await _dio.get('/auth/me');
      return UserModel.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<UserModel> updateProfile({
    String? username,
    String? email,
  }) async {
    try {
      final response = await _dio.patch(
        '/auth/profile',
        data: {
          if (username != null) 'username': username,
          if (email != null) 'email': email,
        },
      );
      return UserModel.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      await _dio.post(
        '/auth/change-password',
        data: FormData.fromMap({
          'old_password': oldPassword,
          'new_password': newPassword,
        }),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(dioProvider));
});
