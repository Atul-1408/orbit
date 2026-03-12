import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/dio_provider.dart';
import '../domain/models.dart';
import 'journal_remote_api.dart';

final journalRepositoryProvider = Provider<JournalRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return JournalRepository(JournalRemoteApi(dio));
});

class JournalRepository {
  JournalRepository(this._api);

  final JournalRemoteApi _api;

  Future<List<JournalEntry>> getEntries() async {
    final rows = await _api.getEntries();
    return rows.map(_mapEntry).toList(growable: false);
  }

  Future<JournalEntry> createEntry({
    required String content,
    required Mood mood,
    List<String> tags = const [],
  }) async {
    final row = await _api.createEntry(
      content: content,
      mood: mood.name,
      tags: tags,
    );

    return _mapEntry(row);
  }

  static JournalEntry _mapEntry(Map<String, dynamic> json) {
    final moodStr = (json['mood'] ?? 'neutral').toString();
    final mood = Mood.values.firstWhere(
      (m) => m.name == moodStr,
      orElse: () => Mood.neutral,
    );

    final tagsRaw = json['tags'];
    final tags = tagsRaw is List
        ? tagsRaw.map((e) => e.toString()).toList(growable: false)
        : const <String>[];

    return JournalEntry(
      id: (json['id'] ?? '').toString(),
      date: DateTime.parse(json['date'].toString()),
      content: (json['content'] ?? '').toString(),
      mood: mood,
      tags: tags,
    );
  }
}
