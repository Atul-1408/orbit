const goalSleepHours = 8.0;
const goalWaterGlasses = 8;
const goalSteps = 10000;

class DailyVitals {
  const DailyVitals({
    required this.id,
    required this.date,
    required this.sleepHours,
    required this.waterGlasses,
    required this.stepCount,
  });

  final String id;
  final DateTime date;
  final double sleepHours;
  final int waterGlasses;
  final int stepCount;

  DailyVitals copyWith({
    String? id,
    DateTime? date,
    double? sleepHours,
    int? waterGlasses,
    int? stepCount,
  }) {
    return DailyVitals(
      id: id ?? this.id,
      date: date ?? this.date,
      sleepHours: sleepHours ?? this.sleepHours,
      waterGlasses: waterGlasses ?? this.waterGlasses,
      stepCount: stepCount ?? this.stepCount,
    );
  }
}
