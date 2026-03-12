import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/daily_growth_score_provider.dart';
import '../data/health_repository.dart';
import '../domain/models.dart';

final healthProvider = NotifierProvider<HealthNotifier, DailyVitals>(
  HealthNotifier.new,
);

// Provider for loading state
final healthLoadingProvider = StateProvider<bool>((ref) => true);

// Provider for error state
final healthErrorProvider = StateProvider<String?>((ref) => null);

final healthScoreProvider = Provider<double>((ref) {
  final vitals = ref.watch(healthProvider);
  return HealthNotifier.calculateHealthScore(vitals);
});

class HealthNotifier extends Notifier<DailyVitals> {
  late final HealthRepository _repository;

  @override
  DailyVitals build() {
    _repository = ref.read(healthRepositoryProvider);

    // Load vitals from backend on initialization
    WidgetsBinding.instance.addPostFrameCallback((_) {
      loadVitals();
    });

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return DailyVitals(
      id: today.toIso8601String(),
      date: today,
      sleepHours: 7.0,
      waterGlasses: 4,
      stepCount: 4500,
    );
  }

  /// Load vitals from backend API
  Future<void> loadVitals() async {
    try {
      ref.read(healthLoadingProvider.notifier).state = true;
      ref.read(healthErrorProvider.notifier).state = null;

      final vitalsData = await _repository.getTodayVitals();

      state = DailyVitals(
        id: vitalsData['id']?.toString() ?? DateTime.now().toIso8601String(),
        date: DateTime.parse(vitalsData['date']),
        sleepHours: (vitalsData['sleep_hours'] ?? 0.0).toDouble(),
        waterGlasses: vitalsData['water_glasses'] ?? 0,
        stepCount: vitalsData['steps'] ?? 0,
      );
    } catch (e) {
      ref.read(healthErrorProvider.notifier).state =
          'Failed to load vitals: ${e.toString()}';
    } finally {
      ref.read(healthLoadingProvider.notifier).state = false;
    }
  }

  void incrementWater() async {
    final newCount = state.waterGlasses + 1;
    state = state.copyWith(waterGlasses: newCount);
    _recomputeGrowth();

    // Sync with backend
    try {
      await _repository.updateWater(newCount);
    } catch (e) {
      // Revert on error - state update will trigger notification
      state = state.copyWith(waterGlasses: state.waterGlasses - 1);
    }
  }

  void decrementWater() async {
    final newCount = (state.waterGlasses - 1).clamp(0, 999);
    state = state.copyWith(waterGlasses: newCount);
    _recomputeGrowth();

    // Sync with backend
    try {
      await _repository.updateWater(newCount);
    } catch (e) {
      // Revert on error - state update will trigger notification
      state = state.copyWith(waterGlasses: state.waterGlasses + 1);
    }
  }

  void updateSleep(double hours) async {
    final clampedHours = hours.clamp(0.0, 12.0);
    state = state.copyWith(sleepHours: clampedHours);
    _recomputeGrowth();

    // Sync with backend
    try {
      await _repository.updateSleep(clampedHours);
    } catch (e) {
      // Revert on error - state update will trigger notification
      state = state.copyWith(sleepHours: state.sleepHours);
    }
  }

  void updateSteps(int steps) async {
    final clampedSteps = steps.clamp(0, 200000);
    state = state.copyWith(stepCount: clampedSteps);
    _recomputeGrowth();

    // Sync with backend
    try {
      await _repository.updateSteps(clampedSteps);
    } catch (e) {
      // Revert on error - state update will trigger notification
      state = state.copyWith(stepCount: state.stepCount);
    }
  }

  void _recomputeGrowth() {
    final healthScore = calculateHealthScore(state);

    final scoreNotifier = ref.read(dailyGrowthScoreProvider.notifier);
    final current = scoreNotifier.state;

    scoreNotifier.state = ((current * 0.7) + (healthScore * 0.3)).clamp(
      0.0,
      1.0,
    );
  }

  static double calculateHealthScore(DailyVitals vitals) {
    final sleepP = (vitals.sleepHours / goalSleepHours).clamp(0.0, 1.0);
    final waterP = (vitals.waterGlasses / goalWaterGlasses).clamp(0.0, 1.0);
    final stepsP = (vitals.stepCount / goalSteps).clamp(0.0, 1.0);

    return ((sleepP + waterP + stepsP) / 3).clamp(0.0, 1.0);
  }
}
