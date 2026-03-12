import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_config.dart';
import '../../../core/dio_provider.dart';

/// Dashboard repository for aggregating data from all modules
class DashboardRepository {
  final Dio _dio;

  DashboardRepository(this._dio);

  /// Get user's growth score from backend
  Future<Map<String, dynamic>> getGrowthScore() async {
    try {
      // Try to get from analytics endpoint which calculates overall score
      final response = await _dio.get('/analytics/summary');
      return {
        'growth_score': (response.data['wellness_score'] ?? 0.0) / 100.0,
        'wellness_score': response.data['wellness_score'] ?? 0.0,
      };
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404 || status == 401 || status == 403) {
        // Analytics not ready or user not yet authenticated — return zero score
        return {'growth_score': 0.0, 'wellness_score': 0.0};
      }
      rethrow;
    }
  }

  /// Get quick stats from all modules
  Future<Map<String, dynamic>> getQuickStats() async {
    try {
      final stats = <String, dynamic>{};

      // Get journal stats (recent entries count)
      try {
        final journalResponse = await _dio.get('/journal/entries?limit=7');
        stats['recent_journal_entries'] =
            (journalResponse.data as List?)?.length ?? 0;
      } catch (_) {
        stats['recent_journal_entries'] = 0;
      }

      // Get finance stats (monthly summary)
      try {
        final financeResponse = await _dio.get('/finance/summary');
        stats['monthly_income'] = financeResponse.data['income'] ?? 0.0;
        stats['monthly_expenses'] = financeResponse.data['expenses'] ?? 0.0;
        stats['monthly_savings'] = financeResponse.data['savings'] ?? 0.0;
      } catch (_) {
        stats['monthly_income'] = 0.0;
        stats['monthly_expenses'] = 0.0;
        stats['monthly_savings'] = 0.0;
      }

      // Get health stats (today's vitals)
      try {
        final healthResponse = await _dio.get('/health/today');
        stats['sleep_hours'] = healthResponse.data['sleep_hours'] ?? 0.0;
        stats['water_glasses'] = healthResponse.data['water_glasses'] ?? 0;
        stats['steps'] = healthResponse.data['steps'] ?? 0;
        stats['health_bonus'] = healthResponse.data['growth_bonus'] ?? false;
      } catch (_) {
        stats['sleep_hours'] = 0.0;
        stats['water_glasses'] = 0;
        stats['steps'] = 0;
        stats['health_bonus'] = false;
      }

      // Get career progress
      try {
        final careerResponse = await _dio.get('/career/courses');
        final courses = careerResponse.data as List? ?? [];
        stats['active_courses'] = courses.length;
        if (courses.isNotEmpty) {
          final firstCourse = courses.first;
          final totalTasks = (firstCourse['tasks'] as List?)?.length ?? 0;
          final completedTasks =
              (firstCourse['tasks'] as List?)
                  ?.where((t) => t['is_completed'] == true)
                  .length ??
              0;
          stats['course_progress'] = totalTasks > 0
              ? completedTasks / totalTasks
              : 0.0;
        } else {
          stats['course_progress'] = 0.0;
        }
      } catch (_) {
        stats['active_courses'] = 0;
        stats['course_progress'] = 0.0;
      }

      return stats;
    } catch (e) {
      throw Exception('Failed to load dashboard stats: ${e.toString()}');
    }
  }

  /// Calculate growth score from individual modules when analytics not available
  Future<Map<String, dynamic>> _calculateGrowthScoreFromModules() async {
    double totalScore = 0.0;
    int moduleCount = 0;

    // Health contribution (30% weight)
    try {
      final healthResponse = await _dio.get('/health/today');
      final sleepHours = healthResponse.data['sleep_hours'] ?? 0.0;
      final waterGlasses = healthResponse.data['water_glasses'] ?? 0;
      final steps = healthResponse.data['steps'] ?? 0;

      double healthScore = 0.0;
      if (sleepHours > 0 || waterGlasses > 0 || steps > 0) {
        // Calculate health score based on targets
        final sleepScore = (sleepHours / 8.0).clamp(0.0, 1.0) * 0.4;
        final waterScore = (waterGlasses / 8.0).clamp(0.0, 1.0) * 0.3;
        final stepsScore = (steps / 10000.0).clamp(0.0, 1.0) * 0.3;
        healthScore = sleepScore + waterScore + stepsScore;
      }
      totalScore += healthScore * 0.3;
      moduleCount++;
    } catch (_) {
      // No health data
    }

    // Journal contribution (25% weight)
    try {
      final journalResponse = await _dio.get('/journal/entries?limit=7');
      final recentEntries = (journalResponse.data as List?)?.length ?? 0;
      if (recentEntries > 0) {
        final journalScore = (recentEntries / 7.0).clamp(0.0, 1.0);
        totalScore += journalScore * 0.25;
        moduleCount++;
      }
    } catch (_) {
      // No journal data
    }

    // Finance contribution (25% weight)
    try {
      final financeResponse = await _dio.get('/finance/summary');
      final savings = financeResponse.data['savings'] ?? 0.0;
      if (savings > 0) {
        // Assume target savings of $500/month for calculation
        final financeScore = (savings / 500.0).clamp(0.0, 1.0);
        totalScore += financeScore * 0.25;
        moduleCount++;
      }
    } catch (_) {
      // No finance data
    }

    // Career contribution (20% weight)
    try {
      final careerResponse = await _dio.get('/career/courses');
      final courses = careerResponse.data as List? ?? [];
      if (courses.isNotEmpty) {
        final firstCourse = courses.first;
        final totalTasks = (firstCourse['tasks'] as List?)?.length ?? 0;
        final completedTasks =
            (firstCourse['tasks'] as List?)
                ?.where((t) => t['completed'] == true)
                .length ??
            0;
        if (totalTasks > 0) {
          final careerScore = completedTasks / totalTasks;
          totalScore += careerScore * 0.20;
          moduleCount++;
        }
      }
    } catch (_) {
      // No career data
    }

    // Normalize score if not all modules are active
    final normalizedScore = moduleCount > 0 ? totalScore / moduleCount : 0.0;

    return {
      'growth_score': normalizedScore.clamp(0.0, 1.0),
      'wellness_score': (normalizedScore * 100).clamp(0.0, 100.0),
      'module_count': moduleCount,
    };
  }
}

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.read(dioProvider));
});
