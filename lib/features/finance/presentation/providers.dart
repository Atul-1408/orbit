import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/dio_provider.dart';
import '../data/finance_api.dart';
import '../data/finance_repository.dart';
import '../domain/models.dart';
import '../../../core/daily_growth_score_provider.dart';

// --- Dependency Injection ---

final financeApiProvider = Provider<FinanceApi>((ref) {
  final dio = ref.watch(dioProvider);
  return FinanceApi(dio);
});

final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  final api = ref.watch(financeApiProvider);
  return FinanceRepository(api);
});

// --- Data Providers ---

final transactionsProvider =
    AsyncNotifierProvider<TransactionNotifier, List<Transaction>>(
  TransactionNotifier.new,
);

final financeStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repo = ref.watch(financeRepositoryProvider);
  // Invalidate this provider when transactions change to keep stats in sync
  ref.watch(transactionsProvider);
  return repo.getStats();
});

final financePredictionProvider = FutureProvider<FinancePrediction>((ref) async {
  final repo = ref.watch(financeRepositoryProvider);
  ref.watch(transactionsProvider); // Refresh predictions when transactions change
  return repo.getPrediction();
});

// --- Computed Providers ---

final totalIncomeProvider = Provider<AsyncValue<double>>((ref) {
  final txnsAsync = ref.watch(transactionsProvider);
  return txnsAsync.whenData((txns) => txns
      .where((t) => t.type == TransactionType.income)
      .fold<double>(0, (sum, t) => sum + t.amount));
});

final totalExpenseProvider = Provider<AsyncValue<double>>((ref) {
  final txnsAsync = ref.watch(transactionsProvider);
  return txnsAsync.whenData((txns) => txns
      .where((t) => t.type == TransactionType.expense)
      .fold<double>(0, (sum, t) => sum + t.amount));
});

final totalSavingsProvider = Provider<AsyncValue<double>>((ref) {
  final incomeAsync = ref.watch(totalIncomeProvider);
  final expenseAsync = ref.watch(totalExpenseProvider);

  if (incomeAsync.hasValue && expenseAsync.hasValue) {
    return AsyncValue.data(incomeAsync.value! - expenseAsync.value!);
  }
  return const AsyncValue.loading();
});

// --- Notifier ---

class TransactionNotifier extends AsyncNotifier<List<Transaction>> {
  @override
  Future<List<Transaction>> build() async {
    final repo = ref.watch(financeRepositoryProvider);
    return repo.getTransactions();
  }

  Future<void> addTransaction({
    required String title,
    required double amount,
    required DateTime date,
    required TransactionType type,
    required String category,
  }) async {
    final repo = ref.read(financeRepositoryProvider);
    final t = Transaction(
      id: '', // Backend should generate ID, but we send it empty/null or handle it
      title: title,
      amount: amount,
      date: date,
      type: type,
      category: category,
    );
    
    // Optimistic update or wait for server? 
    // Let's wait for server for simplicity and consistency first.
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await repo.addTransaction(t);
      return repo.getTransactions(); // Refresh list
    });

    // Determine correctness for growth score (simplified logic)
    // We need to re-evaluate after the state is updated.
    if (!state.hasError && state.hasValue) {
       _checkGrowthScore();
    }
  }

  void _checkGrowthScore() {
    final txns = state.valueOrNull ?? [];
    final income = txns
        .where((t) => t.type == TransactionType.income)
        .fold<double>(0, (sum, t) => sum + t.amount);
    final expense = txns
        .where((t) => t.type == TransactionType.expense)
        .fold<double>(0, (sum, t) => sum + t.amount);
    final savings = income - expense;

    if (income > 0 && savings > (0.2 * income)) {
      final scoreNotifier = ref.read(dailyGrowthScoreProvider.notifier);
      scoreNotifier.state = (scoreNotifier.state + 0.1).clamp(0.0, 1.0);
    }
  }
}
