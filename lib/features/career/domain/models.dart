class Course {
  const Course({
    required this.id,
    required this.title,
    required this.description,
    required this.progress,
    required this.tasks,
  });

  final int id;
  final String title;
  final String description;

  /// 0.0 to 1.0
  final double progress;

  final List<CourseTask> tasks;

  Course copyWith({
    int? id,
    String? title,
    String? description,
    double? progress,
    List<CourseTask>? tasks,
  }) {
    return Course(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      progress: progress ?? this.progress,
      tasks: tasks ?? this.tasks,
    );
  }

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String,
      progress: (json['progress'] as num).toDouble(),
      tasks: (json['tasks'] as List<dynamic>)
          .map((t) => CourseTask.fromJson(t as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'progress': progress,
        'tasks': tasks.map((t) => t.toJson()).toList(),
      };
}

class CourseTask {
  const CourseTask({
    required this.id,
    required this.title,
    required this.isCompleted,
    required this.estimatedMinutes,
  });

  final int id;
  final String title;
  final bool isCompleted;
  final int estimatedMinutes;

  CourseTask copyWith({
    int? id,
    String? title,
    bool? isCompleted,
    int? estimatedMinutes,
  }) {
    return CourseTask(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
    );
  }

  factory CourseTask.fromJson(Map<String, dynamic> json) {
    return CourseTask(
      id: json['id'] as int,
      title: json['title'] as String,
      isCompleted: json['is_completed'] as bool,
      estimatedMinutes: json['estimated_minutes'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'is_completed': isCompleted,
        'estimated_minutes': estimatedMinutes,
      };
}
