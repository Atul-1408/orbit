import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import '../data/health_sync_service.dart';
import '../../../core/theme.dart';
import 'providers.dart';

class HealthScreen extends ConsumerWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vitals = ref.watch(healthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vitality'),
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
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            onPressed: () async {
              final success = await ref.read(healthSyncServiceProvider).syncAll();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Synced with Device' : 'Sync Failed'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 520;
              final crossAxisCount = isNarrow ? 1 : 2;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: isNarrow ? 1.25 : 1.35,
                    ),
                    children: [
                      _SleepCard(vitals: vitals),
                      _WaterCard(vitals: vitals),
                      _MovementCard(vitals: vitals),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Active Challenges',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 12),
                  _ChallengeCard(
                    title: '7 Days of Mindfulness',
                    description: 'Keep a journal entry for 7 consecutive days.',
                    progress: 0.4,
                    color: AppTheme.secondaryColor,
                  ),
                  const SizedBox(height: 12),
                  _ChallengeCard(
                    title: 'No-Spend Weekend',
                    description: 'Avoid any non-essential spending this weekend.',
                    progress: 0.0,
                    color: AppTheme.errorColor,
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

class _SleepCard extends ConsumerWidget {
  const _SleepCard({required this.vitals});

  final DailyVitals vitals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const accent = Color(0xFF8A7CFF);
    final progress = (vitals.sleepHours / goalSleepHours).clamp(0.0, 1.0);

    return _GlassStatCard(
      title: 'Sleep',
      subtitle: '${vitals.sleepHours.toStringAsFixed(1)}h / ${goalSleepHours.toStringAsFixed(0)}h',
      accent: accent,
      progress: progress,
      child: Slider(
        value: vitals.sleepHours,
        min: 0,
        max: 12,
        divisions: 24,
        onChanged: (v) => ref.read(healthProvider.notifier).updateSleep(v),
      ),
    );
  }
}

class _WaterCard extends ConsumerWidget {
  const _WaterCard({required this.vitals});

  final DailyVitals vitals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const accent = Color(0xFF4DC9FF);
    final progress = (vitals.waterGlasses / goalWaterGlasses).clamp(0.0, 1.0);

    return _GlassStatCard(
      title: 'Water',
      subtitle: '${vitals.waterGlasses} / $goalWaterGlasses glasses',
      accent: accent,
      progress: progress,
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => ref.read(healthProvider.notifier).decrementWater(),
              child: const Text('-'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () => ref.read(healthProvider.notifier).incrementWater(),
              child: const Text('+'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MovementCard extends ConsumerStatefulWidget {
  const _MovementCard({required this.vitals});

  final DailyVitals vitals;

  @override
  ConsumerState<_MovementCard> createState() => _MovementCardState();
}

class _MovementCardState extends ConsumerState<_MovementCard> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.vitals.stepCount.toString());
  }

  @override
  void didUpdateWidget(covariant _MovementCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.vitals.stepCount != widget.vitals.stepCount &&
        _controller.text != widget.vitals.stepCount.toString()) {
      _controller.text = widget.vitals.stepCount.toString();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF9F43);
    final progress = (widget.vitals.stepCount / goalSteps).clamp(0.0, 1.0);

    return _GlassStatCard(
      title: 'Movement',
      subtitle: '${widget.vitals.stepCount} / $goalSteps steps',
      accent: accent,
      progress: progress,
      child: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Steps',
          hintText: 'Enter steps',
        ),
        onChanged: (value) {
          final steps = int.tryParse(value) ?? 0;
          ref.read(healthProvider.notifier).updateSteps(steps);
        },
      ),
    );
  }
}

class _GlassStatCard extends StatelessWidget {
  const _GlassStatCard({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.progress,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Color accent;
  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: GlassDecoration(context: context),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 8,
                          backgroundColor: Theme.of(context).colorScheme.onSurface.withAlpha(18),
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                        Text(
                          '${(progress * 100).round()}%',
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withAlpha(170),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({
    required this.title,
    required this.description,
    required this.progress,
    required this.color,
  });

  final String title;
  final String description;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.3), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Icon(Icons.bolt, color: color, size: 18),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7)),
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: progress,
                backgroundColor: color.withOpacity(0.1),
                valueColor: AlwaysStoppedAnimation<Color>(color),
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
