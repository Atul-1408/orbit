import 'package:dio/dio.dart';

import '../../../core/api_config.dart';
import '../domain/models.dart';

class FinanceApi {
  final Dio _dio;

  FinanceApi(this._dio);

  Future<List<dynamic>> getTransactions() async {
    try {
      final response = await _dio.get('${ApiConfig.baseUrl}/finance/transactions');
      return response.data as List<dynamic>;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> addTransaction(Transaction transaction) async {
    try {
      await _dio.post(
        '${ApiConfig.baseUrl}/finance/transactions',
        data: {
          'title': transaction.title,
          'amount': transaction.amount,
          'date': transaction.date.toIso8601String(),
          'type': transaction.type.name,
          'category': transaction.category,
        },
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getStats() async {
    try {
      final response = await _dio.get('${ApiConfig.baseUrl}/finance/stats');
      return response.data as Map<String, dynamic>;
    } catch (e) {
      rethrow;
    }
  }

  Future<String> downloadExport() async {
    try {
      final response = await _dio.get('${ApiConfig.baseUrl}/finance/export');
      return response.data['url'] as String;
    } catch (e) {
      // Use ApiConfig.baseUrl for fallback instead of hardcoded localhost
      return '${ApiConfig.baseUrl}finance/export/download'; 
    }
  }

  Future<FinancePrediction> getPrediction() async {
    try {
      final response = await _dio.get('${ApiConfig.baseUrl}/analytics/finance/prediction');
      return FinancePrediction.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      rethrow;
    }
  }
}
