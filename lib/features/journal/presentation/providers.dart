import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/daily_growth_score_provider.dart';
import '../data/journal_repository.dart';
import '../domain/models.dart';

final journalProvider =
    AsyncNotifierProvider<JournalNotifier, JournalState>(JournalNotifier.new);

class JournalState {
  const JournalState({
    required this.entries,
    required this.mentalHealthAlert,
  });

  final List<JournalEntry> entries;
  final bool mentalHealthAlert;

  JournalState copyWith({
    List<JournalEntry>? entries,
    bool? mentalHealthAlert,
  }) {
    return JournalState(
      entries: entries ?? this.entries,
      mentalHealthAlert: mentalHealthAlert ?? this.mentalHealthAlert,
    );
  }
}

class JournalNotifier extends AsyncNotifier<JournalState> {
  @override
  Future<JournalState> build() async {
    final repo = ref.watch(journalRepositoryProvider);
    final entries = await repo.getEntries();
    final alert = _computeMentalHealthAlert(entries);
    return JournalState(entries: entries, mentalHealthAlert: alert);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build());
  }

  Future<void> addEntry(String content, Mood mood, {List<String> tags = const []}) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return;

    final repo = ref.read(journalRepositoryProvider);
    final created = await repo.createEntry(content: trimmed, mood: mood, tags: tags);

    final current = state.valueOrNull;
    final updated = [created, ...(current?.entries ?? const <JournalEntry>[])];
    final alert = _computeMentalHealthAlert(updated);
    state = AsyncData(JournalState(entries: updated, mentalHealthAlert: alert));

    final wordCount = _wordCount(trimmed);
    if (wordCount > 50) {
      final scoreNotifier = ref.read(dailyGrowthScoreProvider.notifier);
      scoreNotifier.state = (scoreNotifier.state + 0.05).clamp(0.0, 1.0);
    }
  }

  static int _wordCount(String text) {
    return text
        .split(RegExp(r'\s+'))
        .where((w) => w.trim().isNotEmpty)
        .length;
  }

  static bool _computeMentalHealthAlert(List<JournalEntry> entries) {
    final last3 = entries.take(3).toList(growable: false);
    if (last3.isEmpty) return false;

    final avg = last3.map((e) => e.mood.score).reduce((a, b) => a + b) /
        last3.length;

    return avg <= 1.0;
  }
}
