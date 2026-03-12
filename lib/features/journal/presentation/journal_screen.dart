import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
import '../domain/models.dart';
import 'add_entry_screen.dart';
import 'providers.dart';

class JournalScreen extends ConsumerWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(journalProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mind'),
        actions: [
          IconButton(
            icon: Icon(Theme.of(context).brightness == Brightness.dark
                ? Icons.light_mode
                : Icons.dark_mode),
            onPressed: () {
              final current = ref.read(themeModeProvider);
              ref.read(themeModeProvider.notifier).state =
                  current == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AddEntryScreen()),
        ),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Write'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: state.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, st) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load journal entries.'),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => ref.read(journalProvider.notifier).refresh(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
            data: (data) {
              return Column(
                children: [
                  if (data.mentalHealthAlert)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _GlassBanner(
                        title: 'Orbit Check-in',
                        message:
                            'Your last entries seem heavy. Consider a short walk, hydration, or talking to someone you trust.',
                      ),
                    ),
                  Expanded(
                    child: data.entries.isEmpty
                        ? const Center(
                            child: Text('No entries yet. Tap the pen to write.'),
                          )
                        : RefreshIndicator(
                            onRefresh: () =>
                                ref.read(journalProvider.notifier).refresh(),
                            child: ListView.separated(
                              itemCount: data.entries.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final entry = data.entries[index];
                                final showConnector =
                                    index != data.entries.length - 1;
                                return _TimelineEntryCard(
                                  entry: entry,
                                  showConnector: showConnector,
                                );
                              },
                            ),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TimelineEntryCard extends StatelessWidget {
  const _TimelineEntryCard({
    required this.entry,
    required this.showConnector,
  });

  final JournalEntry entry;
  final bool showConnector;

  @override
  Widget build(BuildContext context) {
    final moodColor = Color(entry.mood.colorValue);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 42,
          child: Column(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: moodColor.withAlpha(28),
                  border: Border.all(color: moodColor.withAlpha(70), width: 1),
                ),
                alignment: Alignment.center,
                child: Text(
                  entry.mood.emoji,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
              if (showConnector)
                Container(
                  width: 2,
                  height: 74,
                  margin: const EdgeInsets.only(top: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: Theme.of(context).colorScheme.onSurface.withAlpha(20),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(10),
                  border: Border.all(
                      color: Theme.of(context).colorScheme.onSurface.withAlpha(26),
                      width: 1),
                ),
                padding: const EdgeInsets.all(14),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: moodColor.withAlpha(18),
                    border: Border.all(color: moodColor.withAlpha(35), width: 1),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _formatPrettyDate(entry.date),
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withAlpha(170),
                                  ),
                            ),
                          ),
                          Text(
                            entry.mood.name,
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: moodColor.withAlpha(210),
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        entry.content,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              height: 1.35,
                            ),
                      ),
                      if (entry.tags.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final tag in entry.tags)
                              Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  color: Theme.of(context).colorScheme.onSurface.withAlpha(14),
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withAlpha(20),
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  '#$tag',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GlassBanner extends StatelessWidget {
  const _GlassBanner({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: const Color(0xFFFF5C8A).withAlpha(16),
            border: Border.all(
                color: Theme.of(context).colorScheme.onSurface.withAlpha(26),
                width: 1),
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.favorite_border, color: Color(0xFFFF5C8A)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withAlpha(180),
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatPrettyDate(DateTime dt) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(dt.year, dt.month, dt.day);
  final time = DateFormat('h:mm a').format(dt);

  if (date == today) {
    return 'Today, $time';
  }
  if (date == today.subtract(const Duration(days: 1))) {
    return 'Yesterday, $time';
  }

  return '${DateFormat('MMM d').format(dt)}, $time';
}

