import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../database/local_journal_entry.dart';
import '../../features/journal/data/journal_repository.dart';
import '../../features/journal/domain/models.dart' show Mood;

/// Sync status enum
enum SyncStatus { idle, syncing, success, failed }

/// Sync service for offline-first architecture
class SyncService {
  final JournalRepository _journalRepository;
  late Box<LocalJournalEntry> _journalBox;

  SyncService(this._journalRepository);

  /// Initialize Hive boxes
  Future<void> initialize() async {
    _journalBox = await Hive.openBox<LocalJournalEntry>('journal_entries');
  }

  /// Save journal entry locally (offline-first)
  Future<void> saveJournalLocally(LocalJournalEntry entry) async {
    await _journalBox.put(
      entry.id ?? DateTime.now().millisecondsSinceEpoch,
      entry,
    );
  }

  /// Get all local journal entries
  List<LocalJournalEntry> getLocalJournals() {
    return _journalBox.values.toList();
  }

  /// Get unsynced entries
  List<LocalJournalEntry> getUnsyncedEntries() {
    return _journalBox.values.where((e) => !e.isSynced).toList();
  }

  /// Sync local data with backend
  Future<SyncResult> syncWithBackend() async {
    try {
      final unsyncedEntries = getUnsyncedEntries();

      if (unsyncedEntries.isEmpty) {
        return SyncResult(success: true, message: 'Already synced');
      }

      // Sync each unsynced entry
      int syncedCount = 0;
      for (final entry in unsyncedEntries) {
        try {
          // Convert mood string to Mood enum
          final mood = Mood.values.firstWhere(
            (m) => m.name == entry.mood.toLowerCase(),
            orElse: () => Mood.neutral,
          );

          // Send to backend
          final response = await _journalRepository.createEntry(
            content: entry.content,
            mood: mood,
          );

          // Update local entry with server ID and mark as synced
          entry.serverId = response.id;
          entry.isSynced = true;
          await entry.save();
          syncedCount++;
        } catch (e) {
          // Keep entry as unsynced for retry
          print('Failed to sync entry ${entry.id}: $e');
        }
      }

      // Fetch latest from backend to ensure consistency
      await fetchLatestFromBackend();

      return SyncResult(
        success: true,
        message: 'Synced $syncedCount entries',
        syncedCount: syncedCount,
      );
    } catch (e) {
      return SyncResult(
        success: false,
        message: 'Sync failed: ${e.toString()}',
      );
    }
  }

  /// Fetch latest data from backend
  Future<void> fetchLatestFromBackend() async {
    try {
      final remoteEntries = await _journalRepository.getEntries();

      for (final remote in remoteEntries) {
        final localEntry = LocalJournalEntry()
          ..id = DateTime.now().millisecondsSinceEpoch
          ..content = remote.content
          ..mood = remote.mood.name
          ..tags = remote.tags
          ..date = remote.date
          ..sentimentScore = 0.0
          ..isSynced = true
          ..serverId = remote.id;

        await _journalBox.put(localEntry.id!, localEntry);
      }
    } catch (e) {
      print('Failed to fetch from backend: $e');
    }
  }

  /// Clear local database
  Future<void> clearLocalData() async {
    await _journalBox.clear();
  }

  /// Get sync statistics
  SyncStats getStats() {
    final all = _journalBox.values.toList();
    final synced = all.where((e) => e.isSynced).length;
    final unsynced = all.where((e) => !e.isSynced).length;

    return SyncStats(total: all.length, synced: synced, unsynced: unsynced);
  }
}

/// Sync result class
class SyncResult {
  final bool success;
  final String message;
  final int? syncedCount;

  SyncResult({required this.success, required this.message, this.syncedCount});
}

/// Sync statistics
class SyncStats {
  final int total;
  final int synced;
  final int unsynced;

  SyncStats({
    required this.total,
    required this.synced,
    required this.unsynced,
  });

  double get syncPercentage => total == 0 ? 0 : (synced / total) * 100;
}

// Provider for SyncService
final syncServiceProvider = Provider<SyncService>((ref) {
  throw UnimplementedError('SyncService must be initialized with dependencies');
});

// Provider for sync status
final syncStatusProvider =
    StateNotifierProvider<SyncStatusNotifier, SyncStatus>((ref) {
      return SyncStatusNotifier();
    });

class SyncStatusNotifier extends StateNotifier<SyncStatus> {
  SyncStatusNotifier() : super(SyncStatus.idle);

  void setSyncing() => state = SyncStatus.syncing;
  void setSuccess() => state = SyncStatus.success;
  void setFailed() => state = SyncStatus.failed;
  void setIdle() => state = SyncStatus.idle;
}
