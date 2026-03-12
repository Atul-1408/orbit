import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_config.dart';
import '../../../core/dio_provider.dart';

/// Health data repository for API integration
class HealthRepository {
  final Dio _dio;

  HealthRepository(this._dio);

  /// Get today's vitals
  Future<Map<String, dynamic>> getTodayVitals() async {
    try {
      final response = await _dio.get('${ApiConfig.baseUrl}/health/today');
      return response.data;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        // Return default vitals if not found
        return {
          'id': null,
          'date': DateTime.now().toIso8601String(),
          'sleep_hours': 0.0,
          'water_glasses': 0,
          'steps': 0,
          'growth_bonus': false,
        };
      }
      throw e;
    }
  }

  /// Update today's vitals
  Future<Map<String, dynamic>> updateVitals({
    double? sleepHours,
    int? waterGlasses,
    int? steps,
  }) async {
    try {
      final response = await _dio.patch(
        '${ApiConfig.baseUrl}/health/today',
        data: {
          if (sleepHours != null) 'sleep_hours': sleepHours,
          if (waterGlasses != null) 'water_glasses': waterGlasses,
          if (steps != null) 'steps': steps,
        },
      );
      return response.data;
    } on DioException catch (e) {
      throw Exception('Failed to update vitals: ${e.message}');
    }
  }

  /// Update sleep hours
  Future<Map<String, dynamic>> updateSleep(double sleepHours) async {
    return updateVitals(sleepHours: sleepHours);
  }

  /// Update water glasses
  Future<Map<String, dynamic>> updateWater(int waterGlasses) async {
    return updateVitals(waterGlasses: waterGlasses);
  }

  /// Update steps
  Future<Map<String, dynamic>> updateSteps(int steps) async {
    return updateVitals(steps: steps);
  }
}

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return HealthRepository(ref.read(dioProvider));
});
