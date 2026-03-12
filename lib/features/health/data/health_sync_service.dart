import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'health_repository.dart';

class HealthSyncService {
  final HealthRepository _repository;
  final Health _health = Health();

  HealthSyncService(this._repository);

  static const List<HealthDataType> _types = [
    HealthDataType.STEPS,
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.SLEEP_AWAKE,
    HealthDataType.SLEEP_SESSION,
  ];

  Future<bool> syncAll() async {
    // 1. Request Permissions
    bool activityAuthorized = await Permission.activityRecognition.request().isGranted;
    if (!activityAuthorized) return false;

    bool hasPermissions = await _health.hasPermissions(_types) ?? false;
    if (!hasPermissions) {
      hasPermissions = await _health.requestAuthorization(_types);
    }

    if (!hasPermissions) return false;

    // 2. Fetch Data (Today)
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);

    try {
      // Steps
      int? steps = await _health.getTotalStepsInInterval(midnight, now);
      
      // Sleep (Fetch last 24 hours to be safe)
      List<HealthDataPoint> sleepData = await _health.getHealthDataFromTypes(
        startTime: now.subtract(const Duration(days: 1)),
        endTime: now,
        types: [HealthDataType.SLEEP_SESSION, HealthDataType.SLEEP_ASLEEP],
      );

      double sleepHours = 0;
      for (var p in sleepData) {
        final val = p.value;
        if (val is NumericHealthValue) {
          sleepHours += val.numericValue / 60.0;
        }
      }

      // 3. Push to Backend
      await _repository.updateVitals(
        steps: steps,
        sleepHours: sleepHours > 0 ? sleepHours : null,
      );

      return true;
    } catch (e) {
      print('Health Sync Error: $e');
      return false;
    }
  }
}

final healthSyncServiceProvider = Provider<HealthSyncService>((ref) {
  final repo = ref.watch(healthRepositoryProvider);
  return HealthSyncService(repo);
});
