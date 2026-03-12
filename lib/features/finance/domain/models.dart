enum TransactionType { income, expense }

class Transaction {
  const Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.type,
    required this.category,
  });

  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final TransactionType type;
  final String category;

  Transaction copyWith({
    String? id,
    String? title,
    double? amount,
    DateTime? date,
    TransactionType? type,
    String? category,
  }) {
    return Transaction(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      type: type ?? this.type,
      category: category ?? this.category,
    );
  }
}
class FinancePrediction {
  const FinancePrediction({
    required this.predictedNextMonthBalance,
    required this.currentMonthSpendingVelocity,
    required this.safeToSpendDaily,
    required this.confidenceScore,
    required this.insight,
  });

  final double predictedNextMonthBalance;
  final double currentMonthSpendingVelocity;
  final double safeToSpendDaily;
  final double confidenceScore;
  final String insight;

  factory FinancePrediction.fromJson(Map<String, dynamic> json) {
    return FinancePrediction(
      predictedNextMonthBalance: (json['predicted_next_month_balance'] as num).toDouble(),
      currentMonthSpendingVelocity: (json['current_month_spending_velocity'] as num).toDouble(),
      safeToSpendDaily: (json['safe_to_spend_daily'] as num).toDouble(),
      confidenceScore: (json['confidence_score'] as num).toDouble(),
      insight: json['insight'] as String,
    );
  }
}
