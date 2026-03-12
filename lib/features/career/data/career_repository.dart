import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/dio_provider.dart';
import '../../../core/exceptions.dart';
import '../domain/models.dart';

final careerRepositoryProvider = Provider<CareerRepository>((ref) {
  return CareerRepository(ref.watch(dioProvider));
});

class CareerRepository {
  CareerRepository(this._dio);
  final Dio _dio;

  Future<List<Course>> getCourses() async {
    try {
      final response = await _dio.get('/career/courses');
      return (response.data as List)
          .map((json) => Course.fromJson(json))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Course> createCourse(String title, String description) async {
    try {
      final response = await _dio.post(
        '/career/courses',
        data: {
          'title': title,
          'description': description,
        },
      );
      return Course.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Course> addTask({
    required int courseId,
    required String title,
    int? minutes,
  }) async {
    try {
      final response = await _dio.post(
        '/career/tasks',
        data: {
          'course_id': courseId,
          'title': title,
          'estimated_minutes': minutes,
        },
      );
      return Course.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<CourseTask> updateTask({
    required int taskId,
    bool? isCompleted,
    String? title,
  }) async {
    try {
      final response = await _dio.patch(
        '/career/tasks/$taskId',
        data: {
          if (isCompleted != null) 'is_completed': isCompleted,
          if (title != null) 'title': title,
        },
      );
      return CourseTask.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
