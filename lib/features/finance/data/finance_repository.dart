import '../domain/models.dart';
import 'finance_api.dart';

class FinanceRepository {
  final FinanceApi _api;

  FinanceRepository(this._api);

  Future<List<Transaction>> getTransactions() async {
    final data = await _api.getTransactions();
    return data.map((json) => _fromJson(json)).toList();
  }

  Future<void> addTransaction(Transaction t) {
    return _api.addTransaction(t);
  }

  Future<Map<String, dynamic>> getStats() {
    return _api.getStats();
  }

  Future<String> downloadExport() {
    return _api.downloadExport();
  }

  Future<FinancePrediction> getPrediction() {
    return _api.getPrediction();
  }

  Transaction _fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'].toString(), // Ensure ID is string
      title: json['title'],
      amount: (json['amount'] as num).toDouble(),
      date: DateTime.parse(json['date']),
      type: TransactionType.values.byName(json['type'] as String),
      category: json['category'],
    );
  }
}
