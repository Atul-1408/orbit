import 'package:hive/hive.dart';

part 'local_journal_entry.g.dart';

/// Local journal entry for offline storage
@HiveType(typeId: 0)
class LocalJournalEntry extends HiveObject {
  @HiveField(0)
  int? id;

  @HiveField(1)
  String content = '';

  @HiveField(2)
  String mood = '';

  @HiveField(3)
  List<String> tags = [];

  @HiveField(4)
  DateTime date = DateTime.now();

  @HiveField(5)
  double sentimentScore = 0.0;

  @HiveField(6)
  bool isSynced = false;

  @HiveField(7)
  String? serverId; // ID from backend when synced

  LocalJournalEntry();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'mood': mood,
      'tags': tags,
      'date': date.toIso8601String(),
      'sentiment_score': sentimentScore,
    };
  }

  factory LocalJournalEntry.fromJson(Map<String, dynamic> json) {
    final entry = LocalJournalEntry()
      ..id = json['id']
      ..content = json['content'] ?? ''
      ..mood = json['mood'] ?? ''
      ..tags = (json['tags'] as List<dynamic>?)?.cast<String>() ?? []
      ..date = DateTime.parse(json['date'])
      ..sentimentScore = (json['sentiment_score'] ?? 0.0).toDouble();

    if (json.containsKey('server_id')) {
      entry.serverId = json['server_id'];
    }

    return entry;
  }
}
