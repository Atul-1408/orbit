import 'package:dio/dio.dart';
import '../../../core/api_config.dart';

class JournalRemoteApi {
  JournalRemoteApi(this._dio);

  final Dio _dio;

  Future<List<Map<String, dynamic>>> getEntries() async {
    final res = await _dio.get('${ApiConfig.baseUrl}/journal/');
    final data = res.data;

    if (data is List) {
      return data.cast<Map<String, dynamic>>();
    }

    if (data is Map && data['value'] is List) {
      return (data['value'] as List).cast<Map<String, dynamic>>();
    }

    throw DioException(
      requestOptions: res.requestOptions,
      response: res,
      error: 'Unexpected response shape',
      type: DioExceptionType.unknown,
    );
  }

  Future<Map<String, dynamic>> createEntry({
    required String content,
    required String mood,
    required List<String> tags,
  }) async {
    final res = await _dio.post(
      '${ApiConfig.baseUrl}/journal/',
      data: {
        'content': content,
        'mood': mood,
        'tags': tags,
      },
    );

    final data = res.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);

    throw DioException(
      requestOptions: res.requestOptions,
      response: res,
      error: 'Unexpected response shape',
      type: DioExceptionType.unknown,
    );
  }
}
