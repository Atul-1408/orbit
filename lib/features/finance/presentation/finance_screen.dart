import 'dart:ui';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/models.dart';
import '../../../core/theme.dart';
import 'providers.dart';

class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txnsAsync = ref.watch(transactionsProvider);
    final totalSavingsAsync = ref.watch(totalSavingsProvider);
    final predictionAsync = ref.watch(financePredictionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wealth'),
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
            icon: const Icon(Icons.download),
            onPressed: () async {
              try {
                final repo = ref.read(financeRepositoryProvider);
                final url = await repo.downloadExport();
                final uri = Uri.parse(url);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri);
                } else {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Could not launch export URL')),
                    );
                  }
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Export failed: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTransactionSheet(context: context, ref: ref),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: txnsAsync.when(
          data: (txns) {
            return RefreshIndicator(
              onRefresh: () async {
                return ref.refresh(transactionsProvider.future);
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  // Total Balance Section
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Center(
                      child: Column(
                        children: [
                          Text(
                            'Total Balance',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withAlpha(160),
                                ),
                          ),
                          const SizedBox(height: 4),
                          totalSavingsAsync.when(
                            data: (value) => Text(
                              '₹${value.toStringAsFixed(2)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            loading: () => const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            error: (_, __) => const Text('---'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                      child: predictionAsync.when(
                        data: (pred) => Row(
                          children: [
                            Expanded(
                              child: _InsightTile(
                                label: 'Safe to Spend / Day',
                                value: '₹${pred.safeToSpendDaily.toStringAsFixed(0)}',
                                icon: Icons.security,
                                color: Colors.blueAccent,
                              ),
                            ),
                            Container(
                                width: 1,
                                height: 40,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(0.12)),
                            Expanded(
                              child: _InsightTile(
                                label: 'Est. Next Month',
                                value: '₹${pred.predictedNextMonthBalance.toStringAsFixed(0)}',
                                icon: Icons.auto_graph,
                                color: Colors.greenAccent,
                              ),
                            ),
                          ],
                        ),
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (err, _) => Center(child: Text('AI Inference: $err', style: const TextStyle(fontSize: 10))),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _GlassCard(
                    child: SizedBox(
                      height: 280,
                      child: _FinanceDashboardCharts(transactions: txns),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _GlassCard(
                    child: _TransactionLog(transactions: txns),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                Text('Error: $err', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.refresh(transactionsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FinanceDashboardCharts extends StatefulWidget {
  const _FinanceDashboardCharts({required this.transactions});
  final List<Transaction> transactions;

  @override
  State<_FinanceDashboardCharts> createState() => _FinanceDashboardChartsState();
}

class _FinanceDashboardChartsState extends State<_FinanceDashboardCharts> {
  int _showingMode = 0; // 0: Line Chart (Daily), 1: Pie Chart (Category)

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              _ChartTab(
                label: 'Trend',
                icon: Icons.show_chart,
                isSelected: _showingMode == 0,
                onTap: () => setState(() => _showingMode = 0),
              ),
              const SizedBox(width: 8),
              _ChartTab(
                label: 'Categories',
                icon: Icons.pie_chart,
                isSelected: _showingMode == 1,
                onTap: () => setState(() => _showingMode = 1),
              ),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _showingMode == 0
                ? _TransactionLineChart(transactions: widget.transactions)
                : _CategoryPieChart(transactions: widget.transactions),
          ),
        ),
      ],
    );
  }
}

class _ChartTab extends StatelessWidget {
  const _ChartTab({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : Theme.of(context).colorScheme.onSurface.withAlpha(10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 16,
                color: isSelected
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurface.withOpacity(0.6)),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionLineChart extends StatelessWidget {
  const _TransactionLineChart({required this.transactions});
  final List<Transaction> transactions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final secondary = theme.colorScheme.secondary;

    final now = DateTime.now();
    DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);
    final start = day(now.subtract(const Duration(days: 6)));

    final dailyExpense = List<double>.filled(7, 0);
    final dailyIncome = List<double>.filled(7, 0);

    for (final t in transactions) {
      final dt = day(t.date);
      final diff = dt.difference(start).inDays;
      if (diff < 0 || diff > 6) continue;
      if (t.type == TransactionType.expense) {
        dailyExpense[diff] += t.amount;
      } else {
        dailyIncome[diff] += t.amount;
      }
    }

    final expenseSpots = [for (var i = 0; i < 7; i++) FlSpot(i.toDouble(), dailyExpense[i])];
    final incomeSpots = [for (var i = 0; i < 7; i++) FlSpot(i.toDouble(), dailyIncome[i])];

    final maxVal = [...dailyExpense, ...dailyIncome].fold<double>(0, (m, v) => v > m ? v : m);
    final maxY = maxVal <= 0 ? 100.0 : (maxVal * 1.3);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
      child: LineChart(
        LineChartData(
          minX: 0, maxX: 6, minY: 0, maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (value) => FlLine(
              color: Theme.of(context).colorScheme.onSurface.withAlpha(15),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                getTitlesWidget: (value, meta) => Text(
                  value.toStringAsFixed(0),
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (value, meta) {
                  final i = value.round();
                  if (i < 0 || i > 6) return const SizedBox.shrink();
                  return Text(
                    DateFormat('E').format(start.add(Duration(days: i))),
                    style: theme.textTheme.labelSmall,
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: incomeSpots,
              isCurved: true,
              barWidth: 3,
              color: secondary,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [secondary.withAlpha(40), secondary.withAlpha(0)],
                ),
              ),
            ),
            LineChartBarData(
              spots: expenseSpots,
              isCurved: true,
              barWidth: 3,
              color: theme.colorScheme.error,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [theme.colorScheme.error.withAlpha(40), theme.colorScheme.error.withAlpha(0)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryPieChart extends StatelessWidget {
  const _CategoryPieChart({required this.transactions});
  final List<Transaction> transactions;

  @override
  Widget build(BuildContext context) {
    final Map<String, double> categories = {};
    for (final t in transactions) {
      if (t.type == TransactionType.expense) {
        categories[t.category] = (categories[t.category] ?? 0) + t.amount;
      }
    }

    if (categories.isEmpty) {
      return Center(
          child: Text('No expense data for pie chart',
              style: TextStyle(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.54))));
    }

    final colors = [
      AppTheme.primaryColor,
      AppTheme.secondaryColor,
      const Color(0xFFFFD166),
      const Color(0xFFEF476F),
      const Color(0xFF118AB2),
    ];

    int i = 0;
    final sections = categories.entries.map((e) {
      final color = colors[i % colors.length];
      i++;
      return PieChartSectionData(
        color: color,
        value: e.value,
        title: e.key,
        radius: 60,
        titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 40,
        sectionsSpace: 2,
      ),
    );
  }
}

class _TransactionLog extends StatelessWidget {
  const _TransactionLog({required this.transactions});

  final List<Transaction> transactions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (transactions.isEmpty) {
      return const Center(
          child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Text('No transactions yet'),
      ));
    }

    // Sort by date descending
    final sorted = [...transactions]
      ..sort((a, b) => b.date.compareTo(a.date));

    return ListView.separated(
      shrinkWrap: true, // Needed because it's inside a ListView now
      physics: const NeverScrollableScrollPhysics(), // Scroll via parent
      padding: const EdgeInsets.all(12),
      itemCount: sorted.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final t = sorted[index];
        final isIncome = t.type == TransactionType.income;
        final color =
            isIncome ? const Color(0xFF3DDC97) : const Color(0xFFFF5C8A);
        final sign = isIncome ? '+' : '-';

        return Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Theme.of(context).colorScheme.onSurface.withAlpha(13),
            border: Border.all(
                color: Theme.of(context).colorScheme.onSurface.withAlpha(20),
                width: 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${t.category} • ${DateFormat('MMM d').format(t.date)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withAlpha(160),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$sign₹${t.amount.toStringAsFixed(2)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                  fontSize: 10,
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: GlassDecoration(context: context),
          child: child,
        ),
      ),
    );
  }
}

Future<void> _showAddTransactionSheet({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  final titleController = TextEditingController();
  final amountController = TextEditingController();
  final categoryController = TextEditingController(text: 'General');
  var type = TransactionType.expense;
  var date = DateTime.now();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: _GlassCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Add Transaction',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: categoryController,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<TransactionType>(
                            initialValue: type,
                            items: const [
                              DropdownMenuItem(
                                value: TransactionType.expense,
                                child: Text('Expense'),
                              ),
                              DropdownMenuItem(
                                value: TransactionType.income,
                                child: Text('Income'),
                              ),
                            ],
                            onChanged: (v) => setState(() => type = v ?? type),
                            decoration:
                                const InputDecoration(labelText: 'Type'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: date,
                                firstDate: DateTime(DateTime.now().year - 1),
                                lastDate: DateTime(DateTime.now().year + 1),
                              );
                              if (picked == null) return;
                              setState(() => date = picked);
                            },
                            child: Text(DateFormat('MMM d').format(date)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final title = titleController.text.trim();
                          final rawAmount = amountController.text.trim();
                          final category =
                              categoryController.text.trim().isEmpty
                                  ? 'General'
                                  : categoryController.text.trim();

                          final amount = double.tryParse(rawAmount);
                          if (title.isEmpty ||
                              amount == null ||
                              amount <= 0) {
                            return;
                          }

                          ref
                              .read(transactionsProvider.notifier)
                              .addTransaction(
                                title: title,
                                amount: amount,
                                date: date,
                                type: type,
                                category: category,
                              );

                          Navigator.of(context).pop();
                        },
                        child: const Text('Add'),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
    },
  );

  titleController.dispose();
  amountController.dispose();
  categoryController.dispose();
}
