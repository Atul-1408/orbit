enum Mood {
  great,
  good,
  neutral,
  bad,
  awful,
}

extension MoodX on Mood {
  /// ARGB color value (0xAARRGGBB)
  int get colorValue {
    return switch (this) {
      Mood.great => 0xFF3DDC97,
      Mood.good => 0xFF4DC9FF,
      Mood.neutral => 0xFF9AA0A6,
      Mood.bad => 0xFFFF9F43,
      Mood.awful => 0xFFFF5C8A,
    };
  }

  String get emoji {
    return switch (this) {
      Mood.great => '😁',
      Mood.good => '🙂',
      Mood.neutral => '😐',
      Mood.bad => '🙁',
      Mood.awful => '😣',
    };
  }

  int get score {
    return switch (this) {
      Mood.great => 4,
      Mood.good => 3,
      Mood.neutral => 2,
      Mood.bad => 1,
      Mood.awful => 0,
    };
  }
}

class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.date,
    required this.content,
    required this.mood,
    required this.tags,
  });

  final String id;
  final DateTime date;
  final String content;
  final Mood mood;
  final List<String> tags;

  JournalEntry copyWith({
    String? id,
    DateTime? date,
    String? content,
    Mood? mood,
    List<String>? tags,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      content: content ?? this.content,
      mood: mood ?? this.mood,
      tags: tags ?? this.tags,
    );
  }
}
