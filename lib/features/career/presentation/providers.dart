import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/daily_growth_score_provider.dart';
import '../data/career_repository.dart';
import '../domain/models.dart';

final careerProvider = NotifierProvider<CareerNotifier, List<Course>>(
  CareerNotifier.new,
);

class CareerNotifier extends Notifier<List<Course>> {
  late final CareerRepository _repository;

  @override
  List<Course> build() {
    _repository = ref.watch(careerRepositoryProvider);
    // Initial fetch
    Future.microtask(() => loadCourses());
    return [];
  }

  Future<void> loadCourses() async {
    try {
      final courses = await _repository.getCourses();
      state = courses;
    } catch (e) {
      // Handle error (could use a dedicated error state)
      print('Error loading courses: $e');
    }
  }

  Future<void> addCourse(String title, String description) async {
    try {
      final newCourse = await _repository.createCourse(title, description);
      state = [...state, newCourse];
    } catch (e) {
      print('Error adding course: $e');
    }
  }

  Future<void> addTask({required int courseId, required String title, required int minutes}) async {
    try {
      final updatedCourse = await _repository.addTask(
        courseId: courseId,
        title: title,
        minutes: minutes,
      );
      
      final index = state.indexWhere((c) => c.id == courseId);
      if (index != -1) {
        final updatedCourses = [...state];
        updatedCourses[index] = updatedCourse;
        state = updatedCourses;
      }
    } catch (e) {
      print('Error adding task: $e');
    }
  }

  Future<void> toggleTask({required int courseId, required int taskId}) async {
    try {
      final courseIndex = state.indexWhere((c) => c.id == courseId);
      if (courseIndex == -1) return;

      final course = state[courseIndex];
      final taskIndex = course.tasks.indexWhere((t) => t.id == taskId);
      if (taskIndex == -1) return;

      final task = course.tasks[taskIndex];
      final updatedTask = await _repository.updateTask(
        taskId: taskId,
        isCompleted: !task.isCompleted,
      );

      // We need to re-fetch the course or manually update the progress in state
      // The backend returns CourseTask for updateTask, but we need the whole course progress updated.
      // Re-fetching the courses is safest, or we can manually update locally.
      
      final updatedTasks = [...course.tasks];
      updatedTasks[taskIndex] = updatedTask;

      final completedCount = updatedTasks.where((t) => t.isCompleted).length;
      final progress = updatedTasks.isEmpty
          ? 0.0
          : (completedCount / updatedTasks.length).clamp(0.0, 1.0);

      final updatedCourse = course.copyWith(tasks: updatedTasks, progress: progress);

      final updatedCourses = [...state];
      updatedCourses[courseIndex] = updatedCourse;
      state = updatedCourses;

      ref.read(dailyGrowthScoreProvider.notifier).state =
          (0.50 + (0.50 * progress)).clamp(0.0, 1.0);
    } catch (e) {
      print('Error toggling task: $e');
    }
  }
}
