import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/daily_growth_score_provider.dart';
import '../../../core/dio_provider.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../data/dashboard_repository.dart';
import '../../auth/domain/auth_notifier.dart';

// Provider for dashboard loading state
final dashboardLoadingProvider = StateProvider<bool>((ref) => true);

// Provider for AI Inspiration
final inspirationProvider = FutureProvider<String>((ref) async {
  // Only fetch if user is authenticated
  final authState = ref.watch(authNotifierProvider);
  if (authState is! AuthAuthenticated) {
    return "Keep moving forward. Your progress is cumulative.";
  }
  final dio = ref.watch(dioProvider);
  try {
    final response = await dio.get('/analytics/encouragement');
    return response.data['message'] as String;
  } catch (_) {
    return "Keep moving forward. Your progress is cumulative.";
  }
});

// Provider for dashboard error state
final dashboardErrorProvider = StateProvider<String?>((ref) => null);

// Provider for quick stats
final quickStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  // Only fetch if user is authenticated — avoids 401 spam on startup
  final authState = ref.watch(authNotifierProvider);
  if (authState is! AuthAuthenticated) {
    return <String, dynamic>{};
  }
  final repository = ref.read(dashboardRepositoryProvider);
  return await repository.getQuickStats();
});

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    // Load dashboard data on init
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadDashboardData();
    });
  }

  Future<void> _loadDashboardData() async {
    if (_isSyncing) return;
    try {
      _isSyncing = true;
      ref.read(dashboardLoadingProvider.notifier).state = true;
      ref.read(dashboardErrorProvider.notifier).state = null;

      final repository = ref.read(dashboardRepositoryProvider);

      // Load growth score
      final growthData = await repository.getGrowthScore();
      if (!mounted) return;

      ref.read(dailyGrowthScoreProvider.notifier).state =
          growthData['growth_score'] ?? 0.0;

      // Load quick stats (cached by provider)
      ref.invalidate(quickStatsProvider);
    } catch (e) {
      debugPrint('Dashboard: Error loading data: $e');
      if (!mounted) return;
      ref.read(dashboardErrorProvider.notifier).state =
          'Failed to load dashboard: ${e.toString()}';
    } finally {
      _isSyncing = false;
      debugPrint('Dashboard: Loading finished');
      if (mounted) {
        ref.read(dashboardLoadingProvider.notifier).state = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dailyScore = ref.watch(dailyGrowthScoreProvider);
    final isLoading = ref.watch(dashboardLoadingProvider);
    final error = ref.watch(dashboardErrorProvider);
    final quickStatsAsync = ref.watch(quickStatsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Orbit'),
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
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadDashboardData,
          color: Theme.of(context).colorScheme.primary,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      _Header(score: dailyScore),
                      const SizedBox(height: 24),
                      _InspirationCard(),
                    ],
                  ),
                ),
              ),
              if (isLoading)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (error != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 48,
                          color: Colors.red.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Failed to load data',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          error,
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadDashboardData,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  sliver: SliverGrid(
                    delegate: SliverChildListDelegate.fixed([
                      _HubCard(
                        title: 'Wealth',
                        subtitle: 'Finance / Trading',
                        icon: Icons.savings_outlined,
                        accent: const Color(0xFF3DDC97),
                        onTap: () => context.go(AppRoutes.finance),
                      ),
                      _HubCard(
                        title: 'Skills',
                        subtitle: 'Career Roadmap',
                        icon: Icons.school_outlined,
                        accent: const Color(0xFF8A7CFF),
                        onTap: () => context.go(AppRoutes.career),
                      ),
                      _HubCard(
                        title: 'Community',
                        subtitle: 'Anonymous Circles',
                        icon: Icons.people_outline,
                        accent: const Color(0xFFF7B731),
                        onTap: () => context.go(AppRoutes.circles),
                      ),
                      _HubCard(
                        title: 'Vitality',
                        subtitle: 'Health / Bio-rhythm',
                        icon: Icons.favorite_border,
                        accent: const Color(0xFFFF5C8A),
                        onTap: () => context.go(AppRoutes.health),
                      ),
                      _HubCard(
                        title: 'Mind',
                        subtitle: 'Journal / Second Brain',
                        icon: Icons.auto_awesome_outlined,
                        accent: const Color(0xFF4DC9FF),
                        onTap: () => context.go(AppRoutes.journal),
                      ),
                    ]),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: 1.08,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.score});

  final double score;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 84,
          height: 84,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(value: score, strokeWidth: 8),
              Text(
                '${(score * 100).round()}%',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily Growth Score',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Focus on one small win in each orbit.',
                style: textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(179),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: GlassDecoration(
          context: context,
          color: accent,
          opacity: 0.15,
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withAlpha(46),
                border: Border.all(color: accent.withAlpha(89), width: 1),
              ),
              child: Icon(icon, color: accent),
            ),
            const Spacer(),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withAlpha(179),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InspirationCard extends ConsumerWidget {
  const _InspirationCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inspirationAsync = ref.watch(inspirationProvider);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor.withOpacity(0.15),
            AppTheme.secondaryColor.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.15),
            width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.tips_and_updates,
              color: Colors.amberAccent, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ORBIT INSPIRATION',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color:
                        Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
                const SizedBox(height: 6),
                inspirationAsync.when(
                  data: (msg) => Text(
                    msg,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                  loading: () => const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                  error: (_, __) =>
                      const Text('Focus on your inner orbit today.'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
